// REQUIRES: circom, llzk-opt
// RUN: mkdir -p %t.concrete %t.templated
// RUN: %circom --llzk=concrete -o %t.concrete %s
// RUN: llzk-opt --llzk-constraint-flattening %t.concrete/*_llzk/*.llzk | FileCheck %s
// RUN: %circom --llzk=templated -o %t.templated %s
// RUN: llzk-opt --llzk-constraint-flattening %t.templated/*_llzk/*.llzk | FileCheck %s
// END.

pragma circom 2.0.0;

template Descending(k) {
    signal input a[k-1];
    signal output b[k-1];
    for (var i = k - 2; i >= 0; i--) {
        b[i] <== a[i];
    }
}

component main = Descending(3);

// The specialized compute guard must still depend on i after canonicalization.
// CHECK: llzk.main = !struct.type<@[[MAIN:[0-9a-zA-Z_.-]+]]>
// CHECK: struct.def @[[MAIN]] {
// CHECK: function.def @compute(
// CHECK: %[[GUARD:[0-9a-zA-Z_.-]+]] = bool.cmp ge(
// CHECK-NEXT: scf.condition(%[[GUARD]])

// Flattening must visit indices 1 and 0, then stop when i wraps to p - 1.
// CHECK: function.def @constrain(
// CHECK-NOT: scf.while
// CHECK: arith.constant 1 : index
// CHECK: constrain.eq
// CHECK: arith.constant 0 : index
// CHECK: constrain.eq
// CHECK-NOT: constrain.eq
// CHECK: function.return
