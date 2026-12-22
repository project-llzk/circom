// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

pragma circom 2.0.0;

template UCO() {
	for(var i = 0; i < 100; i++) {
		1 === 0;
	}
}

component main = UCO();

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@UCO::@UCO<[]>>} {
// CHECK-NEXT:    poly.template @UCO {
// CHECK-NEXT:      struct.def @UCO {
// CHECK-NEXT:        function.def @compute() -> !struct.type<@UCO::@UCO<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_0:[0-9a-zA-Z_.-]+]] = struct.new : <@UCO::@UCO<[]>>
// CHECK-NEXT:          %[[VAL_1:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_2:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_3:[0-9a-zA-Z_.-]+]] = %[[VAL_1]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_4:[0-9a-zA-Z_.-]+]] = felt.const  100 : <"bn128">
// CHECK-NEXT:            %[[START_5:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:            %[[LHS_5:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_3]], %[[START_5]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[RHS_5:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_4]], %[[START_5]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_5:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_5]], %[[RHS_5]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_5]]) %[[VAL_3]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_6:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_7:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_8:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_6]], %[[VAL_7]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_8]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          function.return %[[VAL_0]] : !struct.type<@UCO::@UCO<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_9:[0-9a-zA-Z_.-]+]]: !struct.type<@UCO::@UCO<[]>>) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_10:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_11:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_12:[0-9a-zA-Z_.-]+]] = %[[VAL_10]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_13:[0-9a-zA-Z_.-]+]] = felt.const  100 : <"bn128">
// CHECK-NEXT:            %[[START_14:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:            %[[LHS_14:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_12]], %[[START_14]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[RHS_14:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_13]], %[[START_14]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_14:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_14]], %[[RHS_14]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_14]]) %[[VAL_12]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_15:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_16:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_17:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            constrain.eq %[[VAL_16]], %[[VAL_17]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_18:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_19:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_15]], %[[VAL_18]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_19]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
