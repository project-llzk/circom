// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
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

// CHECK:       #[[$ATTR_0:[0-9a-zA-Z_.-]+]] = affine_map<(d0) -> (d0)>
// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@Outer::@Outer<[]>>} {
// CHECK-NEXT:    poly.template @Inner {
// CHECK-NEXT:      poly.param @P
// CHECK-NEXT:      struct.def @Inner {
// CHECK-NEXT:        struct.member @out : !array.type<4 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_0:[0-9a-zA-Z_.-]+]]: !array.type<4 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@Inner::@Inner<[@P]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_1:[0-9a-zA-Z_.-]+]] = struct.new : <@Inner::@Inner<[@P]>>
// CHECK-NEXT:          %[[VAL_2:[0-9a-zA-Z_.-]+]] = poly.read_const @P : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_3:[0-9a-zA-Z_.-]+]] = llzk.nondet : !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_4:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_5:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_6:[0-9a-zA-Z_.-]+]] = %[[VAL_4]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_7:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:            %[[START_8:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:            %[[LHS_8:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_6]], %[[START_8]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[RHS_8:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_7]], %[[START_8]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_8:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_8]], %[[RHS_8]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_8]]) %[[VAL_6]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_9:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_10:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_9]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_11:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_0]]{{\[}}%[[VAL_10]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_12:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_11]], %[[VAL_2]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_13:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_9]] : !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_3]]{{\[}}%[[VAL_13]]] = %[[VAL_12]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_14:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_15:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_9]], %[[VAL_14]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_15]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_1]][@out] = %[[VAL_3]] : <@Inner::@Inner<[@P]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_1]] : !struct.type<@Inner::@Inner<[@P]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_16:[0-9a-zA-Z_.-]+]]: !struct.type<@Inner::@Inner<[@P]>>, %[[VAL_17:[0-9a-zA-Z_.-]+]]: !array.type<4 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_18:[0-9a-zA-Z_.-]+]] = poly.read_const @P : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_19:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_16]][@out] : <@Inner::@Inner<[@P]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_20:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_21:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_22:[0-9a-zA-Z_.-]+]] = %[[VAL_20]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_23:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:            %[[START_24:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:            %[[LHS_24:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_22]], %[[START_24]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[RHS_24:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_23]], %[[START_24]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_24:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_24]], %[[RHS_24]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_24]]) %[[VAL_22]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_25:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_26:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_25]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_27:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_17]]{{\[}}%[[VAL_26]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_28:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_27]], %[[VAL_18]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_29:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_25]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_30:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_19]]{{\[}}%[[VAL_29]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            constrain.eq %[[VAL_30]], %[[VAL_28]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_31:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_32:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_25]], %[[VAL_31]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_32]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Outer {
// CHECK-NEXT:      struct.def @Outer {
// CHECK-NEXT:        struct.member @out : !array.type<8 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        struct.member @mid : !array.type<8 x !felt.type<"bn128">> {signal}
// CHECK-NEXT:        struct.member @inner : !array.type<2 x !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>>
// CHECK-NEXT:        struct.member @inner$inputs : !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>> {signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_33:[0-9a-zA-Z_.-]+]]: !array.type<8 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@Outer::@Outer<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_34:[0-9a-zA-Z_.-]+]] = struct.new : <@Outer::@Outer<[]>>
// CHECK-NEXT:          %[[VAL_37:[0-9a-zA-Z_.-]+]] = array.new  : <2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>
// CHECK-NEXT:          %[[VAL_38:[0-9a-zA-Z_.-]+]] = array.new  : <2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          %[[VAL_36:[0-9a-zA-Z_.-]+]] = llzk.nondet : !array.type<8 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_35:[0-9a-zA-Z_.-]+]] = llzk.nondet : !array.type<8 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_39:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_40:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_41:[0-9a-zA-Z_.-]+]] = %[[VAL_39]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_42:[0-9a-zA-Z_.-]+]] = felt.const  8 : <"bn128">
// CHECK-NEXT:            %[[START_43:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:            %[[LHS_43:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_41]], %[[START_43]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[RHS_43:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_42]], %[[START_43]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_43:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_43]], %[[RHS_43]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_43]]) %[[VAL_41]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_44:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_45:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_44]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_46:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_33]]{{\[}}%[[VAL_45]]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_47:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_44]] : !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_35]]{{\[}}%[[VAL_47]]] = %[[VAL_46]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_48:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_49:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_44]], %[[VAL_48]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_49]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_50:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_51:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_52:[0-9a-zA-Z_.-]+]] = %[[VAL_50]], %[[VAL_53:[0-9a-zA-Z_.-]+]] = %[[VAL_37]], %[[VAL_54:[0-9a-zA-Z_.-]+]] = %[[VAL_38]]) : (!felt.type<"bn128">, !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>) -> (!felt.type<"bn128">, !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>) {
// CHECK-NEXT:            %[[VAL_55:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[START_56:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:            %[[LHS_56:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_52]], %[[START_56]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[RHS_56:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_55]], %[[START_56]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_56:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_56]], %[[RHS_56]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_56]]) %[[VAL_52]], %[[VAL_53]], %[[VAL_54]] : !felt.type<"bn128">, !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_57:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">, %[[VAL_58:[0-9a-zA-Z_.-]+]]: !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, %[[VAL_59:[0-9a-zA-Z_.-]+]]: !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>):
// CHECK-NEXT:            %[[VAL_60:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_57]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_61:[0-9a-zA-Z_.-]+]] = pod.new { @P = %[[VAL_57]] }  : <[@P: !felt.type<"bn128">]>
// CHECK-NEXT:            %[[VAL_62:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:            %[[VAL_63:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_62]], @params = %[[VAL_61]] } (%[[VAL_60]]) : <[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>
// CHECK-NEXT:            %[[VAL_64:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_57]] : !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_58]]{{\[}}%[[VAL_64]]] = %[[VAL_63]] : <2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>
// CHECK-NEXT:            %[[VAL_65:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_66:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_67:[0-9a-zA-Z_.-]+]] = %[[VAL_58]], %[[VAL_68:[0-9a-zA-Z_.-]+]] = %[[VAL_59]], %[[VAL_69:[0-9a-zA-Z_.-]+]] = %[[VAL_65]]) : (!array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>, !felt.type<"bn128">) -> (!array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>, !felt.type<"bn128">) {
// CHECK-NEXT:              %[[VAL_70:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[START_71:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:              %[[LHS_71:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_69]], %[[START_71]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[RHS_71:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_70]], %[[START_71]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_71:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_71]], %[[RHS_71]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_71]]) %[[VAL_67]], %[[VAL_68]], %[[VAL_69]] : !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>, !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_72:[0-9a-zA-Z_.-]+]]: !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, %[[VAL_73:[0-9a-zA-Z_.-]+]]: !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>, %[[VAL_74:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_75:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[VAL_76:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_57]], %[[VAL_75]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_77:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_76]], %[[VAL_74]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_78:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_77]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_79:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_35]]{{\[}}%[[VAL_78]]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_80:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_57]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_81:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_73]]{{\[}}%[[VAL_80]]] : <2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_82:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_81]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_83:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_74]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_82]]{{\[}}%[[VAL_83]]] = %[[VAL_79]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_84:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_57]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_85:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_73]]{{\[}}%[[VAL_84]]] : <2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:              pod.write %[[VAL_85]][@in] = %[[VAL_82]] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_86:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_57]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_73]]{{\[}}%[[VAL_86]]] = %[[VAL_85]] : <2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_87:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_57]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_88:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_72]]{{\[}}%[[VAL_87]]] : <2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>
// CHECK-NEXT:              %[[VAL_89:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_57]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_90:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_73]]{{\[}}%[[VAL_89]]] : <2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_91:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_88]][@count] : <[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>, index
// CHECK-NEXT:              %[[VAL_92:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_93:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_91]], %[[VAL_92]] : index
// CHECK-NEXT:              pod.write %[[VAL_88]][@count] = %[[VAL_93]] : <[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>, index
// CHECK-NEXT:              %[[VAL_94:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_95:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_93]], %[[VAL_94]] : index
// CHECK-NEXT:              scf.if %[[VAL_95]] {
// CHECK-NEXT:                %[[VAL_96:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_88]][@params] : <[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>, !pod.type<[@P: !felt.type<"bn128">]>
// CHECK-NEXT:                %[[VAL_97:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_90]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_98:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_96]][@P] : <[@P: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                %[[VAL_99:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_98]] : !felt.type<"bn128">
// CHECK-NEXT:                %[[VAL_100:[0-9a-zA-Z_.-]+]] = function.call @Inner::@Inner::@compute(%[[VAL_97]]) {(%[[VAL_99]])} : (!array.type<4 x !felt.type<"bn128">>) -> !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>
// CHECK-NEXT:                pod.write %[[VAL_88]][@comp] = %[[VAL_100]] : <[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>, !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_101:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_57]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_72]]{{\[}}%[[VAL_101]]] = %[[VAL_88]] : <2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>
// CHECK-NEXT:              %[[VAL_102:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_103:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_74]], %[[VAL_102]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_72]], %[[VAL_73]], %[[VAL_103]] : !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>, !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_104:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_105:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_57]], %[[VAL_104]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_105]], %[[VAL_66]]#0, %[[VAL_66]]#1 : !felt.type<"bn128">, !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_106:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_107:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_108:[0-9a-zA-Z_.-]+]] = %[[VAL_106]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_109:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[START_110:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:            %[[LHS_110:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_108]], %[[START_110]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[RHS_110:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_109]], %[[START_110]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_110:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_110]], %[[RHS_110]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_110]]) %[[VAL_108]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_111:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_112:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_113:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_114:[0-9a-zA-Z_.-]+]] = %[[VAL_112]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:              %[[VAL_115:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[START_116:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:              %[[LHS_116:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_114]], %[[START_116]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[RHS_116:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_115]], %[[START_116]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_116:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_116]], %[[RHS_116]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_116]]) %[[VAL_114]] : !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_117:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_118:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_111]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_119:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_51]]#1{{\[}}%[[VAL_118]]] : <2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>
// CHECK-NEXT:              %[[VAL_120:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_119]][@comp] : <[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>, !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>
// CHECK-NEXT:              %[[VAL_121:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_120]][@out] : <@Inner::@Inner<[#[[$ATTR_0]]]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_122:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_117]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_123:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_121]]{{\[}}%[[VAL_122]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_124:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[VAL_125:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_111]], %[[VAL_124]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_126:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_125]], %[[VAL_117]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_127:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_126]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_36]]{{\[}}%[[VAL_127]]] = %[[VAL_123]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_128:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_129:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_117]], %[[VAL_128]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_129]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_130:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_131:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_111]], %[[VAL_130]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_131]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_34]][@inner$inputs] = %[[VAL_51]]#2 : <@Outer::@Outer<[]>>, !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          %[[VAL_132:[0-9a-zA-Z_.-]+]] = array.new  : <2 x !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>>
// CHECK-NEXT:          %[[VAL_133:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_134:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_135:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          scf.for %[[VAL_136:[0-9a-zA-Z_.-]+]] = %[[VAL_134]] to %[[VAL_133]] step %[[VAL_135]] {
// CHECK-NEXT:            %[[VAL_137:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_51]]#1{{\[}}%[[VAL_136]]] : <2 x !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>
// CHECK-NEXT:            %[[VAL_138:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_137]][@comp] : <[@count: index, @comp: !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, @params: !pod.type<[@P: !felt.type<"bn128">]>]>, !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>
// CHECK-NEXT:            array.write %[[VAL_132]]{{\[}}%[[VAL_136]]] = %[[VAL_138]] : <2 x !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>>, !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_34]][@inner] = %[[VAL_132]] : <@Outer::@Outer<[]>>, !array.type<2 x !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>>
// CHECK-NEXT:          struct.writem %[[VAL_34]][@mid] = %[[VAL_35]] : <@Outer::@Outer<[]>>, !array.type<8 x !felt.type<"bn128">>
// CHECK-NEXT:          struct.writem %[[VAL_34]][@out] = %[[VAL_36]] : <@Outer::@Outer<[]>>, !array.type<8 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_34]] : !struct.type<@Outer::@Outer<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_139:[0-9a-zA-Z_.-]+]]: !struct.type<@Outer::@Outer<[]>>, %[[VAL_140:[0-9a-zA-Z_.-]+]]: !array.type<8 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_141:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_139]][@out] : <@Outer::@Outer<[]>>, !array.type<8 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_142:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_139]][@mid] : <@Outer::@Outer<[]>>, !array.type<8 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_143:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_139]][@inner] : <@Outer::@Outer<[]>>, !array.type<2 x !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>>
// CHECK-NEXT:          %[[VAL_144:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_139]][@inner$inputs] : <@Outer::@Outer<[]>>, !array.type<2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          %[[VAL_145:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_146:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_147:[0-9a-zA-Z_.-]+]] = %[[VAL_145]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_148:[0-9a-zA-Z_.-]+]] = felt.const  8 : <"bn128">
// CHECK-NEXT:            %[[START_149:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:            %[[LHS_149:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_147]], %[[START_149]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[RHS_149:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_148]], %[[START_149]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_149:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_149]], %[[RHS_149]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_149]]) %[[VAL_147]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_150:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_151:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_150]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_152:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_140]]{{\[}}%[[VAL_151]]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_153:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_150]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_154:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_142]]{{\[}}%[[VAL_153]]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            constrain.eq %[[VAL_154]], %[[VAL_152]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_155:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_156:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_150]], %[[VAL_155]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_156]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_157:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_158:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_159:[0-9a-zA-Z_.-]+]] = %[[VAL_157]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_160:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[START_161:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:            %[[LHS_161:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_159]], %[[START_161]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[RHS_161:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_160]], %[[START_161]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_161:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_161]], %[[RHS_161]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_161]]) %[[VAL_159]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_162:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_163:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_162]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_166:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_167:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_168:[0-9a-zA-Z_.-]+]] = %[[VAL_166]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:              %[[VAL_169:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[START_170:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:              %[[LHS_170:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_168]], %[[START_170]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[RHS_170:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_169]], %[[START_170]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_170:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_170]], %[[RHS_170]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_170]]) %[[VAL_168]] : !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_171:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_172:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[VAL_173:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_162]], %[[VAL_172]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_174:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_173]], %[[VAL_171]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_175:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_174]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_176:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_142]]{{\[}}%[[VAL_175]]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_177:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_162]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_178:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_144]]{{\[}}%[[VAL_177]]] : <2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_179:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_178]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_180:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_171]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_181:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_179]]{{\[}}%[[VAL_180]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              constrain.eq %[[VAL_181]], %[[VAL_176]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_182:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_183:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_171]], %[[VAL_182]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_183]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_184:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_185:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_162]], %[[VAL_184]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_185]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_186:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_187:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_188:[0-9a-zA-Z_.-]+]] = %[[VAL_186]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_189:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[START_190:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:            %[[LHS_190:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_188]], %[[START_190]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[RHS_190:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_189]], %[[START_190]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_190:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_190]], %[[RHS_190]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_190]]) %[[VAL_188]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_191:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_192:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_193:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_194:[0-9a-zA-Z_.-]+]] = %[[VAL_192]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:              %[[VAL_195:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[START_196:[0-9a-zA-Z_.-]+]] = felt.const  10944121435919637611123202872628637544274182200208017171849102093287904247809 : <"bn128">
// CHECK-NEXT:              %[[LHS_196:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_194]], %[[START_196]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[RHS_196:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_195]], %[[START_196]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_196:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[LHS_196]], %[[RHS_196]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_196]]) %[[VAL_194]] : !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_197:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_198:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_191]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_199:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_143]]{{\[}}%[[VAL_198]]] : <2 x !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>>, !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>
// CHECK-NEXT:              %[[VAL_200:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_199]][@out] : <@Inner::@Inner<[#[[$ATTR_0]]]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_201:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_197]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_202:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_200]]{{\[}}%[[VAL_201]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_203:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              %[[VAL_204:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_191]], %[[VAL_203]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_205:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_204]], %[[VAL_197]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_206:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_205]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_207:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_141]]{{\[}}%[[VAL_206]]] : <8 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              constrain.eq %[[VAL_207]], %[[VAL_202]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_208:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_209:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_197]], %[[VAL_208]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_209]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_210:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_211:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_191]], %[[VAL_210]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_211]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_212:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_213:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_214:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          scf.for %[[VAL_215:[0-9a-zA-Z_.-]+]] = %[[VAL_213]] to %[[VAL_212]] step %[[VAL_214]] {
// CHECK-NEXT:            %[[VAL_216:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_143]]{{\[}}%[[VAL_215]]] : <2 x !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>>, !struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>
// CHECK-NEXT:            %[[VAL_217:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_144]]{{\[}}%[[VAL_215]]] : <2 x !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:            %[[VAL_218:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_217]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:            function.call @Inner::@Inner::@constrain(%[[VAL_216]], %[[VAL_218]]) : (!struct.type<@Inner::@Inner<[#[[$ATTR_0]]]>>, !array.type<4 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          }
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
