//! Entry point for LLZK code generation.

use std::convert::TryInto as _;

use ansi_term::Color;
use anyhow::{anyhow, Result};
use llzk::prelude::{
    FieldSpecAttribute, LlzkContext, LlzkModuleBuilder, Module, ModuleExt as _, StructType,
};
use melior::ir::Attribute;
use num_bigint_dig::BigUint;
use num_traits::ToPrimitive;
use program_structure::ast::Expression;

pub use crate::shared::LlzkConfig;
use crate::template_ext::{TemplateLike, WireLike};
use crate::{module::GenerateLLZKInModule, program_ext::ProgramLike, shared, shared::LlzkCodegen};

/// Converts the given big unsigned integer into parts of 64 bit long in least significant order.
fn to_u64_digits(n: &BigUint) -> Vec<u64> {
    let bytes = n.to_bytes_le();
    bytes
        .chunks(size_of::<u64>() / size_of::<u8>())
        .map(|chunk| {
            u64::from_le_bytes(chunk.try_into().unwrap_or_else(|_| {
                let mut arr = [0u8; 8];
                arr[..chunk.len()].copy_from_slice(chunk);
                arr
            }))
        })
        .collect()
}

/// Prepares the parameters of the main component StructType.
///
/// Array arguments have already been expanded into scalar parameters.
/// TODO: Handle Call expressions by evaluating the target function statically.
fn prepare_main_component_params<'ctx>(
    params: impl IntoIterator<Item = Expression>,
    prime: &BigUint,
    context: &'ctx LlzkContext,
) -> Result<Vec<Attribute<'ctx>>> {
    params
        .into_iter()
        .enumerate()
        .map(|(i, e)| -> Result<Attribute<'ctx>> {
            let n = shared::try_compute_biguint(&e, prime).and_then(|n| {
                n.ok_or_else(|| anyhow!("main component parameter {i} is not a positive constant"))
            })?;
            Ok(match n.to_i64() {
                Some(n) => context.index_attr(n).into(),
                None => {
                    let mut parts = to_u64_digits(&n);
                    parts.push(0); // Append a zero to keep the signed value non-negative.
                    context.felt_attr_from_parts(&parts).into()
                }
            })
        })
        .collect()
}

/// Create a new, empty LLZK `Module` with Location "main" from the `ProgramArchive`.
///
/// 'ctx: lifetime of the `LlzkContext` and generated `Module`
fn new_llzk_module<'ctx>(
    context: &'ctx LlzkContext,
    program: &impl ProgramLike,
    prime: &BigUint,
) -> Result<Module<'ctx>> {
    let main_info = program.get_main_component_info();
    let template = program.get_template_data(&main_info.name);
    let bus_interface = template
        .get_inputs()
        .values()
        .chain(template.get_outputs().values())
        .any(|w| matches!(w.get_type(), program_structure::wire_data::WireType::Bus(_)));
    let main_symbol = if bus_interface {
        llzk::prelude::SymbolRefAttribute::new_from_str(context, &main_info.name, &["$bus_entry"])
    } else {
        shared::double_ref_sym(context, &main_info.name)
    };
    let location =
        shared::location(context, program, *program.get_main_file_id(), main_info.file_location);
    let mut module = LlzkModuleBuilder::create(location, Some("circom"));

    /// LLZK rejects redeclarations of the built-in fields listed by [FieldSpecAttribute].
    const BUILTIN_FIELDS: &[&str] =
        &["babybear", "bn128", "bn254", "goldilocks", "grumpkin", "koalabear", "mersenne31"];
    if let Some(name) = context.field().filter(|name| !BUILTIN_FIELDS.contains(name)) {
        // Parsing registers the modulus for in-process folding. Keep the declaration
        // in the module so downstream tools use the same field when reading the IR.
        let spec = FieldSpecAttribute::new(context, name, &prime.to_string());
        Attribute::parse(context, &spec.to_string())
            .ok_or_else(|| anyhow!("failed to register field '{name}'"))?;
        module.add_field_spec(spec);
    }

    let params = prepare_main_component_params(main_info.params, prime, context)?;
    module.add_main(StructType::new(main_symbol, &params));
    Ok(module)
}

/// Generate LLZK IR from the given `ProgramArchive` and write it to a file with the given filename.
#[allow(clippy::result_unit_err)]
pub fn generate_llzk(program: &impl ProgramLike, config: LlzkConfig) -> Result<(), ()> {
    if let Some(program) = program.symbolic_program() {
        let prepared = crate::tags::prepare(program, &config.prime)
            .and_then(|program| crate::template_arrays::prepare(program, &config.prime))
            .map_err(|err| {
                eprintln!(
                    "{} {err:#}",
                    Color::Red.paint("Failed to analyze compile-time metadata:")
                );
            })?;
        return generate_prepared_llzk(&prepared, config);
    }
    generate_prepared_llzk(program, config)
}

/// Generate IR after symbolic metadata has been resolved.
fn generate_prepared_llzk(program: &impl ProgramLike, config: LlzkConfig) -> Result<(), ()> {
    let mut ctx = LlzkContext::new();
    ctx.set_field(config.prime_str.as_str());
    let module = new_llzk_module(&ctx, program, &config.prime).map_err(|err| {
        if config.verbose {
            eprintln!("{} {err:?}", Color::Red.paint("Failed to generate LLZK IR:"));
        } else {
            eprintln!("{} {err}", Color::Red.paint("Failed to generate LLZK IR:"));
        }
        std::process::exit(20); // force exit to avoid hang if MLIR state is inconsistent
    })?;
    let mut codegen = LlzkCodegen::new(program, &ctx, module, config);

    program.gen_llzk(&codegen).map_err(|err| {
        if codegen.config.verbose {
            eprintln!("{} {err:?}", Color::Red.paint("Failed to generate LLZK IR:"));
        } else {
            eprintln!("{} {err}", Color::Red.paint("Failed to generate LLZK IR:"));
        }
        std::process::exit(30); // force exit to avoid hang if MLIR state is inconsistent
    })?;

    // Verify the module
    if let Err(err) = codegen.verify() {
        eprintln!("{}", Color::Red.paint("Generated LLZK IR is invalid"));
        eprintln!("{err}");
        eprintln!("{}", codegen.module.as_operation());
        std::process::exit(50); // force exit to avoid hang if MLIR state is inconsistent
    }

    // Run user-specified MLIR pass pipeline
    codegen.run_user_pass_pipeline().map_err(|err| {
        if codegen.config.verbose {
            eprintln!("{} {err:?}", Color::Red.paint("Failed to run pass pipeline:"));
        } else {
            eprintln!("{} {err}", Color::Red.paint("Failed to run pass pipeline:"));
        }
        std::process::exit(70); // force exit to avoid hang if MLIR state is inconsistent
    })?;

    codegen.strip_debug_info().map_err(|err| {
        if codegen.config.verbose {
            eprintln!("{} {err:?}", Color::Red.paint("Failed to strip debug information:"));
        } else {
            eprintln!("{} {err}", Color::Red.paint("Failed to strip debug information:"));
        }
        std::process::exit(80); // force exit to avoid hang if MLIR state is inconsistent
    })?;

    // Write module to file
    let verbose = codegen.config.verbose;
    let write_result = if codegen.config.emit_plaintext {
        codegen.write_assembly_to_file()
    } else {
        codegen.write_bytecode_to_file()
    };
    write_result.map_err(|err| {
        if verbose {
            eprintln!("{} {err:?}", Color::Red.paint("Failed to write LLZK IR:"));
        } else {
            eprintln!("{} {err}", Color::Red.paint("Failed to write LLZK IR:"));
        }
        std::process::exit(90); // force exit to avoid hang if MLIR state is inconsistent
    })
}
