// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

pragma circom 2.0.0;

template A() {
    signal input in[17][13];
    signal output out;

    var sum = 0;
    for(var i = 0; i < 17; i++) {
        var tmp[13];
        tmp = in[i];

        sum += tmp[i % 13];
    }
}

component main = A();

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@A::@A<[]>>} {
// CHECK-NEXT:    module @global {
// CHECK-NEXT:      global.def const @array_const_0 : !array.type<13 x !felt.type<"bn128">> = [ 0 : <"bn128">,  0 : <"bn128">,  0 : <"bn128">,  0 : <"bn128">,  0 : <"bn128">,  0 : <"bn128">,  0 : <"bn128">,  0 : <"bn128">,  0 : <"bn128">,  0 : <"bn128">,  0 : <"bn128">,  0 : <"bn128">,  0 : <"bn128">]
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @A {
// CHECK-NEXT:      struct.def @A {
// CHECK-NEXT:        struct.member @out : !felt.type<"bn128"> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_0:[0-9a-zA-Z_.-]+]]: !array.type<17,13 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@A::@A<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_1:[0-9a-zA-Z_.-]+]] = struct.new : <@A::@A<[]>>
// CHECK-NEXT:          %[[VAL_2:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_3:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_4:[0-9a-zA-Z_.-]+]]:2 = scf.while (%[[VAL_5:[0-9a-zA-Z_.-]+]] = %[[VAL_3]], %[[VAL_6:[0-9a-zA-Z_.-]+]] = %[[VAL_2]]) : (!felt.type<"bn128">, !felt.type<"bn128">) -> (!felt.type<"bn128">, !felt.type<"bn128">) {
// CHECK-NEXT:            %[[VAL_7:[0-9a-zA-Z_.-]+]] = felt.const  17 : <"bn128">
// CHECK-NEXT:            %[[START_8:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:            %[[LHS_8:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_5]], %[[START_8]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[RHS_8:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_7]], %[[START_8]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_8:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_8]], %[[RHS_8]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_8]]) %[[VAL_5]], %[[VAL_6]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_9:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">, %[[VAL_10:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_12:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_0 : !array.type<13 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_13:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_9]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_14:[0-9a-zA-Z_.-]+]] = array.extract %[[VAL_0]]{{\[}}%[[VAL_13]]] : <17,13 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_15:[0-9a-zA-Z_.-]+]] = felt.const  13 : <"bn128">
// CHECK-NEXT:            %[[VAL_16:[0-9a-zA-Z_.-]+]] = felt.umod %[[VAL_9]], %[[VAL_15]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_17:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_16]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_18:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_14]]{{\[}}%[[VAL_17]]] : <13 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_19:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_10]], %[[VAL_18]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_20:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_21:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_9]], %[[VAL_20]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_21]], %[[VAL_19]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          function.return %[[VAL_1]] : !struct.type<@A::@A<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_22:[0-9a-zA-Z_.-]+]]: !struct.type<@A::@A<[]>>, %[[VAL_23:[0-9a-zA-Z_.-]+]]: !array.type<17,13 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_24:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_22]][@out] : <@A::@A<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_25:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_26:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_27:[0-9a-zA-Z_.-]+]]:2 = scf.while (%[[VAL_28:[0-9a-zA-Z_.-]+]] = %[[VAL_26]], %[[VAL_29:[0-9a-zA-Z_.-]+]] = %[[VAL_25]]) : (!felt.type<"bn128">, !felt.type<"bn128">) -> (!felt.type<"bn128">, !felt.type<"bn128">) {
// CHECK-NEXT:            %[[VAL_30:[0-9a-zA-Z_.-]+]] = felt.const  17 : <"bn128">
// CHECK-NEXT:            %[[START_31:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:            %[[LHS_31:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_28]], %[[START_31]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[RHS_31:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_30]], %[[START_31]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_31:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_31]], %[[RHS_31]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_31]]) %[[VAL_28]], %[[VAL_29]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_32:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">, %[[VAL_33:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_35:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_0 : !array.type<13 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_36:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_32]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_37:[0-9a-zA-Z_.-]+]] = array.extract %[[VAL_23]]{{\[}}%[[VAL_36]]] : <17,13 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_38:[0-9a-zA-Z_.-]+]] = felt.const  13 : <"bn128">
// CHECK-NEXT:            %[[VAL_39:[0-9a-zA-Z_.-]+]] = felt.umod %[[VAL_32]], %[[VAL_38]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_40:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_39]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_41:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_37]]{{\[}}%[[VAL_40]]] : <13 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_42:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_33]], %[[VAL_41]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_43:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_44:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_32]], %[[VAL_43]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_44]], %[[VAL_42]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
