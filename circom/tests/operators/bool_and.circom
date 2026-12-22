// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

pragma circom 2.0.0;

template BoolAnd() {
    signal input a, b;
    signal output out;

    out <-- a > 0 && b > 0;
}

component main = BoolAnd();

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@BoolAnd::@BoolAnd<[]>>} {
// CHECK-NEXT:    poly.template @BoolAnd {
// CHECK-NEXT:      struct.def @BoolAnd {
// CHECK-NEXT:        struct.member @out : !felt.type<"bn128"> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_0:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "a"}, %[[VAL_1:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "b"}) -> !struct.type<@BoolAnd::@BoolAnd<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_2:[0-9a-zA-Z_.-]+]] = struct.new : <@BoolAnd::@BoolAnd<[]>>
// CHECK-NEXT:          %[[VAL_3:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[START_4:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:          %[[LHS_4:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_0]], %[[START_4]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[RHS_4:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_3]], %[[START_4]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_4:[0-9a-zA-Z_.-]+]] = bool.cmp gt(%[[LHS_4]], %[[RHS_4]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_5:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[START_6:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:          %[[LHS_6:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_1]], %[[START_6]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[RHS_6:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_5]], %[[START_6]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_6:[0-9a-zA-Z_.-]+]] = bool.cmp gt(%[[LHS_6]], %[[RHS_6]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_7:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_4]], %[[VAL_6]] : i1, i1
// CHECK-NEXT:          %[[VAL_8:[0-9a-zA-Z_.-]+]] = cast.tofelt %[[VAL_7]] : i1, !felt.type<"bn128">
// CHECK-NEXT:          struct.writem %[[VAL_2]][@out] = %[[VAL_8]] : <@BoolAnd::@BoolAnd<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          function.return %[[VAL_2]] : !struct.type<@BoolAnd::@BoolAnd<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_9:[0-9a-zA-Z_.-]+]]: !struct.type<@BoolAnd::@BoolAnd<[]>>, %[[VAL_10:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "a"}, %[[VAL_11:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "b"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_12:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_9]][@out] : <@BoolAnd::@BoolAnd<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
