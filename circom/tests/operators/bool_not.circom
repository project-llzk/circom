// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

pragma circom 2.0.0;

template BoolNot() {
    signal input a, b;
    signal output out;

    out <-- !(a < b);
}

component main = BoolNot();

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@BoolNot::@BoolNot<[]>>} {
// CHECK-NEXT:    poly.template @BoolNot {
// CHECK-NEXT:      struct.def @BoolNot {
// CHECK-NEXT:        struct.member @out : !felt.type<"bn128"> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_0:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "a"}, %[[VAL_1:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "b"}) -> !struct.type<@BoolNot::@BoolNot<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_2:[0-9a-zA-Z_.-]+]] = struct.new : <@BoolNot::@BoolNot<[]>>
// CHECK-NEXT:          %[[START_3:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:          %[[LHS_3:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_0]], %[[START_3]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[RHS_3:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_1]], %[[START_3]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_3:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_3]], %[[RHS_3]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_4:[0-9a-zA-Z_.-]+]] = bool.not %[[VAL_3]] : i1
// CHECK-NEXT:          %[[VAL_5:[0-9a-zA-Z_.-]+]] = cast.tofelt %[[VAL_4]] : i1, !felt.type<"bn128">
// CHECK-NEXT:          struct.writem %[[VAL_2]][@out] = %[[VAL_5]] : <@BoolNot::@BoolNot<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          function.return %[[VAL_2]] : !struct.type<@BoolNot::@BoolNot<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_6:[0-9a-zA-Z_.-]+]]: !struct.type<@BoolNot::@BoolNot<[]>>, %[[VAL_7:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "a"}, %[[VAL_8:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "b"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_9:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_6]][@out] : <@BoolNot::@BoolNot<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
