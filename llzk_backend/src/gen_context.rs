//! Handles circom var scoping and LLZK blocks stack management.

use std::{
    cell::RefCell,
    collections::HashMap,
    convert::{TryFrom, TryInto},
    fmt::Debug,
    iter::{zip, FromIterator as _},
};

use anyhow::{anyhow, ensure, Context as _, Result};
use llzk::{
    attributes::array::AffineMapAttribute,
    builder::{EntryPoint, OpBuilder},
    dialect::{
        array, array::ArrayCtor, bool, cast, constrain, felt, function, global, pod, poly, r#struct,
    },
    map_operands::MapOperandsBuilder,
    operation::build_owned_operation,
    prelude::{
        is_felt_type, is_type_variable,
        melior_dialects::{arith, index, scf},
        ArrayType, Attribute, BlockLike as _, BlockRef, FlatSymbolRefAttribute, FuncDefOp,
        IntegerAttribute, LlzkContext, Location, LoopBoundsAttribute, Operation, OperationLike,
        OperationMutLike as _, OperationRef, PodType, Region, RegionLike as _, StringAttribute,
        StringRef, StructType, TVarType, TemplateParamOp, TemplateParamOpLike as _,
        TemplateSymbolBindingOp, TemplateSymbolBindingOpLike as _, TemplateSymbolBindingOpRef,
        Type, Value, ValueLike as _, FUNC_NAME_COMPUTE, FUNC_NAME_CONSTRAIN,
    },
    typing::types_unify,
    utils::{print_region, IsA as _},
    value_ext::{OwningValueRange, ValueRange},
};
use melior::{
    dialect::ods::math,
    ir::{AttributeLike as _, TypeLike as _},
};
use num_bigint_dig::BigInt;
use num_traits::{ToPrimitive, Zero};
use program_structure::ast::{
    Access, AssignOp, Expression, ExpressionInfixOpcode, ExpressionPrefixOpcode, Meta,
};

use crate::{
    function::InfoProviders,
    function_ext::FunctionLike as _,
    lvalue::{Lvalue, Root},
    program_ext::ProgramLike,
    shared,
    shared::{
        append_tail, is_bool, is_index, new_array_type, new_region_and_block, no_results,
        replace_uses_with_new_block_argument, single_result_as_value, ArrayDimExprKind,
        ArrayDimension, ExprToPolyBinding, ExprToPolyBindingOutput, LlzkCodegen, TypeSizeExpr,
    },
    subcmp::names::COUNT,
};

/// Special variable name used to reference the return Value throughout the
/// conversion of circom return locations to LLZK return locations.
pub(crate) const VAR_NAME_RETURN_VAL: &str = "**return_val**";
/// Special variable name used to reference the status of whether or not a circom block
/// had a `return` when translating to an LLZK block that cannot contain a `return`.
pub(crate) const VAR_NAME_HAD_RETURN: &str = "**had_return**";
/// LLZK attribute used to mark yield/return ops generated from circom return statements.
pub(crate) const CIRCOM_RETURN_MARKER_ATTR: &str = "from_circom_return";
/// LLZK attribute used to attach comma-separated list of variable names for the operands
/// of an `scf.yield` op.
pub(crate) const OPERAND_VAL_NAMES: &str = "operand_val_names";

/// Returns the shape and row-major elements of a rectangular array literal of felt constants.
///
/// This includes constant `UniformArray` expressions, which represent Circom's implicit
/// all-zero array initializer. The result can directly initialize an LLZK `global.def const`;
/// non-literal and ragged arrays return `None` and retain their normal runtime lowering.
pub(crate) fn literal_array_dimensions_and_values(
    expr: &Expression,
) -> Option<(Vec<usize>, Vec<BigInt>)> {
    match expr {
        Expression::Number(_, value) => Some((vec![], vec![value.clone()])),
        Expression::ArrayInLine { values, .. } if !values.is_empty() => {
            let (element_dimensions, mut flattened) =
                literal_array_dimensions_and_values(&values[0])?;
            for value in &values[1..] {
                let (dimensions, elements) = literal_array_dimensions_and_values(value)?;
                if dimensions != element_dimensions {
                    return None;
                }
                flattened.extend(elements);
            }
            let mut dimensions = Vec::with_capacity(element_dimensions.len() + 1);
            dimensions.push(values.len());
            dimensions.extend(element_dimensions);
            Some((dimensions, flattened))
        }
        Expression::UniformArray { value, dimension, .. } => {
            let (element_dimensions, element_values) = literal_array_dimensions_and_values(value)?;
            let Expression::Number(_, dimension) = dimension.as_ref() else {
                return None;
            };
            let dimension = dimension.to_usize()?;
            let capacity = element_values.len().checked_mul(dimension)?;
            let mut flattened = Vec::with_capacity(capacity);
            for _ in 0..dimension {
                flattened.extend(element_values.iter().cloned());
            }
            let mut dimensions = Vec::with_capacity(element_dimensions.len() + 1);
            dimensions.push(dimension);
            dimensions.extend(element_dimensions);
            Some((dimensions, flattened))
        }
        _ => None,
    }
}

/// Trait for types that can be yielded from an `scf.if` arm via `scf::yield`.
///
/// Implementors must be `Copy` so that the value can be both passed to `scf::yield`
/// and returned from `gen_scf_if_arm_no_var_overwrites()` after being consumed.
pub trait ScfYieldable<'ctx, 'val>: Copy {
    /// Container of LLZK values to pass to `scf.yield`.
    ///
    /// This is typically a fixed-size array, allowing implementors to expose zero
    /// or more yielded values without heap allocation.
    type YieldValues: AsRef<[Value<'ctx, 'val>]>;

    /// Converts this value into the values yielded by the current `scf.if` arm.
    fn to_yield_values(self) -> Self::YieldValues;
}

impl<'ctx, 'val> ScfYieldable<'ctx, 'val> for Value<'ctx, 'val> {
    type YieldValues = [Value<'ctx, 'val>; 1];
    fn to_yield_values(self) -> [Value<'ctx, 'val>; 1] {
        [self]
    }
}

impl<'ctx, 'val> ScfYieldable<'ctx, 'val> for () {
    type YieldValues = [Value<'ctx, 'val>; 0];
    fn to_yield_values(self) -> [Value<'ctx, 'val>; 0] {
        []
    }
}

/// An option-like type that can be used as the `YieldValues` type of [`ScfYieldable`].
#[derive(Default, Debug)]
pub struct MaybeYield<'ctx, 'val>(Vec<Value<'ctx, 'val>>);

impl<'ctx, 'val> AsRef<[Value<'ctx, 'val>]> for MaybeYield<'ctx, 'val> {
    fn as_ref(&self) -> &[Value<'ctx, 'val>] {
        self.0.as_ref()
    }
}

impl<'ctx, 'val, T: ScfYieldable<'ctx, 'val>> ScfYieldable<'ctx, 'val> for Option<T> {
    type YieldValues = MaybeYield<'ctx, 'val>;

    fn to_yield_values(self) -> Self::YieldValues {
        self.map(|t| MaybeYield(Vec::from_iter(t.to_yield_values().as_ref().iter().copied())))
            .unwrap_or_default()
    }
}

/// Single frame in the [BlockContextStack].
///
/// 'ctx: lifetime of the `LlzkContext` and generated `Module`
/// 'blk: lifetime of the generated `Block` instances within functions
/// 'val: lifetime of the generated `Value` or `Operation` instances within blocks
#[derive(Debug)]
pub struct BlockContext<'ctx, 'blk, 'val>
where
    'ctx: 'blk,
    'blk: 'val,
{
    /// Reference to a block in LLZK IR.
    block: BlockRef<'ctx, 'blk>,
    /// For variables declared in the current scope, maps circom variable name to current LLZK SSA
    /// Value stored for that variable. These are local to the current block and go out of scope
    /// when the block is popped.
    scope_local_name_to_value: HashMap<String, Value<'ctx, 'val>>,
    /// For variables declared in an outer scope, maps circom variable name to current LLZK SSA
    /// Value stored for that variable. These are preserved when the block is popped because they
    /// overwrite the value of existing variables in outer scopes.
    overwriting_name_to_value: HashMap<String, Value<'ctx, 'val>>,
    /// Queue of writes that need to be emitted before the context goes out of scope.
    write_queue: Vec<QueuedStructWrite<'ctx, 'val>>,
    /// Scalar SSA values whose index is fixed by an enclosing mixed-component dispatch.
    /// Facts are local to the branch and do not survive its merge.
    known_indices: Vec<(Value<'ctx, 'val>, usize)>,
}

/// Information needed to create a delayed `struct.writem` directly at its final insertion point.
#[derive(Debug)]
struct QueuedStructWrite<'ctx, 'val> {
    location: Location<'ctx>,
    target: Value<'ctx, 'val>,
    field: String,
    value: Value<'ctx, 'val>,
}

impl<'ctx, 'blk, 'val> BlockContext<'ctx, 'blk, 'val>
where
    'ctx: 'blk,
    'blk: 'val,
{
    /// Create a new empty [BlockContext] for the given block.
    fn new(block: BlockRef<'ctx, 'blk>) -> Self {
        Self {
            block,
            scope_local_name_to_value: Default::default(),
            overwriting_name_to_value: Default::default(),
            write_queue: Default::default(),
            known_indices: Default::default(),
        }
    }

    /// Set the scope local declarations with the mapping of parameter names to values.
    fn with_params(mut self, param_name_to_value: HashMap<String, Value<'ctx, 'val>>) -> Self {
        self.scope_local_name_to_value = param_name_to_value;
        self
    }

    /// Get the LLZK IR SSA Value for the given circom var name. Check the local scope first since
    /// the names there may shadow the same name from parent scope(s).
    fn get(&self, name: &str) -> Option<&Value<'ctx, 'val>> {
        self.scope_local_name_to_value
            .get(name)
            .or_else(|| self.overwriting_name_to_value.get(name))
    }

    /// Set the LLZK IR SSA Value for the given circom var name. If the name is declared in the
    /// local scope, assign the new value there since it's shadowing the same name from parent
    /// scope(s). Otherwise, assign the new value in the overwriting map.
    fn insert(&mut self, name: String, value: Value<'ctx, 'val>) {
        if let Some(v) = self.scope_local_name_to_value.get_mut(&name) {
            *v = value;
        } else {
            self.overwriting_name_to_value.insert(name, value);
        }
    }

    /// Return true iff the given name is declared in the local scope of this block context.
    fn declares(&self, name: &str) -> bool {
        self.scope_local_name_to_value.contains_key(name)
    }
}

/// Stack of blocks where the top block is the current block where code should be appended and the
/// previous block in the list is the parent of the block after it. When an op containing nested
/// blocks is encountered, the current block within that op is pushed to the stack so that any code
/// generated will be placed inside that block and when the nested block is complete, it is popped.
///
/// 'ctx: lifetime of the `LlzkContext` and generated `Module`
/// 'blk: lifetime of the generated `Block` instances within functions
/// 'val: lifetime of the generated `Value` or `Operation` instances within blocks
#[derive(Debug)]
pub struct BlockContextStack<'ctx, 'blk, 'val>
where
    'ctx: 'blk,
    'blk: 'val,
{
    /// Context for the function entry block.
    root: BlockContext<'ctx, 'blk, 'val>,
    /// Additional nesting of blocks within the function. Tail is the current insertion point.
    other_blocks: Vec<BlockContext<'ctx, 'blk, 'val>>,
}

impl<'ctx, 'blk, 'val> BlockContextStack<'ctx, 'blk, 'val>
where
    'ctx: 'blk,
    'blk: 'val,
{
    /// Create a new [BlockContextStack] with the given root block.
    pub fn new(root: BlockRef<'ctx, 'blk>) -> Self {
        Self { root: BlockContext::new(root), other_blocks: Default::default() }
    }

    /// Create a new [BlockContextStack] for the given function with an initial name-to-value
    /// mapping containing function parameters and a mapping of `var` declaration names to their
    /// declared LLZK types.
    pub fn from_function(
        func: &FuncDefOp<'ctx>,
        param_name_to_value: HashMap<String, Value<'ctx, 'val>>,
    ) -> Result<Self> {
        let root_block =
            func.region(0)?.first_block().ok_or_else(|| anyhow!("missing function entry block"))?;
        Ok(Self {
            root: BlockContext::new(root_block).with_params(param_name_to_value),
            other_blocks: Default::default(),
        })
    }

    /// Return true iff the stack contains only the root block (i.e. stack depth is 1).
    pub fn is_only_root(&self) -> bool {
        self.other_blocks.is_empty()
    }

    /// Get reference to the current block (i.e. the top of the stack).
    pub fn top_block(&self) -> &BlockRef<'ctx, 'blk> {
        match self.other_blocks.last() {
            Some(bc) => &bc.block,
            None => &self.root.block,
        }
    }

    /// Ref to the current block context (i.e. the top of the stack).
    fn top(&self) -> &BlockContext<'ctx, 'blk, 'val> {
        match self.other_blocks.last() {
            Some(bc) => bc,
            None => &self.root,
        }
    }

    /// Mutable ref to the current block context (i.e. the top of the stack).
    fn top_mut(&mut self) -> &mut BlockContext<'ctx, 'blk, 'val> {
        match self.other_blocks.last_mut() {
            Some(bc) => bc,
            None => &mut self.root,
        }
    }

    /// Append an operation to the current block (i.e. the top of the stack).
    pub fn append_current_block(&mut self, operation: Operation<'ctx>) -> OperationRef<'ctx, 'val> {
        let current = &self.top_mut().block;
        // Account for possible terminator in the current block. For example, the `compute_fn()`
        // and `constrain_fn()` helpers automatically add a return op at the end of the block
        // so new ops must be inserted before that terminator.
        match current.terminator() {
            Some(terminator) => current.insert_operation_before(terminator, operation),
            None => current.append_operation(operation),
        }
    }

    /// Create an operation builder positioned at the current block insertion point.
    pub fn builder_at_current_insertion_point(
        &self,
        context: &'ctx LlzkContext,
    ) -> OpBuilder<'ctx, 'static> {
        let current = *self.top_block();
        match current.terminator() {
            Some(terminator) => OpBuilder::new(context, EntryPoint::Before(terminator)),
            None => OpBuilder::at_block_end(context, current),
        }
    }

    /// Queues a `struct.writem` to the given block that will be created directly before the block
    /// goes out of scope.
    ///
    /// If the block is scoped in multiple contexts picks the deepest one.
    ///
    /// Fails if the block is not part of the stack.
    pub fn enqueue_struct_write_in_block(
        &mut self,
        block: BlockRef<'ctx, 'blk>,
        location: Location<'ctx>,
        target: Value<'ctx, 'val>,
        field: String,
        value: Value<'ctx, 'val>,
    ) -> Result<()> {
        let mut blocks = self.blocks_iter_mut_rev();
        let bc = blocks.find(|bc| bc.block == block).ok_or_else(|| block_not_in_stack(block))?;
        bc.write_queue.push(QueuedStructWrite { location, target, field, value });
        Ok(())
    }

    /// Check if the given name is already declared in the current scope.
    pub fn is_name_present(&self, name: &str) -> bool {
        self.top().scope_local_name_to_value.contains_key(name)
    }

    /// Ensure the given name is not already declared in the current scope, then declare it by
    /// producing an [Operation] via the callback, inserting that into the current block, and
    /// using its result. The only scenario where a declaration would already be present is when
    /// the same Declaration statements are visited that were used to produce the parameters of
    /// the current function. Otherwise, the checks performed earlier in the circom parser
    /// pipeline will produce an error if a symbol is declared more than once in the same scope.
    pub fn declare_name_ensure_not_present(
        &mut self,
        name: &str,
        op: Operation<'ctx>,
    ) -> Result<()> {
        ensure!(!self.is_name_present(name), format!("name {name} is already present"));
        let value = single_result_as_value(self.append_current_block(op))?;
        self.top_mut().scope_local_name_to_value.insert(name.to_string(), value);
        Ok(())
    }

    /// Ensure the given name is not already declared in the current scope, then bind it to a value
    /// produced directly in the current block.
    pub fn declare_value_ensure_not_present(
        &mut self,
        name: &str,
        value: Value<'ctx, 'val>,
    ) -> Result<()> {
        ensure!(!self.is_name_present(name), format!("name {name} is already present"));
        self.top_mut().scope_local_name_to_value.insert(name.to_string(), value);
        Ok(())
    }

    /// If the given name is not already declared in the current scope, declare it by producing an
    /// [Operation] via the callback, inserting that into the current block, and using its result.
    /// The only scenario where a declaration would already be present is when the same Declaration
    /// statements are visited that were used to produce the parameters of the current function.
    /// Otherwise, the checks performed earlier in the circom parser pipeline will produce an error
    /// if a symbol is declared more than once in the same scope.
    pub fn declare_name_if_not_present(
        &mut self,
        name: &str,
        uninit_value: impl FnOnce() -> Result<Operation<'ctx>>,
    ) -> Result<()> {
        if !self.is_name_present(name) {
            let op = uninit_value()?;
            let value = single_result_as_value(self.append_current_block(op))?;
            self.top_mut().scope_local_name_to_value.insert(name.to_string(), value);
        }
        Ok(())
    }

    /// If the given name is not already declared in the current scope, declare it from a value
    /// produced directly in the current block.
    pub fn declare_value_if_not_present(
        &mut self,
        name: &str,
        uninit_value: impl FnOnce(&OpBuilder<'ctx, 'static>) -> Result<Value<'ctx, 'val>>,
        context: &'ctx LlzkContext,
    ) -> Result<()> {
        if !self.is_name_present(name) {
            let builder = self.builder_at_current_insertion_point(context);
            let value = uninit_value(&builder)?;
            self.top_mut().scope_local_name_to_value.insert(name.to_string(), value);
        }
        Ok(())
    }

    /// In the top block context, set the LLZK IR SSA Value for the given circom var name.
    pub fn set_named_value(&mut self, name: String, value: Value<'ctx, 'val>) -> Result<()> {
        // This is mainly a sanity check on proper usage of `declare_name_if_not_present()` and
        // this function to ensure values end up in the correct map in the BlockContext and are
        // thus scoped correctly.
        if !self.root.declares(&name) && !self.other_blocks.iter().any(|bc| bc.declares(&name)) {
            return Err(anyhow!("Variable '{name}' was not declared in any scope"));
        }
        self.top_mut().insert(name, value);
        Ok(())
    }

    /// Set the LLZK IR SSA Value for the given circom var name at the declaration scope.
    pub fn set_named_value_at_declaration(
        &mut self,
        name: String,
        value: Value<'ctx, 'val>,
    ) -> Result<()> {
        let scope = self
            .blocks_iter_mut()
            .find(|bc| bc.declares(&name))
            .ok_or_else(|| anyhow!("Variable '{name}' was not declared in any scope"))?;
        scope.insert(name, value);
        Ok(())
    }

    /// Returns an iterator of the blocks in stack order (from the top to the bottom).
    fn blocks_iter(&self) -> impl Iterator<Item = &BlockContext<'ctx, 'blk, 'val>> {
        self.other_blocks.iter().rev().chain(std::iter::once(&self.root))
    }

    /// Returns an iterator of mutable references to the blocks in stack order (from the top to the
    /// bottom).
    fn blocks_iter_mut(&mut self) -> impl Iterator<Item = &mut BlockContext<'ctx, 'blk, 'val>> {
        self.other_blocks.iter_mut().rev().chain(std::iter::once(&mut self.root))
    }

    /// Returns an iterator of mutable references to the blocks in reverse stack order (from the
    /// bottom to the top).
    fn blocks_iter_mut_rev(&mut self) -> impl Iterator<Item = &mut BlockContext<'ctx, 'blk, 'val>> {
        std::iter::once(&mut self.root).chain(self.other_blocks.iter_mut())
    }

    /// In the top block context, set multiple LLZK IR SSA Values for the given circom var names.
    pub fn set_named_values(
        &mut self,
        insert: impl IntoIterator<Item = (String, Value<'ctx, 'val>)>,
    ) -> Result<()> {
        for (name, value) in insert.into_iter() {
            self.set_named_value(name, value)?;
        }
        Ok(())
    }

    /// Get the LLZK IR SSA Value for the given circom var name, checking the top block context
    /// and then proceeding down the stack until found (if at all).
    pub fn get_named_value(&self, name: &str) -> Result<&Value<'ctx, 'val>> {
        self.blocks_iter()
            .find_map(|bc| bc.get(name))
            .ok_or_else(|| anyhow!("variable '{name}' not found"))
    }

    /// Record a branch's index selection using the current SSA value, so reassignment or
    /// shadowing of the Circom variable cannot accidentally reuse the fact.
    pub(crate) fn assume_index(&mut self, expression: &Expression, index: usize) -> Result<()> {
        if let Expression::Variable { name, access, .. } = expression {
            if access.is_empty() {
                let value = *self.get_named_value(name)?;
                self.top_mut().known_indices.push((value, index));
            }
        }
        Ok(())
    }

    /// Resolve a scalar variable index selected by an enclosing dispatch branch.
    pub(crate) fn known_index(&self, expression: &Expression) -> Option<usize> {
        let Expression::Variable { name, access, .. } = expression else { return None };
        if !access.is_empty() {
            return None;
        }
        let value = self.get_named_value(name).ok()?;
        self.blocks_iter().find_map(|block| {
            block
                .known_indices
                .iter()
                .rev()
                .find_map(|(known, index)| (known == value).then_some(*index))
        })
    }

    /// Get the block that declared the given circom var name.
    pub fn get_decl_block_of_value(&self, name: &str) -> Result<BlockRef<'ctx, 'blk>> {
        self.blocks_iter()
            .find_map(|bc| bc.declares(name).then_some(bc.block))
            .ok_or_else(|| anyhow!("Variable '{name}' was not declared in any scope"))
    }

    /// Push a new block onto the stack to make it the current block.
    pub fn push(&mut self, block: BlockRef<'ctx, 'blk>) {
        self.other_blocks.push(BlockContext::new(block));
    }

    /// Pop the current block off the stack to return to the previous block. The vars declared in
    /// the popped frame are dropped and those which are overwrites are returned.
    pub fn pop(
        &mut self,
        context: &'ctx LlzkContext,
    ) -> Result<HashMap<String, Value<'ctx, 'val>>> {
        self.append_queue(context)?;
        Ok(self.other_blocks.pop().expect("There is no block to pop!").overwriting_name_to_value)
    }

    /// Emits the queued writes in the top of the stack.
    pub fn append_queue(&mut self, context: &'ctx LlzkContext) -> Result<()> {
        let block = *self.top_block();
        let queue = std::mem::take(&mut self.top_mut().write_queue);
        for write in queue {
            let builder = match block.terminator() {
                Some(terminator) => OpBuilder::new(context, EntryPoint::Before(terminator)),
                None => OpBuilder::at_block_end(context, block),
            };
            no_results(r#struct::writem(
                &builder,
                write.location,
                write.target,
                &write.field,
                write.value,
            )?)?;
        }
        Ok(())
    }
}

/// Items pertaining to a region/block created to nest within another LLZK op.
///
/// 'ctx: lifetime of the `LlzkContext` and generated `Module`
/// 'blk: lifetime of the generated `Block` instances within functions
/// 'val: lifetime of the generated `Value` or `Operation` instances within blocks
#[derive(Debug)]
pub struct NestedBlockInfo<'ctx, 'blk, 'val>
where
    'ctx: 'blk,
    'blk: 'val,
{
    /// The new [Region] to be nested within another LLZK op.
    pub(crate) region: Region<'ctx>,
    /// Reference to the single [Block] in the [Region].
    pub(crate) block: BlockRef<'ctx, 'blk>,
    /// Map from circom variable name to LLZK Value for variables that were
    /// overwritten within by code generated within the new [Block].
    pub(crate) var_overwrites: HashMap<String, Value<'ctx, 'val>>,
}

impl Default for NestedBlockInfo<'_, '_, '_> {
    #[inline]
    fn default() -> Self {
        Self::new()
    }
}

impl<'ctx, 'blk, 'val> NestedBlockInfo<'ctx, 'blk, 'val>
where
    'ctx: 'blk,
    'blk: 'val,
{
    /// Creates an empty block info instance.
    pub fn new() -> Self {
        let (region, block) = new_region_and_block(&[]);
        NestedBlockInfo { region, block, var_overwrites: Default::default() }
    }

    /// Creates a new instance using the common pattern of pushing the block into the stack,
    /// emitting some IR, and then popping the block.
    pub fn with_scope<'decls, R, C>(
        context: &'ctx LlzkContext,
        block_gen: &mut C,
        cb: impl FnOnce(&mut C) -> Result<R>,
    ) -> Result<(Self, R)>
    where
        C: AsMut<BlockGenContext<'decls, 'ctx, 'blk, 'val>>,
        'ctx: 'decls,
    {
        let mut info = Self::new();
        let r = info.enter_scope(context, block_gen, cb)?;
        Ok((info, r))
    }

    /// Pushes the block into the stack, runs the callback and then pops the block out of the
    /// stack, filling the overwrites.
    ///
    /// Handling the overwrites follows the rules of [`add_overwrites`].
    pub fn enter_scope<'decls, R, C>(
        &mut self,
        context: &'ctx LlzkContext,
        block_gen: &mut C,
        cb: impl FnOnce(&mut C) -> Result<R>,
    ) -> Result<R>
    where
        C: AsMut<BlockGenContext<'decls, 'ctx, 'blk, 'val>>,
        'ctx: 'decls,
    {
        block_gen.as_mut().block_ctx.push(self.block);
        let r = cb(block_gen)?;
        let overwrites = block_gen.as_mut().block_ctx.pop(context)?;
        self.add_overwrites(&overwrites, block_gen.as_mut())?;
        Ok(r)
    }

    /// Update `self.var_overwrites` to ensure it has all keys from `other.var_overwrites`, using
    /// values from the current scope in the [BlockGenContext] for missing keys.
    pub fn add_missing_values(
        &mut self,
        other: &NestedBlockInfo<'ctx, 'blk, 'val>,
        fc: &BlockGenContext<'_, 'ctx, 'blk, 'val>,
    ) -> Result<()> {
        self.add_overwrites(&other.var_overwrites, fc)
    }

    /// Update `self.var_overwrites` to ensure it has all keys from the given overwrites, using
    /// values from the current scope in the [BlockGenContext] for missing keys.
    ///
    /// Use this method instead of [`add_missing_values`] in situations where you cannot have a
    /// reference to the other [`NestedBlockInfo`]. For example, if you partially moved it to give
    /// the region to an op factory.
    pub fn add_overwrites(
        &mut self,
        overwrites: &HashMap<String, Value<'ctx, 'val>>,
        fc: &BlockGenContext<'_, 'ctx, 'blk, 'val>,
    ) -> Result<()> {
        for name in overwrites.keys() {
            if !self.var_overwrites.contains_key(name) {
                self.var_overwrites.insert(name.clone(), *fc.block_ctx.get_named_value(name)?);
            }
        }
        Ok(())
    }
}

/// Provides common functions for generating code that respects circom variable scoping, abstracting
/// access to the [BlockContextStack] so that functions and templates can share these functions.
pub trait GenWithCircomScopeHandling<'ctx, 'func, 'blk, 'val>
where
    'ctx: 'func,
    'func: 'blk,
    'blk: 'val,
{
    /// LLZK block context type. For functions, this is just [BlockRef], but for templates,
    /// this type holds a [BlockRef] for both the `compute` and `constrain` functions.
    type BlockType;

    /// Type of the additional data passed to the overwrite handler.
    type HandlerDataType: Default;

    /// Retrieve the top `BlockType` from the [BlockContextStack].
    fn stack_top(&self) -> Self::BlockType;

    /// Push new `BlockType` onto the [BlockContextStack].
    fn stack_push(&mut self, block: Self::BlockType);

    /// Pop the top `BlockType` from the [BlockContextStack].
    fn stack_pop<H>(
        &mut self,
        context: &'ctx LlzkContext,
        overwrite_handler: H,
        overwrite_data: &mut Self::HandlerDataType,
    ) -> Result<()>
    where
        H: Fn(
            &mut BlockGenContext<'_, 'ctx, 'blk, 'val>,
            &mut NestedBlockInfo<'ctx, 'blk, 'val>,
            HashMap<String, Value<'ctx, 'val>>,
        ) -> Result<()>;

    /// Use the callback to generate code for a new circom scope/block within the given LLZK
    /// `BlockType`. Assignments to circom variables that are newly introduced in this context go
    /// out of scope so they are dropped after the callback but overwriting assignments to circom
    /// variables that already exist prior to this new scope are passed to the overwrite handler.
    fn gen_in_given_block_with_new_circom_scope<H, R>(
        &mut self,
        context: &'ctx LlzkContext,
        block: Self::BlockType,
        generator: impl FnOnce(&mut Self) -> Result<R>,
        overwrite_handler: H,
        overwrite_data: &mut Self::HandlerDataType,
    ) -> Result<R>
    where
        H: Fn(
            &mut BlockGenContext<'_, 'ctx, 'blk, 'val>,
            &mut NestedBlockInfo<'ctx, 'blk, 'val>,
            HashMap<String, Value<'ctx, 'val>>,
        ) -> Result<()>,
    {
        self.stack_push(block);
        let res = generator(self);
        self.stack_pop(context, overwrite_handler, overwrite_data)?;
        res
    }

    /// Use the callback to generate code for a new circom scope/block within the given LLZK
    /// `BlockType`. Assignments to circom variables that are newly introduced in this context go
    /// out of scope so they are dropped after the callback but overwriting assignments to circom
    /// variables that already exist prior to this new scope are cached in the `var_overwrites`
    /// field of the `NestedBlockInfo` struct.
    #[inline]
    fn gen_in_given_block_with_new_circom_scope_and_cache_overwrites<R>(
        &mut self,
        context: &'ctx LlzkContext,
        block: Self::BlockType,
        generator: impl FnOnce(&mut Self) -> Result<R>,
        overwrite_data: &mut Self::HandlerDataType,
    ) -> Result<R> {
        self.gen_in_given_block_with_new_circom_scope(
            context,
            block,
            generator,
            |_, block_info, overwrites| {
                block_info.var_overwrites.extend(overwrites);
                Ok(())
            },
            overwrite_data,
        )
    }

    /// Use the callback to generate code for a new circom scope/block within the given LLZK
    /// `BlockType`. Assignments to circom variables that are newly introduced in this context go
    /// out of scope so they are dropped after the callback but overwriting assignments to circom
    /// variables that already exist prior to this new scope are preserved and written into the
    /// existing block context.
    #[inline]
    fn gen_in_given_block_with_new_circom_scope_and_merge_overwrites<R>(
        &mut self,
        context: &'ctx LlzkContext,
        block: Self::BlockType,
        generator: impl FnOnce(&mut Self) -> Result<R>,
    ) -> Result<R> {
        self.gen_in_given_block_with_new_circom_scope(
            context,
            block,
            generator,
            |fc, _, overwrites| fc.block_ctx.set_named_values(overwrites),
            &mut Self::HandlerDataType::default(), // ignored in the handler ^
        )
    }

    /// Use the callback to generate code for a new circom scope/block but within the current LLZK
    /// `BlockType`. Assignments to circom variables that are newly introduced in this context go
    /// out of scope so they are dropped after the callback but overwriting assignments to circom
    /// variables that already exist prior to this new scope are preserved and written into the
    /// existing block context.
    #[inline]
    fn gen_in_current_block_with_new_circom_scope_and_merge_overwrites<R>(
        &mut self,
        context: &'ctx LlzkContext,
        generator: impl FnOnce(&mut Self) -> Result<R>,
    ) -> Result<R> {
        self.gen_in_given_block_with_new_circom_scope_and_merge_overwrites(
            context,
            self.stack_top(),
            generator,
        )
    }
}

/// Helper function for creating an error reporting that the given block is not part of the stack.
fn block_not_in_stack(block: BlockRef) -> anyhow::Error {
    anyhow!("Block {block:?} is not part of the stack")
}

/// Holds the block context stack for generating LLZK IR within an LLZK Block body.
///
/// 'ctx: lifetime of the `LlzkContext` and generated `Module`
/// 'blk: lifetime of the generated `Block` instances within functions
/// 'val: lifetime of the generated `Value` or `Operation` instances within blocks
#[derive(Debug)]
pub struct BlockGenContext<'decls, 'ctx, 'blk, 'val>
where
    'ctx: 'blk,
    'blk: 'val,
{
    /// Nested block context within the root block.
    pub(crate) block_ctx: BlockContextStack<'ctx, 'blk, 'val>,
    /// Pre-computed LLZK types for circom `var` declarations, keyed by var name. Populated from
    /// [crate::module::DeclarationInfo] when generating `poly.expr` bodies for templates so that
    /// dimension expressions referencing other vars do not trigger recursive code generation.
    var_decl_types: &'decls HashMap<String, Type<'ctx>>,
    /// Mapping of `poly.param` and `poly.expr` symbol names visible in the current context to
    /// their optional type restriction. The `poly.param` generally don't have a type restriction,
    /// but the `poly.expr` always produces a specific typed result.
    ///
    /// Uses [`RefCell`] to allow mutation from `&self` (e.g., in `record_new_sym_binding`).
    poly_template_binding_names: RefCell<HashMap<String, Option<Type<'ctx>>>>,
}

impl AsMut<Self> for BlockGenContext<'_, '_, '_, '_> {
    fn as_mut(&mut self) -> &mut Self {
        self
    }
}

impl<'decls, 'ctx, 'blk, 'val> BlockGenContext<'decls, 'ctx, 'blk, 'val>
where
    'ctx: 'blk,
    'blk: 'val,
{
    /// Create a new [BlockGenContext] with the given block context stack, mapping of `var` name to
    /// declared LLZK type, and set of visible `poly.param` and `poly.expr` names.
    pub fn new(
        block_ctx: BlockContextStack<'ctx, 'blk, 'val>,
        var_decl_types: &'decls HashMap<String, Type<'ctx>>,
        poly_template_binding_names: impl IntoIterator<Item = (String, Option<Type<'ctx>>)>,
    ) -> Self {
        Self {
            block_ctx,
            var_decl_types,
            poly_template_binding_names: RefCell::new(
                poly_template_binding_names.into_iter().collect(),
            ),
        }
    }

    /// For each name in `self.poly_template_binding_names`, generate and append a `read_const`
    /// operation and store the resulting Value in the block context under that name. This ensures
    /// that template parameters are available as SSA Values in the block context.
    pub fn with_poly_template_binding_locals(
        mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
    ) -> Result<Self> {
        let map = self.poly_template_binding_names.borrow();
        let mut sorted: Vec<_> = map.iter().collect();
        if codegen.config.stabilize {
            sorted.sort_by_key(|(a, _)| *a);
        }
        // Keep the binding map borrowed so sorting can use references; only the disjoint block
        // context is mutated below. Names are copied only when inserted into its owning map.
        for (name, ty) in sorted {
            // If there is no type restriction use `felt` since it's circom's basic type.
            let ty = (*ty).unwrap_or_else(|| codegen.felt_type().into());
            let builder = self.builder_at_current_insertion_point(codegen.context);
            let read = poly::read_const(&builder, location, name, ty);
            let value = single_result_as_value(read)?;
            // Array-dimension `poly.expr`s yield index values, while Circom template parameters
            // and expressions otherwise behave as field elements inside generated functions.
            let value = if is_index(ty) {
                let cast = cast::tofelt(&builder, location, value, Some(codegen.felt_type()));
                single_result_as_value(cast)?
            } else {
                value
            };
            ensure!(!self.block_ctx.is_name_present(name), "name {name} is already present");
            self.block_ctx.top_mut().scope_local_name_to_value.insert(name.clone(), value);
        }
        drop(map); // drop the borrow before moving out of `self` for the return
        Ok(self)
    }

    /// Append an operation.
    pub fn append_op(&mut self, op: Operation<'ctx>) -> OperationRef<'ctx, 'val> {
        self.block_ctx.append_current_block(op)
    }

    /// Create an operation builder positioned at this context's current insertion point.
    pub fn builder_at_current_insertion_point(
        &self,
        context: &'ctx LlzkContext,
    ) -> OpBuilder<'ctx, 'static> {
        self.block_ctx.builder_at_current_insertion_point(context)
    }

    /// Append an operation that must produce no results.
    pub fn append_op_no_result(&mut self, op: Operation<'ctx>) -> Result<()> {
        no_results(self.append_op(op))
    }

    /// Append a builder-created operation reference that must produce no results.
    pub fn append_op_ref_no_result(&mut self, op: impl OperationLike<'ctx, 'val>) -> Result<()> {
        no_results(op)
    }

    /// Append an operation that must produce a single result and is NOT associated with a variable
    /// name in the circom code.
    pub fn append_op_unnamed_result(&mut self, op: Operation<'ctx>) -> Result<Value<'ctx, 'val>> {
        single_result_as_value(self.append_op(op))
    }

    /// Append a builder-created operation reference that must produce a single unnamed result.
    pub fn append_op_ref_unnamed_result(
        &mut self,
        op: impl OperationLike<'ctx, 'val>,
    ) -> Result<Value<'ctx, 'val>> {
        single_result_as_value(op)
    }

    /// Read a visible `poly.param` or `poly.expr` using its declared type restriction.
    /// Unrestricted bindings are read using `fallback_type`.
    pub(crate) fn read_poly_template_binding(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        name: &str,
        fallback_type: Type<'ctx>,
    ) -> Result<Value<'ctx, 'val>> {
        let type_restriction = self
            .poly_template_binding_names
            .borrow()
            .get(name)
            .copied()
            .ok_or_else(|| anyhow!("unknown polymorphic binding '{name}'"))?;
        let ty = type_restriction.unwrap_or(fallback_type);
        let builder = self.builder_at_current_insertion_point(codegen.context);
        let read = poly::read_const(&builder, location, name, ty);
        self.append_op_ref_unnamed_result(read)
    }

    /// Append an operation that must produce one or more results and is NOT associated with a
    /// variable name in the circom code.
    pub fn append_op_many_unnamed_results(
        &mut self,
        op: Operation<'ctx>,
    ) -> Result<Vec<Value<'ctx, 'val>>> {
        let op = self.append_op(op);
        if op.result_count() < 1 {
            anyhow::bail!(
                "Expected operation to have one or more results, found {}",
                op.result_count()
            );
        }
        Ok(op.results().map(Value::from).collect())
    }

    /// Append an operation that must produce a single result and store the mapping of the circom
    /// variable name to the result Value.
    pub fn append_op_named_result(
        &mut self,
        op: Operation<'ctx>,
        name: String,
    ) -> Result<Value<'ctx, 'val>> {
        let v = self.append_op_unnamed_result(op)?;
        self.block_ctx.set_named_value(name, v)?;
        Ok(v)
    }

    /// Insert cast operations as needed to make `lhs` and `rhs` have compatible types for equality
    /// constraints.
    #[inline]
    fn unify_constrain_eq_types(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        lhs: Value<'ctx, 'val>,
        rhs: Value<'ctx, 'val>,
    ) -> Result<(Value<'ctx, 'val>, Value<'ctx, 'val>)> {
        match (lhs.r#type(), rhs.r#type()) {
            (t0, t1) if is_type_variable(t0) => {
                Ok((self.cast_to_expected_type_if_needed(codegen, location, lhs, t1)?, rhs))
            }
            (t0, t1) if is_type_variable(t1) => {
                Ok((lhs, self.cast_to_expected_type_if_needed(codegen, location, rhs, t0)?))
            }
            (t0, t1) if is_felt_type(t0) && !is_felt_type(t1) => {
                Ok((lhs, self.cast_to_felt(codegen, location, rhs)?))
            }
            (t0, t1) if !is_felt_type(t0) && is_felt_type(t1) => {
                Ok((self.cast_to_felt(codegen, location, lhs)?, rhs))
            }
            _ => Ok((lhs, rhs)),
        }
    }

    /// Generate a `constrain.eq` operation for the given values, casting to compatible felt types
    /// if necessary.
    pub fn append_constrain_eq(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        lhs: Value<'ctx, 'val>,
        rhs: Value<'ctx, 'val>,
    ) -> Result<()>
    where
        'val: 'blk,
    {
        if let Ok(pod) = PodType::try_from(lhs.r#type()) {
            let rhs = self.cast_to_expected_type_if_needed(codegen, location, rhs, lhs.r#type())?;
            for field in pod.records() {
                let field_name = field.name();
                let name = field_name.as_string_ref();
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let l = self.append_op_ref_unnamed_result(codegen.new_pod_read_op(
                    &builder,
                    lhs,
                    name.as_str()?,
                    location,
                )?)?;
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let r = self.append_op_ref_unnamed_result(codegen.new_pod_read_op(
                    &builder,
                    rhs,
                    name.as_str()?,
                    location,
                )?)?;
                self.append_constrain_eq(codegen, location, l, r)?;
            }
            return Ok(());
        }
        if let Ok(array) = ArrayType::try_from(lhs.r#type()) {
            if PodType::try_from(array.element_type()).is_ok() {
                let rhs =
                    self.cast_to_expected_type_if_needed(codegen, location, rhs, lhs.r#type())?;
                let lengths = (0..array.num_dims())
                    .map(|n| {
                        let dimension = array.dims()[usize::try_from(n)?];
                        if IntegerAttribute::try_from(dimension).is_ok_and(|n| n.value() >= 0)
                            || FlatSymbolRefAttribute::try_from(dimension).is_ok()
                        {
                            return self.array_dim_attr_to_idx_val(codegen, location, dimension);
                        }
                        let dim = self.append_op_unnamed_result(
                            codegen.new_index_const_op(i64::try_from(n)?, location),
                        )?;
                        let builder = self.builder_at_current_insertion_point(codegen.context);
                        self.append_op_ref_unnamed_result(array::len(&builder, location, lhs, dim))
                    })
                    .collect::<Result<Vec<_>>>()?;
                return self.gen_loop_nest(codegen, location, &lengths, |bg, indices| {
                    let l = bg.append_array_read(codegen, lhs, indices, location, None)?;
                    let r = bg.append_array_read(codegen, rhs, indices, location, None)?;
                    bg.append_constrain_eq(codegen, location, l, r)
                });
            }
        }
        let (lhs, rhs) = self.unify_constrain_eq_types(codegen, location, lhs, rhs)?;
        let builder = self.builder_at_current_insertion_point(codegen.context);
        let op = constrain::eq(&builder, location, lhs, rhs);
        self.append_op_ref_no_result(op)
    }

    /// Generate an `array.write` or `array.insert` operation appropriate for the number of indices
    /// and the [ArrayType] of the `arr_ref` value.
    pub fn append_array_write(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        arr_ref: Value<'ctx, 'val>,
        indices: &[Value<'ctx, 'val>],
        location: Location<'ctx>,
        rvalue: Value<'ctx, 'val>,
        var_name: Option<&str>,
    ) -> Result<()> {
        let arr_ty = ArrayType::try_from(arr_ref.r#type()).with_context(|| {
            let v = var_name.map_or(String::from("array"), |s| format!("'{s}'"));
            format!("Conflicting types to write {v} at {location}")
        })?;
        let arr_ty_dims = arr_ty.dims();
        let builder = self.builder_at_current_insertion_point(codegen.context);
        let write_op = match indices.len().cmp(&arr_ty_dims.len()) {
            std::cmp::Ordering::Equal => {
                // Indexing all dimensions requires an `array.write`
                let rvalue = self.cast_to_expected_type_if_needed(
                    codegen,
                    location,
                    rvalue,
                    arr_ty.element_type(),
                )?;
                array::write(&builder, location, arr_ref, indices, rvalue)
            }
            std::cmp::Ordering::Less => {
                // Indexing a subset of dimensions requires an `array.insert`
                array::insert(&builder, location, arr_ref, indices, rvalue)
            }
            std::cmp::Ordering::Greater => {
                let v = var_name.map_or(String::from("array"), |s| format!("'{s}'"));
                anyhow::bail!("Too many indices to write {v} at {location}");
            }
        };
        self.append_op_ref_no_result(write_op)
    }

    /// Assign a variable subarray, copying only overlapping elements when its shape differs.
    /// Extract and reinsert the existing slice to preserve its tail and its parent array.
    pub fn append_var_array_write(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        arr_ref: Value<'ctx, 'val>,
        indices: &[Value<'ctx, 'val>],
        location: Location<'ctx>,
        rvalue: Value<'ctx, 'val>,
        var_name: Option<&str>,
    ) -> Result<()>
    where
        'val: 'blk,
    {
        let arr_ty = ArrayType::try_from(arr_ref.r#type())?;
        let dims = arr_ty.dims();
        if indices.len() < dims.len() {
            let slice_ty = ArrayType::new(arr_ty.element_type(), &dims[indices.len()..]);
            if Type::from(slice_ty) != rvalue.r#type() {
                if let Some((dst_ty, src_ty)) =
                    Self::array_assignment_types(codegen, slice_ty.into(), rvalue.r#type())
                {
                    let slice =
                        self.append_array_read(codegen, arr_ref, indices, location, var_name)?;
                    self.copy_into_array(codegen, location, slice, dst_ty, rvalue, src_ty)?;
                    return self
                        .append_array_write(codegen, arr_ref, indices, location, slice, var_name);
                }
            }
        }
        self.append_array_write(codegen, arr_ref, indices, location, rvalue, var_name)
    }

    /// Generate an `array.read` or `array.extract` operation appropriate for the number of indices
    /// and the [ArrayType] of the `arr_ref` value.
    pub fn append_array_read(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        arr_ref: Value<'ctx, 'val>,
        indices: &[Value<'ctx, 'val>],
        location: Location<'ctx>,
        var_name: Option<&str>,
    ) -> Result<Value<'ctx, 'val>> {
        // Special case for array read from `tvar` base. Must generate new `poly.param` for the
        // element type, then create an `array.type` using that and the wildcard/unknown size for
        // dimensions. Generate a unifiable cast to that new type and then `array.read` from that
        // value with all indices.
        if arr_ref.r#type().isa::<TVarType>() {
            let dims = vec![codegen.wildcard_attr(); indices.len()];
            let elem_ty_pname = self.add_new_tvar_poly_param(codegen, location, "$e")?;
            let arr_elem_ty = TVarType::new(codegen.context, StringRef::new(elem_ty_pname.value()));
            let arr_ty = ArrayType::new(arr_elem_ty.into(), &dims);
            let arr_ref = self.unifiable_cast(codegen, location, arr_ref, arr_ty.into())?;
            let builder = self.builder_at_current_insertion_point(codegen.context);
            let read = array::read(&builder, location, arr_elem_ty.into(), arr_ref, indices);
            return self.append_op_ref_unnamed_result(read);
        }
        // Normal case
        let arr_ty = ArrayType::try_from(arr_ref.r#type()).with_context(|| {
            let v = var_name.map_or(String::from("array"), |s| format!("'{s}'"));
            format!("Conflicting types to read {v} at {location}")
        })?;
        let arr_ty_dims = arr_ty.dims();
        let builder = self.builder_at_current_insertion_point(codegen.context);
        let array_get_op = match indices.len().cmp(&arr_ty_dims.len()) {
            std::cmp::Ordering::Equal => {
                // Indexing all dimensions requires an `array.read`
                array::read(&builder, location, arr_ty.element_type(), arr_ref, indices)
            }
            std::cmp::Ordering::Less => {
                // Indexing a subset of dimensions requires an `array.extract`
                let reduced_dims: Vec<_> =
                    arr_ty_dims.iter().skip(indices.len()).copied().collect();
                let reduced_type = ArrayType::new(arr_ty.element_type().into(), &reduced_dims);
                array::extract(&builder, location, reduced_type.into(), arr_ref, indices)
            }
            std::cmp::Ordering::Greater => {
                let v = var_name.map_or(String::from("array"), |s| format!("'{s}'"));
                anyhow::bail!("Too many indices to read {v} at {location}");
            }
        };
        self.append_op_ref_unnamed_result(array_get_op)
    }

    /// Cast `val` to bool and emit a `bool.assert` op.
    pub fn append_assert(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        val: Value<'ctx, 'val>,
        msg: &str,
    ) -> Result<()> {
        let cond = self.cast_to_bool_if_needed(codegen, location, val)?;
        let builder = self.builder_at_current_insertion_point(codegen.context);
        let op = bool::assert(&builder, location, cond, Some(msg))?;
        self.append_op_ref_no_result(op)
    }

    /// Append a `unifiable_cast` operation to cast `val` to the `expected` type, unless it already
    /// has that type in which case `val` is just returned.
    #[inline]
    pub fn unifiable_cast(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        val: Value<'ctx, 'val>,
        expected: Type<'ctx>,
    ) -> Result<Value<'ctx, 'val>> {
        let current_type = val.r#type();
        if current_type == expected {
            Ok(val)
        } else if types_unify(current_type, expected) {
            let builder = self.builder_at_current_insertion_point(codegen.context);
            let op = poly::unifiable_cast(&builder, location, val, expected);
            self.append_op_ref_unnamed_result(op)
        } else {
            anyhow::bail!("Unsupported cast to '{expected}' from value type '{}'", current_type)
        }
    }

    /// Append a cast to felt (field element) type.
    #[inline]
    pub fn cast_to_felt(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        val: Value<'ctx, 'val>,
    ) -> Result<Value<'ctx, 'val>> {
        if is_type_variable(val.r#type()) {
            self.unifiable_cast(codegen, location, val, codegen.felt_type().into())
        } else {
            let builder = self.builder_at_current_insertion_point(codegen.context);
            let op = cast::tofelt(&builder, location, val, Some(codegen.felt_type()));
            self.append_op_ref_unnamed_result(op)
        }
    }

    /// Append a cast to felt (field element) type if the given value is not already a felt.
    #[inline]
    pub fn cast_to_felt_if_needed(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        val: Value<'ctx, 'val>,
    ) -> Result<Value<'ctx, 'val>> {
        if is_felt_type(val.r#type()) {
            Ok(val)
        } else {
            self.cast_to_felt(codegen, location, val)
        }
    }

    /// Append a cast to index type.
    #[inline]
    pub fn cast_to_index(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        val: Value<'ctx, 'val>,
    ) -> Result<Value<'ctx, 'val>> {
        if is_type_variable(val.r#type()) {
            self.unifiable_cast(codegen, location, val, codegen.index_type())
        } else {
            let builder = self.builder_at_current_insertion_point(codegen.context);
            let op = cast::toindex(&builder, location, val);
            self.append_op_ref_unnamed_result(op)
        }
    }

    /// Append a cast to index type if the given value is not already an index.
    #[inline]
    pub fn cast_to_index_if_needed(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        val: Value<'ctx, 'val>,
    ) -> Result<Value<'ctx, 'val>> {
        if is_index(val.r#type()) {
            Ok(val)
        } else {
            self.cast_to_index(codegen, location, val)
        }
    }

    /// Append a cast to bool type (i1) if the given value is not already a bool.
    #[inline]
    pub fn cast_to_bool_if_needed(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        val: Value<'ctx, 'val>,
    ) -> Result<Value<'ctx, 'val>> {
        // The conversion to bool is simply to check `!=0` which is the same as
        // `normalize()` in `modular_arithmetic.rs`.
        let val_type = val.r#type();
        if is_felt_type(val_type) {
            let builder = self.builder_at_current_insertion_point(codegen.context);
            let zero = self.append_op_ref_unnamed_result(codegen.new_felt_const_op(
                &builder,
                &BigInt::zero(),
                location,
            )?)?;
            let builder = self.builder_at_current_insertion_point(codegen.context);
            let op = bool::ne(&builder, location, val, zero)?;
            self.append_op_ref_unnamed_result(op)
        } else if is_index(val_type) {
            let zero = self.append_op_unnamed_result(codegen.new_index_const_op(0, location))?;
            self.append_op_unnamed_result(index::cmp(
                codegen.context,
                arith::CmpiPredicate::Ne,
                val,
                zero,
                location,
            ))
        } else {
            let bool_type = codegen.bool_type().into();
            if val_type == bool_type {
                Ok(val)
            } else {
                self.unifiable_cast(codegen, location, val, bool_type)
            }
        }
    }

    /// Append an op to cast `val` to `expected` type, if it does not already have that type.
    #[inline]
    pub fn cast_to_expected_type_if_needed(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        val: Value<'ctx, 'val>,
        expected: Type<'ctx>,
    ) -> Result<Value<'ctx, 'val>> {
        if expected == val.r#type() {
            Ok(val)
        } else if types_unify(expected, val.r#type()) {
            self.unifiable_cast(codegen, location, val, expected)
        } else if is_felt_type(expected) {
            self.cast_to_felt_if_needed(codegen, location, val)
        } else if is_index(expected) {
            self.cast_to_index_if_needed(codegen, location, val)
        } else if is_bool(expected) {
            self.cast_to_bool_if_needed(codegen, location, val)
        } else {
            if let (Ok(expected_array), Ok(given_array)) =
                (ArrayType::try_from(expected), ArrayType::try_from(val.r#type()))
            {
                // Match Circom's diagnostic for the first differing concrete dimension.
                // Negative (wildcard) and symbolic dimensions are not known mismatches.
                for (expected_dim, given_dim) in zip(expected_array.dims(), given_array.dims()) {
                    if let (Ok(expected_dim), Ok(given_dim)) = (
                        IntegerAttribute::try_from(expected_dim),
                        IntegerAttribute::try_from(given_dim),
                    ) {
                        let (expected_len, given_len) = (expected_dim.value(), given_dim.value());
                        if expected_len >= 0 && given_len >= 0 && expected_len != given_len {
                            anyhow::bail!(
                                "Typing error found: mismatched dimensions.\n Expected length: {}, given {}",
                                expected_len,
                                given_len
                            );
                        }
                    }
                }
            }
            anyhow::bail!(
                "Unsupported cast at {location} to 'expected' type '{expected}' from value type '{}'",
                val.r#type()
            )
        }
    }

    /// Return the array types when assignment can copy their overlapping elements.
    /// Wildcard dimensions must be inferred through casts or constraints, not used as copy bounds.
    fn array_assignment_types(
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        dst: Type<'ctx>,
        src: Type<'ctx>,
    ) -> Option<(ArrayType<'ctx>, ArrayType<'ctx>)> {
        let dst = ArrayType::try_from(dst).ok()?;
        let src = ArrayType::try_from(src).ok()?;
        let wildcard = codegen.wildcard_attr();
        (dst.num_dims() == src.num_dims()
            && types_unify(dst.element_type(), src.element_type())
            && !dst.dims().contains(&wildcard)
            && !src.dims().contains(&wildcard))
        .then_some((dst, src))
    }

    /// Convert a signal assignment value, accounting for widened concrete function returns.
    /// Signal assignment itself requires equal dimensions, unlike variable assignment.
    pub fn cast_signal_assignment_value(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        val: Value<'ctx, 'val>,
        expected: Type<'ctx>,
    ) -> Result<Value<'ctx, 'val>>
    where
        'val: 'blk,
    {
        let val = self.narrow_concrete_signal_value(codegen, location, val, expected)?;
        self.cast_to_expected_type_if_needed(codegen, location, val, expected)
    }

    /// Remove padding introduced by concrete function return-type unification. Circom has
    /// already checked the actual signal assignment dimensions before producing the VCP.
    /// Only narrow statically sized arrays that cover the entire destination and have at least
    /// one larger dimension; never preserve an unassigned tail or copy symbolic dimensions.
    /// Equal shapes retain their normal type unification and casts.
    pub fn narrow_concrete_signal_value(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        val: Value<'ctx, 'val>,
        expected: Type<'ctx>,
    ) -> Result<Value<'ctx, 'val>>
    where
        'val: 'blk,
    {
        if codegen.program.is_concrete() && val.r#type() != expected {
            if let Some((dst_ty, src_ty)) =
                Self::array_assignment_types(codegen, expected, val.r#type())
            {
                let mut needs_narrowing = false;
                for (src, dst) in zip(src_ty.dims(), dst_ty.dims()) {
                    let (Ok(src), Ok(dst)) =
                        (IntegerAttribute::try_from(src), IntegerAttribute::try_from(dst))
                    else {
                        return Ok(val);
                    };
                    if dst.value() < 0 || src.value() < dst.value() {
                        return Ok(val);
                    }
                    needs_narrowing |= src.value() > dst.value();
                }
                if !needs_narrowing {
                    return Ok(val);
                }
                // Every destination element is written, including in the constrain function.
                // The RHS must not depend on the signal value it is being constrained against.
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let dst = self.append_op_ref_unnamed_result(codegen.new_array_new_op(
                    &builder,
                    location,
                    dst_ty,
                    ArrayCtor::Empty,
                ))?;
                self.copy_into_array(codegen, location, dst, dst_ty, val, src_ty)?;
                return Ok(dst);
            }
        }
        Ok(val)
    }

    /// Copy overlapping elements into the destination using a loop per dimension, leaving
    /// elements beyond the source bounds unchanged. Both arrays must have the same rank and
    /// unifiable element types, but their dimension sizes may differ.
    fn copy_into_array(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        dst: Value<'ctx, 'val>,
        dst_ty: ArrayType<'ctx>,
        src: Value<'ctx, 'val>,
        src_ty: ArrayType<'ctx>,
    ) -> Result<()>
    where
        'val: 'blk,
    {
        if codegen.config.verbose {
            println!("[copy_into_array] src: {src}");
            println!("[copy_into_array] src_ty: {src_ty}");
            println!("[copy_into_array] dst: {dst}");
            println!("[copy_into_array] dst_ty: {dst_ty}");
        }
        // Check caller pre-conditions to ensure this function is being used correctly.
        assert_eq!(src.r#type(), src_ty.into());
        assert_eq!(dst.r#type(), dst_ty.into());
        assert_eq!(dst_ty.num_dims(), src_ty.num_dims());
        let src_elem_ty = src_ty.element_type();
        let dst_elem_ty = dst_ty.element_type();
        assert!(types_unify(src_elem_ty, dst_elem_ty));

        let bounds = zip(src_ty.dims(), dst_ty.dims())
            .map(|(src_dim, dest_dim)| {
                if codegen.config.verbose {
                    println!("[copy_into_array]   src_dim: {src_dim} -> dest_dim: {dest_dim}");
                }
                // If both dimensions are compile-time constants, compute min(src, dst) at codegen
                // time and emit a single arith.constant.
                if let (Ok(s), Ok(d)) =
                    (IntegerAttribute::try_from(src_dim), IntegerAttribute::try_from(dest_dim))
                {
                    let min_val = s.value().min(d.value());
                    return self
                        .append_op_unnamed_result(codegen.new_index_const_op(min_val, location));
                }
                // Otherwise, emit code to compute min(src, dst) at runtime.
                let src_val = self.array_dim_attr_to_idx_val(codegen, location, src_dim)?;
                let dest_val = self.array_dim_attr_to_idx_val(codegen, location, dest_dim)?;
                let condition = self.append_op_unnamed_result(arith::cmpi(
                    codegen.context,
                    arith::CmpiPredicate::Ult,
                    src_val,
                    dest_val,
                    location,
                ))?;
                self.gen_scf_if_no_var_overwrites(
                    codegen,
                    location,
                    condition,
                    |_| Ok(src_val),
                    |_| Ok(dest_val),
                )
            })
            .collect::<Result<Vec<_>>>()?;

        let element_types_not_equal = src_elem_ty != dst_elem_ty;
        self.gen_loop_nest(codegen, location, &bounds, move |fc, indices| {
            let builder = fc.builder_at_current_insertion_point(codegen.context);
            let read = array::read(&builder, location, src_elem_ty, src, indices);
            let mut val = fc.append_op_ref_unnamed_result(read)?;
            if element_types_not_equal {
                val = fc.unifiable_cast(codegen, location, val, dst_elem_ty)?;
            }
            let builder = fc.builder_at_current_insertion_point(codegen.context);
            let write = array::write(&builder, location, dst, indices, val);
            fc.append_op_ref_no_result(write)
        })
    }

    /// Perform a direct assignment of `rvalue` to `var`. In many cases this is handled
    /// by updating the variable name map to have `var` -> `rvalue`, but special handling
    /// is required during array assignments where `rvalue` is a different width than the
    /// destination array (this requires copying the overlapping elements).
    pub fn handle_simple_assignment(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        meta: &Meta,
        var: &String,
        rvalue: Value<'ctx, 'val>,
    ) -> Result<()>
    where
        'val: 'blk,
    {
        // Since there's no simple assignment in LLZK, just update the mapped Value which
        // essentially propagates the assignment. The exception here is the ArrayType case:
        // Circom allows (with a warning) arrays to be assigned to array variables of differing
        // widths (wider/narrower) as long as both arrays have the same number of dimensions
        // (e.g., var x[2][2] = y, where y is var[1][7], is allowed). If the dimension is
        // wider, the values are truncated, and if they are narrower, the array is left in
        // its current state.
        let Ok(existing) = self.block_ctx.get_named_value(var) else {
            // Otherwise, set the var to point to rvalue
            return self.block_ctx.set_named_value(var.clone(), rvalue);
        };
        if existing.r#type() == rvalue.r#type() {
            // Replace existing value reference to rvalue
            return self.block_ctx.set_named_value(var.clone(), rvalue);
        }
        if let Some((existing_arr_ty, rvalue_arr_ty)) =
            Self::array_assignment_types(codegen, existing.r#type(), rvalue.r#type())
        {
            // Copy into the existing array without changing the named value.
            return self.copy_into_array(
                codegen,
                codegen.location_from_meta(meta),
                *existing,
                existing_arr_ty,
                rvalue,
                rvalue_arr_ty,
            );
        }
        if types_unify(existing.r#type(), rvalue.r#type()) {
            let location = codegen.location_from_meta(meta);
            let rvalue = self.unifiable_cast(codegen, location, rvalue, existing.r#type())?;
            return self.block_ctx.set_named_value(var.clone(), rvalue);
        }
        anyhow::bail!(
            "could not assign value of type '{}' to '{var}', which has type '{}'",
            rvalue.r#type(),
            existing.r#type()
        )
    }

    /// Handle [program_structure::ast::Statement::Substitution] when the operator is not a signal
    /// operator. Note: Do not use directly from `GenerateLLZKInTemplate`.
    pub fn handle_substitution_stmt_nonsignal<'info>(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        info: InfoProviders<'info, 'ctx>,
        meta: &Meta,
        var: &String,
        access: &[Access],
        op: &AssignOp,
        rhe: &Expression,
    ) -> Result<()>
    where
        'val: 'blk,
    {
        assert!(!op.is_signal_operator()); // pre-condition

        let rvalue = rhe.gen_llzk_in_block(codegen, self, info)?;
        if access.is_empty() {
            self.handle_simple_assignment(codegen, meta, var, rvalue)
        } else {
            let location = codegen.location_from_meta(meta);
            let indices = &access
                .iter()
                .map(|access| {
                    let idx = match access {
                        Access::ArrayAccess(index_expr) => {
                            index_expr.gen_llzk_in_block(codegen, self, info)
                        }
                        Access::ComponentAccess(_) => {
                            todo!("Handle Substitution component access in BlockGenContext")
                        }
                    }?;
                    self.cast_to_index_if_needed(codegen, location, idx)
                })
                .collect::<Result<Vec<Value<'_, '_>>>>()?;
            let arr_ref = *self.block_ctx.get_named_value(var)?;
            self.append_var_array_write(codegen, arr_ref, indices, location, rvalue, Some(var))
        }
    }

    /// Creates LLZK ops for array indexing from the collection of elements.
    pub fn gen_index_ops<'ast, 'info, E>(
        &mut self,
        indices: impl IntoIterator<Item = &'ast E>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        info: InfoProviders<'info, 'ctx>,
    ) -> Result<Vec<Value<'ctx, 'val>>>
    where
        E: GenerateLLZKInAnyBlock<'ctx, 'blk, 'val> + 'ast,
    {
        indices
            .into_iter()
            .map(|e| {
                let val = e.gen_llzk_in_block(codegen, self, info)?;
                self.cast_to_index(codegen, location, val)
            })
            .collect()
    }

    /// Generate LLZK code in the current function for a circom prefix operation.
    pub fn gen_prefix_op(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        meta: &Meta,
        op: &ExpressionPrefixOpcode,
        rhs: Value<'ctx, 'val>,
    ) -> Result<Value<'ctx, 'val>> {
        let mut get_negative_idx = || {
            let zero = self.append_op_unnamed_result(index::constant(
                codegen.context,
                IntegerAttribute::new(rhs.r#type(), 0),
                codegen.location_from_meta(meta),
            ))?;
            self.append_op_unnamed_result(index::sub(zero, rhs, codegen.location_from_meta(meta)))
        };
        let loc = codegen.location_from_meta(meta);
        match op {
            ExpressionPrefixOpcode::Sub => {
                // For index negation, we need to subtract from zero.
                if shared::is_index(rhs.r#type()) {
                    return get_negative_idx();
                }
                // Otherwise, cast to felt and use felt negation.
                let rhs_felt = self.cast_to_felt_if_needed(codegen, loc, rhs)?;
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let op = felt::neg(&builder, loc, rhs_felt)?;
                self.append_op_ref_unnamed_result(op)
            }
            ExpressionPrefixOpcode::BoolNot => {
                let rhs_bool = self.cast_to_bool_if_needed(codegen, loc, rhs)?;
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let op = bool::not(&builder, loc, rhs_bool)?;
                self.append_op_ref_unnamed_result(op)
            }
            ExpressionPrefixOpcode::Complement => {
                // For index negation, we need to subtract one from the negative
                // value (for the identity that `~x == -x - 1`).
                if shared::is_index(rhs.r#type()) {
                    let negative_idx = get_negative_idx()?;
                    let one = self.append_op_unnamed_result(index::constant(
                        codegen.context,
                        IntegerAttribute::new(rhs.r#type(), 1),
                        loc,
                    ))?;
                    return self.append_op_unnamed_result(index::sub(negative_idx, one, loc));
                }
                // Otherwise, cast to felt and use felt bitwise NOT.
                let rhs_felt = self.cast_to_felt_if_needed(codegen, loc, rhs)?;
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let op = felt::bit_not(&builder, loc, rhs_felt)?;
                self.append_op_ref_unnamed_result(op)
            }
        }
    }

    /// If both operands have types that match the respective filter predicates, generate the
    /// operation using the provided generator function and return the result, otherwise None.
    #[inline]
    fn gen_infix_op_if_types_are(
        &mut self,
        lhs_type_filter: impl FnOnce(Type) -> bool,
        rhs_type_filter: impl FnOnce(Type) -> bool,
        lhs: Value<'ctx, 'val>,
        rhs: Value<'ctx, 'val>,
        op_gen_fn: impl FnOnce(&mut Self) -> Result<Value<'ctx, 'val>>,
    ) -> Result<Option<Value<'ctx, 'val>>> {
        if lhs_type_filter(lhs.r#type()) && rhs_type_filter(rhs.r#type()) {
            op_gen_fn(self).map(Option::Some)
        } else {
            Ok(None)
        }
    }

    /// Generate LLZK code in the current function for an infix operation.
    pub fn gen_infix_op(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        meta: &Meta,
        op: &ExpressionInfixOpcode,
        lhs: Value<'ctx, 'val>,
        rhs: Value<'ctx, 'val>,
    ) -> Result<Value<'ctx, 'val>> {
        // Macro to handle the common pattern for type checks for op selection.
        macro_rules! try_callback_for_type {
            ($type_check:path, $cb:expr) => {{
                if let Some(result) =
                    self.gen_infix_op_if_types_are($type_check, $type_check, lhs, rhs, $cb)?
                {
                    return Ok(result);
                }
            }};
        }

        macro_rules! generic_op_callback {
            ($op_path:path) => {{
                |block_gen: &mut Self| {
                    let loc = codegen.location_from_meta(meta);
                    let builder = block_gen.builder_at_current_insertion_point(codegen.context);
                    let op = $op_path(&builder, loc, lhs, rhs)?;
                    block_gen.append_op_ref_unnamed_result(op)
                }
            }};
        }

        macro_rules! try_felt_op {
            ($op_path:path) => {{
                try_callback_for_type!(is_felt_type, generic_op_callback!($op_path));
            }};
        }

        macro_rules! try_bool_op {
            ($op_path:path) => {{
                let loc = codegen.location_from_meta(meta);
                let lhs = self.cast_to_bool_if_needed(codegen, loc, lhs)?;
                let rhs = self.cast_to_bool_if_needed(codegen, loc, rhs)?;
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let op = $op_path(&builder, loc, lhs, rhs)?;
                return self.append_op_ref_unnamed_result(op);
            }};
        }

        // If both sides can be converted to `felt` type via `unifiable_cast`, do so and then
        // generate the op. This should only be used as a last resort after more specific type
        // checks and conversions because it will generate what's described or return an `Err`.
        macro_rules! try_unifiable_felt_op {
            ($op_path:path) => {{
                let loc = codegen.location_from_meta(meta);
                let felt_ty = codegen.felt_type().into();
                let lhs = self.unifiable_cast(codegen, loc, lhs, felt_ty)?;
                let rhs = self.unifiable_cast(codegen, loc, rhs, felt_ty)?;
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let op = $op_path(&builder, loc, lhs, rhs)?;
                return self.append_op_ref_unnamed_result(op);
            }};
        }

        macro_rules! try_index_op {
            ($op_path:path) => {{
                try_callback_for_type!(shared::is_index, |block_gen: &mut Self| {
                    let loc = codegen.location_from_meta(meta);
                    block_gen.append_op_unnamed_result($op_path(lhs, rhs, loc))
                });
            }};
        }

        macro_rules! try_math_op {
            ($op_path:path) => {{
                try_callback_for_type!(shared::is_index, |block_gen: &mut Self| {
                    let loc = codegen.location_from_meta(meta);
                    block_gen.append_op_unnamed_result(Operation::from($op_path(
                        codegen.context,
                        lhs,
                        rhs,
                        loc,
                    )))
                });
            }};
        }

        // Macro to handle the common pattern for felt and index type checks.
        // For index operations that use `felt::` module and simple index operations.
        macro_rules! try_felt_or_index_op {
            ($felt_op:path, $index_op:path) => {{
                try_felt_op!($felt_op);
                try_index_op!($index_op);
                try_unifiable_felt_op!($felt_op);
            }};
        }

        macro_rules! try_felt_or_math_op {
            ($felt_op:path, $math_op:path) => {{
                try_felt_op!($felt_op);
                try_math_op!($math_op);
                try_unifiable_felt_op!($felt_op);
            }};
        }

        // Native indices keep their index predicates. Unify field operands before applying
        // Circom's ordering so that type variables follow the same path as known felts.
        macro_rules! try_bool_cmp_op {
            ($bool_op:path, $cmp:ident) => {{
                let loc = codegen.location_from_meta(meta);
                if is_index(lhs.r#type()) && is_index(rhs.r#type()) {
                    return self.append_op_unnamed_result(index::cmp(
                        codegen.context,
                        arith::CmpiPredicate::$cmp,
                        lhs,
                        rhs,
                        loc,
                    ));
                }

                let felt_ty = codegen.felt_type().into();
                let lhs = self.unifiable_cast(codegen, loc, lhs, felt_ty)?;
                let rhs = self.unifiable_cast(codegen, loc, rhs, felt_ty)?;
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let (lhs, rhs) = match op {
                    ExpressionInfixOpcode::Eq | ExpressionInfixOpcode::NotEq => (lhs, rhs),
                    _ => {
                        // Circom's val() orders residues starting at floor(p / 2) + 1.
                        // Subtracting that residue modulo p maps the smallest signed value
                        // to zero and preserves the entire order for LLZK's unsigned cmp.
                        let start = BigInt::from(codegen.prime() >> 1) + 1;
                        let start = single_result_as_value(
                            codegen.new_felt_const_op(&builder, &start, loc)?,
                        )?;
                        let shift = |v| single_result_as_value(felt::sub(&builder, loc, v, start)?);
                        (shift(lhs)?, shift(rhs)?)
                    }
                };
                return self.append_op_ref_unnamed_result($bool_op(&builder, loc, lhs, rhs)?);
            }};
        }

        match op {
            ExpressionInfixOpcode::Add => {
                try_felt_or_index_op!(felt::add, index::add);
            }
            ExpressionInfixOpcode::Sub => {
                try_felt_or_index_op!(felt::sub, index::sub);
            }
            ExpressionInfixOpcode::Mul => {
                try_felt_or_index_op!(felt::mul, index::mul);
            }
            ExpressionInfixOpcode::Div => {
                try_felt_or_index_op!(felt::div, index::divu);
            }
            ExpressionInfixOpcode::IntDiv => {
                try_felt_or_index_op!(felt::uintdiv, index::divu);
            }
            ExpressionInfixOpcode::Mod => {
                try_felt_or_index_op!(felt::umod, index::remu);
            }
            ExpressionInfixOpcode::Pow => {
                try_felt_or_math_op!(felt::pow, math::ipowi);
            }
            ExpressionInfixOpcode::ShiftL => {
                try_felt_or_index_op!(felt::shl, index::shl);
            }
            ExpressionInfixOpcode::ShiftR => {
                try_felt_or_index_op!(felt::shr, index::shru);
            }
            ExpressionInfixOpcode::LesserEq => {
                try_bool_cmp_op!(bool::le, Ule);
            }
            ExpressionInfixOpcode::GreaterEq => {
                try_bool_cmp_op!(bool::ge, Uge);
            }
            ExpressionInfixOpcode::Lesser => {
                try_bool_cmp_op!(bool::lt, Ult);
            }
            ExpressionInfixOpcode::Greater => {
                try_bool_cmp_op!(bool::gt, Ugt);
            }
            ExpressionInfixOpcode::Eq => {
                try_bool_cmp_op!(bool::eq, Eq);
            }
            ExpressionInfixOpcode::NotEq => {
                try_bool_cmp_op!(bool::ne, Ne);
            }
            ExpressionInfixOpcode::BoolOr => {
                try_bool_op!(bool::or);
            }
            ExpressionInfixOpcode::BoolAnd => {
                try_bool_op!(bool::and);
            }
            ExpressionInfixOpcode::BitOr => {
                try_felt_or_index_op!(felt::bit_or, index::or);
            }
            ExpressionInfixOpcode::BitAnd => {
                try_felt_or_index_op!(felt::bit_and, index::and);
            }
            ExpressionInfixOpcode::BitXor => {
                try_felt_or_index_op!(felt::bit_xor, index::xor);
            }
        }
    }

    /// Create a new `scf.yield` op, in the given block, that yields multiple values with associated
    /// variable names. Create an [Attribute] containing comma-separated list of `value_names`
    /// and attach it to the `scf.yield` op using the [OPERAND_VAL_NAMES] attribute key.
    fn append_multi_operand_yield_to_block(
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        block: BlockRef<'ctx, 'val>,
        values: &[Value<'ctx, 'val>],
        value_names: &[String],
        location: Location<'ctx>,
    ) -> Result<()> {
        assert_eq!(values.len(), value_names.len(), "requires one name per value");
        let mut op = scf::r#yield(values, location);
        op.set_attribute(OPERAND_VAL_NAMES, codegen.list_to_attribute(value_names));
        no_results(block.append_operation(op))
    }

    /// For a pair of values yielded from the `then` and `else` regions of an `scf.if`,
    /// determine the canonical yield type. If the types already agree, that type is returned
    /// unchanged. Otherwise the non-tvar type is selected (falling back to `then_value`'s type
    /// when both are tvars), and a `poly.unifiable_cast` is inserted before the `scf.yield`
    /// terminator in whichever region produces the wrong type.
    fn unify_scf_branch_types(
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        then_region: &Region<'ctx>,
        then_value: Value<'ctx, 'val>,
        else_region: &Region<'ctx>,
        else_value: Value<'ctx, 'val>,
    ) -> Result<Type<'ctx>> {
        let then_ty = then_value.r#type();
        let else_ty = else_value.r#type();
        if then_ty == else_ty {
            return Ok(then_ty);
        }

        if is_type_variable(else_ty) {
            Self::insert_cast_before_yield(codegen, else_region, location, else_value, then_ty)
                .map(|_| then_ty)
        } else {
            Self::insert_cast_before_yield(codegen, then_region, location, then_value, else_ty)
                .map(|_| else_ty)
        }
        .inspect_err(|_| {
            if codegen.config.verbose {
                println!("Current module state:");
                codegen.dump_module();
                println!("\nPending 'then' region:");
                print_region(then_region);
                println!("\nPending 'else' region:");
                print_region(else_region);
            }
        })
    }

    /// If the type of `value` is not equal to `target_ty`, insert a `poly.unifiable_cast` of
    /// `value` to `target_ty` immediately before the single `scf.yield` terminator of
    /// `region`'s first block, and replace the yield's use of `value` with the cast result.
    fn insert_cast_before_yield(
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        region: &Region<'ctx>,
        location: Location<'ctx>,
        value: Value<'ctx, 'val>,
        target_ty: Type<'ctx>,
    ) -> Result<()> {
        let current_type = value.r#type();
        ensure!(
            types_unify(current_type, target_ty),
            "scf.if branch value type '{}' does not unify with expected type '{}'",
            current_type,
            target_ty
        );
        if current_type != target_ty {
            let block = region.first_block().expect("region has a block");
            ensure!(block.next_in_region().is_none(), "region has more than one block");
            let terminator = block.terminator().expect("block has a terminator");
            let builder = OpBuilder::new(codegen.context, EntryPoint::Before(terminator));
            let new_cast = poly::unifiable_cast(&builder, location, value, target_ty);
            block
                .terminator_mut()
                .expect("block has a terminator")
                .replace_uses_of_with(value, Value::from(new_cast.result(0)?));
        }
        Ok(())
    }

    /// Append an `scf.if` op using pre-generated branch regions that each yield one value.
    /// Asserts both yielded values have the same type, emits the `scf.if`, and casts the
    /// result to `expected_result_type` when provided and legal. Otherwise, returns Err.
    pub fn gen_safe_scf_if(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        condition: Value<'ctx, 'val>,
        (then_region, then_value): (Region<'ctx>, Value<'ctx, 'val>),
        (else_region, else_value): (Region<'ctx>, Value<'ctx, 'val>),
        expected_result_type: Option<Type<'ctx>>,
    ) -> Result<Value<'ctx, 'val>> {
        let yield_type = Self::unify_scf_branch_types(
            codegen,
            location,
            &then_region,
            then_value,
            &else_region,
            else_value,
        )?;
        let if_op_result = self.append_op_unnamed_result(scf::r#if(
            condition,
            &[yield_type],
            then_region,
            else_region,
            location,
        ));

        // If the yielded type does not match the expected result type see if unifiable cast helps.
        if let Some(expect) = expected_result_type {
            return self.cast_to_expected_type_if_needed(codegen, location, if_op_result?, expect);
        }
        if_op_result
    }

    /// Append an `scf.if` op using pre-generated branch regions that each yield N values.
    /// Asserts corresponding yielded values have the same type, emits the `scf.if`, and casts the
    /// results to `expected_result_types` when provided and legal. Otherwise, returns Err.
    ///
    /// Each [Region] is assumed to contain a single block with an `scf.yield` terminator. If
    /// `then_values` or `else_values` is None, the Values are retrieved from the block terminator.
    pub fn gen_safe_scf_if_multi(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        condition: Value<'ctx, 'val>,
        then_region: Region<'ctx>,
        then_values: Option<&[Value<'ctx, 'val>]>,
        else_region: Region<'ctx>,
        else_values: Option<&[Value<'ctx, 'val>]>,
        expected_result_types: Option<&[Type<'ctx>]>,
    ) -> Result<Vec<Value<'ctx, 'val>>> {
        let yielded_values_from_region =
            |region: &Region<'ctx>, branch_name: &str| -> Result<Vec<Value<'ctx, 'val>>> {
                let block = region
                    .first_block()
                    .with_context(|| format!("scf.if {branch_name} region has no block"))?;
                let terminator = block
                    .terminator()
                    .with_context(|| format!("scf.if {branch_name} region has no terminator"))?;
                ensure!(
                    scf::is_yield_op(&terminator),
                    "scf.if {branch_name} block has terminator other than scf.yield"
                );
                Ok(terminator.operands().collect())
            };

        let then_values = match then_values {
            Some(values) => values.to_vec(),
            None => yielded_values_from_region(&then_region, "then")?,
        };
        let else_values = match else_values {
            Some(values) => values.to_vec(),
            None => yielded_values_from_region(&else_region, "else")?,
        };

        ensure!(
            then_values.len() == else_values.len(),
            "branches of scf.if must yield the same number of values"
        );

        if let Some(expected) = expected_result_types {
            ensure!(
                then_values.len() == expected.len(),
                "scf.if expected result types must match the number of yielded values"
            );
        }

        let yield_types = zip(then_values, else_values)
            .map(|(then_value, else_value)| {
                Self::unify_scf_branch_types(
                    codegen,
                    location,
                    &then_region,
                    then_value,
                    &else_region,
                    else_value,
                )
            })
            .collect::<Result<Vec<_>>>()?;

        let scf_if_op =
            self.append_op(scf::r#if(condition, &yield_types, then_region, else_region, location));
        let results = scf_if_op.results().map(Value::from).collect::<Vec<_>>();

        match expected_result_types {
            Some(expected) => zip(results, expected)
                .map(|(result, expected)| {
                    self.cast_to_expected_type_if_needed(codegen, location, result, *expected)
                })
                .collect(),
            None => Ok(results),
        }
    }

    /// Generate an `scf.if` op based on the given [NestedBlockInfo] for each branch and update the
    /// block context with the results of the `scf.if` op mapped to the given names.
    pub fn gen_scf_if_with_var_overwrites(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        condition: Value<'ctx, 'val>,
        mut then_info: NestedBlockInfo<'ctx, 'blk, 'val>,
        else_info: NestedBlockInfo<'ctx, 'blk, 'val>,
    ) -> Result<()> {
        // Ensure both blocks will yield the same set of variables.
        then_info.add_missing_values(&else_info, self)?;

        // Split `then_block_info.var_overwrites` into ordered lists of names and values. The
        // ordering of names here defines the ordering of results from the `scf.if` op and
        // thus the ordering of operands to `scf.yield` ops in both branches.
        let mut overwrites_sorted: Vec<_> = then_info.var_overwrites.into_iter().collect();
        if codegen.config.stabilize {
            // Sort by circom variable names to ensure a stable order.
            overwrites_sorted.sort_by(|(name_a, _), (name_b, _)| name_a.cmp(name_b));
        }
        let (overwrite_names, then_values): (Vec<_>, Vec<_>) =
            overwrites_sorted.into_iter().unzip();

        // Create list of values to yield from the `else` block in the same order
        // as `overwrite_names`, again using current-scope values for missing keys.
        let else_values = overwrite_names
            .iter()
            .map(|name| {
                else_info
                    .var_overwrites
                    .get(name)
                    .map_or_else(|| self.block_ctx.get_named_value(name).cloned(), |v| Ok(*v))
            })
            .collect::<Result<Vec<_>>>()?;

        // Insert `scf.yield` at the end of each block.
        Self::append_multi_operand_yield_to_block(
            codegen,
            then_info.block,
            &then_values,
            &overwrite_names,
            location,
        )?;
        Self::append_multi_operand_yield_to_block(
            codegen,
            else_info.block,
            &else_values,
            &overwrite_names,
            location,
        )?;

        // Use `overwrite_names` and the current block context to get the types of
        // the named values to define the result types of the `scf.if` op.
        let result_types = overwrite_names
            .iter()
            .map(|name| {
                self.block_ctx
                    .get_named_value(name)
                    .inspect_err(|e| eprintln!("\nERROR: {e:?}"))
                    .map(|v| v.r#type())
            })
            .collect::<Result<Vec<_>>>()?;

        // Cast condition value to bool type if needed.
        let condition = self.cast_to_bool_if_needed(codegen, location, condition)?;
        // Generate the `scf.if` op for the circom `IfThenElse` statement.
        let scf_if_results = self.gen_safe_scf_if_multi(
            codegen,
            location,
            condition,
            then_info.region,
            Some(&then_values),
            else_info.region,
            Some(&else_values),
            Some(&result_types),
        )?;

        // Update the current block context with results from the `scf.if` op.
        overwrite_names
            .into_iter()
            .zip(scf_if_results)
            .try_for_each(|(name, result)| self.block_ctx.set_named_value(name, result))?;
        Ok(())
    }

    /// Generate one region for either the then-arm or else-arm of a simple scf.if operation.
    /// The `value_gen` function is called to generate the value to be yielded from the arm.
    pub fn gen_scf_if_arm_no_var_overwrites<F, Y>(
        &mut self,
        context: &'ctx LlzkContext,
        location: Location<'ctx>,
        value_gen: F,
    ) -> Result<(Region<'ctx>, Y)>
    where
        F: FnOnce(&mut Self) -> Result<Y>,
        Y: ScfYieldable<'ctx, 'val>,
    {
        let (region, block) = new_region_and_block(&[]);
        self.block_ctx.push(block);
        let arm_val = value_gen(self)?;
        let overwrites = self.block_ctx.pop(context)?;
        assert!(overwrites.is_empty(), "expected no variable overwrites");
        let yield_vals = arm_val.to_yield_values();
        no_results(block.append_operation(scf::r#yield(yield_vals.as_ref(), location)))?;
        Ok((region, arm_val))
    }

    /// Generate a simple scf.if operation that yields the given `then_value` or `else_value`
    /// depending on the `condition` value. Unlike [Self::gen_scf_if_with_var_overwrites], this
    /// assumes that the branches do not modify the current block context and only produce values.
    pub fn gen_scf_if_no_var_overwrites<F1, F2>(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        condition: Value<'ctx, 'val>,
        then_value_gen: F1,
        else_value_gen: F2,
    ) -> Result<Value<'ctx, 'val>>
    where
        F1: FnOnce(&mut Self) -> Result<Value<'ctx, 'val>>,
        F2: FnOnce(&mut Self) -> Result<Value<'ctx, 'val>>,
    {
        let then_info =
            self.gen_scf_if_arm_no_var_overwrites(codegen.context, location, then_value_gen)?;
        let else_info =
            self.gen_scf_if_arm_no_var_overwrites(codegen.context, location, else_value_gen)?;
        self.gen_safe_scf_if(codegen, location, condition, then_info, else_info, None)
    }

    /// Generate a simple `scf.for` op that doesn't need to override variables
    /// in the block context.
    /// The body function (`body_fn`) accepts a `BlockRef` with a single argument representing
    /// the for-loop induction variable and is used to fill in the `scf.for` op.
    pub fn gen_simple_scf_for(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        start: Value<'ctx, 'val>,
        step: Value<'ctx, 'val>,
        end: Value<'ctx, 'val>,
        body_fn: impl FnOnce(BlockRef<'ctx, '_>) -> Result<()>,
    ) -> Result<()> {
        let block_arg = (codegen.index_type(), location);
        let (region, block) = new_region_and_block(&[block_arg]);
        body_fn(block)?;
        let scf_op = scf::r#for(start, end, step, region, location);
        self.append_op_no_result(scf_op)
    }

    /// Generate a simple `scf.for` op with normalized start=0 and step=1.
    #[inline]
    pub fn gen_normalized_scf_for(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        end: Value<'ctx, 'val>,
        body_fn: impl FnOnce(BlockRef<'ctx, '_>) -> Result<()>,
    ) -> Result<()> {
        let start = self.append_op_unnamed_result(codegen.new_index_const_op(0, location))?;
        let step = self.append_op_unnamed_result(codegen.new_index_const_op(1, location))?;
        self.gen_simple_scf_for(codegen, location, start, step, end, body_fn)
    }

    /// Decrease a subcomponent's counter by the flattened size of the assigned destination.
    ///
    /// Returns a [`Value`] with the updated counter.
    pub fn gen_subcmp_decrease_counter(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        subcmp_memory: Value<'ctx, 'val>,
        amount: TypeSizeExpr<'ctx>,
    ) -> Result<Value<'ctx, 'val>> {
        let builder = self.builder_at_current_insertion_point(codegen.context);
        let counter = self.append_op_ref_unnamed_result(codegen.new_pod_read_op(
            &builder,
            subcmp_memory,
            COUNT,
            location,
        )?)?;
        let amount = amount.to_index_value(codegen, self, location, None)?;
        let counter = self.append_op_unnamed_result(arith::subi(counter, amount, location))?;
        let builder = self.builder_at_current_insertion_point(codegen.context);
        self.append_op_ref_no_result(codegen.new_pod_write_op(
            &builder,
            location,
            subcmp_memory,
            COUNT,
            counter,
        ))?;
        Ok(counter)
    }

    /// Decomposes the given value of [`PodType`] into a sequence of values in declaration order.
    pub fn gen_decompose_pod(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        pod: Value<'ctx, 'val>,
        location: Location<'ctx>,
    ) -> Result<Vec<Value<'ctx, 'val>>> {
        let builder = self.builder_at_current_insertion_point(codegen.context);
        PodType::try_from(pod.r#type())?
            .records()
            .into_iter()
            .map(|record| {
                let read = pod::read(
                    &builder,
                    location,
                    pod,
                    record.name().as_string_ref().as_str()?,
                    record.r#type(),
                );
                self.append_op_ref_unnamed_result(read)
            })
            .collect()
    }

    /// Generates `pod.read` instructions for the template parameters that are required for
    /// instantiating a struct type in its `compute` function.
    ///
    /// At the step where we create the params pod we don't have that
    /// information so we conservatively put all parameters in the pod. Hence the need for
    /// filtering what template parameters are actually required by the call.
    ///
    /// For example, consider a subcomponent of type `A(X, Y)`, with instances `A(1, N)` and
    /// `A(1, M)`. The type eraser will create the caller struct member with type `A(1, ?)` since
    /// `1` is common across all instances. This means that the call to `compute` only expects
    /// one affine map operand for the second parameter.
    fn read_required_params(
        &mut self,
        struct_type: StructType<'ctx>,
        params_value: Value<'ctx, '_>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
    ) -> Result<Vec<OwningValueRange<'ctx, '_>>> {
        let params = PodType::try_from(params_value.r#type())?.records();
        params_requiring_map_operands(struct_type)
            .into_iter()
            .map(|idx| {
                let record_name = params[idx].name();
                let record_name = record_name.as_string_ref();
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let value = self.append_op_ref_unnamed_result(codegen.new_pod_read_op(
                    &builder,
                    params_value,
                    record_name.as_str()?,
                    location,
                )?)?;
                let value = self.cast_to_index_if_needed(codegen, location, value)?;

                Ok(OwningValueRange::from([value].as_slice()))
            })
            .collect()
    }

    /// Generates a call to `@compute` for the given struct type.
    ///
    /// The arguments for the call are given as a value of [`PodType`] representing the inputs of
    /// the subcomponent.
    pub fn gen_compute_call(
        &mut self,
        struct_type: StructType<'ctx>,
        inputs: Value<'ctx, 'val>,
        params: Value<'ctx, 'val>,
        location: Location<'ctx>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    ) -> Result<Value<'ctx, 'val>> {
        let input_values = self.gen_decompose_pod(codegen, inputs, location)?;
        let func_name = append_tail(&struct_type.name(), FUNC_NAME_COMPUTE.as_ref());
        let params = self.read_required_params(struct_type, params, codegen, location)?;
        let mut map_operands = MapOperandsBuilder::new();
        fill_map_operands_for_subcmp_call(&params, &mut map_operands)?;
        let builder = self.builder_at_current_insertion_point(codegen.context);
        let call = function::call_with_map_operands(
            &builder,
            location,
            func_name,
            &input_values,
            &[struct_type],
            map_operands,
        )?;
        self.append_op_ref_unnamed_result(call)
    }

    /// Generates a call to `@constrain` for the given struct type.
    ///
    /// The arguments for the call are given as a value of [`PodType`] representing the inputs of
    /// the subcomponent.
    pub fn gen_constrain_call(
        &mut self,
        subcmp: Value<'ctx, 'val>,
        inputs: Value<'ctx, 'val>,
        location: Location<'ctx>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    ) -> Result<()> {
        let mut call_args = vec![subcmp];
        call_args.extend(self.gen_decompose_pod(codegen, inputs, location)?);
        let func_name = append_tail(
            &StructType::try_from(subcmp.r#type())?.name(),
            FUNC_NAME_CONSTRAIN.as_ref(),
        );
        let return_types: [Type; 0] = [];
        let builder = self.builder_at_current_insertion_point(codegen.context);
        let call = function::call(&builder, location, func_name, &call_args, &return_types)?;
        self.append_op_ref_no_result(call)
    }

    /// Convert a dimension [Attribute] from an [ArrayType] into a [`Value`] of index type,
    /// generating the necessary IR if the attribute is a symbol reference to a struct param.
    pub fn array_dim_attr_to_idx_val(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        dim: Attribute<'ctx>,
    ) -> Result<Value<'ctx, 'val>> {
        if IntegerAttribute::try_from(dim).is_ok() {
            if !dim.r#type().is_index() {
                anyhow::bail!(
                    "expected index type for array dimension attribute, got '{}'",
                    dim.r#type()
                );
            }
            return self.append_op_unnamed_result(arith::constant(codegen.context, dim, location));
        }
        if let Ok(sym_ref) = FlatSymbolRefAttribute::try_from(dim) {
            let sym_name = sym_ref.value();
            let value =
                self.read_poly_template_binding(codegen, location, sym_name, codegen.index_type())?;
            return self.cast_to_index_if_needed(codegen, location, value);
        }
        unreachable!("Unhandled attribute in array dimensions {}", dim)
    }

    /// Creates a loop nest from a list of array dimension attributes.
    ///
    /// The body of the inner-most loop is defined by the given closure, which accepts a list of
    /// values representing the current value of each loop's induction variable.
    pub fn gen_loop_nest_from_attrs(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        dims: &[Attribute<'ctx>],
        body: impl FnOnce(&mut Self, &[Value<'ctx, 'val>]) -> Result<()>,
    ) -> Result<()>
    where
        'val: 'blk,
    {
        // Create values from the dimensions
        let dim_values = dims
            .iter()
            .map(|dim| self.array_dim_attr_to_idx_val(codegen, location, *dim))
            .collect::<Result<Vec<_>>>()?;

        self.gen_loop_nest(codegen, location, &dim_values, body)
    }

    /// Creates a loop nest from a list of array dimension values.
    ///
    /// The body of the inner-most loop is defined by the given closure, which accepts a list of
    /// values representing the current value of each loop's induction variable.
    pub fn gen_loop_nest(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        dim_values: &[Value<'ctx, 'val>],
        body: impl FnOnce(&mut Self, &[Value<'ctx, 'val>]) -> Result<()>,
    ) -> Result<()>
    where
        'val: 'blk,
    {
        let zero = self.append_op_unnamed_result(codegen.new_index_const_op(0, location))?;
        let one = self.append_op_unnamed_result(codegen.new_index_const_op(1, location))?;

        let loop_block_args = [(codegen.index_type(), location)];
        let top_block = *self.block_ctx.top_block();
        let mut loop_vars: Vec<Value> = vec![];
        // Create the loop nest
        let mut block: Option<BlockRef<'_, '_>> = None;
        for dim in dim_values {
            let op =
                scf::r#for(zero, *dim, one, new_region_and_block(&loop_block_args).0, location);
            let loop_op = match &block {
                Some(block_ref) => block_ref.append_operation(op),
                None => self.append_op(op),
            };
            block = Some(
                loop_op
                    .region(0)?
                    .first_block()
                    .ok_or_else(|| anyhow::anyhow!("region is missing first block"))?,
            );
            // Accumulate the induction variables for later giving all of them to the callback.
            loop_vars.push(block.unwrap().argument(0)?.into());
        }

        // Unwrap the block after creating the loop nest.
        let mut block = block.ok_or_else(|| anyhow::anyhow!("no loops created"))?;
        // Push the block of the inner-most loop s.t. the user can use `self` and ops will get added
        // to the right block.
        self.block_ctx.push(block);
        body(self, &loop_vars)?;
        self.block_ctx.pop(codegen.context)?;

        // Traverse the stack of blocks until we reach the block where we inserted the whole nest.
        // For each block traversed this way add the scf terminator op.
        while block != top_block {
            block.append_operation(scf::r#yield(&[], location));
            block = block
                .parent_operation()
                .and_then(|op| op.block())
                .ok_or_else(|| anyhow::anyhow!("detached block while creating loop nest"))?;
        }

        Ok(())
    }

    /// Implementation for [Expression::UniformArray] after conversion of dimension
    /// expression. Useful because dimension generation differs between function
    /// and template contexts due to template parameters, but the actual array generation
    /// is otherwise the same.
    pub fn generate_uniform_array(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        value: Value<'ctx, 'val>,
        dimension: &ArrayDimension<'ctx, 'val>,
    ) -> Result<Value<'ctx, 'val>> {
        // Ensure all symbols are of index type
        let dimension = &self.transform_symbols_to_index(codegen, location, dimension)?;
        let const_dim = IntegerAttribute::try_from(dimension);
        if let Ok(subarr_ty) = ArrayType::try_from(value.r#type()) {
            let arr_ty = dimension.new_array_type(&subarr_ty.into());
            let mut dim_operands_sto = vec![];
            // The array.new constructor doesn't accept arrays as initializer values,
            // so we instead create the array empty and use array.insert to insert values.
            let ctor = if let Some(dim_operands) = dimension.value_range()? {
                dim_operands_sto.push(dim_operands);
                ArrayCtor::MapDimSlice(&dim_operands_sto, &[i32::try_from(dim_operands.len())?])
            } else {
                ArrayCtor::Empty
            };
            let builder = self.builder_at_current_insertion_point(codegen.context);
            let new_arr = self.append_op_ref_unnamed_result(
                codegen.new_array_new_op(&builder, location, arr_ty, ctor),
            )?;
            if let Ok(const_dim) = const_dim {
                for idx in 0..const_dim.value() {
                    let idx_val =
                        self.append_op_unnamed_result(codegen.new_index_const_op(idx, location))?;
                    let builder = self.builder_at_current_insertion_point(codegen.context);
                    let insert = array::insert(&builder, location, new_arr, &[idx_val], value);
                    self.append_op_ref_no_result(insert)?;
                }
            } else {
                let dim = self.append_op_unnamed_result(codegen.new_index_const_op(0, location))?;
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let len = array::len(&builder, location, new_arr, dim);
                let array_len = self.append_op_ref_unnamed_result(len)?;
                self.gen_normalized_scf_for(codegen, location, array_len, |b| {
                    let induction_var = b.argument(0)?;
                    let builder = OpBuilder::at_block_end(codegen.context, b);
                    array::insert(&builder, location, new_arr, &[induction_var.into()], value);
                    b.append_operation(scf::r#yield(&[], location));
                    Ok(())
                })?;
            };
            // Output value is still the newly created array
            Ok(new_arr)
        } else {
            let arr_ty = dimension.new_array_type(&value.r#type());
            if let Ok(const_dim) = const_dim {
                let values = vec![value; usize::try_from(const_dim.value())?];
                let builder = self.builder_at_current_insertion_point(codegen.context);
                self.append_op_ref_unnamed_result(codegen.new_array_new_op(
                    &builder,
                    location,
                    arr_ty,
                    ArrayCtor::Values(&values),
                ))
            } else {
                let mut v_sto = vec![];
                let ctor = if let Ok(Some(v)) = dimension.value_range() {
                    v_sto.push(v);

                    ArrayCtor::MapDimSlice(&v_sto, &[i32::try_from(v.len())?])
                } else {
                    ArrayCtor::Empty
                };
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let array_ref = self.append_op_ref_unnamed_result(
                    codegen.new_array_new_op(&builder, location, arr_ty, ctor),
                )?;
                let dim = self.append_op_unnamed_result(codegen.new_index_const_op(0, location))?;
                let builder = self.builder_at_current_insertion_point(codegen.context);
                let len = array::len(&builder, location, array_ref, dim);
                let array_len = self.append_op_ref_unnamed_result(len)?;
                self.gen_normalized_scf_for(codegen, location, array_len, |b| {
                    let induction_var = b.argument(0)?;
                    let builder = OpBuilder::at_block_end(codegen.context, b);
                    array::write(&builder, location, array_ref, &[induction_var.into()], value);
                    b.append_operation(scf::r#yield(&[], location));
                    Ok(())
                })?;
                Ok(array_ref)
            }
        }
    }

    /// Create or reuse an immutable global array constant and read it into the current block.
    pub fn append_array_const_global_read(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        dimensions: &[usize],
        values: &[BigInt],
    ) -> Result<Value<'ctx, 'val>> {
        let (global_name, array_type) =
            codegen.get_or_create_array_const_global(location, dimensions, values)?;
        let builder = self.builder_at_current_insertion_point(codegen.context);
        self.append_op_ref_unnamed_result(global::read(
            &builder,
            location,
            codegen.global_symbol_ref(&global_name),
            true,
            array_type,
        ))
    }

    /// Generate an `scf.while` op based on the given [NestedBlockInfo] and update the
    /// block context with the results of the `scf.while` op mapped to the given names.
    pub fn gen_scf_while(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        condition: Value<'ctx, 'val>,
        loop_cond_info: NestedBlockInfo<'ctx, 'blk, 'val>,
        loop_body_info: NestedBlockInfo<'ctx, 'blk, 'val>,
        loop_bounds: Option<LoopBoundsAttribute<'ctx>>,
    ) -> Result<bool> {
        // ASSERT: loop condition was a single Expression so there are no variable overwrites.
        assert!(loop_cond_info.var_overwrites.is_empty());

        // Split `loop_body_info.var_overwrites` into ordered lists of names and values. The
        // ordering of names here defines the ordering of the loop-carried variables for the
        // `scf.while` op and thus the ordering of operands for `scf.yield` and `scf.condition`.
        let mut overwrites_sorted: Vec<_> = loop_body_info.var_overwrites.into_iter().collect();
        if codegen.config.stabilize {
            // Sort by circom variable names to ensure a stable order.
            overwrites_sorted.sort_by(|(name_a, _), (name_b, _)| name_a.cmp(name_b));
        }
        let (loop_carried_var_names, body_yield_values): (Vec<_>, Vec<_>) =
            overwrites_sorted.into_iter().unzip();

        // Pre-compute loop_carried_types from the current block context. This must be done
        // before appending the yield so we can detect and fix type mismatches (e.g., a body
        // yield value has type `T_arg0` but the loop-carried type is `T_return`).
        let loop_carried_types: Vec<_> = loop_carried_var_names
            .iter()
            .map(|name| Ok(self.block_ctx.get_named_value(name)?.r#type()))
            .collect::<Result<_>>()?;

        // Append the loop body block with an `scf.yield`
        Self::append_multi_operand_yield_to_block(
            codegen,
            loop_body_info.block,
            &body_yield_values,
            &loop_carried_var_names,
            location,
        )?;

        // Fix any type mismatches in the loop body yield: if a yield value's type differs from
        // the expected loop-carried type but the types are unifiable (e.g., two distinct
        // `poly.tvar` types), insert a `poly.unifiable_cast` before the yield terminator to
        // bridge them. This can arise when an early return inside a loop yields the function
        // parameter value (type `T_arg0`) into a slot whose loop-carried type is `T_return`.
        {
            let terminator = loop_body_info.block.terminator().expect("yield was just appended");
            for (val, expected_ty) in
                body_yield_values.iter().copied().zip(loop_carried_types.iter().copied())
            {
                if val.r#type() != expected_ty && types_unify(val.r#type(), expected_ty) {
                    let builder = OpBuilder::new(codegen.context, EntryPoint::Before(terminator));
                    let cast_op = poly::unifiable_cast(&builder, location, val, expected_ty);
                    loop_body_info
                        .block
                        .terminator_mut()
                        .expect("yield was just appended")
                        .replace_uses_of_with(val, Value::from(cast_op.result(0)?));
                }
            }
        }

        // Add BlockArguments of the loop-carried types in both blocks, and replace uses of the
        // overwritten variables in both blocks with references to the new BlockArguments Values.
        // Additionally, track if `VAR_NAME_HAD_RETURN` is among the loop-carried variables
        // (indicating there was a return somewhere within the loop body) to later update the
        // loop condition to ensure iteration stops when a return occurs.
        let mut return_flag: Option<Value> = None;
        for name in loop_carried_var_names.iter() {
            let orig_val = self.block_ctx.get_named_value(name).unwrap();
            replace_uses_with_new_block_argument(loop_body_info.block, orig_val, location);
            let f = replace_uses_with_new_block_argument(loop_cond_info.block, orig_val, location);
            if name == VAR_NAME_HAD_RETURN {
                return_flag = Some(f);
            }
        }

        // In the loop condition block, ensure the condition has bool type and generate an
        // `scf.condition` op with the condition value and the loop-carried variables.
        {
            let mut condition = self.cast_to_bool_if_needed(codegen, location, condition)?;
            // If there is a return within the loop, add prefix "!<VAR_NAME_HAD_RETURN> &&" to the
            // loop condition to ensure the loop terminates when the return occurs.
            if let Some(flag) = return_flag {
                let builder = OpBuilder::at_block_end(codegen.context, loop_cond_info.block);
                let not_return_flag =
                    single_result_as_value(bool::r#not(&builder, location, flag)?)?;
                let and = bool::and(&builder, location, not_return_flag, condition)?;
                condition = single_result_as_value(and)?;
            }
            // Pass the block arguments as the initial values to the condition op.
            let block_arg_values = (0..loop_cond_info.block.argument_count())
                .map(|i| loop_cond_info.block.argument(i).map_err(Into::into).map(Value::from))
                .collect::<Result<Vec<Value>>>()?;
            no_results(loop_cond_info.block.append_operation(scf::condition(
                condition,
                &block_arg_values,
                location,
            )))?;
        }

        // Create list of initial values of the loop-carried variables (i.e. the overwritten
        // variables, in the order of `loop_carried_var_names`) to pass into the `scf.while`.
        let initial_values = loop_carried_var_names
            .iter()
            .map(|name| self.block_ctx.get_named_value(name).cloned())
            .collect::<Result<Vec<_>>>()?;

        // Generate the `scf.while` op for the circom `While` statement, adding `loopbounds`
        // attribute if given, and append it to the current block.
        let mut scf_op = scf::r#while(
            &initial_values,
            &loop_carried_types,
            loop_cond_info.region,
            loop_body_info.region,
            location,
        );
        if let Some(loop_bounds) = loop_bounds {
            scf_op.set_attribute("llzk.loopbounds", loop_bounds.into());
        }
        let scf_op = self.append_op(scf_op);

        // Update the current block context with results from the `scf.while` op.
        loop_carried_var_names
            .into_iter()
            .zip(scf_op.results())
            .try_for_each(|(name, result)| self.block_ctx.set_named_value(name, result.into()))?;

        Ok(return_flag.is_some())
    }

    /// Cast all symbols passed to affine_maps into index types, which is required
    /// for affine_map usage.
    #[inline]
    fn transform_symbols_to_index(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        dimension: &ArrayDimension<'ctx, 'val>,
    ) -> Result<ArrayDimension<'ctx, 'val>> {
        dimension.transform(|val| self.cast_to_index_if_needed(codegen, location, val))
    }

    /// Declare storage using a prepared aggregate type, or felt storage with the given dimensions.
    pub fn gen_declaration(
        &mut self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        meta: &Meta,
        name: &str,
        dimensions: &[Expression],
    ) -> Result<()> {
        if self.block_ctx.is_name_present(name) {
            return Ok(());
        }
        let key = shared::declaration_key(name, meta);
        if let Some(ty) =
            self.var_decl_types.get(&key).filter(|ty| crate::aggregate_types::contains_bus(**ty))
        {
            let builder = self.builder_at_current_insertion_point(codegen.context);
            let value = single_result_as_value(codegen.new_nondet_at_location(
                &builder,
                codegen.location_from_meta(meta),
                *ty,
            ))?;
            return self.block_ctx.declare_value_ensure_not_present(name, value);
        }
        // If generating from VCP, there are cases where the `sugar_cleaner` added new
        // declarations that only have `MemoryKnowledge` but not `dimensions` in the AST. So
        // check `MemoryKnowledge` first (if not generating from VCP, this will always be
        // empty so `dimensions` will be used).
        let mk = meta.get_memory_knowledge();
        let dims = if mk.has_concrete_dimensions() {
            (mk.get_concrete_dimensions(), codegen).try_into()?
        } else {
            self.get_poly_bindings::<ArrayDimExprKind>(codegen, dimensions)?
        };
        if codegen.config.verbose {
            println!("Declaring variable '{name}' with dimensions {dims:?}");
        }
        let builder = self.builder_at_current_insertion_point(codegen.context);
        let value =
            single_result_as_value(dims.new_nondet_felt_of_dimensions(codegen, &builder, meta))?;
        self.block_ctx.declare_value_ensure_not_present(name, value)
    }

    /// Add a new polymorphic parameter with `poly.tvar` type via
    /// [`ExprToPolyBinding::record_new_sym_binding`] and return the uniqued symbol name.
    pub fn add_new_tvar_poly_param(
        &self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        name: &str,
    ) -> Result<StringAttribute<'ctx>> {
        build_owned_operation(codegen.context, |builder| {
            poly::param(builder, location, name, None).map(Into::into)
        })
        .and_then(TemplateParamOp::try_from)
        .map(|op| {
            self.record_new_sym_binding(codegen, op.into(), &|op_ref| match op_ref {
                TemplateSymbolBindingOpRef::Param(op_ref) => {
                    // Once the final unique symbol name is known, update the
                    // `poly.param` op with the correct type restriction.
                    op_ref.set_type_restriction(Some(codegen.tvar_type(op_ref.sym_name())));
                }
                TemplateSymbolBindingOpRef::Expr(_) => unreachable!("just created poly::param"),
            })
        })
        .map_err(Into::into)
    }
}

impl<'ctx, 'blk, 'val> ExprToPolyBinding<'ctx, 'val> for BlockGenContext<'_, 'ctx, 'blk, 'val>
where
    'ctx: 'blk,
    'blk: 'val,
{
    fn get_var_decl_types(&self) -> &HashMap<String, Type<'ctx>> {
        self.var_decl_types
    }

    fn record_new_sym_binding(
        &self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        op: TemplateSymbolBindingOp<'ctx>,
        on_insert: &dyn for<'a> Fn(TemplateSymbolBindingOpRef<'ctx, 'a>),
    ) -> StringAttribute<'ctx> {
        let type_opt = op.type_opt();
        let name = codegen.binding_insert_strategy().unwrap().store(codegen, op, on_insert);
        // Record the name+type so future calls to `get_poly_binding` can resolve it as a known
        // poly binding (rather than trying to look it up as a runtime SSA value).
        self.poly_template_binding_names.borrow_mut().insert(name.value().to_string(), type_opt);
        name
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
                Expression::Number(_, _) => {
                    let expr_name = K::expr_name(expr);
                    if self.poly_template_binding_names.borrow().contains_key(&expr_name) {
                        // Return the const expr representing the constant value.
                        ExprToPolyBindingOutput::<K>::new(codegen.flat_sym(expr_name).into(), &[])
                    } else {
                        // Generate it otherwise.
                        self.gen_template_poly_expr::<K>(codegen, expr)
                    }
                }
                Expression::Variable { name, access, .. } if access.is_empty() => {
                    // Grab the template symbol binding name if it exists (first try `poly.param`
                    // name then try `poly.expr` name). Otherwise, use `affine_map` to convert Value
                    // to Attribute.
                    if self.poly_template_binding_names.borrow().contains_key(name) {
                        ExprToPolyBindingOutput::<K>::new(codegen.flat_sym(name).into(), &[])
                    } else {
                        let expr_name = K::expr_name(expr);
                        if self.poly_template_binding_names.borrow().contains_key(&expr_name) {
                            ExprToPolyBindingOutput::<K>::new(
                                codegen.flat_sym(expr_name).into(),
                                &[],
                            )
                        } else if let Ok(v) = self.block_ctx.get_named_value(name) {
                            ExprToPolyBindingOutput::<K>::new(
                                AffineMapAttribute::identity(codegen.context, 1).into(),
                                &[*v],
                            )
                        } else {
                            todo!("Handle dimension Variable expression in BlockGenContext")
                        }
                    }
                }
                // Variable case with non-empty `access`
                Expression::Variable { .. }
                | Expression::InlineSwitchOp { .. }
                | Expression::PrefixOp { .. }
                | Expression::InfixOp { .. }
                | Expression::Call { .. } => {
                    let expr_name = K::expr_name(expr);
                    if self.poly_template_binding_names.borrow().contains_key(&expr_name) {
                        // Return the const expr representing the constant value.
                        ExprToPolyBindingOutput::<K>::new(codegen.flat_sym(expr_name).into(), &[])
                    } else {
                        // Generate it otherwise.
                        self.gen_template_poly_expr::<K>(codegen, expr)
                    }
                }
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

impl<'ctx, 'func, 'blk, 'val> GenWithCircomScopeHandling<'ctx, 'func, 'blk, 'val>
    for BlockGenContext<'_, 'ctx, 'blk, 'val>
where
    'ctx: 'func,
    'func: 'blk,
    'blk: 'val,
{
    type BlockType = BlockRef<'ctx, 'blk>;
    type HandlerDataType = NestedBlockInfo<'ctx, 'blk, 'val>;

    fn stack_top(&self) -> Self::BlockType {
        *self.block_ctx.top_block()
    }

    fn stack_push(&mut self, block: Self::BlockType) {
        self.block_ctx.push(block)
    }

    fn stack_pop<H>(
        &mut self,
        context: &'ctx LlzkContext,
        overwrite_handler: H,
        overwrite_data: &mut Self::HandlerDataType,
    ) -> Result<()>
    where
        H: Fn(
            &mut BlockGenContext<'_, 'ctx, 'blk, 'val>,
            &mut NestedBlockInfo<'ctx, 'blk, 'val>,
            HashMap<String, Value<'ctx, 'val>>,
        ) -> Result<()>,
    {
        let popped = self.block_ctx.pop(context)?;
        overwrite_handler(self, overwrite_data, popped)
    }
}

/// A trait to generate LLZK IR to an arbitrary LLZK block.
///
/// 'ctx: lifetime of the `LlzkContext` and generated `Module`
/// 'blk: lifetime of the generated `Block` instances within functions
/// 'val: lifetime of the generated `Value` or `Operation` instances within blocks
pub trait GenerateLLZKInAnyBlock<'ctx, 'blk, 'val>
where
    'ctx: 'blk,
    'blk: 'val,
{
    /// Generates LLZK IR in the given block context.
    fn gen_llzk_in_block<'info>(
        &self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        block_gen: &mut BlockGenContext<'_, 'ctx, 'blk, 'val>,
        info: InfoProviders<'info, 'ctx>,
    ) -> Result<Value<'ctx, 'val>>;
}

/// This handles translation of circom [Expression] nodes within functions and templates (i.e.
/// [crate::template::GenerateLLZKInTemplate] implementation for [Expression] directly calls this)
/// and code generation to LLZK `poly.expr` blocks. Therefore, it must handle things that are not
/// legal in functions such as [Expression::BusCall] and [Access::ComponentAccess] but are legal in
/// other contexts such as circom templates. The `type_analysis_user::analyse_project()` pass that
/// runs before the LLZK translation pass ensures that these illegal constructs do not appear in
/// pure functions.
impl<'ctx, 'blk, 'val> GenerateLLZKInAnyBlock<'ctx, 'blk, 'val> for Expression
where
    'ctx: 'blk,
    'blk: 'val,
{
    fn gen_llzk_in_block<'info>(
        &self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        block_gen: &mut BlockGenContext<'_, 'ctx, 'blk, 'val>,
        info: InfoProviders<'info, 'ctx>,
    ) -> Result<Value<'ctx, 'val>> {
        match self {
            Expression::Number(meta, big_int) => {
                // Convert the BigInt to an LLZK `felt.const` op. The user of the Expression is
                // responsible for converting this `felt.type` value to another type if needed.
                let location = codegen.location_from_meta(meta);
                let builder = block_gen.builder_at_current_insertion_point(codegen.context);
                block_gen.append_op_ref_unnamed_result(
                    codegen.new_felt_const_op(&builder, big_int, location)?,
                )
            }
            Expression::Variable { meta, name, access } => {
                let mut tag_path = vec![name.clone()];
                tag_path.extend(access.iter().filter_map(|a| match a {
                    program_structure::ast::Access::ComponentAccess(field) => Some(field.clone()),
                    _ => None,
                }));
                if let Some(value) = codegen.resolved_tags.borrow().get(&tag_path) {
                    let location = codegen.location_from_meta(meta);
                    let builder = block_gen.builder_at_current_insertion_point(codegen.context);
                    return block_gen.append_op_ref_unnamed_result(
                        codegen.new_felt_const_op(&builder, value, location)?,
                    );
                }
                let lvalue = Lvalue::new(
                    name,
                    if info.subcmp_info.is_subcmp(name) { Root::Signal } else { Root::Var },
                    access,
                );
                lvalue.get_value(
                    codegen,
                    block_gen,
                    info.subcmp_info,
                    codegen.location_from_meta(meta),
                    None,
                    &|value, _: &mut BlockGenContext<'_, '_, '_, '_>| Ok(value),
                )
            }
            Expression::InfixOp { meta, lhe, infix_op, rhe } => {
                let lhs = lhe.gen_llzk_in_block(codegen, block_gen, info)?;
                let rhs = rhe.gen_llzk_in_block(codegen, block_gen, info)?;
                block_gen.gen_infix_op(codegen, meta, infix_op, lhs, rhs)
            }
            Expression::PrefixOp { meta, prefix_op, rhe } => {
                let rhs = rhe.gen_llzk_in_block(codegen, block_gen, info)?;
                block_gen.gen_prefix_op(codegen, meta, prefix_op, rhs)
            }
            Expression::InlineSwitchOp { meta, cond, if_true, if_false } => {
                let location = codegen.location_from_meta(meta);
                // Ensure the condition is a bool type.
                let cond_val = cond.gen_llzk_in_block(codegen, block_gen, info)?;
                let condition = block_gen.cast_to_bool_if_needed(codegen, location, cond_val)?;

                // Generate branch arms nested blocks so `gen_llzk_in_block` can use `block_gen`
                let then_info =
                    block_gen.gen_scf_if_arm_no_var_overwrites(codegen.context, location, |g| {
                        if_true.gen_llzk_in_block(codegen, g, info)
                    })?;
                let else_info =
                    block_gen.gen_scf_if_arm_no_var_overwrites(codegen.context, location, |g| {
                        if_false.gen_llzk_in_block(codegen, g, info)
                    })?;
                block_gen.gen_safe_scf_if(codegen, location, condition, then_info, else_info, None)
            }
            Expression::ArrayInLine { meta, values } => {
                let location = codegen.location_from_meta(meta);
                if let Some((dimensions, flattened)) = literal_array_dimensions_and_values(self) {
                    return block_gen.append_array_const_global_read(
                        codegen,
                        location,
                        &dimensions,
                        &flattened,
                    );
                }
                // Multi-dimensional arrays are made up of array values as their elements
                let values = values
                    .iter()
                    .map(|val_expr| val_expr.gen_llzk_in_block(codegen, block_gen, info))
                    .collect::<Result<Vec<Value>>>()?;
                let value_ty =
                    values.first().expect("Array must have at least one element").r#type();
                assert!(
                    values.iter().all(|&v| v.r#type() == value_ty),
                    "All array elements must have the same type"
                );
                if let Ok(subarr_ty) = ArrayType::try_from(value_ty) {
                    // For subarrays, we need to create a new array then insert the values
                    let dim = codegen.index_attr(i64::try_from(values.len())?);
                    let arr_ty = new_array_type(dim.into(), &subarr_ty);
                    let builder = block_gen.builder_at_current_insertion_point(codegen.context);
                    let new_arr = block_gen.append_op_ref_unnamed_result(
                        codegen.new_array_new_op(&builder, location, arr_ty, ArrayCtor::Empty),
                    )?;
                    for (idx, val) in values.iter().enumerate() {
                        let idx_val = block_gen.append_op_unnamed_result(
                            codegen.new_index_const_op(i64::try_from(idx)?, location),
                        )?;
                        let builder = block_gen.builder_at_current_insertion_point(codegen.context);
                        let insert = array::insert(&builder, location, new_arr, &[idx_val], *val);
                        block_gen.append_op_ref_no_result(insert)?;
                    }

                    // Output value is still the newly created array
                    Ok(new_arr)
                } else {
                    let dim = codegen.index_attr(i64::try_from(values.len())?);
                    let arr_ty = ArrayType::new(value_ty.into(), &[dim.into()]);
                    let builder = block_gen.builder_at_current_insertion_point(codegen.context);
                    block_gen.append_op_ref_unnamed_result(codegen.new_array_new_op(
                        &builder,
                        location,
                        arr_ty,
                        ArrayCtor::Values(&values),
                    ))
                }
            }
            Expression::UniformArray { meta, value, dimension } => {
                let location = codegen.location_from_meta(meta);
                if let Some((dimensions, flattened)) = literal_array_dimensions_and_values(self) {
                    return block_gen.append_array_const_global_read(
                        codegen,
                        location,
                        &dimensions,
                        &flattened,
                    );
                }
                let dim = block_gen
                    .get_poly_binding::<ArrayDimExprKind>(codegen, dimension)
                    .and_then(ArrayDimension::try_from)?;
                if let (Ok(dim), Some((element_dimensions, element_values))) =
                    (IntegerAttribute::try_from(&dim), literal_array_dimensions_and_values(value))
                {
                    let dimension = usize::try_from(dim.value())?;
                    if dimension != 0 {
                        let capacity = element_values
                            .len()
                            .checked_mul(dimension)
                            .ok_or_else(|| anyhow!("array constant dimensions overflow"))?;
                        let mut flattened = Vec::with_capacity(capacity);
                        for _ in 0..dimension {
                            flattened.extend(element_values.iter().cloned());
                        }
                        let mut dimensions = Vec::with_capacity(element_dimensions.len() + 1);
                        dimensions.push(dimension);
                        dimensions.extend(element_dimensions);
                        return block_gen.append_array_const_global_read(
                            codegen,
                            location,
                            &dimensions,
                            &flattened,
                        );
                    }
                }
                // Multi-dimensional arrays are made up of array values as their elements
                let value = value.gen_llzk_in_block(codegen, block_gen, info)?;
                block_gen.generate_uniform_array(codegen, location, value, &dim)
            }
            Expression::Call { meta, id, args } if id == crate::bus::ARRAY_ACCESS => {
                let location = codegen.location_from_meta(meta);
                let array = args[0].gen_llzk_in_block(codegen, block_gen, info)?;
                let indices = args[1..]
                    .iter()
                    .map(|index| {
                        let value = index.gen_llzk_in_block(codegen, block_gen, info)?;
                        block_gen.cast_to_index_if_needed(codegen, location, value)
                    })
                    .collect::<Result<Vec<_>>>()?;
                block_gen.append_array_read(codegen, array, &indices, location, None)
            }
            Expression::Call { meta, id, args } => {
                let location = codegen.location_from_meta(meta);
                let target_function_data = codegen.program.get_function_data(id)?;
                // Visit each argument and collect the resulting LLZK Values for both functions.
                let param_types = target_function_data.get_type_of_params(codegen);
                assert_eq!(param_types.len(), args.len(), "Argument-parameter count mismatch");
                let call_operands = args
                    .iter()
                    .zip(param_types)
                    .map(|(arg, expected_type)| {
                        let operand_val = arg.gen_llzk_in_block(codegen, block_gen, info)?;
                        if is_type_variable(expected_type) {
                            // If the expected type is `TVarType`, the function can accept any type
                            // so no need to cast. In fact, adding a unifiable cast would introduce
                            // an illegal reference to a `poly.param` from the target function! In
                            // concrete mode, function arguments will have more specific types but
                            // in non-concrete mode, they will all be `TVarType`.
                            Ok(operand_val)
                        } else {
                            block_gen.cast_to_expected_type_if_needed(
                                codegen,
                                location,
                                operand_val,
                                expected_type,
                            )
                        }
                    })
                    .collect::<Result<Vec<Value>>>()?;
                let return_type = target_function_data.get_type_of_return(codegen);
                let return_type = if is_type_variable(return_type) {
                    // This `TVarType` references a symbol from the callee function, which is not
                    // valid within the caller. Must add a new `poly.param` in the caller for a new
                    // `TVarType` and use that as the return type.
                    let sym_attr = block_gen.add_new_tvar_poly_param(codegen, location, "$t")?;
                    codegen.tvar_type(sym_attr.value())
                } else {
                    return_type
                };
                let call = function::call(
                    &block_gen.builder_at_current_insertion_point(codegen.context),
                    location,
                    codegen.double_ref_sym(id),
                    &call_operands,
                    &[return_type],
                )?;
                block_gen.append_op_ref_unnamed_result(call)
            }
            #[allow(unused_variables)] // TODO: TEMP
            Expression::BusCall { meta, id, args } => {
                let ty = crate::bus::generic_type(codegen, block_gen, id, args)?;
                let builder = block_gen.builder_at_current_insertion_point(codegen.context);
                block_gen.append_op_ref_unnamed_result(pod::new(
                    &builder,
                    codegen.location_from_meta(meta),
                    &[],
                    Some(ty),
                ))
            }
            Expression::AnonymousComp { .. } => unreachable!("removed by 'syntax_sugar_remover'"),
            Expression::Tuple { .. } => unreachable!("removed by 'syntax_sugar_remover'"),
            Expression::ParallelOp { .. } => {
                unreachable!("handled in templates, illegal in pure functions")
            }
        }
    }
}

/// Returns the indices of the struct parameters that require affine map operands.
fn params_requiring_map_operands(struct_type: StructType) -> Vec<usize> {
    struct_type
        .params_vec()
        .into_iter()
        .enumerate()
        .filter_map(|(n, attr)| attr.is_affine_map().then_some(n))
        .collect()
}

/// Fills the map operands builder with the subcomponent params that are required for the final
/// struct type.
fn fill_map_operands_for_subcmp_call(
    params: &[OwningValueRange<'_, '_>],
    map_operands: &mut MapOperandsBuilder,
) -> Result<()> {
    for required_param in params {
        let range = ValueRange::try_from(required_param)?;
        map_operands.append_operands(range);
        map_operands.append_dim_count(1);
    }

    Ok(())
}
