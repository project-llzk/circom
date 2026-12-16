//! Types for handling location values (a.k.a. lvalues).

use std::{
    borrow::Cow,
    cmp,
    collections::{HashMap, HashSet},
    convert::TryFrom as _,
    fmt,
    iter::FromIterator as _,
};

use anyhow::Result;
use llzk::{
    dialect::{pod, r#struct},
    prelude::{Location, PodType, StructType, Value, ValueLike as _},
};
use melior::dialect::{arith, scf};
use num_traits::ToPrimitive;
use program_structure::ast::{
    Access, AssignOp, Expression, ExpressionInfixOpcode, ExpressionPrefixOpcode,
};

use crate::{
    function::InfoProviders,
    gen_context::{BlockGenContext, NestedBlockInfo},
    program_ext::ProgramLike,
    shared,
    shared::LlzkCodegen,
    subcmp::{names::COMP, read_mixed_entry, SubcmpInfo},
};

/// Decorator trait that can modify the name of the root variable.
pub trait OverrideVar {
    /// May override the var name. Returns `None` if the var name was not overriden.
    fn override_var(&self, var: &str, op: Root) -> Option<String>;
}

impl OverrideVar for Option<&dyn OverrideVar> {
    fn override_var(&self, var: &str, op: Root) -> Option<String> {
        self.as_ref().and_then(|t| t.override_var(var, op))
    }
}

/// Type of data at the root of the lvalue
#[derive(Debug, Copy, Clone, PartialEq, Eq, Hash)]
pub enum Root {
    /// Write into a signal.
    Signal,
    /// Write into a felt var.
    Var,
}

/// Helper type that defines a chain of write operations.
#[derive(Debug, Clone)]
pub enum Lvalue<'ast> {
    /// Root of the chain.
    Root {
        /// Name of the variable.
        var: &'ast str,
        /// Type of the variable written into.
        op: Root,
    },
    /// Array access.
    Array {
        /// List of indexing expressions.
        indices: Vec<&'ast Expression>,
        /// Location accessed from as an array.
        prev: Box<Lvalue<'ast>>,
    },
    /// Access via dot-notation.
    Field {
        /// Name of the field read with dot-notation.
        name: &'ast str,
        /// Location the field is read from.
        prev: Box<Lvalue<'ast>>,
    },
}

impl<'ast> Lvalue<'ast> {
    /// Creates a new lvalue.
    pub fn new(var: &'ast str, op: Root, access: &'ast [Access]) -> Self {
        access.iter().fold(Lvalue::Root { var, op }, |wc, access| match (wc, access) {
            (Lvalue::Array { mut indices, prev }, Access::ArrayAccess(expression)) => {
                indices.push(expression);
                Lvalue::Array { indices, prev }
            }
            (wc, Access::ComponentAccess(name)) => Lvalue::Field { name, prev: Box::new(wc) },
            (wc, Access::ArrayAccess(expression)) => {
                Lvalue::Array { indices: vec![expression], prev: Box::new(wc) }
            }
        })
    }

    /// Whether this path already crosses a field access.
    pub(crate) fn crosses_field(&self) -> bool {
        match self {
            Self::Root { .. } => false,
            Self::Array { prev, .. } => prev.crosses_field(),
            Self::Field { .. } => true,
        }
    }

    /// Returns the root of the lvalue.
    pub fn root(&self) -> &Self {
        match self {
            root @ Lvalue::Root { .. } => root,
            Lvalue::Array { prev, .. } | Lvalue::Field { prev, .. } => prev.root(),
        }
    }

    /// Returns the root var name of the lvalue.
    pub(crate) fn root_var(&self) -> &str {
        match self {
            Lvalue::Root { var, .. } => var,
            Lvalue::Array { prev, .. } | Lvalue::Field { prev, .. } => prev.root_var(),
        }
    }

    /// Handle [Lvalue::Root] with [Root::Signal] case of [`Lvalue::get_value`].
    fn get_root_signal<'ctx, 'val>(
        &self,
        var: &str,
        block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
    ) -> Result<Value<'ctx, 'val>> {
        // Both compute and constrain functions should have the `var` defined:
        // compute from an existing assignment, or constrain from pre-generation
        // of the `readm` in `gen_template_llzk`.
        block_gen.block_ctx.get_named_value(var).copied()
    }

    /// Handle [Lvalue::Root] case of [`Lvalue::get_value`] other than
    /// [Root::Signal].
    fn get_root_value<'ctx, 'val>(
        &self,
        var: &str,
        block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
    ) -> Result<Value<'ctx, 'val>> {
        block_gen.block_ctx.get_named_value(var).copied()
    }

    /// Handle [Lvalue::Array] case of [`Lvalue::get_value`].
    ///
    /// The value read from the array is returned via the continuation. If the array is an
    /// actual LLZK array then the continuation is called only once. However, if the array
    /// is actually an array of mixed subcomponents, the continuation is called for each
    /// branch of the dispatch table.
    fn get_array_value<'decls, 'ctx, 'blk, 'val, 'cont, R, C>(
        &self,
        indices: &[&Expression],
        prev: Value<'ctx, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        block_gen: &mut C,
        location: Location<'ctx>,
        info: InfoProviders<'_, 'ctx>,
        cont: &'cont dyn Continuation<'ctx, 'val, R, C>,
    ) -> Result<R>
    where
        R: Combine<'ctx, 'val>,
        C: AsMut<BlockGenContext<'decls, 'ctx, 'blk, 'val>>,
        'ctx: 'cont + 'decls,
        'val: 'cont,
        'ctx: 'blk,
        'blk: 'val,
    {
        let concrete_indices = resolved_indices(indices, block_gen.as_mut());
        // Whatever I do on `WriteChain::write_array` I need to do a similar thing here for reading
        // the "arrays".
        let Ok(prev_pod_type) = PodType::try_from(prev.r#type()) else {
            let indices = block_gen.as_mut().gen_index_ops(
                indices.iter().copied(),
                codegen,
                location,
                info,
            )?;
            let value =
                block_gen.as_mut().append_array_read(codegen, prev, &indices, location, None)?;
            return cont.cont(value, block_gen);
        };

        // I need the dimensions of the array. I need to know the number of dimensions and the size
        // of each dimension. Since this stuff happens in `--concrete` I don't need to worry about
        // arrays having a size that is unknown at compile time.
        let mixed_subcmp_layout = info.subcmp_info.mixed_subcmp_info(self.root_var())?;
        if let Some(concrete_indices) = concrete_indices {
            if let Some(record_name) =
                info.subcmp_info.mixed_subcmp_record_for_indices(self.root_var(), &concrete_indices)
            {
                let record_type = mixed_subcmp_layout
                    .entry_type_in(prev_pod_type.into(), record_name)
                    .ok_or_else(|| {
                        anyhow::anyhow!(
                            "record {} not found in mixed subcomponent pod: {}",
                            record_name,
                            prev
                        )
                    })?;
                let read_value = read_mixed_entry(
                    prev,
                    record_name,
                    record_type,
                    block_gen.as_mut(),
                    codegen,
                    location,
                )?;
                return cont.cont(read_value, block_gen);
            }
        }

        let index_values =
            block_gen.as_mut().gen_index_ops(indices.iter().copied(), codegen, location, info)?;
        // Constant true used as starting point for concatenating the conditions for a particular
        // index set together with a fold.
        let true_value = {
            block_gen.as_mut().append_op_unnamed_result(codegen.new_bool_const_op(true, location))
        }?;

        let entries = mixed_subcmp_layout
            .indices()
            .into_iter()
            .map(|entry_indices| {
                let cond = emit_condition(
                    entry_indices,
                    codegen,
                    block_gen.as_mut(),
                    location,
                    true_value,
                    &index_values,
                )?;

                let (info, yield_value) = self.emit_mixed_subcmp_if_body(
                    prev,
                    entry_indices,
                    indices,
                    block_gen,
                    codegen,
                    location,
                    prev_pod_type,
                    info,
                    cont,
                )?;

                Ok(CombineEntry::new(cond, yield_value, info))
            })
            .collect::<Result<Vec<_>>>()?;

        if entries.is_empty() {
            anyhow::bail!("No indices for mixed subcomponent array '{}'", self.root_var());
        }

        R::combine(entries, block_gen.as_mut(), codegen, location)
    }

    /// Emits the IR for a conditional check for array indices in a mixed subcomponent.
    fn emit_mixed_subcmp_if_body<'decls, 'ctx, 'blk, 'val, 'cont, R, C>(
        &self,
        prev: Value<'ctx, 'val>,
        entry_indices: &[usize],
        index_expressions: &[&Expression],
        block_gen: &mut C,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        prev_pod_type: PodType<'ctx>,
        info: InfoProviders<'_, 'ctx>,
        cont: &'cont dyn Continuation<'ctx, 'val, R, C>,
    ) -> Result<(NestedBlockInfo<'ctx, 'blk, 'val>, R)>
    where
        C: AsMut<BlockGenContext<'decls, 'ctx, 'blk, 'val>>,
        'ctx: 'cont + 'blk + 'decls,
        'val: 'cont,
        'blk: 'val,
    {
        NestedBlockInfo::with_scope(codegen.context, block_gen, |block_gen| {
            for (expression, index) in std::iter::zip(index_expressions, entry_indices) {
                block_gen.as_mut().block_ctx.assume_index(expression, *index)?;
            }
            let record_name = info
                .subcmp_info
                .mixed_subcmp_record_for_indices(self.root_var(), entry_indices)
                .ok_or_else(|| {
                    anyhow::anyhow!(
                        "Mixed subcomponent entry for '{}'{entry_indices:?} not found",
                        self.root_var()
                    )
                })?;
            let record_type = info
                .subcmp_info
                .mixed_subcmp_info(self.root_var())?
                .entry_type_in(prev_pod_type.into(), record_name)
                .ok_or_else(|| {
                    anyhow::anyhow!(
                        "record {record_name} not found in mixed subcomponent pod: {prev}"
                    )
                })?;
            let read_value = read_mixed_entry(
                prev,
                record_name,
                record_type,
                block_gen.as_mut(),
                codegen,
                location,
            )?;

            cont.cont(read_value, block_gen)
        })
    }

    /// Handle [Lvalue::Field]  in [`Lvalue::get_value`] when the signal is an output of the
    /// subcomponent.
    fn get_subcmp_output<'ctx, 'val>(
        &self,
        signal_name: &str,
        subcmp_value: Value<'ctx, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
        location: Location<'ctx>,
    ) -> Result<Value<'ctx, 'val>> {
        let comp_value = type_switch! { let ty = subcmp_value.r#type();
            PodType => {
                let builder = block_gen.builder_at_current_insertion_point(codegen.context);
                let read = pod::read(
                    &builder,
                    location,
                    subcmp_value,
                    COMP,
                    ty
                        .record_type(COMP)
                        .ok_or_else(|| {
                            anyhow::anyhow!(
                                "record {COMP} not found in subcomponent memory pod: {subcmp_value}"
                            )
                        })?,
                );
                block_gen.append_op_ref_unnamed_result(read)?
            }
            StructType as _ => subcmp_value,
        };
        let comp_value_type = StructType::try_from(comp_value.r#type())?;
        let field_ty = codegen
            .get_output_signal_type(shared::get_name_tail(&comp_value_type)?, signal_name)?;

        let builder = block_gen.builder_at_current_insertion_point(codegen.context);
        let read = r#struct::readm(&builder, location, field_ty, comp_value, signal_name)?;
        block_gen.append_op_ref_unnamed_result(read)
    }

    /// Handle [Lvalue::Field]  in [`Lvalue::get_value`] when the signal is an input of the
    /// subcomponent.
    fn get_subcmp_input<'ctx, 'val>(
        &self,
        signal_name: &str,
        subcmp_value: Value<'ctx, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
        location: Location<'ctx>,
    ) -> Result<Value<'ctx, 'val>> {
        let builder = block_gen.builder_at_current_insertion_point(codegen.context);
        let read = pod::read(
            &builder,
            location,
            subcmp_value,
            signal_name,
            PodType::try_from(subcmp_value.r#type())
                .map_err(|e| anyhow::anyhow!("not a pod type '{e}' coming from {subcmp_value}"))?
                .record_type(signal_name)
                .ok_or_else(|| {
                    anyhow::anyhow!(
                        "subcomponent input signal {signal_name} not found: {subcmp_value}"
                    )
                })?,
        );
        block_gen.append_op_ref_unnamed_result(read)
    }

    /// Returns the SSA [`Value`] representing the op.
    ///
    /// Uses continuation passing style for handling the returned value.
    ///
    /// CPS is necessary for handling mixed subcomponents since the actual MLIR types of the values
    /// returned could diverge. The continuation is represented by the [`Continuation`] trait, that
    /// is implemented by all function types that match the continuation's signature.
    pub fn get_value<'decls, 'ctx, 'blk, 'val, 'cont, R, C>(
        &self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        block_gen: &mut C,
        subcmp_info: &dyn SubcmpInfo<'ctx>,
        location: Location<'ctx>,
        ov: Option<&dyn OverrideVar>,
        cont: &'cont dyn Continuation<'ctx, 'val, R, C>,
    ) -> Result<R>
    where
        R: Combine<'ctx, 'val>,
        C: AsMut<BlockGenContext<'decls, 'ctx, 'blk, 'val>>,
        'ctx: 'cont + 'blk + 'decls,
        'val: 'cont,
        'blk: 'val,
    {
        macro_rules! var_name {
            ($ov:ident, $var:ident, $op:expr) => {
                $ov.override_var(*$var, $op)
                    .map(Cow::Owned)
                    .unwrap_or(Cow::Borrowed(*$var))
                    .as_ref()
            };
        }

        match self {
            Lvalue::Root { var, op: Root::Signal } => {
                let root_signal =
                    self.get_root_signal(var_name!(ov, var, Root::Signal), block_gen.as_mut())?;
                cont.cont(root_signal, block_gen)
            }
            Lvalue::Root { var, op: Root::Var } => {
                let root_value =
                    self.get_root_value(var_name!(ov, var, Root::Var), block_gen.as_mut())?;
                cont.cont(root_value, block_gen)
            }
            Lvalue::Array { indices, prev } => prev.get_value(
                codegen,
                block_gen,
                subcmp_info,
                location,
                ov,
                &|prev: Value<'ctx, 'val>, block_gen: &mut C| {
                    self.get_array_value(
                        indices,
                        prev,
                        codegen,
                        block_gen,
                        location,
                        InfoProviders { subcmp_info, ..Default::default() },
                        cont,
                    )
                },
            ),
            Lvalue::Field { name: signal_name, prev } => {
                let root = prev.root_var();
                if !subcmp_info.is_subcmp(root) || prev.crosses_field() {
                    return prev.get_value(
                        codegen,
                        block_gen,
                        subcmp_info,
                        location,
                        ov,
                        &|value: Value<'ctx, 'val>, block_gen: &mut C| {
                            let bg = block_gen.as_mut();
                            let builder = bg.builder_at_current_insertion_point(codegen.context);
                            let read =
                                codegen.new_pod_read_op(&builder, value, signal_name, location)?;
                            let value = bg.append_op_ref_unnamed_result(read)?;
                            cont.cont(value, block_gen)
                        },
                    );
                }

                /// Overrides the input if the root is Signal. Only used if no decorator was passed.
                /// Replaces "{var}" with "{var}$inputs" in the inner layers of this lvalue.
                struct OverrideIfInput {
                    /// If true, and if the root is Signal, replaces the variable with the
                    /// `$inputs` version.
                    do_override: bool,
                }
                impl OverrideVar for OverrideIfInput {
                    fn override_var(&self, var: &str, op: Root) -> Option<String> {
                        let will_override = self.do_override && op == Root::Signal;
                        (will_override).then(|| crate::subcmp::names::inputs(var))
                    }
                }
                let info = subcmp_info.subcmp_info(root, codegen)?;
                let is_input = info.signal_is_input(signal_name);
                let ovii = OverrideIfInput { do_override: is_input };

                prev.get_value(
                    codegen,
                    block_gen,
                    subcmp_info,
                    location,
                    ov.or(Some(&ovii)),
                    &|subcmp_value: Value<'ctx, 'val>, block_gen: &mut C| {
                        let subcmp_member_value = if is_input {
                            self.get_subcmp_input(
                                signal_name,
                                subcmp_value,
                                codegen,
                                block_gen.as_mut(),
                                location,
                            )
                        } else {
                            self.get_subcmp_output(
                                signal_name,
                                subcmp_value,
                                codegen,
                                block_gen.as_mut(),
                                location,
                            )
                        }?;
                        cont.cont(subcmp_member_value, block_gen)
                    },
                )
            }
        }
    }
}

/// Resolve literal indices and scalar indices fixed by the current dispatch branch.
pub(crate) fn resolved_indices(
    indices: &[&Expression],
    block_gen: &BlockGenContext<'_, '_, '_, '_>,
) -> Option<Vec<usize>> {
    indices
        .iter()
        .map(|index| match index {
            Expression::Number(_, n) => n.to_usize(),
            _ => block_gen.block_ctx.known_index(index),
        })
        .collect()
}

impl fmt::Display for Lvalue<'_> {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        fn print_expr(expr: &impl AsRef<Expression>, f: &mut fmt::Formatter<'_>) -> fmt::Result {
            let expr = expr.as_ref();
            let d = depth(expr);
            if d > 1 {
                write!(f, "(")?;
            }
            display_expr(expr, f)?;
            if d > 1 {
                write!(f, ")")?;
            }
            Ok(())
        }

        fn interleave<A, I, S>(
            args: I,
            sep: &S,
            f: &mut fmt::Formatter<'_>,
            print_fn: impl Fn(A, &mut fmt::Formatter<'_>) -> fmt::Result,
        ) -> fmt::Result
        where
            I: IntoIterator<Item = A>,
            I::IntoIter: DoubleEndedIterator + ExactSizeIterator,
            S: fmt::Display + ?Sized,
        {
            args.into_iter().rev().enumerate().rev().try_for_each(|(rev_idx, arg)| {
                print_fn(arg, f)?;
                if rev_idx > 0 {
                    write!(f, "{sep}")?;
                }
                Ok(())
            })
        }

        fn print_args<A, I>(
            args: I,
            f: &mut fmt::Formatter<'_>,
            print_fn: impl Fn(A, &mut fmt::Formatter<'_>) -> fmt::Result,
        ) -> fmt::Result
        where
            I: IntoIterator<Item = A>,
            I::IntoIter: DoubleEndedIterator + ExactSizeIterator,
        {
            write!(f, "(")?;
            interleave(args, ", ", f, print_fn)?;
            write!(f, ")")
        }

        fn display_expr(expr: &Expression, f: &mut fmt::Formatter<'_>) -> fmt::Result {
            match expr {
                Expression::InfixOp { meta: _, lhe, infix_op, rhe } => {
                    print_expr(lhe, f)?;
                    let op_str = match infix_op {
                        ExpressionInfixOpcode::Mul => "*",
                        ExpressionInfixOpcode::Div => "/",
                        ExpressionInfixOpcode::Add => "+",
                        ExpressionInfixOpcode::Sub => "-",
                        ExpressionInfixOpcode::Pow => "**",
                        ExpressionInfixOpcode::IntDiv => "\\",
                        ExpressionInfixOpcode::Mod => "%",
                        ExpressionInfixOpcode::ShiftL => "<<",
                        ExpressionInfixOpcode::ShiftR => ">>",
                        ExpressionInfixOpcode::LesserEq => "<=",
                        ExpressionInfixOpcode::GreaterEq => ">=",
                        ExpressionInfixOpcode::Lesser => "<",
                        ExpressionInfixOpcode::Greater => ">",
                        ExpressionInfixOpcode::Eq => "==",
                        ExpressionInfixOpcode::NotEq => "!=",
                        ExpressionInfixOpcode::BoolOr => "||",
                        ExpressionInfixOpcode::BoolAnd => "&&",
                        ExpressionInfixOpcode::BitOr => "|",
                        ExpressionInfixOpcode::BitAnd => "&",
                        ExpressionInfixOpcode::BitXor => "^",
                    };
                    write!(f, " {op_str} ",)?;
                    print_expr(rhe, f)
                }
                Expression::PrefixOp { meta: _, prefix_op, rhe } => {
                    let op_str = match prefix_op {
                        ExpressionPrefixOpcode::Sub => "-",
                        ExpressionPrefixOpcode::BoolNot => "!",
                        ExpressionPrefixOpcode::Complement => "~",
                    };
                    write!(f, "{op_str}")?;
                    print_expr(rhe, f)
                }
                Expression::InlineSwitchOp { meta: _, cond, if_true, if_false } => {
                    print_expr(cond, f)?;
                    write!(f, " ? ")?;
                    print_expr(if_true, f)?;
                    write!(f, " : ")?;
                    print_expr(if_false, f)
                }
                Expression::ParallelOp { meta: _, rhe } => {
                    write!(f, "parallel ")?;
                    print_expr(rhe, f)
                }
                Expression::Variable { meta: _, name, access } => {
                    write!(f, "{name}")?;
                    for a in access {
                        match a {
                            Access::ComponentAccess(name) => write!(f, ".{name}"),
                            Access::ArrayAccess(expression) => display_expr(expression, f),
                        }?;
                    }
                    Ok(())
                }
                Expression::Number(_, big_int) => write!(f, "{big_int}"),
                Expression::BusCall { meta: _, id, args }
                | Expression::Call { meta: _, id, args } => {
                    write!(f, "{id}(")?;
                    print_args(args, f, display_expr)?;
                    write!(f, ")")
                }
                Expression::AnonymousComp { meta: _, id, is_parallel, params, signals, names } => {
                    if *is_parallel {
                        write!(f, "parallel ")?;
                    }
                    write!(f, "{id}")?;
                    print_args(params, f, display_expr)?;
                    match names {
                        Some(names) => print_args(
                            std::iter::zip(names, signals),
                            f,
                            |((op, name), signal), f| {
                                let op_str = match op {
                                    AssignOp::AssignSignal => "<==",
                                    AssignOp::AssignConstraintSignal => "<--",
                                    AssignOp::AssignVar => unreachable!(),
                                };
                                write!(f, "{name} {op_str} ")?;
                                display_expr(signal, f)
                            },
                        ),
                        None => print_args(signals, f, display_expr),
                    }
                }
                Expression::ArrayInLine { meta: _, values } => {
                    write!(f, "[")?;
                    interleave(values, ", ", f, display_expr)?;
                    write!(f, "]")
                }
                Expression::Tuple { meta: _, values } => print_args(values, f, display_expr),
                Expression::UniformArray { meta: _, value, dimension } => {
                    write!(f, "[")?;
                    display_expr(value, f)?;
                    write!(f, "; ")?;
                    display_expr(dimension, f)?;
                    write!(f, "]")
                }
            }
        }

        fn depth(expr: &Expression) -> usize {
            match expr {
                Expression::InfixOp { meta: _, lhe, infix_op: _, rhe } => {
                    1 + cmp::max(depth(lhe), depth(rhe))
                }
                Expression::PrefixOp { meta: _, prefix_op: _, rhe } => depth(rhe),
                Expression::InlineSwitchOp { meta: _, cond, if_true, if_false } => {
                    1 + cmp::max(cmp::max(depth(cond), depth(if_true)), depth(if_false))
                }
                Expression::ParallelOp { meta: _, rhe } => depth(rhe),
                _ => 1,
            }
        }

        match self {
            Lvalue::Root { var, op, .. } => {
                write!(
                    f,
                    "{}:{var}",
                    match op {
                        Root::Signal => "Signal",
                        Root::Var => "Var",
                    }
                )
            }
            Lvalue::Array { indices, prev } => {
                fmt::Display::fmt(prev.as_ref(), f)?;
                for index in indices {
                    write!(f, "[")?;
                    display_expr(index, f)?;
                    write!(f, "]")?;
                }
                Ok(())
            }
            Lvalue::Field { name, prev } => {
                fmt::Display::fmt(prev.as_ref(), f)?;
                write!(f, ".{name}")
            }
        }
    }
}

/// Emits the IR for a conditional check for array indices in a mixed subcomponent.
pub(crate) fn emit_condition<'ctx, 'val>(
    entry_indices: &[usize],
    codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
    location: Location<'ctx>,
    true_value: Value<'ctx, 'val>,
    indices: &[Value<'ctx, 'val>],
) -> Result<Value<'ctx, 'val>> {
    let entry_indices_values = entry_indices
        .iter()
        .map(|idx| {
            let idx = i64::try_from(*idx).expect("index too large");
            block_gen.append_op_unnamed_result(codegen.new_index_const_op(idx, location))
        })
        .collect::<Result<Vec<_>>>()?;
    if entry_indices_values.len() != indices.len() {
        anyhow::bail!(
            "Array indices and mixed subcomponent indices len do not match: {} != {}",
            entry_indices_values.len(),
            indices.len()
        );
    }

    let eqs = std::iter::zip(indices, entry_indices_values)
        .map(|(lhs, rhs)| {
            block_gen.append_op_unnamed_result(arith::cmpi(
                codegen.context,
                arith::CmpiPredicate::Eq,
                *lhs,
                rhs,
                location,
            ))
        })
        .collect::<Result<Vec<_>>>()?;
    eqs.into_iter().try_fold(true_value, |acc, cmp| {
        let builder = block_gen.builder_at_current_insertion_point(codegen.context);
        let op = llzk::dialect::bool::and(&builder, location, acc, cmp)?;
        block_gen.append_op_ref_unnamed_result(op)
    })
}

/// Private module for holding `CombineSealed`.
mod sealed {
    /// Sealed trait to avoid more implementations of `Combine` other than the two
    /// provided in this file.
    pub trait CombineSealed {}
}

/// Helper struct aggregating the data required by the `Combine` trait.
pub struct CombineEntry<'ctx, 'blk, 'val, C> {
    /// Boolean condition for the if-then-else blocks.
    condition: Value<'ctx, 'val>,
    /// Payload that needs to be combined.
    data: C,
    /// Information about the region containing the emitted IR for the entry.
    info: NestedBlockInfo<'ctx, 'blk, 'val>,
}

impl<'ctx, 'blk, 'val, C> CombineEntry<'ctx, 'blk, 'val, C> {
    /// Creates a new entry.
    pub(crate) fn new(
        condition: Value<'ctx, 'val>,
        data: C,
        info: NestedBlockInfo<'ctx, 'blk, 'val>,
    ) -> Self {
        Self { condition, data, info }
    }
}

/// This trait is used for combining the output of multiple continuation results
/// when dealing with mixed subcomponents.
///
/// Only two implementations are included, one for `Value` and another for `()`.
/// Both create the if-then-else chain with the difference that the former returns the value and
/// the latter doesn't.
pub trait Combine<'ctx, 'val>: sealed::CombineSealed + Sized + Copy {
    /// Creates the tail which is the final branch of the if-then-else chain.
    ///
    /// This branch should be unreachable but is generated for keeping the type system consistent.
    /// May generate undef ops for the yield values the if-then-else chain may generate.
    fn make_tail<'blk>(
        entries: &[CombineEntry<'ctx, 'blk, 'val, Self>],
        block_gen: &mut BlockGenContext<'_, 'ctx, 'blk, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
    ) -> Result<(NestedBlockInfo<'ctx, 'blk, 'val>, Self)>;

    /// Converts `Self` to a vaule.
    fn data_as_value(self) -> Option<Value<'ctx, 'val>>;

    /// Creates an instance of `Self` from a value.
    fn from_value(value: Option<Value<'ctx, 'val>>) -> Self;

    /// Combines the entries into a single if-then-else chain.
    ///
    /// Overwritten variables and possible yield values are aggregated and returned by the chain.
    ///
    /// The overwritten variables are then set to the final yield of the chain.
    fn combine<'blk>(
        entries: Vec<CombineEntry<'ctx, 'blk, 'val, Self>>,
        block_gen: &mut BlockGenContext<'_, 'ctx, 'blk, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
    ) -> Result<Self> {
        let (tail, tail_data) = Self::make_tail(&entries, block_gen, codegen, location)?;

        let (mut info, _, (values, overwrites_offset, vars)) = entries.into_iter().try_fold(
            (tail, tail_data, Default::default()),
            |(mut tail, tail_data, _), CombineEntry { condition, data, mut info }| -> Result<_> {
                let mut overwrites = combine_overwrites(info.var_overwrites, tail.var_overwrites);
                if codegen.config.stabilize {
                    // Sort by circom variable names to ensure a stable order.
                    overwrites.sort_by(|lhs, rhs| lhs.var().cmp(rhs.var()));
                }
                // Reset the overwrites
                info.var_overwrites = OverwriteMap::new();
                tail.var_overwrites = OverwriteMap::new();
                fill_missing_overwrites(
                    &mut info,
                    &mut tail,
                    &mut overwrites,
                    block_gen,
                    codegen,
                    location,
                )?;

                let mut vars = Vec::with_capacity(overwrites.len());
                let mut then_values = Vec::with_capacity(overwrites.len() + 1);
                let mut else_values = Vec::with_capacity(overwrites.len() + 1);

                let overwrites_offset: usize =
                    match (tail_data.data_as_value(), data.data_as_value()) {
                        (None, None) => 0,
                        (Some(tail), Some(data)) => {
                            else_values.push(tail);
                            then_values.push(data);
                            1
                        }
                        _ => unreachable!(),
                    };
                for overwrite in overwrites {
                    let Overwrite::Both { var, then, r#else } = overwrite else {
                        unreachable!();
                    };
                    vars.push(var);
                    then_values.push(then);
                    else_values.push(r#else);
                }

                // Create the yield ops for the branches
                info.enter_scope(codegen.context, block_gen, |block_gen| {
                    block_gen.append_op_no_result(scf::r#yield(&then_values, location))
                })?;
                tail.enter_scope(codegen.context, block_gen, |block_gen| {
                    block_gen.append_op_no_result(scf::r#yield(&else_values, location))
                })?;

                let then_region = info.region;
                let else_region = tail.region;
                let (mut new_info, values) =
                    NestedBlockInfo::with_scope(codegen.context, block_gen, |block_gen| {
                        block_gen.gen_safe_scf_if_multi(
                            codegen,
                            location,
                            condition,
                            then_region,
                            Some(&then_values),
                            else_region,
                            Some(&else_values),
                            None,
                        )
                    })?;
                let overwrites = &values[overwrites_offset..];
                assert_eq!(vars.len(), overwrites.len());
                new_info.var_overwrites = OverwriteMap::from_iter(
                    std::iter::zip(&vars, overwrites).map(|(var, value)| (var.clone(), *value)),
                );

                Ok((
                    new_info,
                    Self::from_value(values.first().copied()),
                    (values, overwrites_offset, vars),
                ))
            },
        )?;

        // Wrap the region in a `scf.execute_region`. It's easier to add ops than to steal the ops
        // inside the region and the canonicalizer will get rid of it.
        // Create an empty scf.yield op to satisfy scf.execute_region's requirements.
        info.enter_scope(codegen.context, block_gen, |block_gen| {
            block_gen.append_op_no_result(scf::r#yield(&values, location))
        })?;
        let types = values.iter().map(|v| v.r#type()).collect::<Vec<_>>();
        let op = scf::execute_region(&types, info.region, location);

        let results = if !values.is_empty() {
            block_gen.append_op_many_unnamed_results(op)?
        } else {
            block_gen.append_op_no_result(op)?;
            vec![]
        };
        // Update the overwriten variables with the values emitted by the `scf.execute_region` op.
        std::iter::zip(vars, &results[overwrites_offset..])
            .into_iter()
            .try_for_each(|(var, value)| block_gen.block_ctx.set_named_value(var, *value))?;

        Ok(Self::from_value(results.first().copied()))
    }
}

impl sealed::CombineSealed for () {}
impl sealed::CombineSealed for Value<'_, '_> {}

/// Convenience alias.
type OverwriteMap<'ctx, 'val> = HashMap<String, Value<'ctx, 'val>>;

/// Cases for combining overwrites between two if-then-else branches.
enum Overwrite<'ctx, 'val> {
    /// Both cases have the variable
    Both {
        /// Var name.
        var: String,
        /// Value for the then branch.
        then: Value<'ctx, 'val>,
        /// Value for the else branch.
        r#else: Value<'ctx, 'val>,
    },
    /// Only the then branch has this variable
    Then {
        /// Var name.
        var: String,
        /// Value for the then branch.
        value: Value<'ctx, 'val>,
    },
    /// Only the else branch has this variable
    Else {
        /// Var name.
        var: String,
        /// Value for the else branch.
        value: Value<'ctx, 'val>,
    },
}

impl Overwrite<'_, '_> {
    /// Returns the var name.
    fn var(&self) -> &str {
        match self {
            Overwrite::Both { var, .. }
            | Overwrite::Then { var, .. }
            | Overwrite::Else { var, .. } => var,
        }
    }
}

/// Combines the overwrite maps into a list of [`Overwrite`].
fn combine_overwrites<'ctx, 'val>(
    then_map: OverwriteMap<'ctx, 'val>,
    else_map: OverwriteMap<'ctx, 'val>,
) -> Vec<Overwrite<'ctx, 'val>> {
    then_map
        .keys()
        .chain(else_map.keys())
        .collect::<HashSet<_>>()
        .into_iter()
        .map(|var| {
            let then = then_map.get(var).copied();
            let r#else = else_map.get(var).copied();

            match (then, r#else) {
                (Some(then), Some(r#else)) => Overwrite::Both { var: var.clone(), then, r#else },
                (Some(value), None) => Overwrite::Then { var: var.clone(), value },
                (None, Some(value)) => Overwrite::Else { var: var.clone(), value },
                (None, None) => unreachable!(),
            }
        })
        .collect()
}

/// Returns the value a branch that does not assign `var` yields for it: the variable's current
/// value, or a `nondet` of `value`'s type if it has no value of that type in scope.
///
/// Yielding the unchanged value keeps loop-carried variables (e.g. mixed subcomponent pods)
/// forwarded through branches that do not touch them, which passes such as
/// `llzk-pod-to-scalar` rely on.
fn unchanged_or_nondet<'ctx, 'blk, 'val>(
    var: &str,
    value: Value<'ctx, 'val>,
    block_gen: &mut BlockGenContext<'_, 'ctx, 'blk, 'val>,
    codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    location: Location<'ctx>,
) -> Result<Value<'ctx, 'val>> {
    if let Ok(current) = block_gen.block_ctx.get_named_value(var) {
        if current.r#type() == value.r#type() {
            return Ok(*current);
        }
    }
    let builder = block_gen.builder_at_current_insertion_point(codegen.context);
    block_gen.append_op_ref_unnamed_result(codegen.new_nondet_at_location(
        &builder,
        location,
        value.r#type(),
    ))
}

/// Fills the overwrites that are missing in one branch with the variable's unchanged value
/// (see [`unchanged_or_nondet`]).
fn fill_missing_overwrites<'ctx, 'blk, 'val>(
    then_info: &mut NestedBlockInfo<'ctx, 'blk, 'val>,
    else_info: &mut NestedBlockInfo<'ctx, 'blk, 'val>,
    overwrites: &mut [Overwrite<'ctx, 'val>],
    block_gen: &mut BlockGenContext<'_, 'ctx, 'blk, 'val>,
    codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    location: Location<'ctx>,
) -> Result<()> {
    let (mut missing_in_then, mut missing_in_else): (Vec<_>, Vec<_>) = overwrites
        .iter_mut()
        .filter(|o| !matches!(o, Overwrite::Both { .. }))
        .partition(|o| matches!(o, Overwrite::Else { .. }));

    then_info.enter_scope(codegen.context, block_gen, |block_gen| {
        for overwrite in &mut missing_in_then {
            match overwrite {
                Overwrite::Else { var, value } => {
                    let other = unchanged_or_nondet(var, *value, block_gen, codegen, location)?;
                    **overwrite = Overwrite::Both { var: var.clone(), then: other, r#else: *value };
                }
                _ => unreachable!(),
            }
        }
        Ok(())
    })?;

    else_info.enter_scope(codegen.context, block_gen, |block_gen| {
        for overwrite in &mut missing_in_else {
            match overwrite {
                Overwrite::Then { var, value } => {
                    let other = unchanged_or_nondet(var, *value, block_gen, codegen, location)?;
                    **overwrite = Overwrite::Both { var: var.clone(), r#else: other, then: *value };
                }
                _ => unreachable!(),
            }
        }
        Ok(())
    })
}

impl<'ctx, 'val> Combine<'ctx, 'val> for () {
    fn make_tail<'blk>(
        _: &[CombineEntry<'ctx, 'blk, 'val, Self>],
        _: &mut BlockGenContext<'_, 'ctx, 'blk, 'val>,
        _: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        _: Location<'ctx>,
    ) -> Result<(NestedBlockInfo<'ctx, 'blk, 'val>, Self)> {
        Ok((NestedBlockInfo::new(), ()))
    }

    fn data_as_value(self) -> Option<Value<'ctx, 'val>> {
        None
    }

    fn from_value(_: Option<Value<'ctx, 'val>>) -> Self {}
}

impl<'ctx, 'val> Combine<'ctx, 'val> for Value<'ctx, 'val> {
    fn make_tail<'blk>(
        entries: &[CombineEntry<'ctx, 'blk, 'val, Self>],
        block_gen: &mut BlockGenContext<'_, 'ctx, 'blk, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
    ) -> Result<(NestedBlockInfo<'ctx, 'blk, 'val>, Self)> {
        NestedBlockInfo::with_scope(codegen.context, block_gen, |block_gen| {
            let builder = block_gen.builder_at_current_insertion_point(codegen.context);
            block_gen.append_op_ref_unnamed_result(codegen.new_nondet_at_location(
                &builder,
                location,
                entries[0].data.r#type(),
            ))
        })
    }

    fn data_as_value(self) -> Option<Value<'ctx, 'val>> {
        Some(self)
    }

    fn from_value(value: Option<Value<'ctx, 'val>>) -> Self {
        value.unwrap()
    }
}

/// Trait used for the continuation. Is implemented for all matching function types.
///
/// `impl Fn(...)` causes the rust compiler to enter an infinite loop of instantiations.
/// Using this trait as a `dyn` trait fixes the problem.
pub trait Continuation<'ctx, 'val, R, C> {
    /// Runs the continuation.
    fn cont<'decls, 'blk>(&self, value: Value<'ctx, 'val>, block_gen: &mut C) -> Result<R>
    where
        C: AsMut<BlockGenContext<'decls, 'ctx, 'blk, 'val>>,
        'ctx: 'blk + 'decls,
        'blk: 'val;
}

impl<'ctx, 'val, F, R, C> Continuation<'ctx, 'val, R, C> for F
where
    F: Fn(Value<'ctx, 'val>, &mut C) -> Result<R>,
{
    fn cont<'decls, 'blk>(&self, value: Value<'ctx, 'val>, block_gen: &mut C) -> Result<R>
    where
        C: AsMut<BlockGenContext<'decls, 'ctx, 'blk, 'val>>,
        'ctx: 'blk + 'decls,
        'blk: 'val,
    {
        self(value, block_gen)
    }
}
