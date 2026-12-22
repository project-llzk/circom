// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

pragma circom 2.0.0;

template right(N1,N2){
    signal input in;
    var x = 2;
    var t = 5;
    if(N1 > N2){
      t = 2;
    }
    x === t;
}

component main = right(10, 5);

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@right::@right<[10, 5]>>} {
// CHECK-NEXT:    poly.template @right {
// CHECK-NEXT:      poly.param @N1
// CHECK-NEXT:      poly.param @N2
// CHECK-NEXT:      struct.def @right {
// CHECK-NEXT:        function.def @compute(%[[VAL_0:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "in"}) -> !struct.type<@right::@right<[@N1, @N2]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_1:[0-9a-zA-Z_.-]+]] = struct.new : <@right::@right<[@N1, @N2]>>
// CHECK-NEXT:          %[[VAL_2:[0-9a-zA-Z_.-]+]] = poly.read_const @N1 : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_3:[0-9a-zA-Z_.-]+]] = poly.read_const @N2 : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_5:[0-9a-zA-Z_.-]+]] = felt.const  5 : <"bn128">
// CHECK-NEXT:          %[[START_6:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:          %[[LHS_6:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_2]], %[[START_6]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[RHS_6:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_3]], %[[START_6]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_6:[0-9a-zA-Z_.-]+]] = bool.cmp gt(%[[LHS_6]], %[[RHS_6]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_7:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_6]] -> (!felt.type<"bn128">) {
// CHECK-NEXT:            %[[VAL_8:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_8]] : !felt.type<"bn128">
// CHECK-NEXT:          } else {
// CHECK-NEXT:            scf.yield %[[VAL_5]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          function.return %[[VAL_1]] : !struct.type<@right::@right<[@N1, @N2]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_9:[0-9a-zA-Z_.-]+]]: !struct.type<@right::@right<[@N1, @N2]>>, %[[VAL_10:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_11:[0-9a-zA-Z_.-]+]] = poly.read_const @N1 : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_12:[0-9a-zA-Z_.-]+]] = poly.read_const @N2 : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_13:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:          %[[VAL_14:[0-9a-zA-Z_.-]+]] = felt.const  5 : <"bn128">
// CHECK-NEXT:          %[[START_15:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:          %[[LHS_15:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_11]], %[[START_15]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[RHS_15:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_12]], %[[START_15]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_15:[0-9a-zA-Z_.-]+]] = bool.cmp gt(%[[LHS_15]], %[[RHS_15]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_16:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_15]] -> (!felt.type<"bn128">) {
// CHECK-NEXT:            %[[VAL_17:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_17]] : !felt.type<"bn128">
// CHECK-NEXT:          } else {
// CHECK-NEXT:            scf.yield %[[VAL_14]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          constrain.eq %[[VAL_13]], %[[VAL_16]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
