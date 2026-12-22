// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

pragma circom 2.0.0;

function bounded(x) {
  assert(x < 100);
  return x;
}

template A(n) {
  signal input in;
  assert(in > 0 &&
         in < n);
  var y = bounded(n);
}

component main = A(5);

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@A::@A<[5]>>} {
// CHECK-NEXT:    poly.template @bounded {
// CHECK-NEXT:      poly.param @T_arg0 : !poly.tvar<@T_arg0>
// CHECK-NEXT:      poly.param @T_return : !poly.tvar<@T_return>
// CHECK-NEXT:      function.def @bounded(%[[VAL_0:[0-9a-zA-Z_.-]+]]: !poly.tvar<@T_arg0> {function.arg_name = "x"}) -> !poly.tvar<@T_return> attributes {function.allow_non_native_field_ops} {
// CHECK-NEXT:        %[[VAL_1:[0-9a-zA-Z_.-]+]] = felt.const  100 : <"bn128">
// CHECK-NEXT:        %[[VAL_2:[0-9a-zA-Z_.-]+]] = poly.unifiable_cast %[[VAL_0]] : (!poly.tvar<@T_arg0>) -> !felt.type<"bn128">
// CHECK-NEXT:        %[[START_3:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:        %[[LHS_3:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_2]], %[[START_3]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:        %[[RHS_3:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_1]], %[[START_3]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:        %[[VAL_3:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_3]], %[[RHS_3]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:        bool.assert %[[VAL_3]], "assertion failed in {{.*}}:8:3: x < 100"
// CHECK-NEXT:        %[[VAL_4:[0-9a-zA-Z_.-]+]] = poly.unifiable_cast %[[VAL_0]] : (!poly.tvar<@T_arg0>) -> !poly.tvar<@T_return>
// CHECK-NEXT:        function.return %[[VAL_4]] : !poly.tvar<@T_return>
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @A {
// CHECK-NEXT:      poly.param @n
// CHECK-NEXT:      struct.def @A {
// CHECK-NEXT:        function.def @compute(%[[VAL_5:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "in"}) -> !struct.type<@A::@A<[@n]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_6:[0-9a-zA-Z_.-]+]] = struct.new : <@A::@A<[@n]>>
// CHECK-NEXT:          %[[VAL_7:[0-9a-zA-Z_.-]+]] = poly.read_const @n : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_8:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[START_9:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:          %[[LHS_9:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_5]], %[[START_9]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[RHS_9:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_8]], %[[START_9]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_9:[0-9a-zA-Z_.-]+]] = bool.cmp gt(%[[LHS_9]], %[[RHS_9]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[START_10:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:          %[[LHS_10:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_5]], %[[START_10]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[RHS_10:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_7]], %[[START_10]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_10:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_10]], %[[RHS_10]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_11:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_9]], %[[VAL_10]] : i1, i1
// CHECK-NEXT:          bool.assert %[[VAL_11]], "assertion failed in {{.*}}:14:3: in > 0 && in < n"
// CHECK-NEXT:          %[[VAL_12:[0-9a-zA-Z_.-]+]] = function.call @bounded::@bounded(%[[VAL_7]]) : (!felt.type<"bn128">) -> !felt.type<"bn128">
// CHECK-NEXT:          function.return %[[VAL_6]] : !struct.type<@A::@A<[@n]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_13:[0-9a-zA-Z_.-]+]]: !struct.type<@A::@A<[@n]>>, %[[VAL_14:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_15:[0-9a-zA-Z_.-]+]] = poly.read_const @n : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_16:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[START_17:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:          %[[LHS_17:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_14]], %[[START_17]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[RHS_17:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_16]], %[[START_17]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_17:[0-9a-zA-Z_.-]+]] = bool.cmp gt(%[[LHS_17]], %[[RHS_17]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[START_18:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:          %[[LHS_18:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_14]], %[[START_18]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[RHS_18:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_15]], %[[START_18]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_18:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_18]], %[[RHS_18]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_19:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_17]], %[[VAL_18]] : i1, i1
// CHECK-NEXT:          bool.assert %[[VAL_19]], "assertion failed in {{.*}}:14:3: in > 0 && in < n"
// CHECK-NEXT:          %[[VAL_20:[0-9a-zA-Z_.-]+]] = function.call @bounded::@bounded(%[[VAL_15]]) : (!felt.type<"bn128">) -> !felt.type<"bn128">
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
