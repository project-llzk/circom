# Subcomponent lowering

This document gives a high-level overview of how subcomponents are lowered to
LLZK.

## 1. Subcomponent detection

During the *declaration info* phase, the backend collects all the subcomponent
declarations and the instances assigned to them. For each declaration, the
backend collects the name of the subcomponent and the dimensions if it was
declared as an array of subcomponents.

For each instance, the backend collects the type that was instantiated for that
subcomponent. Scalar subcomponents and arrays whose instances all have the same
type are lowered to a single struct type or an array of it.

```
component a;
a = A(X);

component b[N];
b[0] = B(X);
b[1] = B(X);
```

In `--llzk concrete` mode, an array whose instances have different types is a
*mixed* subcomponent array:

```
component c[N];
c[0] = C(X);
c[1] = C(Y);
```

Each concrete index gets a record named after its indices (`idx_0`, `idx_1`,
...). The struct member holding the components is a pod with one record per
instance (`@idx_0: !struct.type<@C_0>`, ...). The compute-time memory and the
`$inputs` member are flat pods: every leaf of an instance's memory or inputs pod
is its own record (`@idx_0$count`, `@idx_0$comp`, `@idx_0$in`, ...), so no pod
is nested in another. Code that works on one instance reads its leaves into a
temporary pod of the instance's type and writes them back afterwards
(`read_mixed_entry` / `write_mixed_entry`). Dynamic indices are dispatched with
an `scf.if` per instance.

For each subcomponent detected in this phase the backend creates a field in the
struct and adds the name to the scope in preparation for lowering.

## 2. Subcomponent lowering

### Subcomponent constructors

Call expressions that create a new subcomponent are translated to calls to
`@compute`/`@constrain`. Since the call is an expression, it needs to return a
value. In the case of `@compute` that is the operation's result and in the case
of `@constrain` that is the first argument of the function. Refering to a
subcomponent by name is refering to this value. The second piece of the
construction is an assign var statement. When a variable tied to a subcomponent
gets assigned it does different things depending on the function. In `@compute`,
it updates the value with the result of lowering the right hand expression. In
the case of `@constrain` the value gets replaced with a `struct.readm` that
reads the field with the same name as the subcomponent.

The inputs of the template (the arguments of `@compute` and `@constrain`) are
filled with `llzk.nondet` placeholders.

### Subcomponent signal write

When a subcomponent signal is assigned (with either `<--` or `<==`) the backend
first finds what argument number corresponds to the signal. Then replaces the
corresponding argument with the value generated from the right hand expression.
Lastly, reorders the operations if it's necessary for ensuring dominance. In the
case of `<==` this process is done for both `@compute` and `@constrain`, while
for `<--` it only does it for `@compute`.

For the handling of `===` see below.

### Subcomponent signal read

When reading a subcomponent signal the backend first checks if it's an input or
an output (or intermediate, which is an error). If the signal is an input then
locates the corresponding argument to the function, similar to how writing
works. If the signal is an output generates a `struct.readm` operation that
reads the signal from the subcomponent.

## 3. Subcomponent writing

Once lowering is complete, the backend inserts `struct.writem` operations for
each subcomponent using the value in the scope associated to the subcomponent's
name.
