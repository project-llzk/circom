// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

pragma circom 2.0.0;

template A(nBits) {
    assert(nBits <= 512);
}

component main = A(32);

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@A::@A<[32]>>} {
// CHECK-NEXT:    poly.template @A {
// CHECK-NEXT:      poly.param @nBits
// CHECK-NEXT:      struct.def @A {
// CHECK-NEXT:        function.def @compute() -> !struct.type<@A::@A<[@nBits]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_0:[0-9a-zA-Z_.-]+]] = struct.new : <@A::@A<[@nBits]>>
// CHECK-NEXT:          %[[VAL_1:[0-9a-zA-Z_.-]+]] = poly.read_const @nBits : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_2:[0-9a-zA-Z_.-]+]] = felt.const  512 : <"bn128">
// CHECK-NEXT:          %[[START_3:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:          %[[LHS_3:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_1]], %[[START_3]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[RHS_3:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_2]], %[[START_3]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_3:[0-9a-zA-Z_.-]+]] = bool.cmp le(%[[LHS_3]], %[[RHS_3]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          bool.assert %[[VAL_3]], "assertion failed in {{.*}}:8:5: nBits <= 512"
// CHECK-NEXT:          function.return %[[VAL_0]] : !struct.type<@A::@A<[@nBits]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_4:[0-9a-zA-Z_.-]+]]: !struct.type<@A::@A<[@nBits]>>) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_5:[0-9a-zA-Z_.-]+]] = poly.read_const @nBits : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_6:[0-9a-zA-Z_.-]+]] = felt.const  512 : <"bn128">
// CHECK-NEXT:          %[[START_7:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:          %[[LHS_7:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_5]], %[[START_7]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[RHS_7:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_6]], %[[START_7]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_7:[0-9a-zA-Z_.-]+]] = bool.cmp le(%[[LHS_7]], %[[RHS_7]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          bool.assert %[[VAL_7]], "assertion failed in {{.*}}:8:5: nBits <= 512"
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
