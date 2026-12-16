//! Helper types for handling subcomponents.

use std::{
    collections::{HashMap, HashSet},
    convert::{TryFrom, TryInto},
};

use anyhow::Result;
use llzk::{
    dialect::{array::ArrayCtor, pod, r#struct},
    prelude::{
        ArrayType, Attribute, FuncDefOpLike as _, Location, PodType, StructType, Type,
        TypeLike as _, ValueLike as _,
    },
};
use melior::ir::Value;

use crate::{
    function::FunctionContext,
    gen_context::BlockGenContext,
    program_ext::{ProgramInfo, ProgramLike},
    shared::{
        map_array_inner_type, wrap_pod_records, LlzkCodegen, TmplParamsInstance, TypeSizeExpr,
    },
    template_ext::{SignalDeclarations, TemplateLike as _, WireLike as _},
};

/// Names used for `pod` records.
pub mod names {
    /// Counts the number of inputs pending an assignment. When it reaches 0 it's safe
    /// to call the corresponding `@compute` function.
    pub const COUNT: &str = "count";
    /// Holds the output of calling `@compute`. Before the call, this value is undefined
    /// and should not be read from.
    pub const COMP: &str = "comp";
    /// Holds the affine map operands of the subcomponents, if any.
    pub const PARAMS: &str = "params";

    /// Returns the inputs field name for a subcomponent by appending "$inputs" suffix.
    #[inline]
    pub fn inputs(name: &str) -> String {
        format!("{name}$inputs")
    }
}

/// Gives information about subcomponents.
pub trait SubcmpInfo<'ctx>: std::fmt::Debug {
    /// Returns true if the given variable name is a subcomponent.
    fn is_subcmp(&self, var: &str) -> bool;

    /// Returns the mixed subcomponent pod record for the given concrete index tuple, if any.
    fn mixed_subcmp_record_for_indices<'a>(
        &'a self,
        _var: &str,
        _indices: &[usize],
    ) -> Option<&'a str> {
        None
    }

    /// Returns information about a mixed subcomponent pod.
    fn mixed_subcmp_info(&self, var: &str) -> Result<&MixedSubcmpLayout<'ctx>>;

    /// Returns the template information for the given subcomponent.
    fn subcmp_info<'i>(
        &self,
        var: &str,
        info: &'i dyn ProgramInfo,
    ) -> Result<&'i dyn SignalDeclarations>;
}

/// Empty implementation for [`SubcmpInfo`].
#[derive(Debug)]
pub struct NoSubcmps;

impl<'ctx> SubcmpInfo<'ctx> for NoSubcmps {
    fn is_subcmp(&self, _var: &str) -> bool {
        false
    }

    fn subcmp_info<'i>(
        &self,
        _var: &str,
        _info: &'i dyn ProgramInfo,
    ) -> Result<&'i dyn SignalDeclarations> {
        unreachable!()
    }

    fn mixed_subcmp_info(&self, _: &str) -> Result<&MixedSubcmpLayout<'ctx>> {
        unreachable!()
    }
}

/// Information collected about a subcomponent.
#[derive(Debug)]
pub struct SubcmpDeclInfo<'ctx> {
    /// Name of the template type.
    template: Option<String>,
    /// List of dimensions for arrays of subcomponents of the same type.
    dimensions: Vec<Attribute<'ctx>>,
    /// Location of the declaration.
    location: Location<'ctx>,
    /// Instances of the subcomponent type.
    instances: Vec<StructType<'ctx>>,
    /// Instances of a mixed concrete subcomponent binding.
    mixed_instances: Vec<MixedSubcmpInstance<'ctx>>,
}

impl<'ctx> SubcmpDeclInfo<'ctx> {
    /// Creates a new declaration instance.
    pub fn new(dimensions: Vec<Attribute<'ctx>>, location: Location<'ctx>) -> Self {
        Self {
            template: None,
            dimensions,
            location,
            instances: Default::default(),
            mixed_instances: Default::default(),
        }
    }

    /// Sets the name of the subcomponent's template type.
    pub fn set_template(&mut self, name: String) {
        self.template = Some(name)
    }

    /// Gets the name of the subcomponent's template type.
    pub fn template(&self) -> Option<&str> {
        self.template.as_deref()
    }

    /// Returns the dimensions of the declaration.
    pub fn dimensions(&self) -> &[Attribute<'ctx>] {
        &self.dimensions
    }

    /// Returns the location of the declaration.
    pub fn location(&self) -> Location<'ctx> {
        self.location
    }

    /// Returns a mutable reference to the different type instances.
    pub fn instances_mut(&mut self) -> &mut Vec<StructType<'ctx>> {
        &mut self.instances
    }

    /// Returns a reference to the different type instances.
    pub fn instances(&self) -> &[StructType<'ctx>] {
        &self.instances
    }

    /// Returns a mutable reference to the mixed concrete instances.
    pub fn mixed_instances_mut(&mut self) -> &mut Vec<MixedSubcmpInstance<'ctx>> {
        &mut self.mixed_instances
    }

    /// Returns a reference to the mixed concrete instances.
    pub fn mixed_instances(&self) -> &[MixedSubcmpInstance<'ctx>] {
        &self.mixed_instances
    }

    /// Returns true if the declaration uses a mixed concrete representation.
    pub fn is_mixed(&self) -> bool {
        !self.mixed_instances.is_empty()
    }

    /// Applies the dimensions to the given type, wrapping it in an array type if necessary.
    pub fn extend_dims(&self, t: Type<'ctx>) -> Type<'ctx> {
        match self.dimensions() {
            [] => t,
            dims => ArrayType::new(t, dims).into(),
        }
    }
}

/// Returns a list with the unique struct types in the given instances.
pub fn unique_instance_types<'ctx>(instances: &[StructType<'ctx>]) -> Vec<StructType<'ctx>> {
    instances.iter().copied().map(ST).collect::<HashSet<_>>().into_iter().map(|s| s.0).collect()
}

/// A concrete instance in a mixed subcomponent binding.
#[derive(Clone, Debug)]
pub struct MixedSubcmpInstance<'ctx> {
    /// Stable pod record name for this instance.
    record_name: String,
    /// Concrete index tuple used to instantiate the component.
    indexed_with: Vec<usize>,
    /// Concrete struct type for this instance.
    struct_type: StructType<'ctx>,
}

impl<'ctx> MixedSubcmpInstance<'ctx> {
    /// Creates a new mixed subcomponent instance.
    pub fn new(
        record_name: String,
        indexed_with: Vec<usize>,
        struct_type: StructType<'ctx>,
    ) -> Self {
        Self { record_name, indexed_with, struct_type }
    }

    /// Returns the pod record name for this instance.
    pub fn record_name(&self) -> &str {
        &self.record_name
    }

    /// Returns the concrete index tuple for this instance.
    pub fn indexed_with(&self) -> &[usize] {
        &self.indexed_with
    }

    /// Returns the concrete struct type for this instance.
    pub fn struct_type(&self) -> StructType<'ctx> {
        self.struct_type
    }
}

/// A fully typed record in a mixed subcomponent binding.
#[derive(Clone, Debug)]
pub struct MixedSubcmpEntry<'ctx> {
    /// Stable pod record name for this instance.
    record_name: String,
    /// Concrete index tuple used to instantiate the component.
    indexed_with: Vec<usize>,
    /// Concrete struct type for this instance.
    struct_type: StructType<'ctx>,
    /// Memory pod type for this instance.
    memory_type: PodType<'ctx>,
    /// Inputs pod type for this instance.
    inputs_type: PodType<'ctx>,
}

impl<'ctx> MixedSubcmpEntry<'ctx> {
    /// Creates a new typed mixed subcomponent entry.
    pub fn new(
        instance: &MixedSubcmpInstance<'ctx>,
        memory_type: PodType<'ctx>,
        inputs_type: PodType<'ctx>,
    ) -> Self {
        Self {
            record_name: instance.record_name.clone(),
            indexed_with: instance.indexed_with.clone(),
            struct_type: instance.struct_type,
            memory_type,
            inputs_type,
        }
    }

    /// Returns the pod record name for this entry.
    pub fn record_name(&self) -> &str {
        &self.record_name
    }

    /// Returns the concrete index tuple for this entry.
    pub fn indexed_with(&self) -> &[usize] {
        &self.indexed_with
    }

    /// Returns the concrete struct type for this entry.
    pub fn struct_type(&self) -> StructType<'ctx> {
        self.struct_type
    }

    /// Returns the memory pod type for this entry.
    pub fn memory_type(&self) -> PodType<'ctx> {
        self.memory_type
    }

    /// Returns the inputs pod type for this entry.
    pub fn inputs_type(&self) -> PodType<'ctx> {
        self.inputs_type
    }
}

/// Fully typed data for a mixed subcomponent binding.
#[derive(Clone, Debug)]
pub struct MixedSubcmpLayout<'ctx> {
    /// Type of the owner struct member containing computed component instances.
    component_type: PodType<'ctx>,
    /// Type of the compute-time memory binding.
    memory_type: PodType<'ctx>,
    /// Type of the owner struct member containing component inputs.
    inputs_type: PodType<'ctx>,
    /// Per-position entries.
    entries: Vec<MixedSubcmpEntry<'ctx>>,
}

impl<'ctx> MixedSubcmpLayout<'ctx> {
    /// Creates a new mixed subcomponent layout.
    pub fn new(
        component_type: PodType<'ctx>,
        memory_type: PodType<'ctx>,
        inputs_type: PodType<'ctx>,
        entries: Vec<MixedSubcmpEntry<'ctx>>,
    ) -> Self {
        Self { component_type, memory_type, inputs_type, entries }
    }

    /// Returns the indices the entries are indexed with.
    pub fn indices(&self) -> impl IntoIterator<Item = &[usize]> {
        self.entries.iter().map(MixedSubcmpEntry::indexed_with)
    }

    /// Returns the owner struct member type containing computed component instances.
    pub fn component_type(&self) -> PodType<'ctx> {
        self.component_type
    }

    /// Returns the compute-time memory binding type.
    pub fn memory_type(&self) -> PodType<'ctx> {
        self.memory_type
    }

    /// Returns the owner struct member type containing component inputs.
    pub fn inputs_type(&self) -> PodType<'ctx> {
        self.inputs_type
    }

    /// Returns per-position entries.
    pub fn entries(&self) -> &[MixedSubcmpEntry<'ctx>] {
        &self.entries
    }

    /// Returns the type of entry `record` as stored in `container`, which must be one of the
    /// component, memory or inputs pods of this layout. Returns `None` otherwise.
    pub fn entry_type_in(&self, container: Type<'ctx>, record: &str) -> Option<Type<'ctx>> {
        let entry = self.entries.iter().find(|entry| entry.record_name == record)?;
        if container == self.memory_type.into() {
            Some(entry.memory_type.into())
        } else if container == self.inputs_type.into() {
            Some(entry.inputs_type.into())
        } else if container == self.component_type.into() {
            Some(entry.struct_type.into())
        } else {
            None
        }
    }

    /// Generates the initialization value for this mixed subcomponent.
    ///
    /// The memory pod is flat: each entry's initial records are stored as `record$<leaf>`.
    fn generate_initialization_value<'val>(
        &self,
        empty_params: Value<'ctx, 'val>,
        block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
    ) -> Result<Value<'ctx, 'val>> {
        // Generate initialization ops for each entry as normal, then pass their leaves to one
        // `pod.new` of the flat memory type.
        let mut flat_records = Vec::new();
        for entry in &self.entries {
            let subcmp_type: SubcmpType = entry.struct_type().try_into()?;
            let records =
                subcmp_type.initialize_records(empty_params, block_gen, codegen, location, None)?;
            for (name, value) in records {
                flatten_value(
                    &flat_record_name(entry.record_name(), name),
                    value,
                    &mut flat_records,
                    block_gen,
                    codegen,
                    location,
                )?;
            }
        }
        let builder = block_gen.builder_at_current_insertion_point(codegen.context);
        block_gen.append_op_ref_unnamed_result(pod::new(
            &builder,
            location,
            &wrap_pod_records(flat_records.iter().map(|(name, value)| (name.as_str(), *value))),
            Some(self.memory_type),
        ))
    }
}

/// Appends `(name, value)` to `out`, or, if `value` is a pod, the flat records of its leaves.
fn flatten_value<'ctx, 'val>(
    name: &str,
    value: Value<'ctx, 'val>,
    out: &mut Vec<(String, Value<'ctx, 'val>)>,
    block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
    codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    location: Location<'ctx>,
) -> Result<()> {
    let Ok(ty) = PodType::try_from(value.r#type()) else {
        out.push((name.to_owned(), value));
        return Ok(());
    };
    for record in ty.records() {
        let builder = block_gen.builder_at_current_insertion_point(codegen.context);
        let leaf = block_gen.append_op_ref_unnamed_result(pod::read(
            &builder,
            location,
            value,
            record.name().as_string_ref().as_str()?,
            record.r#type(),
        ))?;
        flatten_value(
            &flat_record_name(name, record.name().as_string_ref().as_str()?),
            leaf,
            out,
            block_gen,
            codegen,
            location,
        )?;
    }
    Ok(())
}

/// Returns the name of the flat record that holds `leaf` under `prefix` in a mixed subcomponent
/// pod (e.g. `idx_0$count`).
fn flat_record_name(prefix: &str, leaf: &str) -> String {
    format!("{prefix}${leaf}")
}

/// Appends the leaf records of `ty` to `out`, naming each `prefix$record`. Nested pods are
/// flattened recursively, so no record in `out` has a pod type.
fn flatten_pod_records<'ctx>(
    prefix: &str,
    ty: PodType<'ctx>,
    out: &mut Vec<(String, Type<'ctx>)>,
) -> Result<()> {
    for record in ty.records() {
        let name = flat_record_name(prefix, record.name().as_string_ref().as_str()?);
        match PodType::try_from(record.r#type()) {
            Ok(inner) => flatten_pod_records(&name, inner, out)?,
            Err(_) => out.push((name, record.r#type())),
        }
    }
    Ok(())
}

/// Returns a flat pod type that holds the leaves of each `(record, entry type)` pair under
/// `record$<leaf>`.
///
/// Mixed subcomponent arrays are stored flat rather than as a pod of pods so that each
/// subcomponent instance is a set of independent scalar records. Use [`read_mixed_entry`] and
/// [`write_mixed_entry`] to access an entry as an ordinary sub-pod.
pub fn flat_mixed_pod_type<'a, 'ctx: 'a>(
    codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    entries: impl IntoIterator<Item = (&'a str, PodType<'ctx>)>,
) -> Result<PodType<'ctx>> {
    let mut records = Vec::new();
    for (name, ty) in entries {
        flatten_pod_records(name, ty, &mut records)?;
    }
    let records = records.iter().map(|(name, ty)| (name.as_str(), *ty)).collect::<Vec<_>>();
    Ok(codegen.pod_type(&records))
}

/// Reads entry `record` of a mixed subcomponent pod as a value of type `entry_type`.
///
/// If `container` holds the entry as a record of its own (the component pod), this is a plain
/// `pod.read`. Otherwise the entry's leaves are read from the flat records `record$<leaf>` and
/// gathered into a fresh pod of `entry_type`.
pub fn read_mixed_entry<'ctx, 'val>(
    container: Value<'ctx, 'val>,
    record: &str,
    entry_type: Type<'ctx>,
    block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
    codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    location: Location<'ctx>,
) -> Result<Value<'ctx, 'val>> {
    if let Some(ty) = PodType::try_from(container.r#type())?.record_type(record) {
        let builder = block_gen.builder_at_current_insertion_point(codegen.context);
        return block_gen
            .append_op_ref_unnamed_result(pod::read(&builder, location, container, record, ty));
    }
    gather_mixed_entry(
        container,
        record,
        PodType::try_from(entry_type)?,
        block_gen,
        codegen,
        location,
    )
}

/// Builds a pod of type `ty` from the flat records `prefix$<leaf>` of `container`.
fn gather_mixed_entry<'ctx, 'val>(
    container: Value<'ctx, 'val>,
    prefix: &str,
    ty: PodType<'ctx>,
    block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
    codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    location: Location<'ctx>,
) -> Result<Value<'ctx, 'val>> {
    let values = read_flat_fields(container, prefix, ty, block_gen, codegen, location)?;
    let builder = block_gen.builder_at_current_insertion_point(codegen.context);
    block_gen.append_op_ref_unnamed_result(pod::new(
        &builder,
        location,
        &wrap_pod_records(values.iter().map(|(name, value)| (name.as_str(), *value))),
        Some(ty),
    ))
}

/// Reads the records of `ty` from the flat records `prefix$<record>` of `container`, gathering
/// nested pods. Returns the values paired with their record names, in record order.
fn read_flat_fields<'ctx, 'val>(
    container: Value<'ctx, 'val>,
    prefix: &str,
    ty: PodType<'ctx>,
    block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
    codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    location: Location<'ctx>,
) -> Result<Vec<(String, Value<'ctx, 'val>)>> {
    let mut values = Vec::new();
    for record in ty.records() {
        let name = record.name().as_string_ref().as_str()?.to_owned();
        let flat = flat_record_name(prefix, &name);
        let value = match PodType::try_from(record.r#type()) {
            Ok(inner) => gather_mixed_entry(container, &flat, inner, block_gen, codegen, location)?,
            Err(_) => {
                let builder = block_gen.builder_at_current_insertion_point(codegen.context);
                block_gen.append_op_ref_unnamed_result(pod::read(
                    &builder,
                    location,
                    container,
                    &flat,
                    record.r#type(),
                ))?
            }
        };
        values.push((name, value));
    }
    Ok(values)
}

/// Writes `value` to entry `record` of a mixed subcomponent pod.
///
/// The inverse of [`read_mixed_entry`]: a plain `pod.write` if `container` has the record,
/// otherwise each leaf of `value` is written to the flat record `record$<leaf>`.
pub fn write_mixed_entry<'ctx, 'val>(
    container: Value<'ctx, 'val>,
    record: &str,
    value: Value<'ctx, 'val>,
    block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
    codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    location: Location<'ctx>,
) -> Result<()> {
    if PodType::try_from(container.r#type())?.record_type(record).is_some() {
        let builder = block_gen.builder_at_current_insertion_point(codegen.context);
        return block_gen
            .append_op_ref_no_result(pod::write(&builder, location, container, record, value));
    }
    let ty = PodType::try_from(value.r#type()).map_err(|_| {
        anyhow::anyhow!("mixed subcomponent entry '{record}' is not a pod: {value}")
    })?;
    for leaf in ty.records() {
        let flat = flat_record_name(record, leaf.name().as_string_ref().as_str()?);
        let builder = block_gen.builder_at_current_insertion_point(codegen.context);
        let leaf_value = block_gen.append_op_ref_unnamed_result(pod::read(
            &builder,
            location,
            value,
            leaf.name().as_string_ref().as_str()?,
            leaf.r#type(),
        ))?;
        if PodType::try_from(leaf.r#type()).is_ok() {
            write_mixed_entry(container, &flat, leaf_value, block_gen, codegen, location)?;
        } else {
            let builder = block_gen.builder_at_current_insertion_point(codegen.context);
            block_gen.append_op_ref_no_result(pod::write(
                &builder, location, container, &flat, leaf_value,
            ))?;
        }
    }
    Ok(())
}

/// Runtime layout for a subcomponent binding.
#[derive(Clone, Debug)]
pub enum SubcmpLayout<'ctx> {
    /// Uniform scalar or array binding.
    Uniform,
    /// Mixed concrete binding.
    Mixed(MixedSubcmpLayout<'ctx>),
}

/// Template context metadata for a subcomponent binding.
#[derive(Clone, Debug)]
pub struct SubcmpBinding<'ctx> {
    /// Template used for signal declaration lookup.
    template_name: String,
    /// Compute-time memory binding type.
    memory_type: Type<'ctx>,
    /// Binding layout.
    layout: SubcmpLayout<'ctx>,
}

impl<'ctx> SubcmpBinding<'ctx> {
    /// Creates a new uniform binding.
    pub fn new_uniform(template_name: String, memory_type: Type<'ctx>) -> Self {
        Self { template_name, memory_type, layout: SubcmpLayout::Uniform }
    }

    /// Creates a new mixed binding.
    pub fn new_mixed(template_name: String, layout: MixedSubcmpLayout<'ctx>) -> Self {
        Self {
            template_name,
            memory_type: layout.memory_type().into(),
            layout: SubcmpLayout::Mixed(layout),
        }
    }

    /// Returns the template used for signal declaration lookup.
    pub fn template_name(&self) -> &str {
        &self.template_name
    }

    /// Returns the compute-time memory binding type.
    pub fn memory_type(&self) -> Type<'ctx> {
        self.memory_type
    }

    /// Returns the binding layout.
    pub fn layout(&self) -> &SubcmpLayout<'ctx> {
        &self.layout
    }
}

/// Newtype for implementing Hash in StructType.
struct ST<'ctx>(pub StructType<'ctx>);

impl PartialEq for ST<'_> {
    fn eq(&self, other: &Self) -> bool {
        self.0.to_raw().ptr == other.0.to_raw().ptr
    }
}

impl Eq for ST<'_> {}

impl std::hash::Hash for ST<'_> {
    fn hash<H: std::hash::Hasher>(&self, state: &mut H) {
        self.0.to_raw().ptr.hash(state);
    }
}

/// A wrapper around a subcomponent's struct type.
///
/// Can be used for obtaining information related to the subcomponent
/// like its memory pod.
#[derive(Debug)]
pub struct SubcmpType<'ctx> {
    /// Inner type of the subcomponent.
    inner: Type<'ctx>,
    /// Name of the template the subcomponent's type comes from.
    template_name: String,
}

impl<'ctx> SubcmpType<'ctx> {
    /// Creates a new subcomponent type wrapper.
    pub fn new(inner: Type<'ctx>, template_name: String) -> Self {
        Self { inner, template_name }
    }

    /// Returns the element type if the type is an [`ArrayType`]. Returns the type itself otherwise.
    pub fn struct_type(&self) -> StructType<'ctx> {
        let t = ArrayType::try_from(self.inner).map(|t| t.element_type()).unwrap_or(self.inner);
        t.try_into().unwrap() // Must be a StructType.
    }

    /// Type used to represent template parameters.
    pub fn param_type(&self, codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>) -> Type<'ctx> {
        codegen.felt_type().into()
    }

    /// Returns the pod type for the template parameters.
    pub fn params_pod_type(
        &self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    ) -> PodType<'ctx> {
        let param_type = self.param_type(codegen);
        // These need to be in declaration order.
        let params_records = codegen
            .program
            .get_template_data(self.template_name())
            .get_name_of_params()
            .iter()
            .map(|name| (name.as_str(), param_type))
            .collect::<Vec<_>>();

        codegen.pod_type(&params_records)
    }

    /// Returns the list of records of the "memory" comp pod of the subcomponent.
    ///
    /// That pod holds the inputs for the constructor, the component itself, and the countdown
    /// for the number of assigned inputs.
    pub fn comp_pod_records(
        &self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    ) -> [(&'static str, Type<'ctx>); 3] {
        [
            // Counts the number of inputs pending an assignment. When it reaches 0 it's safe
            // to call the corresponding `@compute` function.
            (names::COUNT, codegen.index_type()),
            // Holds the output of calling `@compute`. Before the call, this value is undefined
            // and should not be read from.
            (names::COMP, self.struct_type().into()),
            // Holds the affine map operands of the subcomponents, if any.
            (names::PARAMS, self.params_pod_type(codegen).into()),
        ]
    }

    /// Returns the type of the subcomponent's memory pod.
    ///
    /// That pod represents the subcomponent lifecycle during the compute function.
    /// Holds the template parameters, necessary for passing map operands if the struct type of the
    /// subcomponent requires them. The input countdown, that keeps track of how many inputs have
    /// been assigned, signaling that is safe to call the compute function if it reached 0. And the
    /// subcomponent itself, as a non-deterministic value before the call to compute and the result
    /// of said function after.
    pub fn comp_pod(&self, codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>) -> Type<'ctx> {
        let records = self.comp_pod_records(codegen);
        map_array_inner_type(self.inner, codegen.pod_type(&records).into())
    }

    /// Returns the name of the template the subcomponent's type comes from.
    pub fn template_name(&self) -> &str {
        &self.template_name
    }

    /// Returns the actual MLIR type of the subcomponent.
    pub fn r#type(&self) -> Type<'ctx> {
        self.inner
    }

    /// Returns the size of the inputs.
    pub fn input_size(
        &self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    ) -> Result<TypeSizeExpr<'ctx>> {
        let template_name = self.template_name();
        let subcmp_struct_type = self.struct_type();
        let template_data = codegen
            .program
            .get_templates(false)
            .into_iter()
            .find(|t| t.get_name() == template_name)
            .ok_or_else(|| anyhow::anyhow!("template '{template_name}' not found"))?;
        let template_params = TmplParamsInstance::new(
            template_data.get_name_of_params(),
            subcmp_struct_type.params_vec(),
        );

        fn acc_add<'ctx>(
            acc: TypeSizeExpr<'ctx>,
            signal_size: Result<TypeSizeExpr<'ctx>>,
        ) -> Result<TypeSizeExpr<'ctx>> {
            Ok(acc.add(signal_size?))
        }
        template_data
            .get_declaration_inputs()
            .iter()
            .map(|(signal_name, _)| -> Result<TypeSizeExpr<'ctx>> {
                let mut signal_type = codegen.get_input_signal_type(template_name, signal_name)?;
                if !self.has_bus_input(codegen) {
                    signal_type = template_params.map_type(signal_type)?;
                }
                codegen.count_input_signals(signal_type)
            })
            .try_fold(TypeSizeExpr::zero(), acc_add)
    }

    /// Returns a list of records that will be used to initialize s subcomponent's memory pod.
    ///
    /// If the subcomponent has no inputs it will call `@compute`. Do not use this function
    /// to emit IR inside the `@constrain` function!
    pub fn initialize_records<'val>(
        &self,
        params_pod: Value<'ctx, 'val>,
        block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
        tmpl_params_instance: Option<&TmplParamsInstance<'_, 'ctx>>,
    ) -> Result<Vec<(&'static str, Value<'ctx, 'val>)>> {
        let count = self.input_size(codegen)?;
        // If the count == 0 means that the subcomponent has no inputs. In that
        // case we call `@compute` here directly and store it into COMP.
        if count.is_const_zero() {
            let instance = self.compute_empty_inputs(params_pod, block_gen, codegen, location)?;
            return Ok(vec![(names::COMP, instance)]);
        }
        let value = if self.has_bus_input(codegen) {
            count.to_index_value_from_pod(codegen, block_gen, location, params_pod)?
        } else {
            count.to_index_value(codegen, block_gen, location, tmpl_params_instance)?
        };
        let mut records = vec![(names::COUNT, value), (names::PARAMS, params_pod)];
        if self.has_bus_input(codegen) && !matches!(count.simplified(), TypeSizeExpr::Const(_)) {
            let zero =
                block_gen.append_op_unnamed_result(codegen.new_index_const_op(0, location))?;
            let empty = block_gen.append_op_unnamed_result(melior::dialect::arith::cmpi(
                codegen.context,
                melior::dialect::arith::CmpiPredicate::Eq,
                value,
                zero,
                location,
            ))?;
            let instance = block_gen.gen_scf_if_no_var_overwrites(
                codegen,
                location,
                empty,
                |bg| self.compute_empty_inputs(params_pod, bg, codegen, location),
                |bg| {
                    let builder = bg.builder_at_current_insertion_point(codegen.context);
                    bg.append_op_ref_unnamed_result(codegen.new_nondet_at_location(
                        &builder,
                        location,
                        self.struct_type().into(),
                    ))
                },
            )?;
            records.push((names::COMP, instance));
        }
        Ok(records)
    }

    /// Complete a component whose instantiated input aggregates contain no scalar leaves.
    fn compute_empty_inputs<'val>(
        &self,
        params_pod: Value<'ctx, 'val>,
        block_gen: &mut BlockGenContext<'_, 'ctx, '_, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
    ) -> Result<Value<'ctx, 'val>> {
        let template = codegen.program.get_template_data(self.template_name());
        let mapping =
            TmplParamsInstance::new(template.get_name_of_params(), self.struct_type().params_vec());
        let declarations = template.get_declaration_inputs();
        let mut records = Vec::new();
        for (name, _) in declarations.iter() {
            let ty =
                mapping.map_type(codegen.get_input_signal_type(self.template_name(), name)?)?;
            records.push((name.as_str(), ty));
        }
        let builder = block_gen.builder_at_current_insertion_point(codegen.context);
        let empty_inputs = block_gen.append_op_ref_unnamed_result(
            codegen.new_nondet_at_location(&builder, location, codegen.pod_type(&records).into()),
        )?;
        let instance = block_gen.gen_compute_call(
            self.r#type().try_into()?,
            empty_inputs,
            params_pod,
            location,
            codegen,
        )?;
        Ok(instance)
    }

    /// Whether input counts depend on a bus layout.
    fn has_bus_input(&self, codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>) -> bool {
        codegen
            .program
            .get_template_data(self.template_name())
            .get_inputs()
            .values()
            .any(|wire| matches!(wire.get_type(), program_structure::wire_data::WireType::Bus(_)))
    }

    /// Creates a subcomponent type that focuses on the struct type of the subcomponent.
    ///
    /// If the subcomponent is an array returns a [`SubcmpType`] with the inner type.
    fn scoped_to_inner(&self) -> Self {
        Self::new(self.struct_type().into(), self.template_name.clone())
    }
}

impl<'ctx> TryFrom<StructType<'ctx>> for SubcmpType<'ctx> {
    type Error = anyhow::Error;

    fn try_from(value: StructType<'ctx>) -> std::result::Result<Self, Self::Error> {
        let template_name = value.name().leaf().as_str()?.to_owned();
        Ok(Self { inner: value.into(), template_name })
    }
}

/// Holds the information required for generating the IR to support subcomponents in the prologue
/// of the template's functions.
#[derive(Debug)]
pub struct SubcmpPrologueData<'ctx> {
    /// Name of the subcomponent.
    name: String,
    /// Name of the subcomponent inputs.
    name_inputs: String,
    /// Template used for signal declaration lookup.
    template_name: String,
    /// Type representing the computed subcomponent binding.
    component_type: Type<'ctx>,
    /// Type representing the inputs of the subcomponent.
    inputs: Type<'ctx>,
    /// Prologue layout.
    layout: SubcmpPrologueLayout<'ctx>,
}

/// Layout data used by the prologue.
#[derive(Debug)]
enum SubcmpPrologueLayout<'ctx> {
    /// Uniform scalar or array binding.
    Uniform(SubcmpType<'ctx>),
    /// Mixed concrete binding.
    Mixed(MixedSubcmpLayout<'ctx>),
}

impl SubcmpPrologueLayout<'_> {
    /// Returns true if the subcomponent type has a very concrete instance.
    ///
    /// In this context 'very concrete' means that the struct does not have
    /// any parameters.
    ///
    /// In `templated` mode this will apply only to subcomponents with template types that do not
    /// have any parameters. In `concrete` mode this will apply to all subcomponents.
    fn is_very_concrete(&self) -> bool {
        match &self {
            SubcmpPrologueLayout::Uniform(subcmp_type) => {
                subcmp_type.struct_type().params_vec().is_empty()
            }
            _ => true,
        }
    }
}

impl<'ctx> SubcmpPrologueData<'ctx> {
    /// Creates a new instance.
    pub fn new(
        name: String,
        template_name: String,
        subcmp: Type<'ctx>,
        inputs: Type<'ctx>,
    ) -> Self {
        let name_inputs = names::inputs(&name);
        Self {
            name,
            name_inputs,
            template_name: template_name.clone(),
            component_type: subcmp,
            inputs,
            layout: SubcmpPrologueLayout::Uniform(SubcmpType::new(subcmp, template_name)),
        }
    }

    /// Creates a new mixed concrete instance.
    pub fn new_mixed(name: String, template_name: String, layout: MixedSubcmpLayout<'ctx>) -> Self {
        let name_inputs = names::inputs(&name);
        Self {
            name,
            name_inputs,
            template_name,
            component_type: layout.component_type().into(),
            inputs: layout.inputs_type().into(),
            layout: SubcmpPrologueLayout::Mixed(layout),
        }
    }

    /// Returns binding metadata for template lowering.
    pub fn binding(
        &self,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
    ) -> SubcmpBinding<'ctx> {
        match &self.layout {
            SubcmpPrologueLayout::Uniform(subcmp) => {
                SubcmpBinding::new_uniform(self.template_name.clone(), subcmp.comp_pod(codegen))
            }
            SubcmpPrologueLayout::Mixed(layout) => {
                SubcmpBinding::new_mixed(self.template_name.clone(), layout.clone())
            }
        }
    }

    /// Generates the subcomponents prologue in the constraint function.
    ///
    /// For each subcomponent reads the corresponding struct member and binds it
    /// to the subcomponent's name.
    pub fn generate_constraint_func_prologue(
        &self,
        constrain_ctx: &mut FunctionContext<'_, 'ctx, '_, '_, '_>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        subcmp_decls: &HashMap<String, SubcmpDeclInfo<'ctx>>,
    ) -> Result<()> {
        let decl = &subcmp_decls[self.name()];
        let self_ref = constrain_ctx.func.self_value_of_constrain()?;
        constrain_ctx.block_ctx.declare_value_if_not_present(
            self.name(),
            |builder| {
                crate::shared::single_result_as_value(r#struct::readm(
                    builder,
                    decl.location(),
                    self.component_type,
                    self_ref,
                    self.name(),
                )?)
            },
            codegen.context,
        )?;
        constrain_ctx.block_ctx.declare_value_if_not_present(
            self.name_inputs(),
            |builder| {
                crate::shared::single_result_as_value(r#struct::readm(
                    builder,
                    decl.location(),
                    self.inputs,
                    self_ref,
                    self.name_inputs(),
                )?)
            },
            codegen.context,
        )?;
        Ok(())
    }

    /// Generates the operation that initializes a subcomponent.
    fn generate_initialization_value<'func, 'blk, 'val>(
        &self,
        compute_ctx: &mut FunctionContext<'_, 'ctx, 'func, 'blk, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        decl: &SubcmpDeclInfo<'ctx>,
    ) -> Result<Value<'ctx, 'val>>
    where
        'val: 'blk,
    {
        use SubcmpPrologueLayout::*;
        let memory_type = self.memory_type(codegen);
        if let Ok(comp_pod) = ArrayType::try_from(memory_type) {
            let builder = compute_ctx.builder_at_current_insertion_point(codegen.context);
            let array =
                codegen.new_array_new_op(&builder, decl.location(), comp_pod, ArrayCtor::Empty);
            return compute_ctx.append_op_ref_unnamed_result(array);
        }

        if !self.layout.is_very_concrete() {
            // If the subcomponent has parameters we defer initialization to
            // the constructor call.
            let builder = compute_ctx.builder_at_current_insertion_point(codegen.context);
            let nondet = codegen.new_nondet_at_location(&builder, decl.location(), memory_type);
            return compute_ctx.append_op_ref_unnamed_result(nondet);
        }

        let builder = compute_ctx.builder_at_current_insertion_point(codegen.context);
        let empty_params = compute_ctx.append_op_ref_unnamed_result(pod::new(
            &builder,
            decl.location(),
            &[],
            Some(codegen.pod_type(&[])),
        ))?;
        // Initialize the subcomponent here. In templated mode the subcomponent may get
        // initialized twice, once here and another in the constructor callsite.
        // In concrete mode the initialization should happen only here.
        match &self.layout {
            Uniform(subcmp_type) => self.generate_initialization_value_with_subcmp_type(
                subcmp_type,
                empty_params,
                compute_ctx,
                codegen,
                decl.location(),
            ),
            Mixed(mixed_subcmp_layout) => mixed_subcmp_layout.generate_initialization_value(
                empty_params,
                compute_ctx,
                codegen,
                decl.location(),
            ),
        }
    }

    /// Generates the initialization op of a subcomponent using the given [`SubcmpType`].
    fn generate_initialization_value_with_subcmp_type<'blk, 'val>(
        &self,
        subcmp_type: &SubcmpType<'ctx>,
        empty_params: Value<'ctx, 'val>,
        block_gen: &mut BlockGenContext<'_, 'ctx, 'blk, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
    ) -> Result<Value<'ctx, 'val>>
    where
        'val: 'blk,
    {
        let records = subcmp_type.initialize_records(
            empty_params,
            block_gen,
            codegen,
            location,
            // We don't need template parameters in this case
            None,
        )?;
        let builder = block_gen.builder_at_current_insertion_point(codegen.context);
        block_gen.append_op_ref_unnamed_result(pod::new(
            &builder,
            location,
            &wrap_pod_records(records),
            Some(subcmp_type.comp_pod(codegen).try_into()?),
        ))
    }

    /// Generates the subcomponents prologue in the compute function.
    ///
    /// For each subcomponent creates an initializer operation and binds it
    /// to the subcomponent's name. For scalar subcomponent the initializer is a
    /// `nondet` op with the type of the subcomponent's memory pod. For array subcomponent
    /// the initializer is an array of the memory pods.
    pub fn generate_compute_func_prologue<'func, 'blk, 'val>(
        &self,
        compute_ctx: &mut FunctionContext<'_, 'ctx, 'func, 'blk, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        subcmp_decls: &HashMap<String, SubcmpDeclInfo<'ctx>>,
    ) -> Result<()>
    where
        'val: 'blk,
    {
        let decl = &subcmp_decls[self.name()];
        let initialization_value =
            self.generate_initialization_value(compute_ctx, codegen, decl)?;
        compute_ctx
            .block_ctx
            .declare_value_ensure_not_present(self.name(), initialization_value)?;
        self.initialize_subcmp_array(
            *compute_ctx.block_ctx.get_named_value(self.name())?,
            compute_ctx,
            codegen,
            decl.location(),
        )?;
        let inputs_value = match self.inputs_as::<ArrayType>() {
            Ok(ty) => {
                let builder = compute_ctx.builder_at_current_insertion_point(codegen.context);
                compute_ctx.append_op_ref_unnamed_result(codegen.new_array_new_op(
                    &builder,
                    decl.location(),
                    ty,
                    ArrayCtor::Empty,
                ))?
            }
            Err(_) => {
                let builder = compute_ctx.builder_at_current_insertion_point(codegen.context);
                compute_ctx.append_op_ref_unnamed_result(pod::new(
                    &builder,
                    decl.location(),
                    &[],
                    Some(self.inputs_as()?),
                ))?
            }
        };
        compute_ctx.block_ctx.declare_value_ensure_not_present(self.name_inputs(), inputs_value)
    }

    /// Generates a loop nest that initializes a subcomponent if it's an array and the layout is
    /// very concrete.
    fn initialize_subcmp_array<'func, 'blk, 'val>(
        &self,
        comp_memory: Value<'ctx, 'val>,
        compute_ctx: &mut FunctionContext<'_, 'ctx, 'func, 'blk, 'val>,
        codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>,
        location: Location<'ctx>,
    ) -> Result<()>
    where
        'val: 'blk,
    {
        let Ok(comp_pod) = ArrayType::try_from(self.memory_type(codegen)) else { return Ok(()) };
        if !self.layout.is_very_concrete() {
            return Ok(());
        }
        let SubcmpPrologueLayout::Uniform(subcmp_type) = &self.layout else {
            unreachable!("Mixed subcomponents cannot be represented with uniform array types")
        };
        let subcmp_type = subcmp_type.scoped_to_inner();
        let builder = compute_ctx.builder_at_current_insertion_point(codegen.context);
        let empty_params = compute_ctx.append_op_ref_unnamed_result(pod::new(
            &builder,
            location,
            &[],
            Some(codegen.pod_type(&[])),
        ))?;

        compute_ctx.gen_loop_nest_from_attrs(
            codegen,
            location,
            &comp_pod.dims(),
            |block_gen, indices| {
                let comp_memory_pod = self.generate_initialization_value_with_subcmp_type(
                    &subcmp_type,
                    empty_params,
                    block_gen,
                    codegen,
                    location,
                )?;
                block_gen.append_array_write(
                    codegen,
                    comp_memory,
                    indices,
                    location,
                    comp_memory_pod,
                    None,
                )
            },
        )
    }

    /// Returns the compute-time memory type for this binding.
    fn memory_type(&self, codegen: &LlzkCodegen<'_, 'ctx, '_, impl ProgramLike>) -> Type<'ctx> {
        match &self.layout {
            SubcmpPrologueLayout::Uniform(subcmp) => subcmp.comp_pod(codegen),
            SubcmpPrologueLayout::Mixed(layout) => layout.memory_type().into(),
        }
    }

    /// Returns the inputs type casted into the given type.
    fn inputs_as<T: TryFrom<Type<'ctx>>>(&self) -> Result<T, <T as TryFrom<Type<'ctx>>>::Error> {
        T::try_from(self.inputs)
    }

    /// Returns the name of the subcomponent.
    pub fn name(&self) -> &str {
        &self.name
    }

    /// Returns the name of the inputs member for this subcomponent.
    pub fn name_inputs(&self) -> &str {
        &self.name_inputs
    }
}
