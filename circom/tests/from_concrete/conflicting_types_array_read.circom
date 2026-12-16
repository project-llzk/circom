// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk=concrete --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

pragma circom 2.0.0;

template Inner(P) {
    signal input in[4];
    signal output out[4];
    for (var k = 0; k < 4; k++) {
        out[k] <== in[k] + P;
    }
}

template Outer() {
    signal input in[8];
    signal output out[8];

    component inner[2];
    signal mid[2 * 4];

    for (var i = 0; i < 8; i++) {
        mid[i] <== in[i];
    }

    for (var i = 0; i < 2; i++) {
        inner[i] = Inner(i);
        for (var k = 0; k < 4; k++) {
            inner[i].in[k] <== mid[i * 4 + k];
        }
    }

    for (var i = 0; i < 2; i++) {
        for (var k = 0; k < 4; k++) {
            out[i * 4 + k] <== inner[i].out[k];
        }
    }
}

component main = Outer();

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@Outer_2::@Outer_2<[]>>} {
// CHECK-NEXT:    poly.template @Inner_0 {
// CHECK-NEXT:      struct.def @Inner_0 {
// CHECK-NEXT:        struct.member @out : !array.type<4 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_0:[0-9a-zA-Z_.-]+]]: !array.type<4 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@Inner_0::@Inner_0<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_1:[0-9a-zA-Z_.-]+]] = struct.new : <@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:          %[[VAL_2:[0-9a-zA-Z_.-]+]] = llzk.nondet : !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_3:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_4:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_5:[0-9a-zA-Z_.-]+]] = %[[VAL_3]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_6:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:            %[[VAL_7:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_5]], %[[VAL_6]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_7]]) %[[VAL_5]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_8:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_9:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_8]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_10:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_0]]{{\[}}%[[VAL_9]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_11:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_12:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_10]], %[[VAL_11]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_13:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_8]] : !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_2]]{{\[}}%[[VAL_13]]] = %[[VAL_12]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_14:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_15:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_8]], %[[VAL_14]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_15]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_1]][@out] = %[[VAL_2]] : <@Inner_0::@Inner_0<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_1]] : !struct.type<@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_16:[0-9a-zA-Z_.-]+]]: !struct.type<@Inner_0::@Inner_0<[]>>, %[[VAL_17:[0-9a-zA-Z_.-]+]]: !array.type<4 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_18:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_16]][@out] : <@Inner_0::@Inner_0<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_19:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_20:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_21:[0-9a-zA-Z_.-]+]] = %[[VAL_19]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_22:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:            %[[VAL_23:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_21]], %[[VAL_22]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_23]]) %[[VAL_21]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_24:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_25:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_24]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_26:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_17]]{{\[}}%[[VAL_25]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_27:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_28:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_26]], %[[VAL_27]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_29:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_24]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_30:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_18]]{{\[}}%[[VAL_29]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            constrain.eq %[[VAL_30]], %[[VAL_28]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_31:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_32:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_24]], %[[VAL_31]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_32]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Inner_1 {
// CHECK-NEXT:      struct.def @Inner_1 {
// CHECK-NEXT:        struct.member @out : !array.type<4 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_33:[0-9a-zA-Z_.-]+]]: !array.type<4 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@Inner_1::@Inner_1<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_34:[0-9a-zA-Z_.-]+]] = struct.new : <@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:          %[[VAL_35:[0-9a-zA-Z_.-]+]] = llzk.nondet : !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_36:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_37:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_38:[0-9a-zA-Z_.-]+]] = %[[VAL_36]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_39:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:            %[[VAL_40:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_38]], %[[VAL_39]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_40]]) %[[VAL_38]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_41:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_42:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_41]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_43:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_33]]{{\[}}%[[VAL_42]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_44:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_45:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_43]], %[[VAL_44]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_46:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_41]] : !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_35]]{{\[}}%[[VAL_46]]] = %[[VAL_45]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_47:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_48:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_41]], %[[VAL_47]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_48]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_34]][@out] = %[[VAL_35]] : <@Inner_1::@Inner_1<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_34]] : !struct.type<@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_49:[0-9a-zA-Z_.-]+]]: !struct.type<@Inner_1::@Inner_1<[]>>, %[[VAL_50:[0-9a-zA-Z_.-]+]]: !array.type<4 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_51:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_49]][@out] : <@Inner_1::@Inner_1<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_52:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_53:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_54:[0-9a-zA-Z_.-]+]] = %[[VAL_52]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_55:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:            %[[VAL_56:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_54]], %[[VAL_55]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_56]]) %[[VAL_54]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_57:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_58:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_57]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_59:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_50]]{{\[}}%[[VAL_58]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_60:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_61:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_59]], %[[VAL_60]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_62:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_57]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_63:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_51]]{{\[}}%[[VAL_62]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            constrain.eq %[[VAL_63]], %[[VAL_61]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_64:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_65:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_57]], %[[VAL_64]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_65]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Outer_2 {
// CHECK-NEXT:      struct.def @Outer_2 {
// CHECK-NEXT:        struct.member @out : !array.type<8 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        struct.member @mid : !array.type<8 x !felt.type<"bn128">> {signal}
// CHECK-NEXT:        struct.member @inner : !pod.type<[@idx_0: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1: !struct.type<@Inner_1::@Inner_1<[]>>]>
// CHECK-NEXT:        struct.member @inner$inputs : !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]> {signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_66:[0-9a-zA-Z_.-]+]]: !array.type<8 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@Outer_2::@Outer_2<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_67:[0-9a-zA-Z_.-]+]] = struct.new : <@Outer_2::@Outer_2<[]>>
// CHECK-NEXT:          %[[VAL_68:[0-9a-zA-Z_.-]+]] = llzk.nondet : !array.type<8 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_69:[0-9a-zA-Z_.-]+]] = llzk.nondet : !array.type<8 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_70:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:          %[[VAL_71:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:          %[[VAL_72:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0$count = %[[VAL_70]], @idx_1$count = %[[VAL_71]] }  : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>
// CHECK-NEXT:          %[[VAL_73:[0-9a-zA-Z_.-]+]] = pod.new : <[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_74:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_75:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_76:[0-9a-zA-Z_.-]+]] = %[[VAL_74]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_77:[0-9a-zA-Z_.-]+]] = felt.const  8 : <"bn128">
// CHECK-NEXT:            %[[VAL_78:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_76]], %[[VAL_77]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_78]]) %[[VAL_76]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_79:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_80:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_79]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_81:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_66]]{{\[}}%[[VAL_80]]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_82:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_79]] : !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_68]]{{\[}}%[[VAL_82]]] = %[[VAL_81]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_83:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_84:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_79]], %[[VAL_83]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_84]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_85:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_86:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_87:[0-9a-zA-Z_.-]+]] = %[[VAL_85]], %[[VAL_88:[0-9a-zA-Z_.-]+]] = %[[VAL_72]], %[[VAL_89:[0-9a-zA-Z_.-]+]] = %[[VAL_73]]) : (!felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>) -> (!felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:            %[[VAL_90:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_91:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_87]], %[[VAL_90]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_91]]) %[[VAL_87]], %[[VAL_88]], %[[VAL_89]] : !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_92:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">, %[[VAL_93:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, %[[VAL_94:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>):
// CHECK-NEXT:            %[[VAL_95:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_96:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_97:[0-9a-zA-Z_.-]+]] = %[[VAL_93]], %[[VAL_98:[0-9a-zA-Z_.-]+]] = %[[VAL_94]], %[[VAL_99:[0-9a-zA-Z_.-]+]] = %[[VAL_95]]) : (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !felt.type<"bn128">) -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !felt.type<"bn128">) {
// CHECK-NEXT:              %[[VAL_100:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[VAL_101:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_99]], %[[VAL_100]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_101]]) %[[VAL_97]], %[[VAL_98]], %[[VAL_99]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_102:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, %[[VAL_103:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, %[[VAL_104:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_105:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[VAL_106:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_92]], %[[VAL_105]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_107:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_106]], %[[VAL_104]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_108:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_107]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_109:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_68]]{{\[}}%[[VAL_108]]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_110:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_92]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_111:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:              %[[VAL_112:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_113:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_110]], %[[VAL_112]] : index
// CHECK-NEXT:              %[[VAL_114:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_111]], %[[VAL_113]] : i1, i1
// CHECK-NEXT:              %[[VAL_115:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_116:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_110]], %[[VAL_115]] : index
// CHECK-NEXT:              %[[VAL_117:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_111]], %[[VAL_116]] : i1, i1
// CHECK-NEXT:              %[[VAL_118:[0-9a-zA-Z_.-]+]]:2 = scf.execute_region -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                %[[VAL_119:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_117]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                  %[[VAL_120:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_102]][@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_121:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_102]][@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !struct.type<@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:                  %[[VAL_122:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                  %[[VAL_123:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_120]], @comp = %[[VAL_121]], @params = %[[VAL_122]] }  : <[@count: index, @comp: !struct.type<@Inner_1::@Inner_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                  %[[VAL_124:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_103]][@idx_1$in] : <[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_125:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_124]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  %[[VAL_126:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_125]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_127:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_104]] : !felt.type<"bn128">
// CHECK-NEXT:                  array.write %[[VAL_126]]{{\[}}%[[VAL_127]]] = %[[VAL_109]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                  pod.write %[[VAL_125]][@in] = %[[VAL_126]] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_128:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_125]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  pod.write %[[VAL_103]][@idx_1$in] = %[[VAL_128]] : <[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_129:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_123]][@count] : <[@count: index, @comp: !struct.type<@Inner_1::@Inner_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_130:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:                  %[[VAL_131:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_129]], %[[VAL_130]] : index
// CHECK-NEXT:                  pod.write %[[VAL_123]][@count] = %[[VAL_131]] : <[@count: index, @comp: !struct.type<@Inner_1::@Inner_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_132:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                  %[[VAL_133:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_131]], %[[VAL_132]] : index
// CHECK-NEXT:                  scf.if %[[VAL_133]] {
// CHECK-NEXT:                    %[[VAL_134:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_123]][@params] : <[@count: index, @comp: !struct.type<@Inner_1::@Inner_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                    %[[VAL_135:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_125]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_136:[0-9a-zA-Z_.-]+]] = function.call @Inner_1::@Inner_1::@compute(%[[VAL_135]]) : (!array.type<4 x !felt.type<"bn128">>) -> !struct.type<@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:                    pod.write %[[VAL_123]][@comp] = %[[VAL_136]] : <[@count: index, @comp: !struct.type<@Inner_1::@Inner_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:                  }
// CHECK-NEXT:                  %[[VAL_137:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_123]][@count] : <[@count: index, @comp: !struct.type<@Inner_1::@Inner_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  pod.write %[[VAL_102]][@idx_1$count] = %[[VAL_137]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_138:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_123]][@comp] : <[@count: index, @comp: !struct.type<@Inner_1::@Inner_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:                  pod.write %[[VAL_102]][@idx_1$comp] = %[[VAL_138]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !struct.type<@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:                  %[[VAL_139:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_123]][@params] : <[@count: index, @comp: !struct.type<@Inner_1::@Inner_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                  scf.yield %[[VAL_102]], %[[VAL_103]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:                } else {
// CHECK-NEXT:                  %[[VAL_140:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_114]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                    %[[VAL_141:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_102]][@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, index
// CHECK-NEXT:                    %[[VAL_142:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_102]][@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !struct.type<@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:                    %[[VAL_143:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                    %[[VAL_144:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_141]], @comp = %[[VAL_142]], @params = %[[VAL_143]] }  : <[@count: index, @comp: !struct.type<@Inner_0::@Inner_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                    %[[VAL_145:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_103]][@idx_0$in] : <[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_146:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_145]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:                    %[[VAL_147:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_146]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_148:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_104]] : !felt.type<"bn128">
// CHECK-NEXT:                    array.write %[[VAL_147]]{{\[}}%[[VAL_148]]] = %[[VAL_109]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                    pod.write %[[VAL_146]][@in] = %[[VAL_147]] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_149:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_146]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                    pod.write %[[VAL_103]][@idx_0$in] = %[[VAL_149]] : <[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_150:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_144]][@count] : <[@count: index, @comp: !struct.type<@Inner_0::@Inner_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    %[[VAL_151:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:                    %[[VAL_152:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_150]], %[[VAL_151]] : index
// CHECK-NEXT:                    pod.write %[[VAL_144]][@count] = %[[VAL_152]] : <[@count: index, @comp: !struct.type<@Inner_0::@Inner_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    %[[VAL_153:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                    %[[VAL_154:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_152]], %[[VAL_153]] : index
// CHECK-NEXT:                    scf.if %[[VAL_154]] {
// CHECK-NEXT:                      %[[VAL_155:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_144]][@params] : <[@count: index, @comp: !struct.type<@Inner_0::@Inner_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                      %[[VAL_156:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_146]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                      %[[VAL_157:[0-9a-zA-Z_.-]+]] = function.call @Inner_0::@Inner_0::@compute(%[[VAL_156]]) : (!array.type<4 x !felt.type<"bn128">>) -> !struct.type<@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:                      pod.write %[[VAL_144]][@comp] = %[[VAL_157]] : <[@count: index, @comp: !struct.type<@Inner_0::@Inner_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:                    }
// CHECK-NEXT:                    %[[VAL_158:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_144]][@count] : <[@count: index, @comp: !struct.type<@Inner_0::@Inner_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    pod.write %[[VAL_102]][@idx_0$count] = %[[VAL_158]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, index
// CHECK-NEXT:                    %[[VAL_159:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_144]][@comp] : <[@count: index, @comp: !struct.type<@Inner_0::@Inner_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:                    pod.write %[[VAL_102]][@idx_0$comp] = %[[VAL_159]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !struct.type<@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:                    %[[VAL_160:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_144]][@params] : <[@count: index, @comp: !struct.type<@Inner_0::@Inner_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                    scf.yield %[[VAL_102]], %[[VAL_103]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  } else {
// CHECK-NEXT:                    scf.yield %[[VAL_102]], %[[VAL_103]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  }
// CHECK-NEXT:                  scf.yield %[[VAL_140]]#0, %[[VAL_140]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:                }
// CHECK-NEXT:                scf.yield %[[VAL_119]]#0, %[[VAL_119]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_161:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_162:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_104]], %[[VAL_161]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_118]]#0, %[[VAL_118]]#1, %[[VAL_162]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_163:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_164:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_92]], %[[VAL_163]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_164]], %[[VAL_96]]#0, %[[VAL_96]]#1 : !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_165:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_166:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_167:[0-9a-zA-Z_.-]+]] = %[[VAL_165]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_168:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_169:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_167]], %[[VAL_168]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_169]]) %[[VAL_167]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_170:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_171:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_172:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_173:[0-9a-zA-Z_.-]+]] = %[[VAL_171]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:              %[[VAL_174:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[VAL_175:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_173]], %[[VAL_174]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_175]]) %[[VAL_173]] : !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_176:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_177:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_170]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_178:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:              %[[VAL_179:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_180:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_177]], %[[VAL_179]] : index
// CHECK-NEXT:              %[[VAL_181:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_178]], %[[VAL_180]] : i1, i1
// CHECK-NEXT:              %[[VAL_182:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_183:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_177]], %[[VAL_182]] : index
// CHECK-NEXT:              %[[VAL_184:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_178]], %[[VAL_183]] : i1, i1
// CHECK-NEXT:              %[[VAL_185:[0-9a-zA-Z_.-]+]] = scf.execute_region -> !felt.type<"bn128"> {
// CHECK-NEXT:                %[[VAL_186:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_184]] -> (!felt.type<"bn128">) {
// CHECK-NEXT:                  %[[VAL_187:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_86]]#1[@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_188:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_86]]#1[@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !struct.type<@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:                  %[[VAL_189:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                  %[[VAL_190:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_187]], @comp = %[[VAL_188]], @params = %[[VAL_189]] }  : <[@count: index, @comp: !struct.type<@Inner_1::@Inner_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                  %[[VAL_191:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_190]][@comp] : <[@count: index, @comp: !struct.type<@Inner_1::@Inner_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:                  %[[VAL_192:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_191]][@out] : <@Inner_1::@Inner_1<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_193:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_176]] : !felt.type<"bn128">
// CHECK-NEXT:                  %[[VAL_194:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_192]]{{\[}}%[[VAL_193]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                  scf.yield %[[VAL_194]] : !felt.type<"bn128">
// CHECK-NEXT:                } else {
// CHECK-NEXT:                  %[[VAL_195:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_181]] -> (!felt.type<"bn128">) {
// CHECK-NEXT:                    %[[VAL_196:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_86]]#1[@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, index
// CHECK-NEXT:                    %[[VAL_197:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_86]]#1[@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !struct.type<@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:                    %[[VAL_198:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                    %[[VAL_199:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_196]], @comp = %[[VAL_197]], @params = %[[VAL_198]] }  : <[@count: index, @comp: !struct.type<@Inner_0::@Inner_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                    %[[VAL_200:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_199]][@comp] : <[@count: index, @comp: !struct.type<@Inner_0::@Inner_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:                    %[[VAL_201:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_200]][@out] : <@Inner_0::@Inner_0<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_202:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_176]] : !felt.type<"bn128">
// CHECK-NEXT:                    %[[VAL_203:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_201]]{{\[}}%[[VAL_202]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                    scf.yield %[[VAL_203]] : !felt.type<"bn128">
// CHECK-NEXT:                  } else {
// CHECK-NEXT:                    %[[VAL_204:[0-9a-zA-Z_.-]+]] = llzk.nondet : !felt.type<"bn128">
// CHECK-NEXT:                    scf.yield %[[VAL_204]] : !felt.type<"bn128">
// CHECK-NEXT:                  }
// CHECK-NEXT:                  scf.yield %[[VAL_195]] : !felt.type<"bn128">
// CHECK-NEXT:                }
// CHECK-NEXT:                scf.yield %[[VAL_186]] : !felt.type<"bn128">
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_205:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[VAL_206:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_170]], %[[VAL_205]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_207:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_206]], %[[VAL_176]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_208:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_207]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_69]]{{\[}}%[[VAL_208]]] = %[[VAL_185]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_209:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_210:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_176]], %[[VAL_209]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_210]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_211:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_212:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_170]], %[[VAL_211]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_212]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_67]][@inner$inputs] = %[[VAL_86]]#2 : <@Outer_2::@Outer_2<[]>>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_213:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_86]]#1[@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, index
// CHECK-NEXT:          %[[VAL_214:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_86]]#1[@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !struct.type<@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:          %[[VAL_215:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_216:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_213]], @comp = %[[VAL_214]], @params = %[[VAL_215]] }  : <[@count: index, @comp: !struct.type<@Inner_0::@Inner_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_217:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_216]][@comp] : <[@count: index, @comp: !struct.type<@Inner_0::@Inner_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:          %[[VAL_218:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_86]]#1[@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, index
// CHECK-NEXT:          %[[VAL_219:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_86]]#1[@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Inner_1::@Inner_1<[]>>]>, !struct.type<@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:          %[[VAL_220:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_221:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_218]], @comp = %[[VAL_219]], @params = %[[VAL_220]] }  : <[@count: index, @comp: !struct.type<@Inner_1::@Inner_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_222:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_221]][@comp] : <[@count: index, @comp: !struct.type<@Inner_1::@Inner_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:          %[[VAL_223:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0 = %[[VAL_217]], @idx_1 = %[[VAL_222]] }  : <[@idx_0: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1: !struct.type<@Inner_1::@Inner_1<[]>>]>
// CHECK-NEXT:          struct.writem %[[VAL_67]][@inner] = %[[VAL_223]] : <@Outer_2::@Outer_2<[]>>, !pod.type<[@idx_0: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1: !struct.type<@Inner_1::@Inner_1<[]>>]>
// CHECK-NEXT:          struct.writem %[[VAL_67]][@mid] = %[[VAL_68]] : <@Outer_2::@Outer_2<[]>>, !array.type<8 x !felt.type<"bn128">>
// CHECK-NEXT:          struct.writem %[[VAL_67]][@out] = %[[VAL_69]] : <@Outer_2::@Outer_2<[]>>, !array.type<8 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_67]] : !struct.type<@Outer_2::@Outer_2<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_224:[0-9a-zA-Z_.-]+]]: !struct.type<@Outer_2::@Outer_2<[]>>, %[[VAL_225:[0-9a-zA-Z_.-]+]]: !array.type<8 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_226:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_224]][@out] : <@Outer_2::@Outer_2<[]>>, !array.type<8 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_227:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_224]][@mid] : <@Outer_2::@Outer_2<[]>>, !array.type<8 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_228:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_224]][@inner] : <@Outer_2::@Outer_2<[]>>, !pod.type<[@idx_0: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1: !struct.type<@Inner_1::@Inner_1<[]>>]>
// CHECK-NEXT:          %[[VAL_229:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_224]][@inner$inputs] : <@Outer_2::@Outer_2<[]>>, !pod.type<[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_230:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_231:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_232:[0-9a-zA-Z_.-]+]] = %[[VAL_230]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_233:[0-9a-zA-Z_.-]+]] = felt.const  8 : <"bn128">
// CHECK-NEXT:            %[[VAL_234:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_232]], %[[VAL_233]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_234]]) %[[VAL_232]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_235:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_236:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_235]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_237:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_225]]{{\[}}%[[VAL_236]]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_238:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_235]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_239:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_227]]{{\[}}%[[VAL_238]]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            constrain.eq %[[VAL_239]], %[[VAL_237]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_240:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_241:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_235]], %[[VAL_240]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_241]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_242:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_243:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_244:[0-9a-zA-Z_.-]+]] = %[[VAL_242]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_245:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_246:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_244]], %[[VAL_245]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_246]]) %[[VAL_244]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_247:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_248:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_249:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_250:[0-9a-zA-Z_.-]+]] = %[[VAL_248]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:              %[[VAL_251:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[VAL_252:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_250]], %[[VAL_251]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_252]]) %[[VAL_250]] : !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_253:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_254:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[VAL_255:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_247]], %[[VAL_254]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_256:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_255]], %[[VAL_253]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_257:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_256]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_258:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_227]]{{\[}}%[[VAL_257]]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_259:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_247]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_260:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:              %[[VAL_261:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_262:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_259]], %[[VAL_261]] : index
// CHECK-NEXT:              %[[VAL_263:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_260]], %[[VAL_262]] : i1, i1
// CHECK-NEXT:              %[[VAL_264:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_265:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_259]], %[[VAL_264]] : index
// CHECK-NEXT:              %[[VAL_266:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_260]], %[[VAL_265]] : i1, i1
// CHECK-NEXT:              scf.execute_region {
// CHECK-NEXT:                scf.if %[[VAL_266]] {
// CHECK-NEXT:                  %[[VAL_267:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_229]][@idx_1$in] : <[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_268:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_267]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  %[[VAL_269:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_268]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_270:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_253]] : !felt.type<"bn128">
// CHECK-NEXT:                  %[[VAL_271:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_269]]{{\[}}%[[VAL_270]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                  constrain.eq %[[VAL_271]], %[[VAL_258]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:                } else {
// CHECK-NEXT:                  scf.if %[[VAL_263]] {
// CHECK-NEXT:                    %[[VAL_272:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_229]][@idx_0$in] : <[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_273:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_272]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:                    %[[VAL_274:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_273]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_275:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_253]] : !felt.type<"bn128">
// CHECK-NEXT:                    %[[VAL_276:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_274]]{{\[}}%[[VAL_275]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                    constrain.eq %[[VAL_276]], %[[VAL_258]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:                  } else {
// CHECK-NEXT:                  }
// CHECK-NEXT:                }
// CHECK-NEXT:                scf.yield
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_277:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_278:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_253]], %[[VAL_277]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_278]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_279:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_280:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_247]], %[[VAL_279]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_280]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_281:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_282:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_283:[0-9a-zA-Z_.-]+]] = %[[VAL_281]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_284:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_285:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_283]], %[[VAL_284]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_285]]) %[[VAL_283]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_286:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_287:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_288:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_289:[0-9a-zA-Z_.-]+]] = %[[VAL_287]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:              %[[VAL_290:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[VAL_291:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_289]], %[[VAL_290]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_291]]) %[[VAL_289]] : !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_292:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_293:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_286]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_294:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:              %[[VAL_295:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_296:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_293]], %[[VAL_295]] : index
// CHECK-NEXT:              %[[VAL_297:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_294]], %[[VAL_296]] : i1, i1
// CHECK-NEXT:              %[[VAL_298:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_299:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_293]], %[[VAL_298]] : index
// CHECK-NEXT:              %[[VAL_300:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_294]], %[[VAL_299]] : i1, i1
// CHECK-NEXT:              %[[VAL_301:[0-9a-zA-Z_.-]+]] = scf.execute_region -> !felt.type<"bn128"> {
// CHECK-NEXT:                %[[VAL_302:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_300]] -> (!felt.type<"bn128">) {
// CHECK-NEXT:                  %[[VAL_303:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_228]][@idx_1] : <[@idx_0: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1: !struct.type<@Inner_1::@Inner_1<[]>>]>, !struct.type<@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:                  %[[VAL_304:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_303]][@out] : <@Inner_1::@Inner_1<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_305:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_292]] : !felt.type<"bn128">
// CHECK-NEXT:                  %[[VAL_306:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_304]]{{\[}}%[[VAL_305]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                  scf.yield %[[VAL_306]] : !felt.type<"bn128">
// CHECK-NEXT:                } else {
// CHECK-NEXT:                  %[[VAL_307:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_297]] -> (!felt.type<"bn128">) {
// CHECK-NEXT:                    %[[VAL_308:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_228]][@idx_0] : <[@idx_0: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1: !struct.type<@Inner_1::@Inner_1<[]>>]>, !struct.type<@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:                    %[[VAL_309:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_308]][@out] : <@Inner_0::@Inner_0<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_310:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_292]] : !felt.type<"bn128">
// CHECK-NEXT:                    %[[VAL_311:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_309]]{{\[}}%[[VAL_310]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                    scf.yield %[[VAL_311]] : !felt.type<"bn128">
// CHECK-NEXT:                  } else {
// CHECK-NEXT:                    %[[VAL_312:[0-9a-zA-Z_.-]+]] = llzk.nondet : !felt.type<"bn128">
// CHECK-NEXT:                    scf.yield %[[VAL_312]] : !felt.type<"bn128">
// CHECK-NEXT:                  }
// CHECK-NEXT:                  scf.yield %[[VAL_307]] : !felt.type<"bn128">
// CHECK-NEXT:                }
// CHECK-NEXT:                scf.yield %[[VAL_302]] : !felt.type<"bn128">
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_313:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[VAL_314:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_286]], %[[VAL_313]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_315:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_314]], %[[VAL_292]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_316:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_315]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_317:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_226]]{{\[}}%[[VAL_316]]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              constrain.eq %[[VAL_317]], %[[VAL_301]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_318:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_319:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_292]], %[[VAL_318]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_319]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_320:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_321:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_286]], %[[VAL_320]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_321]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_322:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_228]][@idx_0] : <[@idx_0: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1: !struct.type<@Inner_1::@Inner_1<[]>>]>, !struct.type<@Inner_0::@Inner_0<[]>>
// CHECK-NEXT:          %[[VAL_323:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_229]][@idx_0$in] : <[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_324:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_323]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_325:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_324]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @Inner_0::@Inner_0::@constrain(%[[VAL_322]], %[[VAL_325]]) : (!struct.type<@Inner_0::@Inner_0<[]>>, !array.type<4 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          %[[VAL_326:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_228]][@idx_1] : <[@idx_0: !struct.type<@Inner_0::@Inner_0<[]>>, @idx_1: !struct.type<@Inner_1::@Inner_1<[]>>]>, !struct.type<@Inner_1::@Inner_1<[]>>
// CHECK-NEXT:          %[[VAL_327:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_229]][@idx_1$in] : <[@idx_0$in: !array.type<4 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_328:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_327]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_329:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_328]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @Inner_1::@Inner_1::@constrain(%[[VAL_326]], %[[VAL_329]]) : (!struct.type<@Inner_1::@Inner_1<[]>>, !array.type<4 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
