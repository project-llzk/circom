// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

pragma circom 2.0.0;

function earlyReturnFn(in) {
    for (var i = 0; i < 6; i++) {
        if (i == 0) {
            return in;
        }
        assert(0 == 1); // Semantically unreachable because `i == 0` will always hit first
    }
    return -1; // Semantically unreachable because `i == 0` will always hit first
}

template EarlyReturn() {
    signal input inp;
    signal output outp;

    outp <== earlyReturnFn(inp);
}

component main = EarlyReturn();

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@EarlyReturn::@EarlyReturn<[]>>} {
// CHECK-NEXT:    poly.template @earlyReturnFn {
// CHECK-NEXT:      poly.param @T_arg0 : !poly.tvar<@T_arg0>
// CHECK-NEXT:      poly.param @T_return : !poly.tvar<@T_return>
// CHECK-NEXT:      function.def @earlyReturnFn(%[[VAL_0:[0-9a-zA-Z_.-]+]]: !poly.tvar<@T_arg0> {function.arg_name = "in"}) -> !poly.tvar<@T_return> attributes {function.allow_non_native_field_ops} {
// CHECK-NEXT:        %[[VAL_1:[0-9a-zA-Z_.-]+]] = llzk.nondet : !poly.tvar<@T_return>
// CHECK-NEXT:        %[[VAL_2:[0-9a-zA-Z_.-]+]] = arith.constant false
// CHECK-NEXT:        %[[VAL_3:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:        %[[VAL_4:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_5:[0-9a-zA-Z_.-]+]] = %[[VAL_2]], %[[VAL_6:[0-9a-zA-Z_.-]+]] = %[[VAL_1]], %[[VAL_7:[0-9a-zA-Z_.-]+]] = %[[VAL_3]]) : (i1, !poly.tvar<@T_return>, !felt.type<"bn128">) -> (i1, !poly.tvar<@T_return>, !felt.type<"bn128">) {
// CHECK-NEXT:          %[[VAL_8:[0-9a-zA-Z_.-]+]] = felt.const  6 : <"bn128">
// CHECK-NEXT:          %[[START_9:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:          %[[LHS_9:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_7]], %[[START_9]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[RHS_9:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_8]], %[[START_9]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_9:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_9]], %[[RHS_9]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_10:[0-9a-zA-Z_.-]+]] = bool.not %[[VAL_5]] : i1
// CHECK-NEXT:          %[[VAL_11:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_10]], %[[VAL_9]] : i1, i1
// CHECK-NEXT:          scf.condition(%[[VAL_11]]) %[[VAL_5]], %[[VAL_6]], %[[VAL_7]] : i1, !poly.tvar<@T_return>, !felt.type<"bn128">
// CHECK-NEXT:        } do {
// CHECK-NEXT:        ^bb0(%[[VAL_12:[0-9a-zA-Z_.-]+]]: i1, %[[VAL_13:[0-9a-zA-Z_.-]+]]: !poly.tvar<@T_return>, %[[VAL_14:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:          %[[VAL_15:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_16:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_14]], %[[VAL_15]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_17:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_16]] -> (i1, !poly.tvar<@T_arg0>) {
// CHECK-NEXT:            %[[VAL_18:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:            scf.yield %[[VAL_18]], %[[VAL_0]] : i1, !poly.tvar<@T_arg0>
// CHECK-NEXT:          } else {
// CHECK-NEXT:            %[[VAL_19:[0-9a-zA-Z_.-]+]] = arith.constant false
// CHECK-NEXT:            %[[VAL_20:[0-9a-zA-Z_.-]+]] = poly.unifiable_cast %[[VAL_13]] : (!poly.tvar<@T_return>) -> !poly.tvar<@T_arg0>
// CHECK-NEXT:            scf.yield %[[VAL_19]], %[[VAL_20]] : i1, !poly.tvar<@T_arg0>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_21:[0-9a-zA-Z_.-]+]] = poly.unifiable_cast %[[VAL_17]]#1 : (!poly.tvar<@T_arg0>) -> !poly.tvar<@T_return>
// CHECK-NEXT:          %[[VAL_22:[0-9a-zA-Z_.-]+]]:3 = scf.if %[[VAL_17]]#0 -> (i1, !poly.tvar<@T_return>, !felt.type<"bn128">) {
// CHECK-NEXT:            %[[VAL_23:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:            %[[VAL_24:[0-9a-zA-Z_.-]+]] = llzk.nondet : !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_23]], %[[VAL_21]], %[[VAL_24]] : i1, !poly.tvar<@T_return>, !felt.type<"bn128">
// CHECK-NEXT:          } else {
// CHECK-NEXT:            %[[VAL_25:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_26:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_27:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_25]], %[[VAL_26]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            bool.assert %[[VAL_27]], "assertion failed in {{.*}}:12:9: 0 == 1"
// CHECK-NEXT:            %[[VAL_28:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_29:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_14]], %[[VAL_28]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_17]]#0, %[[VAL_21]], %[[VAL_29]] : i1, !poly.tvar<@T_return>, !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          scf.yield %[[VAL_22]]#0, %[[VAL_22]]#1, %[[VAL_22]]#2 : i1, !poly.tvar<@T_return>, !felt.type<"bn128">
// CHECK-NEXT:        }
// CHECK-NEXT:        %[[VAL_30:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_4]]#0 -> (!poly.tvar<@T_return>) {
// CHECK-NEXT:          scf.yield %[[VAL_4]]#1 : !poly.tvar<@T_return>
// CHECK-NEXT:        } else {
// CHECK-NEXT:          %[[VAL_31:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          %[[VAL_32:[0-9a-zA-Z_.-]+]] = felt.neg %[[VAL_31]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_33:[0-9a-zA-Z_.-]+]] = poly.unifiable_cast %[[VAL_32]] : (!felt.type<"bn128">) -> !poly.tvar<@T_return>
// CHECK-NEXT:          scf.yield %[[VAL_33]] : !poly.tvar<@T_return>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.return %[[VAL_30]] : !poly.tvar<@T_return>
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @EarlyReturn {
// CHECK-NEXT:      struct.def @EarlyReturn {
// CHECK-NEXT:        struct.member @outp : !felt.type<"bn128"> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_34:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "inp"}) -> !struct.type<@EarlyReturn::@EarlyReturn<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_35:[0-9a-zA-Z_.-]+]] = struct.new : <@EarlyReturn::@EarlyReturn<[]>>
// CHECK-NEXT:          %[[VAL_36:[0-9a-zA-Z_.-]+]] = function.call @earlyReturnFn::@earlyReturnFn(%[[VAL_34]]) : (!felt.type<"bn128">) -> !felt.type<"bn128">
// CHECK-NEXT:          struct.writem %[[VAL_35]][@outp] = %[[VAL_36]] : <@EarlyReturn::@EarlyReturn<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          function.return %[[VAL_35]] : !struct.type<@EarlyReturn::@EarlyReturn<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_37:[0-9a-zA-Z_.-]+]]: !struct.type<@EarlyReturn::@EarlyReturn<[]>>, %[[VAL_38:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "inp"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_39:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_37]][@outp] : <@EarlyReturn::@EarlyReturn<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_40:[0-9a-zA-Z_.-]+]] = function.call @earlyReturnFn::@earlyReturnFn(%[[VAL_38]]) : (!felt.type<"bn128">) -> !felt.type<"bn128">
// CHECK-NEXT:          constrain.eq %[[VAL_39]], %[[VAL_40]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
