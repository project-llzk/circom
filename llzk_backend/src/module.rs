//! Handles the top-level constructs (i.e. circom templates and functions), by delegating
//! to the [crate::function] and [crate::template] modules to generate the code for each.

use std::{
    collections::{HashMap, HashSet},
    convert::{TryFrom, TryInto as _},
};

use anyhow::{bail, Result};
use llzk::{
    attributes::{array::AffineMapAttribute, NamedAttribute},
    dialect::{
        function, r#struct,
        r#struct::helpers::{compute_fn, constrain_fn},
    },
    prelude::{
        ArrayType, BlockLike as _, FeltType, FlatSymbolRefAttribute, FuncDefOpLike as _,
        FuncDefOpRef, FuncDefOpRefMut, FunctionType, Location, MemberDefOpLike as _,
        PodRecordAttribute, PodType, PublicAttribute, StructDefOpLike as _, StructDefOpRef,
        StructType, TemplateOpLike as _, TemplateSymbolBindingOpLike as _, Type,
    },
};
use melior::ir::{Attribute, AttributeLike as _};
use program_structure::ast::{AssignOp, Expression, Meta, SignalType, Statement, VariableType};

use crate::{
    cleanup_return_tvar::specialize_tvar_function_calls,
    function::{FunctionContext, GenerateLLZKInFunction as _},
    function_ext::FunctionLike,
    program_ext::ProgramLike,
    shared,
    shared::{
        map_name_to_arg_value, ArrayDimExprKind, ExprToPolyBinding, ExprToPolyBindingOutput,
        LlzkCodegen, PendingPolyBindings, StructTemplateParamExprKind, TmplParamsInstance,
    },
    subcmp::{
        unique_instance_types, MixedSubcmpEntry, MixedSubcmpLayout, SubcmpDeclInfo,
        SubcmpPrologueData,
    },
    template::{GenerateLLZKInTemplate as _, TemplateContext},
    template_ext::TemplateLike,
};

/// Information needed to create an LLZK struct function parameter collected from the input signal
/// Declaration statements within a circom template.
///
/// 'ctx: lifetime of the `LlzkContext` and generated `Module`
#[derive(Debug)]
struct InputSignalInfo<'ctx> {
    /// Name of circom input signal that maps to a function parameter.
    name: String,
    /// Type+Location information for the function parameter.
    type_and_loc: (Type<'ctx>, Location<'ctx>),
    /// Named Attributes for the function parameter.
    attrs: Vec<NamedAttribute<'ctx>>,
}

/// Information neeeded to create a struct member representing either an output signal, an internal
/// signal or a subcomponent.
#[derive(Debug)]
struct MemberInfo<'ctx> {
    /// Name of the member.
    name: String,
    /// Type of the member.
    decl_type: Type<'ctx>,
    /// Location of the member.
    location: Location<'ctx>,
    /// Whether it's a publicly facing member of the struct
    public: bool,
    /// Whether the member originates from a Circom signal declaration.
    signal: bool,
}

/// Information collected from Declaration statements within a template that is used to setup LLZK
/// struct fields and parameters to the functions with the struct.
///
/// 'ctx: lifetime of the `LlzkContext` and generated `Module`
#[derive(Debug, Default)]
pub struct DeclarationInfo<'ctx> {
    /// Input Signal declarations to use as parameters to the LLZK struct functions.
    inputs: Vec<InputSignalInfo<'ctx>>,
    /// Output and Intermediate declarations to use as LLZK struct fields.
    struct_fields: Vec<MemberInfo<'ctx>>,
    /// Map a declaration-qualified key (see [`shared::declaration_key`]) to its LLZK declaration type.
    /// Source positions distinguish lexical declarations; fresh AST IDs distinguish clones
    /// produced by unrolling loops, which can have different types in each iteration.
    decl_inits: HashMap<String, Type<'ctx>>,
    /// Maps each qualified key in `decl_inits` back to the plain circom variable name, so that
    /// function contexts can declare the value under its original name.
    decl_key_to_name: HashMap<String, String>,
    /// Set of plain circom variable names that have at least one entry in `decl_inits`. Used for
    /// O(1) plain-name containment checks without iterating `decl_inits`.
    declared_var_names: HashSet<String>,
    /// Map `component` name to its declaration information.
    subcmp_decls: HashMap<String, SubcmpDeclInfo<'ctx>>,
    /// Template parameters and their LLZK type restrictions.
    ///
    /// Parameters used directly as array dimensions, including parameters forwarded to an
    /// array-dimension parameter of a subcomponent, are restricted to LLZK's target-width
    /// `index` type. An out-of-range Circom field value may therefore be truncated when converted
    /// to `index` (for example, on a target with 32-bit indices). Composite dimension expressions
    /// use a separate index-typed `poly.expr`; all other parameters remain unrestricted and
    /// index-restricted parameters are cast back to field elements for Circom arithmetic.
    template_params: HashMap<String, Option<Type<'ctx>>>,
    /// Pending `poly.expr` / `poly.param` symbol bindings generated while visiting declarations,
    /// to be inserted into the template once it is created.
    ///
    /// While the `visit()` function is running, this is `None` and is only populated with the map
    /// from `codegen` when the vistor is done.
    new_sym_bindings: Option<PendingPolyBindings<'ctx>>,
    /// Pre-computed LLZK types for `var` declarations, keyed by the same declaration-qualified
    /// key used in `decl_inits` so that the same circom variable name in different scopes will
    /// map to each distinct type. Used by `poly.expr` body generation.
    var_decl_types: HashMap<String, Type<'ctx>>,
}

impl<'ctx> DeclarationInfo<'ctx> {
    /// Returns the template parameters currently restricted to `index`.
    pub(crate) fn index_template_params(&self) -> HashSet<String> {
        self.template_params
            .iter()
            .filter_map(|(name, ty)| ty.is_some().then_some(name.clone()))
            .collect()
    }

    /// Propagate index restrictions from callee template parameters to caller parameters used as
    /// their direct arguments.
    pub(crate) fn propagate_index_template_params(
        &mut self,
        required_by_template: &HashMap<String, HashSet<String>>,
        params_by_template: &HashMap<&str, &[String]>,
        index_type: Type<'ctx>,
    ) -> Result<bool> {
        let mut newly_required = HashSet::new();
        for subcmp in self.subcmp_decls.values() {
            for instance in subcmp.instances() {
                let callee = instance.name().root().as_str()?;
                let Some(required_params) = required_by_template.get(callee) else {
                    continue;
                };
                let formal_params = params_by_template
                    .get(callee)
                    .ok_or_else(|| anyhow::anyhow!("template '{callee}' not found"))?;
                for (formal, actual) in formal_params.iter().zip(instance.params_vec()) {
                    if !required_params.contains(formal) {
                        continue;
                    }
                    if let Ok(symbol) = FlatSymbolRefAttribute::try_from(actual) {
                        if self.template_params.contains_key(symbol.value()) {
                            newly_required.insert(symbol.value());
                        }
                    }
                }
            }
        }

        let changed = newly_required.into_iter().fold(false, |changed, name| {
            match self.template_params.get_mut(name) {
                Some(restriction @ None) => {
                    *restriction = Some(index_type);
                    true
                }
                _ => changed,
            }
        });
        Ok(changed)
    }

    /// Returns a mapping of input signal names to their types.
    pub(crate) fn build_input_name_to_type_map(&self) -> HashMap<String, Type<'ctx>> {
        self.inputs.iter().map(|i| (i.name.clone(), i.type_and_loc.0)).collect()
    }

    /// Returns a mapping of output signal names to their types.
    pub(crate) fn build_output_name_to_type_map(&self) -> HashMap<String, Type<'ctx>> {
        self.struct_fields
            .iter()
            .filter(|info| info.public)
            .map(|info| (info.name.clone(), info.decl_type))
            .collect()
    }

    /// Returns the type of the input signal with the given name, if it exists.
    pub(crate) fn get_input_type(&self, signal_name: &str) -> Option<Type<'ctx>> {
        self.inputs.iter().find_map(|i| (i.name == signal_name).then_some(i.type_and_loc.0))
    }

    /// Returns the type of the input signal with the given name, if it exists.
    pub(crate) fn get_output_type(&self, signal_name: &str) -> Option<Type<'ctx>> {
        self.struct_fields.iter().find_map(|member| {
            (member.name == signal_name && member.public).then_some(member.decl_type)
        })
    }

    /// Completes the declaration information from the information collected from the
    /// subcomponents.
    ///
    /// Returns a vector with an associative list of names to the types of the declaration.
    ///
    /// Currently handles declaration of scalar subcomponents and array subcomponents of the same
    /// type.
    fn complete<'ast>(
        &mut self,
        codegen: &LlzkCodegen<'ast, 'ctx, '_, impl ProgramLike>,
    ) -> Result<Vec<SubcmpPrologueData<'ctx>>> {
        let mut ops = vec![];
        let mut subcmps: Vec<_> = self.subcmp_decls.keys().cloned().collect();
        if codegen.config.stabilize {
            // Sort by circom subcomponent names to ensure a stable order of struct fields.
            subcmps.sort_by(Ord::cmp);
        }
        for name in subcmps {
            let info = self.subcmp_decls.get_mut(&name).unwrap();
            if info.is_mixed() {
                record_mixed_subcmp_decl(name, info, codegen, &mut ops, &mut self.struct_fields)?;
                continue;
            }

            let types = unique_instance_types(info.instances());
            let subcmp_type = match &types[..] {
                [] => todo!("Handle uninitialized component decl"),
                [t] => *t,
                types => {
                    let name = ensure_same_template(types, &name).name();
                    // Zip the parameters of all the types and derive a common unification for
                    // each. If all the instances of parameter N are the same we keep it,
                    // otherwise we create an identity affine map to replace the parameter.
                    let params = zip_struct_params(types)
                        .into_iter()
                        .map(|attrs| {
                            if is_singleton(&attrs) {
                                attrs[0]
                            } else {
                                AffineMapAttribute::identity(codegen.context, 1).into()
                            }
                        })
                        .collect::<Vec<_>>();
                    StructType::new(name, &params)
                }
            };
            record_subcmp_decl(
                name,
                info,
                subcmp_type,
                codegen,
                &mut ops,
                &mut self.struct_fields,
            )?;
        }
        Ok(ops)
    }

    /// Visit all statements in the body of the template and return a new [DeclarationInfo]
    /// with any declarations found.
    pub(crate) fn from_template(
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        template: &impl TemplateLike,
    ) -> Result<DeclarationInfo<'ctx>> {
        let index_params = codegen.take_index_template_params_for(template.get_name());
        Self::from_template_with_index_params(codegen, template, index_params)
    }

    /// Collect declarations with the given template parameters already known to require `index`.
    pub(crate) fn from_template_with_index_params(
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        template: &impl TemplateLike,
        mut index_params: HashSet<String>,
    ) -> Result<DeclarationInfo<'ctx>> {
        let mut declarations = DeclarationInfo {
            template_params: template
                .get_name_of_params()
                .iter()
                .map(|name| match index_params.take(name) {
                    Some(name) => (name, Some(codegen.index_type())),
                    None => (name.clone(), None),
                })
                .collect(),
            subcmp_decls: template.get_init_subcmp_decls(codegen)?,
            ..DeclarationInfo::default()
        };
        codegen.binding_insert_strategy.replace(Some(Box::new(PendingPolyBindings::default())));
        for s in template.get_body() {
            declarations.visit(codegen, s)?;
        }
        declarations.new_sym_bindings = Some(
            codegen
                .binding_insert_strategy
                .take()
                .expect("strategy should be set from above")
                .into_pending()
                .expect("strategy set above is PendingPolyBindings"),
        );
        Ok(declarations)
    }

    /// Visit a statement and populate this `DeclarationInfo` with any declarations found.
    ///
    /// Recursively descends into all nested statements so that declarations inside `if/else`
    /// branches and loops are discovered. The [`LlzkCodegen::statement_trace`] (pushed via
    /// [`LlzkCodegen::trace_statement`] at the top of each call) records the nesting context so
    /// that [`ExprToPolyBinding::gen_template_poly_expr`] can correctly scope the dimension
    /// expressions for those declarations.
    fn visit(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        stmt: &Statement,
    ) -> Result<()> {
        let _guard = codegen.trace_statement(stmt);
        match stmt {
            Statement::Block { stmts, .. } => {
                // TemplateInstance (in concrete programs) has Declaration in Block (but only for
                // var, not signals). The Block contains no additional information beyond the
                // Declarations that appear within it so just process the inner statements.
                for init in stmts {
                    self.visit(codegen, init)?;
                }
                Ok(())
            }
            Statement::InitializationBlock { initializations, .. } => {
                // TemplateData (in non-concrete programs) has Declaration in InitializationBlock.
                // The InitializationBlock contains no additional information beyond the
                // Declarations that appear within it so just process the inner statements.
                for init in initializations {
                    self.visit(codegen, init)?;
                }
                Ok(())
            }
            Statement::IfThenElse { if_case, else_case, .. } => {
                // Collect `var` (and `signal` since circom 2.1.5) declarations from both branches.
                self.visit(codegen, if_case.as_ref())?;
                if let Some(else_case) = else_case.as_deref() {
                    self.visit(codegen, else_case)?;
                }
                Ok(())
            }
            Statement::While { stmt, .. } => self.visit(codegen, stmt.as_ref()),
            Statement::Declaration { meta, name, xtype, dimensions, .. } => {
                // The Signal and Bus types use SignalType to indicate if they are input, output, or
                // intermediate. The others are all intermediate. Intermediates become SSA values
                // (which could later be stored as a struct field if used in a constraint), outputs
                // become "pub" struct fields, and inputs become arguments to the functions.
                match xtype {
                    VariableType::Signal(signal_type, ..) => self.visit_signal_or_bus(
                        codegen,
                        signal_type,
                        name,
                        meta,
                        dimensions,
                        codegen.felt_type().into(),
                        true,
                    ),
                    VariableType::Bus(bus_name, signal_type, ..) => {
                        let args =
                            crate::bus::constructor(codegen.current_body().unwrap_or(&[]), meta)
                                .map_or(&[][..], |(_, args)| args);
                        let ty = crate::bus::generic_type(codegen, self, bus_name, args)?;
                        self.visit_signal_or_bus(
                            codegen,
                            signal_type,
                            name,
                            meta,
                            dimensions,
                            ty.into(),
                            true,
                        )
                    }
                    VariableType::Var => {
                        // Create `llzk.nondet` of the appropriate type. When the actual assignment
                        // is processed later, this is replaced with the appropriate value.
                        let dimensions =
                            self.get_poly_bindings::<ArrayDimExprKind>(codegen, dimensions)?;
                        self.record_direct_dimension_params(codegen, &dimensions);
                        let var_type =
                            dimensions.type_from_dimension_exprs(codegen.felt_type().into());
                        let qualified_key = shared::declaration_key(name, meta);
                        self.var_decl_types.insert(qualified_key.clone(), var_type);
                        self.declared_var_names.insert(name.clone());
                        let old = self.decl_inits.insert(qualified_key.clone(), var_type);
                        assert!(
                            old.is_none(),
                            "multiple declarations for qualified key {}",
                            qualified_key
                        );
                        self.decl_key_to_name.insert(qualified_key, name.clone());
                        Ok(())
                    }
                    VariableType::Component => {
                        self.visit_component_decl(codegen, meta, name, dimensions)
                    }
                    VariableType::AnonymousComponent => {
                        // The 'syntax_sugar_remover' will convert anonymous components to normal
                        // components unless they appear within a loop. In that case, the anonymous
                        // component is just refactored to the top level, outside the loop.
                        // See: circom/tests/circom_doc_examples/34.circom
                        self.visit_component_decl(codegen, meta, name, dimensions)
                    }
                }
            }
            stmt => self.search_component_instances(codegen, stmt, false),
        }
    }

    /// Searches in an [`Expression`] for a call to a subcomponent's constructor.
    ///
    /// In this context, constructor refers to `Foo(n)` in Circom, not `@Foo::@compute` in LLZK.
    fn find_subcmp_ctor_call(
        &self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        expression: &Expression,
    ) -> Result<StructType<'ctx>> {
        match expression {
            Expression::Call { meta, id, args, .. } if meta.get_type_knowledge().is_component() => {
                let template = codegen.program.get_template_data(id);
                let formals = template.get_name_of_params();
                let mut params = Vec::new();
                for (formal, arg) in formals.iter().zip(args) {
                    let attr = if formal.starts_with("$layout$") {
                        self.get_poly_bindings::<ArrayDimExprKind>(
                            codegen,
                            std::slice::from_ref(arg),
                        )?
                        .attrs()[0]
                    } else {
                        self.get_poly_bindings::<StructTemplateParamExprKind>(
                            codegen,
                            std::slice::from_ref(arg),
                        )?
                        .attrs()[0]
                    };
                    params.push(crate::shared::StructTemplateParam::new(attr));
                }
                let dims = crate::shared::StructTemplateParams::from(params);
                Ok(dims.struct_type_with_concrete_params(codegen, id))
            }
            Expression::ParallelOp { rhe, .. } => {
                // `parallel` is a tag used to generate parallelized code for the C++
                // witness generator. Since LLZK currently has no such hint,
                // we simply generate the underlying expression.
                self.find_subcmp_ctor_call(codegen, rhe)
            }
            _ => bail!("expected call expression for subcomponent substitution rhe"),
        }
    }

    /// [`visit`](Self::visit) helper for component declarations.
    fn visit_component_decl(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        meta: &Meta,
        name: &str,
        dimensions: &[Expression],
    ) -> Result<()> {
        let location = codegen.location_from_meta(meta);
        let dims = self.get_poly_bindings::<ArrayDimExprKind>(codegen, dimensions)?;
        self.record_direct_dimension_params(codegen, &dims);
        if self
            .subcmp_decls
            .insert(name.to_owned(), SubcmpDeclInfo::new(dims.attrs(), location))
            .is_some()
        {
            bail!("Subcomponent {name} declared twice");
        }
        Ok(())
    }

    /// `visit()` helper for Signal and Bus VariableType.
    #[inline]
    fn visit_signal_or_bus(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        signal_type: &SignalType,
        name: &String,
        meta: &Meta,
        dimensions: &[Expression],
        base_type: Type<'ctx>,
        is_signal: bool,
    ) -> Result<()> {
        let location = codegen.location_from_meta(meta);
        let dims = self.get_poly_bindings::<ArrayDimExprKind>(codegen, dimensions)?;
        self.record_direct_dimension_params(codegen, &dims);
        let decl_type = dims.type_from_dimension_exprs(base_type);
        self.visit_signal_or_bus_impl(codegen, signal_type, name, location, decl_type, is_signal)
    }

    /// Restrict template parameters used directly as array dimensions to `index`. Composite
    /// dimension expressions are represented by their own index-typed `poly.expr`, so their
    /// parameter operands remain unrestricted field values.
    fn record_direct_dimension_params(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        dimensions: &shared::ArrayDimensions<'ctx, '_>,
    ) {
        for attr in dimensions.attrs() {
            if let Ok(symbol) = FlatSymbolRefAttribute::try_from(attr) {
                if let Some(type_restriction) = self.template_params.get_mut(symbol.value()) {
                    *type_restriction = Some(codegen.index_type());
                }
            }
        }
    }

    /// `visit()` helper for Signal and Bus VariableType.
    pub(crate) fn visit_signal_or_bus_impl(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        signal_type: &SignalType,
        name: &String,
        location: Location<'ctx>,
        decl_type: Type<'ctx>,
        is_signal: bool,
    ) -> Result<()> {
        fn dimension_symbols(ty: Type<'_>, result: &mut Vec<String>) {
            if let Ok(array) = llzk::prelude::ArrayType::try_from(ty) {
                for dim in array.dims() {
                    if let Ok(symbol) = FlatSymbolRefAttribute::try_from(dim) {
                        result.push(symbol.value().to_owned());
                    }
                }
                dimension_symbols(array.element_type(), result);
            } else if let Ok(pod) = PodType::try_from(ty) {
                for field in pod.records() {
                    dimension_symbols(field.r#type(), result);
                }
            }
        }
        let mut symbols = Vec::new();
        dimension_symbols(decl_type, &mut symbols);
        for name in symbols {
            if let Some(restriction) = self.template_params.get_mut(&name) {
                *restriction = Some(codegen.index_type());
            }
        }
        if SignalType::Input == *signal_type {
            let mut attrs: Vec<NamedAttribute<'_>> = Vec::new();
            if codegen.program.get_main_public_inputs().contains(name) {
                attrs.push(PublicAttribute::new_named_attr(codegen.context));
            }
            attrs.push(function::arg_name_attr(codegen.context, name));
            self.inputs.push(InputSignalInfo {
                name: name.clone(),
                type_and_loc: (decl_type, location),
                attrs,
            });
        } else {
            self.struct_fields.push(MemberInfo {
                name: name.clone(),
                decl_type,
                location,
                public: SignalType::Output == *signal_type,
                signal: is_signal,
            });
        }
        // Record the type for the `llzk.nondet` initializer. When the actual assignment is
        // processed later, this is replaced with the appropriate value.
        // Signals are uniquely named within a template (the circom type checker enforces this),
        // so use the plain name as the qualified key.
        self.declared_var_names.insert(name.clone());
        let old = self.decl_inits.insert(name.clone(), decl_type);
        assert!(old.is_none(), "multiple declarations for {}", name);
        self.decl_key_to_name.insert(name.clone(), name.clone());
        Ok(())
    }

    /// Traverses the AST looking for assigments of subcomponents and collects the instances used
    /// for them.
    ///
    /// Passing `true` to `push_trace` pushes the statement to the trace. Callers of this function
    /// should pass `false` to `push_trace` if `stmt` has already been pushed into the statements
    /// trace.
    fn search_component_instances(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        stmt: &Statement,
        push_trace: bool,
    ) -> Result<()> {
        // The first call to this function comes from visit, which already pushes a trace on stmt.
        let _guard = push_trace.then(|| codegen.trace_statement(stmt));
        match stmt {
            Statement::Substitution { var, op, rhe, .. }
                if matches!(op, AssignOp::AssignVar) && self.subcmp_decls.contains_key(var) =>
            {
                let ctor_call = self.find_subcmp_ctor_call(codegen, rhe)?;
                self.subcmp_decls.entry(var.clone()).and_modify(|info| {
                    info.instances_mut().push(ctor_call);
                });
                Ok(())
            }
            Statement::IfThenElse { if_case, else_case, .. } => {
                self.search_component_instances(codegen, if_case.as_ref(), true)?;
                if let Some(else_case) = else_case.as_deref() {
                    self.search_component_instances(codegen, else_case, true)?;
                }
                Ok(())
            }
            Statement::While { stmt, .. } => {
                self.search_component_instances(codegen, stmt.as_ref(), true)
            }
            Statement::InitializationBlock { initializations: stmts, .. }
            | Statement::Block { stmts, .. } => {
                for stmt in stmts {
                    self.search_component_instances(codegen, stmt, true)?;
                }
                Ok(())
            }
            _ => Ok(()),
        }
    }
}

impl<'ctx, 'val> ExprToPolyBinding<'ctx, 'val> for DeclarationInfo<'ctx>
where
    'ctx: 'val,
{
    fn get_var_decl_types(&self) -> &HashMap<String, Type<'ctx>> {
        &self.var_decl_types
    }

    fn poly_template_binding_names(
        &self,
    ) -> impl IntoIterator<Item = (String, Option<Type<'ctx>>)> {
        self.template_params.iter().map(|(name, ty)| (name.clone(), *ty))
    }

    fn get_poly_binding<K: crate::shared::ExprToPolyBindingKind<'ctx, 'val>>(
        &self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        expr: &Expression,
    ) -> Result<ExprToPolyBindingOutput<'ctx, 'val, K>> {
        // First try to compute statically, falling back to literal computation if all values are
        // not compile-time constants or if the final result does not properly convert to i64.
        if let Some(integer) = shared::try_compute_as_i64(expr, codegen.prime())? {
            ExprToPolyBindingOutput::<K>::new(codegen.index_attr(integer).into(), &[])
        } else {
            match expr {
                Expression::Variable { name, access, .. } if access.is_empty() => {
                    if self.template_params.contains_key(name) {
                        ExprToPolyBindingOutput::<K>::new(codegen.flat_sym(name).into(), &[])
                    } else if codegen.binding_insert_strategy().unwrap().contains_name(name) {
                        // This is a `Statement::Declaration` with `VariableType::Var` that was
                        // previously encountered and converted into a `poly.expr`.
                        ExprToPolyBindingOutput::<K>::new(codegen.flat_sym(name).into(), &[])
                    } else if self.declared_var_names.contains(name) {
                        // This is a `Statement::Declaration` with `VariableType::Var` that is
                        // encountered for the first time and must have a `poly.expr` generated.
                        self.gen_template_poly_expr::<K>(codegen, expr)
                    } else {
                        unreachable!("[DeclarationInfo::visit] traversed all statements")
                    }
                }
                // Variable case with non-empty `access`
                Expression::Variable { .. }
                | Expression::Number(_, _)
                | Expression::InlineSwitchOp { .. }
                | Expression::PrefixOp { .. }
                | Expression::InfixOp { .. }
                | Expression::Call { .. } => self.gen_template_poly_expr::<K>(codegen, expr),
                // The remaining cases do not produce a scalar value.
                // i.e. ParallelOp, ArrayInLine, UniformArray, BusCall, AnonymousComp, Tuple
                // Give the same error that the circom type checker gives. The type checker ran
                // earlier so this should technically be unreachable.
                _ => {
                    unreachable!("Array indexes and lengths must produce a scalar value")
                }
            }
        }
    }
}

/// Generate LLZK for a function-like construct. Helper to avoid code duplication.
fn gen_function_llzk<'ast, 'ctx, 'r, F: FunctionLike>(
    func_like: &'ast F,
    codegen: &LlzkCodegen<'ast, 'ctx, 'r, impl ProgramLike>,
) -> Result<()>
where
    'ast: 'r,
    'ctx: 'r,
{
    if codegen.config.verbose {
        println!("Generating LLZK for function {}", func_like.get_name());
    }
    let location = func_like.get_location(codegen);
    let inputs = func_like.get_type_of_params(codegen);
    let arg_attrs = func_like
        .get_name_of_params()
        .iter()
        .map(|name| vec![function::arg_name_attr(codegen.context, name)])
        .collect::<Vec<_>>();
    let result = func_like.get_type_of_return(codegen);
    let func_type = FunctionType::new(codegen.context, &inputs, &[result]);
    let template_params = func_like
        .initial_poly_param_names()
        .map(|name| {
            let ty = codegen.tvar_type(&name);
            (name, Some(ty))
        })
        .collect::<Vec<_>>();
    let (new_template, _guard) =
        codegen.create_and_set_current_template(location, func_like.get_name(), template_params)?;

    // Store function inside the `poly.template` so its type variables can resolve to the params.
    let template_builder =
        llzk::builder::OpBuilder::at_block_end(codegen.context, new_template.body());
    let func_def = function::def(
        &template_builder,
        location,
        func_like.get_name(),
        func_type,
        &[],
        Some(&arg_attrs),
        llzk::dialect::empty_region,
    )?;
    func_def.set_allow_non_native_field_ops_attr(true);
    let func = FuncDefOpRefMut::from(FuncDefOpRef::try_from(func_def)?);

    // Generate mapping from parameter names to SSA Values.
    let name_to_value = map_name_to_arg_value(func, func_like.get_name_of_params())?;

    // Visit the body of the function and generate LLZK IR for it.
    let var_decl_types = HashMap::new();
    let mut func_context = FunctionContext::new::<true>(
        codegen,
        func,
        name_to_value,
        &var_decl_types,
        std::iter::empty(),
    )?;
    func_like.get_body().gen_llzk_in_function(codegen, &mut func_context, Default::default())?;
    func_context.finalize(codegen)
}

/// Generate LLZK for a template-like construct. Helper to avoid code duplication.
fn gen_template_llzk<'ast, 'ctx, 'r, T: TemplateLike>(
    template_like: &'ast T,
    codegen: &LlzkCodegen<'ast, 'ctx, 'r, impl ProgramLike>,
) -> Result<()>
where
    'ast: 'r,
    'ctx: 'r,
{
    if codegen.config.verbose {
        println!("Generating LLZK for template {}", template_like.get_name());
    }
    codegen.resolved_tags.replace(template_like.resolved_tags());
    // Collect declarations first to determine struct fields and function parameters.
    let mut declarations: DeclarationInfo<'ctx> =
        codegen.take_template_decl(template_like.get_name())?;
    if codegen.program.is_concrete() {
        // All template interfaces are available now, including forward component references.
        let scope = declarations
            .decl_inits
            .iter()
            .filter(|(key, _)| declarations.decl_key_to_name.get(*key) == Some(*key))
            .map(|(name, ty)| (name.clone(), *ty))
            .collect();
        crate::temporary_types::recover(
            template_like.get_body(),
            &scope,
            &mut declarations.var_decl_types,
            &declarations.subcmp_decls,
            codegen,
        )?;
        for (key, ty) in &declarations.var_decl_types {
            declarations.decl_inits.insert(key.clone(), *ty);
        }
    }
    let subcmps = declarations.complete(codegen)?;
    let entry_inputs =
        declarations.inputs.iter().map(|v| (v.name.clone(), v.type_and_loc.0)).collect::<Vec<_>>();
    let entry_outputs = declarations
        .struct_fields
        .iter()
        .filter(|v| v.public)
        .map(|v| (v.name.clone(), v.decl_type))
        .collect::<Vec<_>>();
    let location = template_like.get_location(codegen);

    // Generate list of template params for the LLZK template body.
    let template_params = template_like
        .get_name_of_params()
        .iter()
        .map(|name| {
            declarations
                .template_params
                .remove_entry(name)
                .expect("template parameter was collected with declarations")
        })
        .collect::<Vec<_>>();
    let (new_template, _guard) = codegen.create_and_set_current_template(
        location,
        template_like.get_name(),
        template_params.iter().map(|(name, ty)| (name, *ty)),
    )?;

    // Insert the declarations from `declarations.new_sym_bindings`.
    let mut poly_bindings = declarations
        .new_sym_bindings
        .expect("was set in `DeclarationInfo::from_template()`")
        .take_bindings();
    if codegen.config.stabilize {
        poly_bindings.sort_by(|a, b| a.sym_name().cmp(b.sym_name()));
    }
    let poly_binding_names: Vec<_> =
        poly_bindings.iter().map(|op| (op.sym_name().to_owned(), op.type_opt())).collect();
    for binding_op in poly_bindings {
        // Here the template is empty and the names are already uniqued so they can be
        // directly appended without using `insert_unique_symbol_op()` to unique names.
        new_template.body().append_operation(binding_op.into());
    }

    // Add the struct definition, prepopulated with fields, to the template body.
    let struct_fields = declarations.struct_fields;
    let template_builder =
        llzk::builder::OpBuilder::at_block_end(codegen.context, new_template.body());
    let new_struct_ref = r#struct::def(
        &template_builder,
        location,
        template_like.get_name(),
        |builder| -> Result<()> {
            for field in struct_fields {
                r#struct::member(
                    builder,
                    field.location,
                    &field.name,
                    field.decl_type,
                    field.signal,
                    false,
                    field.public,
                )?;
            }
            Ok(())
        },
    )?;
    let new_struct = StructDefOpRef::try_from(new_struct_ref)?;

    // Consume and separate 'declarations.inputs' (to avoid cloning 'attrs' and 'name').
    let (inputs, arg_attrs, arg_names) = declarations.inputs.into_iter().fold(
        (Vec::new(), Vec::new(), Vec::new()),
        |(mut inputs, mut attrs, mut names), v| {
            inputs.push(v.type_and_loc);
            attrs.push(v.attrs);
            names.push(v.name);
            (inputs, attrs, names)
        },
    );
    // Generate the compute and constrain functions.
    let new_struct_type = new_struct.r#type();
    let struct_body = new_struct.body();
    let struct_builder = llzk::builder::OpBuilder::at_block_end(codegen.context, struct_body);
    let compute_func = FuncDefOpRef::try_from(compute_fn(
        &struct_builder,
        location,
        new_struct_type,
        &inputs,
        Some(&arg_attrs),
    )?)?
    .into();
    let constrain_func = FuncDefOpRef::try_from(constrain_fn(
        &struct_builder,
        location,
        new_struct_type,
        &inputs,
        Some(&arg_attrs),
    )?)?
    .into();

    // Map parameter Values of each LLZK function to the corresponding circom variable names and
    // then create the FunctionContext for each function. Before creating the FunctionContext
    // for constrain, add a dummy name at index 0 since the first parameter is the struct ref.
    let mut compute_ctx = FunctionContext::new::<false>(
        codegen,
        compute_func,
        map_name_to_arg_value(compute_func, arg_names.clone())?,
        &declarations.var_decl_types,
        // concatenate circom template parameter names with `poly_expr_names`
        template_params
            .iter()
            .cloned()
            .chain(poly_binding_names.iter().map(|(name, ty)| (name.clone(), *ty))),
    )?;
    let mut arg_names = arg_names;
    arg_names.insert(0, "**self**".to_string());
    let mut constrain_ctx = FunctionContext::new::<false>(
        codegen,
        constrain_func,
        map_name_to_arg_value(constrain_func, arg_names)?,
        &declarations.var_decl_types,
        // concatenate circom template parameter names with `poly_expr_names`
        template_params.into_iter().chain(poly_binding_names),
    )?;

    let location = codegen.location_unknown();
    // Insert read operations for struct fields into constrain functions.
    for member in new_struct.member_defs() {
        let member_name = member.member_name();
        constrain_ctx.block_ctx.declare_value_if_not_present(
            member_name,
            |builder| {
                shared::single_result_as_value(r#struct::readm(
                    builder,
                    location,
                    member.member_type(),
                    constrain_func.self_value_of_constrain()?,
                    member_name,
                )?)
            },
            codegen.context,
        )?;
    }

    fn decl_inits<'ctx>(
        decl_inits: HashMap<String, Type<'ctx>>,
        sort: bool,
    ) -> Vec<(String, Type<'ctx>)> {
        let mut v: Vec<_> = decl_inits.into_iter().collect();
        if sort {
            v.sort_by(|(lhs, _), (rhs, _)| lhs.cmp(rhs));
        }
        v
    }

    // Insert initializers for variable Declaration statements and map the circom variable name to
    // LLZK op result Value (do this in each function).
    let decl_key_to_name = declarations.decl_key_to_name;
    for (key, ty) in decl_inits(declarations.decl_inits, codegen.config.stabilize) {
        let name = decl_key_to_name.get(&key).expect("every decl_inits key has a name entry");
        // Static non-concrete arrays are initialized when their declaration is visited below.
        // Do not also seed an unused `llzk.nondet` here: template lowering does not remove that
        // placeholder, and it would become a redundant zero `array.new` beside the global read.
        if !codegen.program.is_concrete() && codegen.static_array_dimensions_for_type(ty).is_some()
        {
            continue;
        }
        // Insert the declaration into the compute function.
        compute_ctx.block_ctx.declare_value_if_not_present(
            name,
            |builder| {
                shared::single_result_as_value(codegen.new_nondet_at_location(
                    builder,
                    codegen.location_unknown(),
                    ty,
                ))
            },
            codegen.context,
        )?;
        // Insert the declaration into the constrain function.
        constrain_ctx.block_ctx.declare_value_if_not_present(
            name,
            |builder| {
                shared::single_result_as_value(codegen.new_nondet_at_location(
                    builder,
                    codegen.location_unknown(),
                    ty,
                ))
            },
            codegen.context,
        )?;
    }
    let subcmp_decls = declarations.subcmp_decls;
    let subcmp_names = subcmps
        .iter()
        .map(|subcmp| {
            let _ = subcmp_decls.get(subcmp.name()).and_then(|decl| decl.template()).ok_or_else(
                || anyhow::anyhow!("could not deduce the type of subcomponent '{}'", subcmp.name()),
            )?;

            Ok((subcmp.name().to_owned(), subcmp.binding(codegen)))
        })
        .collect::<Result<_>>()?;
    // Insert the Operations created from subcomponent Declaration statements and map the
    // circom variable name to a LLZK op result Value.
    gen_subcmps_prologue_in_template(
        subcmps,
        &mut compute_ctx,
        &mut constrain_ctx,
        codegen,
        &subcmp_decls,
    )?;

    // Visit the body of the template and generate LLZK IR for it within the struct functions.
    let template_context = TemplateContext::new(
        new_template.into(),
        new_struct.into(),
        compute_ctx,
        constrain_ctx,
        &subcmp_names,
        &declarations.var_decl_types,
    );
    template_like.gen_preamble(codegen, &template_context)?;
    template_like.get_body().gen_llzk_in_template(codegen, &template_context)?;
    template_context.finalize(codegen)?;
    if template_like.get_name() == codegen.program.get_main_component_info().name {
        crate::bus_entry::generate(
            codegen,
            new_template.into(),
            new_struct,
            &entry_inputs,
            &entry_outputs,
        )?;
    }
    Ok(())
}

/// Generates the prologue related to subcomponents in a template body.
fn gen_subcmps_prologue_in_template<'ast, 'ctx, 'func, 'blk, 'val>(
    subcmps: impl IntoIterator<Item = SubcmpPrologueData<'ctx>>,
    compute_ctx: &mut FunctionContext<'_, 'ctx, 'func, 'blk, 'val>,
    constrain_ctx: &mut FunctionContext<'_, 'ctx, '_, '_, '_>,
    codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    subcmp_decls: &HashMap<String, SubcmpDeclInfo<'ctx>>,
) -> Result<()>
where
    'val: 'blk,
{
    subcmps.into_iter().try_for_each(|subcmp| {
        subcmp.generate_constraint_func_prologue(constrain_ctx, codegen, subcmp_decls)?;
        subcmp.generate_compute_func_prologue(compute_ctx, codegen, subcmp_decls)
    })
}

/// A trait to generate LLZK IR for structural elements of the circom AST:
/// ProgramArchive, TemplateData, and FunctionData.
///
/// 'ctx: lifetime of the `LlzkContext` and generated `Module`
pub trait GenerateLLZKInModule<'ctx, P: ProgramLike> {
    /// Generates LLZK IR from the circom AST element.
    ///
    /// 'ast: lifetime of the circom AST element
    fn gen_llzk<'ast, 'r>(&'ast self, codegen: &LlzkCodegen<'ast, 'ctx, 'r, P>) -> Result<()>
    where
        'ast: 'r,
        'ctx: 'r;
}

impl<'ctx, P: ProgramLike> GenerateLLZKInModule<'ctx, P> for P {
    fn gen_llzk<'ast, 'r>(&'ast self, codegen: &LlzkCodegen<'ast, 'ctx, 'r, P>) -> Result<()>
    where
        'ast: 'r,
        'ctx: 'r,
    {
        for f in self.get_functions(codegen.config.stabilize) {
            codegen.set_current_body(f.get_body());
            gen_function_llzk(f, codegen)?;
        }
        // Collect declaration information for all templates first to avoid duplicating work.
        for t in self.get_templates(false) {
            codegen.set_current_body(t.get_body());
            codegen.put_template_decl(t.get_name(), t.get_declarations(codegen)?);
        }
        codegen.propagate_template_param_types()?;
        codegen.prepare_second_declaration_pass();
        for t in self.get_templates(false) {
            codegen.set_current_body(t.get_body());
            codegen.put_template_decl(t.get_name(), t.get_declarations(codegen)?);
        }
        for t in self.get_templates(codegen.config.stabilize) {
            codegen.set_current_body(t.get_body());
            gen_template_llzk(t, codegen)?;
        }
        specialize_tvar_function_calls(codegen)?;
        Ok(())
    }
}

/// Collects the inputs' types of a template in a pod type.
#[inline]
fn collect_inputs<'ast, 'ctx>(
    template_name: &str,
    subcmp_type: StructType<'ctx>,
    codegen: &LlzkCodegen<'ast, 'ctx, '_, impl ProgramLike>,
) -> Result<Type<'ctx>> {
    let template = codegen
        .program
        .get_templates(false)
        .into_iter()
        .find(|t| t.get_name() == template_name)
        .ok_or_else(|| anyhow::anyhow!("template '{template_name}' not found"))?;
    let template_params =
        TmplParamsInstance::new(template.get_name_of_params(), subcmp_type.params_vec());
    let inputs = template
        .get_declaration_inputs()
        .iter()
        .map(|(signal_name, _)| {
            let signal_type = template_params
                .map_type(codegen.get_input_signal_type(template_name, signal_name)?)?;
            Ok(PodRecordAttribute::new(signal_name, signal_type))
        })
        .collect::<Result<Vec<_>>>()?;
    Ok(PodType::new(codegen.context, &inputs).into())
}

/// Returns whether a type can represent signal storage. PODs and arrays are eligible only when
/// all of their nested leaves are felts; component handles are never signals.
fn is_signal_storage_type(r#type: Type<'_>) -> bool {
    if FeltType::try_from(r#type).is_ok() {
        true
    } else if let Ok(array) = ArrayType::try_from(r#type) {
        is_signal_storage_type(array.element_type())
    } else if let Ok(pod) = PodType::try_from(r#type) {
        let records = pod.records();
        !records.is_empty()
            && records.into_iter().all(|record| is_signal_storage_type(record.r#type()))
    } else {
        false
    }
}

/// Fills out the declaration information for a subcomponent using the given type.
#[inline]
fn record_subcmp_decl<'ctx, 'ast>(
    name: String,
    info: &mut SubcmpDeclInfo<'ctx>,
    subcmp_type: StructType<'ctx>,
    codegen: &LlzkCodegen<'ast, 'ctx, '_, impl ProgramLike>,
    ops: &mut Vec<SubcmpPrologueData<'ctx>>,
    struct_fields: &mut Vec<MemberInfo<'ctx>>,
) -> Result<()> {
    let template_name = shared::get_name_tail(&subcmp_type)?;
    info.set_template(template_name.to_owned());

    let inputs = info.extend_dims(collect_inputs(template_name, subcmp_type, codegen)?);
    let member_type = info.extend_dims(subcmp_type.into());
    struct_fields.push(MemberInfo {
        name: name.clone(),
        decl_type: member_type,
        location: info.location(),
        public: false,
        signal: false,
    });
    struct_fields.push(MemberInfo {
        name: crate::subcmp::names::inputs(&name),
        decl_type: inputs,
        location: info.location(),
        public: false,
        signal: is_signal_storage_type(inputs),
    });
    ops.push(SubcmpPrologueData::new(name, template_name.to_owned(), member_type, inputs));
    Ok(())
}

/// Fills out declaration information for a mixed concrete subcomponent binding.
fn record_mixed_subcmp_decl<'ctx, 'ast>(
    name: String,
    info: &mut SubcmpDeclInfo<'ctx>,
    codegen: &LlzkCodegen<'ast, 'ctx, '_, impl ProgramLike>,
    ops: &mut Vec<SubcmpPrologueData<'ctx>>,
    struct_fields: &mut Vec<MemberInfo<'ctx>>,
) -> Result<()> {
    let first_instance = info
        .mixed_instances()
        .first()
        .ok_or_else(|| anyhow::anyhow!("mixed subcomponent '{name}' has no concrete instances"))?;
    let template_name = shared::get_name_tail(&first_instance.struct_type())?.to_owned();
    info.set_template(template_name.clone());

    let mut entries = Vec::with_capacity(info.mixed_instances().len());
    let mut component_records = Vec::with_capacity(info.mixed_instances().len());
    let mut inputs_records = Vec::with_capacity(info.mixed_instances().len());
    for instance in info.mixed_instances() {
        let instance_template_name = shared::get_name_tail(&instance.struct_type())?;
        let subcmp_type = crate::subcmp::SubcmpType::new(
            instance.struct_type().into(),
            instance_template_name.to_owned(),
        );
        let memory_type = subcmp_type.comp_pod(codegen).try_into()?;
        let inputs_type = collect_inputs(instance_template_name, instance.struct_type(), codegen)?;
        entries.push(MixedSubcmpEntry::new(instance, memory_type, inputs_type.try_into()?));
        component_records
            .push(PodRecordAttribute::new(instance.record_name(), instance.struct_type().into()));
        inputs_records.push(PodRecordAttribute::new(instance.record_name(), inputs_type));
    }

    // Instances may have different types, so each one gets its own records. The memory and
    // inputs pods are flat (`idx_0$count`, `idx_0$in`, ...) rather than pods of pods so that
    // passes such as `llzk-pod-to-scalar` can split them when entries are updated in loops.
    let component_type = PodType::new(codegen.context, &component_records);
    let memory_type = crate::subcmp::flat_mixed_pod_type(
        codegen,
        entries.iter().map(|entry| (entry.record_name(), entry.memory_type())),
    )?;
    let inputs_type = crate::subcmp::flat_mixed_pod_type(
        codegen,
        entries.iter().map(|entry| (entry.record_name(), entry.inputs_type())),
    )?;
    // Decide whether the inputs member is signal storage from the per-entry shapes, as before
    // flattening (an entry without inputs makes it non-signal storage).
    let inputs_are_signals =
        is_signal_storage_type(PodType::new(codegen.context, &inputs_records).into());
    let layout = MixedSubcmpLayout::new(component_type, memory_type, inputs_type, entries);

    struct_fields.push(MemberInfo {
        name: name.clone(),
        decl_type: component_type.into(),
        location: info.location(),
        public: false,
        signal: false,
    });
    struct_fields.push(MemberInfo {
        name: crate::subcmp::names::inputs(&name),
        decl_type: inputs_type.into(),
        location: info.location(),
        public: false,
        signal: inputs_are_signals,
    });
    ops.push(SubcmpPrologueData::new_mixed(name, template_name, layout));
    Ok(())
}

/// Ensures that the given collection of struct types all reference the same base type,
/// panicking otherwise. The typechecker ensures this, so this function is just a fail-safe.
/// Returns the type of the *unique* template.
///
/// For example, `{ A(1), A(2) }` is OK but `{ A(1), C(2) }` is not.
///
/// # Panics
///
/// If the given slice is empty or the types do not match. And only if the frontend was
/// built with debug assertions enabled.
#[inline]
fn ensure_same_template<'ctx>(types: &[StructType<'ctx>], subcmp: &str) -> StructType<'ctx> {
    debug_assert!(!types.is_empty());
    let name = types[0].name();
    let params_len = types[0].params_vec().len();
    for t in &types[1..] {
        debug_assert!(t.name() == name, "Unexpected type for subcomponent instantation of '{subcmp}'. Was expecting {name} but got {}", t.name());
        debug_assert!(t.params_vec().len() == params_len, "Unexpected parameter count for subcomponent instantation of '{subcmp}'. Was expecting {params_len} but got {}", t.params_vec().len());
    }

    types[0]
}

/// Groups the template parameters of the given structs by their declaration order.
fn zip_struct_params<'ctx>(types: &[StructType<'ctx>]) -> Vec<Vec<Attribute<'ctx>>> {
    let params_len = types[0].params_vec().len();
    let mut outer = Vec::with_capacity(params_len);
    for param_idx in 0..params_len {
        let mut inner = Vec::with_capacity(types.len());
        for t in types {
            inner.push(t.params_vec()[param_idx]);
        }
        outer.push(inner);
    }
    outer
}

/// Returns wether the given list of attributes is a singleton set.
fn is_singleton(attrs: &[Attribute]) -> bool {
    #[derive(PartialEq, Eq)]
    struct A<'ctx>(Attribute<'ctx>);

    impl std::hash::Hash for A<'_> {
        fn hash<H: std::hash::Hasher>(&self, state: &mut H) {
            self.0.to_raw().ptr.hash(state);
        }
    }
    debug_assert!(!attrs.is_empty());
    let set = attrs.iter().copied().map(A).collect::<HashSet<_>>();
    set.len() == 1
}
