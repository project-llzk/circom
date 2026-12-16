// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk=concrete --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

pragma circom 2.0.0;

template Montgomery2Edwards() {
    signal input in[2];
    signal output out[2];
}

template SegmentMulFix(nWindows) {
    signal input e[nWindows*3];
    signal input base[2];
    signal output dbl[2];
}

template EscalarMulFix(n, BASE) {
    signal input emfIn[n];

    var nsegments = (n-1)\246 +1;               // 2
    var nlastsegment = n - (nsegments-1)*249;   // 4

    component segments[nsegments];
    component m2e[nsegments-1];

    for (var s=0; s<nsegments; s++) {
        var nseg = (s < nsegments-1) ? 249 : nlastsegment;
        var nWindows = ((nseg - 1)\3)+1;

        segments[s] = SegmentMulFix(nWindows);

        for (var i=0; i<nseg; i++) {
            segments[s].e[i] <== emfIn[s*249+i];
        }

        for (var i = nseg; i<nWindows*3; i++) {
            segments[s].e[i] <== 0;
        }

        if (s==0) {
            segments[s].base[0] <== BASE[0];
            segments[s].base[1] <== BASE[1];
        } else {
            m2e[s-1] = Montgomery2Edwards();

            segments[s-1].dbl[0] ==> m2e[s-1].in[0];
            segments[s-1].dbl[1] ==> m2e[s-1].in[1];

            m2e[s-1].out[0] ==> segments[s].base[0];
            m2e[s-1].out[1] ==> segments[s].base[1];
        }
    }
}

template BabyPbk() {
    signal input in;

    var BASE8[2] = [
        5299619240641551281634865583518297030282874472190772894086521144482721001553,
        16950150798460657717958625567821834550301663161624707787222815936182638968203
    ];

    component mulFix = EscalarMulFix(253, BASE8);
    for (var i=0; i<253; i++) {
        mulFix.emfIn[i] <== in;
    }
}

component main = BabyPbk();

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@BabyPbk_4::@BabyPbk_4<[]>>} {
// CHECK-NEXT:    module @global {
// CHECK-NEXT:      global.def const @array_const_0 : !array.type<2 x !felt.type<"bn128">> = [ 5299619240641551281634865583518297030282874472190772894086521144482721001553 : <"bn128">,  16950150798460657717958625567821834550301663161624707787222815936182638968203 : <"bn128">]
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @BabyPbk_4 {
// CHECK-NEXT:      struct.def @BabyPbk_4 {
// CHECK-NEXT:        struct.member @mulFix : !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>
// CHECK-NEXT:        struct.member @mulFix$inputs : !pod.type<[@emfIn: !array.type<253 x !felt.type<"bn128">>]> {signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_0:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "in"}) -> !struct.type<@BabyPbk_4::@BabyPbk_4<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_1:[0-9a-zA-Z_.-]+]] = struct.new : <@BabyPbk_4::@BabyPbk_4<[]>>
// CHECK-NEXT:          %[[VAL_2:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_3:[0-9a-zA-Z_.-]+]] = arith.constant 253 : index
// CHECK-NEXT:          %[[VAL_4:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_3]], @params = %[[VAL_2]] }  : <[@count: index, @comp: !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_5:[0-9a-zA-Z_.-]+]] = pod.new : <[@emfIn: !array.type<253 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_6:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_0 : !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_7:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_8:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_9:[0-9a-zA-Z_.-]+]] = %[[VAL_7]], %[[VAL_10:[0-9a-zA-Z_.-]+]] = %[[VAL_4]], %[[VAL_11:[0-9a-zA-Z_.-]+]] = %[[VAL_5]]) : (!felt.type<"bn128">, !pod.type<[@count: index, @comp: !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, @params: !pod.type<[]>]>, !pod.type<[@emfIn: !array.type<253 x !felt.type<"bn128">>]>) -> (!felt.type<"bn128">, !pod.type<[@count: index, @comp: !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, @params: !pod.type<[]>]>, !pod.type<[@emfIn: !array.type<253 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:            %[[VAL_12:[0-9a-zA-Z_.-]+]] = felt.const  253 : <"bn128">
// CHECK-NEXT:            %[[VAL_13:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_9]], %[[VAL_12]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_13]]) %[[VAL_9]], %[[VAL_10]], %[[VAL_11]] : !felt.type<"bn128">, !pod.type<[@count: index, @comp: !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, @params: !pod.type<[]>]>, !pod.type<[@emfIn: !array.type<253 x !felt.type<"bn128">>]>
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_14:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">, %[[VAL_15:[0-9a-zA-Z_.-]+]]: !pod.type<[@count: index, @comp: !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, @params: !pod.type<[]>]>, %[[VAL_16:[0-9a-zA-Z_.-]+]]: !pod.type<[@emfIn: !array.type<253 x !felt.type<"bn128">>]>):
// CHECK-NEXT:            %[[VAL_17:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_16]][@emfIn] : <[@emfIn: !array.type<253 x !felt.type<"bn128">>]>, !array.type<253 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_18:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_14]] : !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_17]]{{\[}}%[[VAL_18]]] = %[[VAL_0]] : <253 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            pod.write %[[VAL_16]][@emfIn] = %[[VAL_17]] : <[@emfIn: !array.type<253 x !felt.type<"bn128">>]>, !array.type<253 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_19:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_15]][@count] : <[@count: index, @comp: !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:            %[[VAL_20:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:            %[[VAL_21:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_19]], %[[VAL_20]] : index
// CHECK-NEXT:            pod.write %[[VAL_15]][@count] = %[[VAL_21]] : <[@count: index, @comp: !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:            %[[VAL_22:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:            %[[VAL_23:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_21]], %[[VAL_22]] : index
// CHECK-NEXT:            scf.if %[[VAL_23]] {
// CHECK-NEXT:              %[[VAL_24:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_15]][@params] : <[@count: index, @comp: !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:              %[[VAL_25:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_16]][@emfIn] : <[@emfIn: !array.type<253 x !felt.type<"bn128">>]>, !array.type<253 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_26:[0-9a-zA-Z_.-]+]] = function.call @EscalarMulFix_3::@EscalarMulFix_3::@compute(%[[VAL_25]]) : (!array.type<253 x !felt.type<"bn128">>) -> !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>
// CHECK-NEXT:              pod.write %[[VAL_15]][@comp] = %[[VAL_26]] : <[@count: index, @comp: !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, @params: !pod.type<[]>]>, !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_27:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_28:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_14]], %[[VAL_27]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_28]], %[[VAL_15]], %[[VAL_16]] : !felt.type<"bn128">, !pod.type<[@count: index, @comp: !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, @params: !pod.type<[]>]>, !pod.type<[@emfIn: !array.type<253 x !felt.type<"bn128">>]>
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_1]][@mulFix$inputs] = %[[VAL_8]]#2 : <@BabyPbk_4::@BabyPbk_4<[]>>, !pod.type<[@emfIn: !array.type<253 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_29:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_8]]#1[@comp] : <[@count: index, @comp: !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, @params: !pod.type<[]>]>, !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_1]][@mulFix] = %[[VAL_29]] : <@BabyPbk_4::@BabyPbk_4<[]>>, !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>
// CHECK-NEXT:          function.return %[[VAL_1]] : !struct.type<@BabyPbk_4::@BabyPbk_4<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_30:[0-9a-zA-Z_.-]+]]: !struct.type<@BabyPbk_4::@BabyPbk_4<[]>>, %[[VAL_31:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_32:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_30]][@mulFix] : <@BabyPbk_4::@BabyPbk_4<[]>>, !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>
// CHECK-NEXT:          %[[VAL_33:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_30]][@mulFix$inputs] : <@BabyPbk_4::@BabyPbk_4<[]>>, !pod.type<[@emfIn: !array.type<253 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_34:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_0 : !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_35:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_36:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_37:[0-9a-zA-Z_.-]+]] = %[[VAL_35]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_38:[0-9a-zA-Z_.-]+]] = felt.const  253 : <"bn128">
// CHECK-NEXT:            %[[VAL_39:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_37]], %[[VAL_38]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_39]]) %[[VAL_37]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_40:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_41:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_33]][@emfIn] : <[@emfIn: !array.type<253 x !felt.type<"bn128">>]>, !array.type<253 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_42:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_40]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_43:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_41]]{{\[}}%[[VAL_42]]] : <253 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            constrain.eq %[[VAL_43]], %[[VAL_31]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_44:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_45:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_40]], %[[VAL_44]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_45]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_46:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_33]][@emfIn] : <[@emfIn: !array.type<253 x !felt.type<"bn128">>]>, !array.type<253 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @EscalarMulFix_3::@EscalarMulFix_3::@constrain(%[[VAL_32]], %[[VAL_46]]) : (!struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, !array.type<253 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @EscalarMulFix_3 {
// CHECK-NEXT:      struct.def @EscalarMulFix_3 {
// CHECK-NEXT:        struct.member @m2e : !array.type<1 x !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>>
// CHECK-NEXT:        struct.member @m2e$inputs : !array.type<1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>> {signal}
// CHECK-NEXT:        struct.member @segments : !pod.type<[@idx_0: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>
// CHECK-NEXT:        struct.member @segments$inputs : !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]> {signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_47:[0-9a-zA-Z_.-]+]]: !array.type<253 x !felt.type<"bn128">> {function.arg_name = "emfIn"}) -> !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_48:[0-9a-zA-Z_.-]+]] = struct.new : <@EscalarMulFix_3::@EscalarMulFix_3<[]>>
// CHECK-NEXT:          %[[VAL_49:[0-9a-zA-Z_.-]+]] = array.new  : <1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>
// CHECK-NEXT:          %[[VAL_50:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_51:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          %[[VAL_52:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_53:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          scf.for %[[VAL_54:[0-9a-zA-Z_.-]+]] = %[[VAL_52]] to %[[VAL_51]] step %[[VAL_53]] {
// CHECK-NEXT:            %[[VAL_55:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:            %[[VAL_56:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_55]], @params = %[[VAL_50]] }  : <[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:            array.write %[[VAL_49]]{{\[}}%[[VAL_54]]] = %[[VAL_56]] : <1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_57:[0-9a-zA-Z_.-]+]] = array.new  : <1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          %[[VAL_58:[0-9a-zA-Z_.-]+]] = arith.constant 251 : index
// CHECK-NEXT:          %[[VAL_59:[0-9a-zA-Z_.-]+]] = arith.constant 8 : index
// CHECK-NEXT:          %[[VAL_60:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0$count = %[[VAL_58]], @idx_1$count = %[[VAL_59]] }  : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>
// CHECK-NEXT:          %[[VAL_61:[0-9a-zA-Z_.-]+]] = pod.new : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_62:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_0 : !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_63:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_64:[0-9a-zA-Z_.-]+]]:5 = scf.while (%[[VAL_65:[0-9a-zA-Z_.-]+]] = %[[VAL_49]], %[[VAL_66:[0-9a-zA-Z_.-]+]] = %[[VAL_57]], %[[VAL_67:[0-9a-zA-Z_.-]+]] = %[[VAL_63]], %[[VAL_68:[0-9a-zA-Z_.-]+]] = %[[VAL_60]], %[[VAL_69:[0-9a-zA-Z_.-]+]] = %[[VAL_61]]) : (!array.type<1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !array.type<1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>) -> (!array.type<1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !array.type<1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:            %[[VAL_70:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_71:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_67]], %[[VAL_70]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_71]]) %[[VAL_65]], %[[VAL_66]], %[[VAL_67]], %[[VAL_68]], %[[VAL_69]] : !array.type<1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !array.type<1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_72:[0-9a-zA-Z_.-]+]]: !array.type<1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, %[[VAL_73:[0-9a-zA-Z_.-]+]]: !array.type<1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, %[[VAL_74:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">, %[[VAL_75:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, %[[VAL_76:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>):
// CHECK-NEXT:            %[[VAL_77:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_78:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_74]], %[[VAL_77]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_79:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_78]] -> (!felt.type<"bn128">) {
// CHECK-NEXT:              %[[VAL_80:[0-9a-zA-Z_.-]+]] = felt.const  249 : <"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_80]] : !felt.type<"bn128">
// CHECK-NEXT:            } else {
// CHECK-NEXT:              %[[VAL_81:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_81]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_82:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_83:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_79]], %[[VAL_82]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_84:[0-9a-zA-Z_.-]+]] = felt.const  3 : <"bn128">
// CHECK-NEXT:            %[[VAL_85:[0-9a-zA-Z_.-]+]] = felt.uintdiv %[[VAL_83]], %[[VAL_84]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_86:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_87:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_85]], %[[VAL_86]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_88:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_89:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_90:[0-9a-zA-Z_.-]+]] = %[[VAL_88]], %[[VAL_91:[0-9a-zA-Z_.-]+]] = %[[VAL_75]], %[[VAL_92:[0-9a-zA-Z_.-]+]] = %[[VAL_76]]) : (!felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>) -> (!felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:              %[[VAL_93:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_90]], %[[VAL_79]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_93]]) %[[VAL_90]], %[[VAL_91]], %[[VAL_92]] : !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_94:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">, %[[VAL_95:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, %[[VAL_96:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>):
// CHECK-NEXT:              %[[VAL_97:[0-9a-zA-Z_.-]+]] = felt.const  249 : <"bn128">
// CHECK-NEXT:              %[[VAL_98:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_74]], %[[VAL_97]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_99:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_98]], %[[VAL_94]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_100:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_99]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_101:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_47]]{{\[}}%[[VAL_100]]] : <253 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_102:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_74]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_103:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:              %[[VAL_104:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_105:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_102]], %[[VAL_104]] : index
// CHECK-NEXT:              %[[VAL_106:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_103]], %[[VAL_105]] : i1, i1
// CHECK-NEXT:              %[[VAL_107:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_108:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_102]], %[[VAL_107]] : index
// CHECK-NEXT:              %[[VAL_109:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_103]], %[[VAL_108]] : i1, i1
// CHECK-NEXT:              %[[VAL_110:[0-9a-zA-Z_.-]+]]:2 = scf.execute_region -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                %[[VAL_111:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_109]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                  %[[VAL_112:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_95]][@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_113:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_95]][@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:                  %[[VAL_114:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                  %[[VAL_115:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_112]], @comp = %[[VAL_113]], @params = %[[VAL_114]] }  : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                  %[[VAL_116:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_96]][@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_117:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_96]][@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_118:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_116]], @base = %[[VAL_117]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  %[[VAL_119:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_118]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_120:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_94]] : !felt.type<"bn128">
// CHECK-NEXT:                  array.write %[[VAL_119]]{{\[}}%[[VAL_120]]] = %[[VAL_101]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                  pod.write %[[VAL_118]][@e] = %[[VAL_119]] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_121:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_118]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                  pod.write %[[VAL_96]][@idx_1$e] = %[[VAL_121]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_122:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_118]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                  pod.write %[[VAL_96]][@idx_1$base] = %[[VAL_122]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_123:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_115]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_124:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:                  %[[VAL_125:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_123]], %[[VAL_124]] : index
// CHECK-NEXT:                  pod.write %[[VAL_115]][@count] = %[[VAL_125]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_126:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                  %[[VAL_127:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_125]], %[[VAL_126]] : index
// CHECK-NEXT:                  scf.if %[[VAL_127]] {
// CHECK-NEXT:                    %[[VAL_128:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_115]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                    %[[VAL_129:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_118]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_130:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_118]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_131:[0-9a-zA-Z_.-]+]] = function.call @SegmentMulFix_1::@SegmentMulFix_1::@compute(%[[VAL_129]], %[[VAL_130]]) : (!array.type<6 x !felt.type<"bn128">>, !array.type<2 x !felt.type<"bn128">>) -> !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:                    pod.write %[[VAL_115]][@comp] = %[[VAL_131]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:                  }
// CHECK-NEXT:                  %[[VAL_132:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_115]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  pod.write %[[VAL_95]][@idx_1$count] = %[[VAL_132]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_133:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_115]][@comp] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:                  pod.write %[[VAL_95]][@idx_1$comp] = %[[VAL_133]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:                  %[[VAL_134:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_115]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                  scf.yield %[[VAL_95]], %[[VAL_96]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:                } else {
// CHECK-NEXT:                  %[[VAL_135:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_106]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                    %[[VAL_136:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_95]][@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:                    %[[VAL_137:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_95]][@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:                    %[[VAL_138:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                    %[[VAL_139:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_136]], @comp = %[[VAL_137]], @params = %[[VAL_138]] }  : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                    %[[VAL_140:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_96]][@idx_0$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_141:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_96]][@idx_0$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_142:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_140]], @base = %[[VAL_141]] }  : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:                    %[[VAL_143:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_142]][@e] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_144:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_94]] : !felt.type<"bn128">
// CHECK-NEXT:                    array.write %[[VAL_143]]{{\[}}%[[VAL_144]]] = %[[VAL_101]] : <249 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                    pod.write %[[VAL_142]][@e] = %[[VAL_143]] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_145:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_142]][@e] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:                    pod.write %[[VAL_96]][@idx_0$e] = %[[VAL_145]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_146:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_142]][@base] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    pod.write %[[VAL_96]][@idx_0$base] = %[[VAL_146]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_147:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    %[[VAL_148:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:                    %[[VAL_149:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_147]], %[[VAL_148]] : index
// CHECK-NEXT:                    pod.write %[[VAL_139]][@count] = %[[VAL_149]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    %[[VAL_150:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                    %[[VAL_151:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_149]], %[[VAL_150]] : index
// CHECK-NEXT:                    scf.if %[[VAL_151]] {
// CHECK-NEXT:                      %[[VAL_152:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                      %[[VAL_153:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_142]][@e] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:                      %[[VAL_154:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_142]][@base] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                      %[[VAL_155:[0-9a-zA-Z_.-]+]] = function.call @SegmentMulFix_0::@SegmentMulFix_0::@compute(%[[VAL_153]], %[[VAL_154]]) : (!array.type<249 x !felt.type<"bn128">>, !array.type<2 x !felt.type<"bn128">>) -> !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:                      pod.write %[[VAL_139]][@comp] = %[[VAL_155]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:                    }
// CHECK-NEXT:                    %[[VAL_156:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    pod.write %[[VAL_95]][@idx_0$count] = %[[VAL_156]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:                    %[[VAL_157:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]][@comp] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:                    pod.write %[[VAL_95]][@idx_0$comp] = %[[VAL_157]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:                    %[[VAL_158:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                    scf.yield %[[VAL_95]], %[[VAL_96]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  } else {
// CHECK-NEXT:                    scf.yield %[[VAL_95]], %[[VAL_96]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  }
// CHECK-NEXT:                  scf.yield %[[VAL_135]]#0, %[[VAL_135]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:                }
// CHECK-NEXT:                scf.yield %[[VAL_111]]#0, %[[VAL_111]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_159:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_160:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_94]], %[[VAL_159]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_160]], %[[VAL_110]]#0, %[[VAL_110]]#1 : !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_161:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_162:[0-9a-zA-Z_.-]+]] = %[[VAL_79]], %[[VAL_163:[0-9a-zA-Z_.-]+]] = %[[VAL_89]]#1, %[[VAL_164:[0-9a-zA-Z_.-]+]] = %[[VAL_89]]#2) : (!felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>) -> (!felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:              %[[VAL_165:[0-9a-zA-Z_.-]+]] = felt.const  3 : <"bn128">
// CHECK-NEXT:              %[[VAL_166:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_87]], %[[VAL_165]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_167:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_162]], %[[VAL_166]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_167]]) %[[VAL_162]], %[[VAL_163]], %[[VAL_164]] : !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_168:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">, %[[VAL_169:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, %[[VAL_170:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>):
// CHECK-NEXT:              %[[VAL_171:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_172:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_170]][@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_173:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_170]][@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_174:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_172]], @base = %[[VAL_173]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_175:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_174]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_176:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_168]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_175]]{{\[}}%[[VAL_176]]] = %[[VAL_171]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_177:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_170]][@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_178:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_170]][@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_179:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_177]], @base = %[[VAL_178]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              pod.write %[[VAL_179]][@e] = %[[VAL_175]] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_180:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_179]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              pod.write %[[VAL_170]][@idx_1$e] = %[[VAL_180]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_181:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_179]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              pod.write %[[VAL_170]][@idx_1$base] = %[[VAL_181]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_182:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_169]][@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:              %[[VAL_183:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_169]][@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:              %[[VAL_184:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:              %[[VAL_185:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_182]], @comp = %[[VAL_183]], @params = %[[VAL_184]] }  : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_186:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_170]][@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_187:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_170]][@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_188:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_186]], @base = %[[VAL_187]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_189:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_185]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_190:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_191:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_189]], %[[VAL_190]] : index
// CHECK-NEXT:              pod.write %[[VAL_185]][@count] = %[[VAL_191]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_192:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_193:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_191]], %[[VAL_192]] : index
// CHECK-NEXT:              scf.if %[[VAL_193]] {
// CHECK-NEXT:                %[[VAL_194:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_185]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                %[[VAL_195:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_188]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_196:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_188]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_197:[0-9a-zA-Z_.-]+]] = function.call @SegmentMulFix_1::@SegmentMulFix_1::@compute(%[[VAL_195]], %[[VAL_196]]) : (!array.type<6 x !felt.type<"bn128">>, !array.type<2 x !felt.type<"bn128">>) -> !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:                pod.write %[[VAL_185]][@comp] = %[[VAL_197]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_198:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_185]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              pod.write %[[VAL_169]][@idx_1$count] = %[[VAL_198]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:              %[[VAL_199:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_185]][@comp] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:              pod.write %[[VAL_169]][@idx_1$comp] = %[[VAL_199]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:              %[[VAL_200:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_185]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:              %[[VAL_201:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_202:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_168]], %[[VAL_201]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_202]], %[[VAL_169]], %[[VAL_170]] : !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_203:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_204:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_74]], %[[VAL_203]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_205:[0-9a-zA-Z_.-]+]]:4 = scf.if %[[VAL_204]] -> (!array.type<1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !array.type<1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:              %[[VAL_206:[0-9a-zA-Z_.-]+]] = felt.const  5299619240641551281634865583518297030282874472190772894086521144482721001553 : <"bn128">
// CHECK-NEXT:              %[[VAL_207:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_0$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_208:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_0$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_209:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_207]], @base = %[[VAL_208]] }  : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_210:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_209]][@base] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_211:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_212:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_211]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_210]]{{\[}}%[[VAL_212]]] = %[[VAL_206]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_213:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_0$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_214:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_0$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_215:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_213]], @base = %[[VAL_214]] }  : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              pod.write %[[VAL_215]][@base] = %[[VAL_210]] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_216:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_215]][@e] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:              pod.write %[[VAL_161]]#2[@idx_0$e] = %[[VAL_216]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_217:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_215]][@base] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              pod.write %[[VAL_161]]#2[@idx_0$base] = %[[VAL_217]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_218:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#1[@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:              %[[VAL_219:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#1[@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              %[[VAL_220:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:              %[[VAL_221:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_218]], @comp = %[[VAL_219]], @params = %[[VAL_220]] }  : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_222:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_0$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_223:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_0$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_224:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_222]], @base = %[[VAL_223]] }  : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_225:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_221]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_226:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_227:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_225]], %[[VAL_226]] : index
// CHECK-NEXT:              pod.write %[[VAL_221]][@count] = %[[VAL_227]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_228:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_229:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_227]], %[[VAL_228]] : index
// CHECK-NEXT:              scf.if %[[VAL_229]] {
// CHECK-NEXT:                %[[VAL_230:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_221]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                %[[VAL_231:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_224]][@e] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_232:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_224]][@base] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_233:[0-9a-zA-Z_.-]+]] = function.call @SegmentMulFix_0::@SegmentMulFix_0::@compute(%[[VAL_231]], %[[VAL_232]]) : (!array.type<249 x !felt.type<"bn128">>, !array.type<2 x !felt.type<"bn128">>) -> !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:                pod.write %[[VAL_221]][@comp] = %[[VAL_233]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_234:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_221]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              pod.write %[[VAL_161]]#1[@idx_0$count] = %[[VAL_234]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:              %[[VAL_235:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_221]][@comp] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              pod.write %[[VAL_161]]#1[@idx_0$comp] = %[[VAL_235]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              %[[VAL_236:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_221]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:              %[[VAL_237:[0-9a-zA-Z_.-]+]] = felt.const  16950150798460657717958625567821834550301663161624707787222815936182638968203 : <"bn128">
// CHECK-NEXT:              %[[VAL_238:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_0$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_239:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_0$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_240:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_238]], @base = %[[VAL_239]] }  : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_241:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_240]][@base] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_242:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_243:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_242]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_241]]{{\[}}%[[VAL_243]]] = %[[VAL_237]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_244:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_0$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_245:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_0$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_246:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_244]], @base = %[[VAL_245]] }  : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              pod.write %[[VAL_246]][@base] = %[[VAL_241]] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_247:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_246]][@e] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:              pod.write %[[VAL_161]]#2[@idx_0$e] = %[[VAL_247]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_248:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_246]][@base] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              pod.write %[[VAL_161]]#2[@idx_0$base] = %[[VAL_248]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_249:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#1[@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:              %[[VAL_250:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#1[@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              %[[VAL_251:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:              %[[VAL_252:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_249]], @comp = %[[VAL_250]], @params = %[[VAL_251]] }  : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_253:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_0$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_254:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_0$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_255:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_253]], @base = %[[VAL_254]] }  : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_256:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_252]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_257:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_258:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_256]], %[[VAL_257]] : index
// CHECK-NEXT:              pod.write %[[VAL_252]][@count] = %[[VAL_258]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_259:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_260:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_258]], %[[VAL_259]] : index
// CHECK-NEXT:              scf.if %[[VAL_260]] {
// CHECK-NEXT:                %[[VAL_261:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_252]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                %[[VAL_262:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_255]][@e] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_263:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_255]][@base] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_264:[0-9a-zA-Z_.-]+]] = function.call @SegmentMulFix_0::@SegmentMulFix_0::@compute(%[[VAL_262]], %[[VAL_263]]) : (!array.type<249 x !felt.type<"bn128">>, !array.type<2 x !felt.type<"bn128">>) -> !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:                pod.write %[[VAL_252]][@comp] = %[[VAL_264]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_265:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_252]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              pod.write %[[VAL_161]]#1[@idx_0$count] = %[[VAL_265]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:              %[[VAL_266:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_252]][@comp] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              pod.write %[[VAL_161]]#1[@idx_0$comp] = %[[VAL_266]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              %[[VAL_267:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_252]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:              scf.yield %[[VAL_72]], %[[VAL_73]], %[[VAL_161]]#1, %[[VAL_161]]#2 : !array.type<1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !array.type<1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:            } else {
// CHECK-NEXT:              %[[VAL_268:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#1[@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:              %[[VAL_269:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#1[@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              %[[VAL_270:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:              %[[VAL_271:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_268]], @comp = %[[VAL_269]], @params = %[[VAL_270]] }  : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_272:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_271]][@comp] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              %[[VAL_273:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_272]][@dbl] : <@SegmentMulFix_0::@SegmentMulFix_0<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_274:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_275:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_274]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_276:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_273]]{{\[}}%[[VAL_275]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_277:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_278:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_277]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_279:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_73]]{{\[}}%[[VAL_278]]] : <1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_280:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_279]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_281:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_282:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_281]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_280]]{{\[}}%[[VAL_282]]] = %[[VAL_276]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_283:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_284:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_283]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_285:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_73]]{{\[}}%[[VAL_284]]] : <1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              pod.write %[[VAL_285]][@in] = %[[VAL_280]] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_286:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_287:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_286]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_73]]{{\[}}%[[VAL_287]]] = %[[VAL_285]] : <1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_288:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_289:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_288]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_290:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_72]]{{\[}}%[[VAL_289]]] : <1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_291:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_292:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_291]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_293:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_73]]{{\[}}%[[VAL_292]]] : <1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_294:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_290]][@count] : <[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_295:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_296:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_294]], %[[VAL_295]] : index
// CHECK-NEXT:              pod.write %[[VAL_290]][@count] = %[[VAL_296]] : <[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_297:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_298:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_296]], %[[VAL_297]] : index
// CHECK-NEXT:              scf.if %[[VAL_298]] {
// CHECK-NEXT:                %[[VAL_299:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_290]][@params] : <[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                %[[VAL_300:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_293]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_301:[0-9a-zA-Z_.-]+]] = function.call @Montgomery2Edwards_2::@Montgomery2Edwards_2::@compute(%[[VAL_300]]) : (!array.type<2 x !felt.type<"bn128">>) -> !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:                pod.write %[[VAL_290]][@comp] = %[[VAL_301]] : <[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>, !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_302:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_303:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_302]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_72]]{{\[}}%[[VAL_303]]] = %[[VAL_290]] : <1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_304:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#1[@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:              %[[VAL_305:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#1[@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              %[[VAL_306:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:              %[[VAL_307:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_304]], @comp = %[[VAL_305]], @params = %[[VAL_306]] }  : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_308:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_307]][@comp] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              %[[VAL_309:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_308]][@dbl] : <@SegmentMulFix_0::@SegmentMulFix_0<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_310:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_311:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_310]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_312:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_309]]{{\[}}%[[VAL_311]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_313:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_314:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_313]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_315:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_73]]{{\[}}%[[VAL_314]]] : <1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_316:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_315]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_317:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_318:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_317]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_316]]{{\[}}%[[VAL_318]]] = %[[VAL_312]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_319:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_320:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_319]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_321:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_73]]{{\[}}%[[VAL_320]]] : <1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              pod.write %[[VAL_321]][@in] = %[[VAL_316]] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_322:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_323:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_322]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_73]]{{\[}}%[[VAL_323]]] = %[[VAL_321]] : <1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_324:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_325:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_324]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_326:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_72]]{{\[}}%[[VAL_325]]] : <1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_327:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_328:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_327]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_329:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_73]]{{\[}}%[[VAL_328]]] : <1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_330:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_326]][@count] : <[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_331:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_332:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_330]], %[[VAL_331]] : index
// CHECK-NEXT:              pod.write %[[VAL_326]][@count] = %[[VAL_332]] : <[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_333:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_334:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_332]], %[[VAL_333]] : index
// CHECK-NEXT:              scf.if %[[VAL_334]] {
// CHECK-NEXT:                %[[VAL_335:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_326]][@params] : <[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                %[[VAL_336:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_329]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_337:[0-9a-zA-Z_.-]+]] = function.call @Montgomery2Edwards_2::@Montgomery2Edwards_2::@compute(%[[VAL_336]]) : (!array.type<2 x !felt.type<"bn128">>) -> !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:                pod.write %[[VAL_326]][@comp] = %[[VAL_337]] : <[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>, !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_338:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_339:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_338]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_72]]{{\[}}%[[VAL_339]]] = %[[VAL_326]] : <1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_340:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_341:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_340]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_342:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_72]]{{\[}}%[[VAL_341]]] : <1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_343:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_342]][@comp] : <[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>, !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:              %[[VAL_344:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_343]][@out] : <@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_345:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_346:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_345]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_347:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_344]]{{\[}}%[[VAL_346]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_348:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_349:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_350:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_348]], @base = %[[VAL_349]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_351:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_350]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_352:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_353:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_352]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_351]]{{\[}}%[[VAL_353]]] = %[[VAL_347]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_354:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_355:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_356:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_354]], @base = %[[VAL_355]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              pod.write %[[VAL_356]][@base] = %[[VAL_351]] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_357:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_356]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              pod.write %[[VAL_161]]#2[@idx_1$e] = %[[VAL_357]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_358:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_356]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              pod.write %[[VAL_161]]#2[@idx_1$base] = %[[VAL_358]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_359:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#1[@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:              %[[VAL_360:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#1[@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:              %[[VAL_361:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:              %[[VAL_362:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_359]], @comp = %[[VAL_360]], @params = %[[VAL_361]] }  : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_363:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_364:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_365:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_363]], @base = %[[VAL_364]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_366:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_362]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_367:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_368:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_366]], %[[VAL_367]] : index
// CHECK-NEXT:              pod.write %[[VAL_362]][@count] = %[[VAL_368]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_369:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_370:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_368]], %[[VAL_369]] : index
// CHECK-NEXT:              scf.if %[[VAL_370]] {
// CHECK-NEXT:                %[[VAL_371:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_362]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                %[[VAL_372:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_365]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_373:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_365]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_374:[0-9a-zA-Z_.-]+]] = function.call @SegmentMulFix_1::@SegmentMulFix_1::@compute(%[[VAL_372]], %[[VAL_373]]) : (!array.type<6 x !felt.type<"bn128">>, !array.type<2 x !felt.type<"bn128">>) -> !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:                pod.write %[[VAL_362]][@comp] = %[[VAL_374]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_375:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_362]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              pod.write %[[VAL_161]]#1[@idx_1$count] = %[[VAL_375]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:              %[[VAL_376:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_362]][@comp] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:              pod.write %[[VAL_161]]#1[@idx_1$comp] = %[[VAL_376]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:              %[[VAL_377:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_362]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:              %[[VAL_378:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_379:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_378]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_380:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_72]]{{\[}}%[[VAL_379]]] : <1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_381:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_380]][@comp] : <[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>, !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:              %[[VAL_382:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_381]][@out] : <@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_383:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_384:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_383]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_385:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_382]]{{\[}}%[[VAL_384]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_386:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_387:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_388:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_386]], @base = %[[VAL_387]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_389:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_388]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_390:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_391:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_390]] : !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_389]]{{\[}}%[[VAL_391]]] = %[[VAL_385]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_392:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_393:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_394:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_392]], @base = %[[VAL_393]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              pod.write %[[VAL_394]][@base] = %[[VAL_389]] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_395:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_394]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              pod.write %[[VAL_161]]#2[@idx_1$e] = %[[VAL_395]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_396:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_394]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              pod.write %[[VAL_161]]#2[@idx_1$base] = %[[VAL_396]] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_397:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#1[@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:              %[[VAL_398:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#1[@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:              %[[VAL_399:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:              %[[VAL_400:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_397]], @comp = %[[VAL_398]], @params = %[[VAL_399]] }  : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:              %[[VAL_401:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_402:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_161]]#2[@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_403:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_401]], @base = %[[VAL_402]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_404:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_400]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_405:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_406:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_404]], %[[VAL_405]] : index
// CHECK-NEXT:              pod.write %[[VAL_400]][@count] = %[[VAL_406]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              %[[VAL_407:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_408:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_406]], %[[VAL_407]] : index
// CHECK-NEXT:              scf.if %[[VAL_408]] {
// CHECK-NEXT:                %[[VAL_409:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_400]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                %[[VAL_410:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_403]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_411:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_403]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_412:[0-9a-zA-Z_.-]+]] = function.call @SegmentMulFix_1::@SegmentMulFix_1::@compute(%[[VAL_410]], %[[VAL_411]]) : (!array.type<6 x !felt.type<"bn128">>, !array.type<2 x !felt.type<"bn128">>) -> !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:                pod.write %[[VAL_400]][@comp] = %[[VAL_412]] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_413:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_400]][@count] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:              pod.write %[[VAL_161]]#1[@idx_1$count] = %[[VAL_413]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:              %[[VAL_414:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_400]][@comp] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:              pod.write %[[VAL_161]]#1[@idx_1$comp] = %[[VAL_414]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:              %[[VAL_415:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_400]][@params] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:              scf.yield %[[VAL_72]], %[[VAL_73]], %[[VAL_161]]#1, %[[VAL_161]]#2 : !array.type<1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !array.type<1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_416:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_417:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_74]], %[[VAL_416]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_205]]#0, %[[VAL_205]]#1, %[[VAL_417]], %[[VAL_205]]#2, %[[VAL_205]]#3 : !array.type<1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !array.type<1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_48]][@m2e$inputs] = %[[VAL_64]]#1 : <@EscalarMulFix_3::@EscalarMulFix_3<[]>>, !array.type<1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          %[[VAL_418:[0-9a-zA-Z_.-]+]] = array.new  : <1 x !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>>
// CHECK-NEXT:          %[[VAL_419:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          %[[VAL_420:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_421:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          scf.for %[[VAL_422:[0-9a-zA-Z_.-]+]] = %[[VAL_420]] to %[[VAL_419]] step %[[VAL_421]] {
// CHECK-NEXT:            %[[VAL_423:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_64]]#0{{\[}}%[[VAL_422]]] : <1 x !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:            %[[VAL_424:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_423]][@comp] : <[@count: index, @comp: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, @params: !pod.type<[]>]>, !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:            array.write %[[VAL_418]]{{\[}}%[[VAL_422]]] = %[[VAL_424]] : <1 x !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>>, !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_48]][@m2e] = %[[VAL_418]] : <@EscalarMulFix_3::@EscalarMulFix_3<[]>>, !array.type<1 x !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>>
// CHECK-NEXT:          struct.writem %[[VAL_48]][@segments$inputs] = %[[VAL_64]]#4 : <@EscalarMulFix_3::@EscalarMulFix_3<[]>>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_425:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_64]]#3[@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:          %[[VAL_426:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_64]]#3[@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:          %[[VAL_427:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_428:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_425]], @comp = %[[VAL_426]], @params = %[[VAL_427]] }  : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_429:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_428]][@comp] : <[@count: index, @comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:          %[[VAL_430:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_64]]#3[@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, index
// CHECK-NEXT:          %[[VAL_431:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_64]]#3[@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:          %[[VAL_432:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_433:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_430]], @comp = %[[VAL_431]], @params = %[[VAL_432]] }  : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_434:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_433]][@comp] : <[@count: index, @comp: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:          %[[VAL_435:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0 = %[[VAL_429]], @idx_1 = %[[VAL_434]] }  : <[@idx_0: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>
// CHECK-NEXT:          struct.writem %[[VAL_48]][@segments] = %[[VAL_435]] : <@EscalarMulFix_3::@EscalarMulFix_3<[]>>, !pod.type<[@idx_0: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>
// CHECK-NEXT:          function.return %[[VAL_48]] : !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_436:[0-9a-zA-Z_.-]+]]: !struct.type<@EscalarMulFix_3::@EscalarMulFix_3<[]>>, %[[VAL_437:[0-9a-zA-Z_.-]+]]: !array.type<253 x !felt.type<"bn128">> {function.arg_name = "emfIn"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_438:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_436]][@m2e] : <@EscalarMulFix_3::@EscalarMulFix_3<[]>>, !array.type<1 x !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>>
// CHECK-NEXT:          %[[VAL_439:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_436]][@m2e$inputs] : <@EscalarMulFix_3::@EscalarMulFix_3<[]>>, !array.type<1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          %[[VAL_440:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_436]][@segments] : <@EscalarMulFix_3::@EscalarMulFix_3<[]>>, !pod.type<[@idx_0: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>
// CHECK-NEXT:          %[[VAL_441:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_436]][@segments$inputs] : <@EscalarMulFix_3::@EscalarMulFix_3<[]>>, !pod.type<[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_442:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_0 : !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_443:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_444:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_445:[0-9a-zA-Z_.-]+]] = %[[VAL_443]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_446:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_447:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_445]], %[[VAL_446]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_447]]) %[[VAL_445]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_448:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_449:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_450:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_448]], %[[VAL_449]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_451:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_450]] -> (!felt.type<"bn128">) {
// CHECK-NEXT:              %[[VAL_452:[0-9a-zA-Z_.-]+]] = felt.const  249 : <"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_452]] : !felt.type<"bn128">
// CHECK-NEXT:            } else {
// CHECK-NEXT:              %[[VAL_453:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_453]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_454:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_455:[0-9a-zA-Z_.-]+]] = felt.sub %[[VAL_451]], %[[VAL_454]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_456:[0-9a-zA-Z_.-]+]] = felt.const  3 : <"bn128">
// CHECK-NEXT:            %[[VAL_457:[0-9a-zA-Z_.-]+]] = felt.uintdiv %[[VAL_455]], %[[VAL_456]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_458:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_459:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_457]], %[[VAL_458]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_460:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_461:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_462:[0-9a-zA-Z_.-]+]] = %[[VAL_460]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:              %[[VAL_463:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_462]], %[[VAL_451]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_463]]) %[[VAL_462]] : !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_464:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_465:[0-9a-zA-Z_.-]+]] = felt.const  249 : <"bn128">
// CHECK-NEXT:              %[[VAL_466:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_448]], %[[VAL_465]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_467:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_466]], %[[VAL_464]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_468:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_467]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_469:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_437]]{{\[}}%[[VAL_468]]] : <253 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_470:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_448]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_471:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:              %[[VAL_472:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_473:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_470]], %[[VAL_472]] : index
// CHECK-NEXT:              %[[VAL_474:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_471]], %[[VAL_473]] : i1, i1
// CHECK-NEXT:              %[[VAL_475:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_476:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_470]], %[[VAL_475]] : index
// CHECK-NEXT:              %[[VAL_477:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_471]], %[[VAL_476]] : i1, i1
// CHECK-NEXT:              scf.execute_region {
// CHECK-NEXT:                scf.if %[[VAL_477]] {
// CHECK-NEXT:                  %[[VAL_478:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_479:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_480:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_478]], @base = %[[VAL_479]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  %[[VAL_481:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_480]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_482:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_464]] : !felt.type<"bn128">
// CHECK-NEXT:                  %[[VAL_483:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_481]]{{\[}}%[[VAL_482]]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                  constrain.eq %[[VAL_483]], %[[VAL_469]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:                } else {
// CHECK-NEXT:                  scf.if %[[VAL_474]] {
// CHECK-NEXT:                    %[[VAL_484:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_0$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_485:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_0$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_486:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_484]], @base = %[[VAL_485]] }  : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:                    %[[VAL_487:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_486]][@e] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_488:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_464]] : !felt.type<"bn128">
// CHECK-NEXT:                    %[[VAL_489:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_487]]{{\[}}%[[VAL_488]]] : <249 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                    constrain.eq %[[VAL_489]], %[[VAL_469]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:                  } else {
// CHECK-NEXT:                  }
// CHECK-NEXT:                }
// CHECK-NEXT:                scf.yield
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_490:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_491:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_464]], %[[VAL_490]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_491]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_492:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_493:[0-9a-zA-Z_.-]+]] = %[[VAL_451]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:              %[[VAL_494:[0-9a-zA-Z_.-]+]] = felt.const  3 : <"bn128">
// CHECK-NEXT:              %[[VAL_495:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_459]], %[[VAL_494]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_496:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_493]], %[[VAL_495]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_496]]) %[[VAL_493]] : !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_497:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_498:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_499:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_500:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_501:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_499]], @base = %[[VAL_500]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_502:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_501]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_503:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_497]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_504:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_502]]{{\[}}%[[VAL_503]]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              constrain.eq %[[VAL_504]], %[[VAL_498]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_505:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_506:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_497]], %[[VAL_505]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_506]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_507:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_508:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_448]], %[[VAL_507]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.if %[[VAL_508]] {
// CHECK-NEXT:              %[[VAL_509:[0-9a-zA-Z_.-]+]] = felt.const  5299619240641551281634865583518297030282874472190772894086521144482721001553 : <"bn128">
// CHECK-NEXT:              %[[VAL_510:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_0$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_511:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_0$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_512:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_510]], @base = %[[VAL_511]] }  : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_513:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_512]][@base] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_514:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_515:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_514]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_516:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_513]]{{\[}}%[[VAL_515]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              constrain.eq %[[VAL_516]], %[[VAL_509]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_517:[0-9a-zA-Z_.-]+]] = felt.const  16950150798460657717958625567821834550301663161624707787222815936182638968203 : <"bn128">
// CHECK-NEXT:              %[[VAL_518:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_0$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_519:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_0$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_520:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_518]], @base = %[[VAL_519]] }  : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_521:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_520]][@base] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_522:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_523:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_522]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_524:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_521]]{{\[}}%[[VAL_523]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              constrain.eq %[[VAL_524]], %[[VAL_517]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            } else {
// CHECK-NEXT:              %[[VAL_525:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_440]][@idx_0] : <[@idx_0: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              %[[VAL_526:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_525]][@dbl] : <@SegmentMulFix_0::@SegmentMulFix_0<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_527:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_528:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_527]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_529:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_526]]{{\[}}%[[VAL_528]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_530:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_531:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_530]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_532:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_439]]{{\[}}%[[VAL_531]]] : <1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_533:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_532]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_534:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_535:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_534]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_536:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_533]]{{\[}}%[[VAL_535]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              constrain.eq %[[VAL_536]], %[[VAL_529]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_537:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_440]][@idx_0] : <[@idx_0: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:              %[[VAL_538:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_537]][@dbl] : <@SegmentMulFix_0::@SegmentMulFix_0<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_539:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_540:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_539]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_541:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_538]]{{\[}}%[[VAL_540]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_542:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_543:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_542]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_544:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_439]]{{\[}}%[[VAL_543]]] : <1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_545:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_544]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_546:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_547:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_546]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_548:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_545]]{{\[}}%[[VAL_547]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              constrain.eq %[[VAL_548]], %[[VAL_541]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_549:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_550:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_549]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_551:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_438]]{{\[}}%[[VAL_550]]] : <1 x !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>>, !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:              %[[VAL_552:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_551]][@out] : <@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_553:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_554:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_553]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_555:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_552]]{{\[}}%[[VAL_554]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_556:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_557:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_558:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_556]], @base = %[[VAL_557]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_559:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_558]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_560:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_561:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_560]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_562:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_559]]{{\[}}%[[VAL_561]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              constrain.eq %[[VAL_562]], %[[VAL_555]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_563:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:              %[[VAL_564:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_563]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_565:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_438]]{{\[}}%[[VAL_564]]] : <1 x !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>>, !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:              %[[VAL_566:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_565]][@out] : <@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_567:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_568:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_567]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_569:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_566]]{{\[}}%[[VAL_568]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_570:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_571:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_572:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_570]], @base = %[[VAL_571]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:              %[[VAL_573:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_572]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_574:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_575:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_574]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_576:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_573]]{{\[}}%[[VAL_575]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              constrain.eq %[[VAL_576]], %[[VAL_569]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_577:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_578:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_448]], %[[VAL_577]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_578]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_579:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          %[[VAL_580:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_581:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          scf.for %[[VAL_582:[0-9a-zA-Z_.-]+]] = %[[VAL_580]] to %[[VAL_579]] step %[[VAL_581]] {
// CHECK-NEXT:            %[[VAL_583:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_438]]{{\[}}%[[VAL_582]]] : <1 x !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>>, !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:            %[[VAL_584:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_439]]{{\[}}%[[VAL_582]]] : <1 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:            %[[VAL_585:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_584]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:            function.call @Montgomery2Edwards_2::@Montgomery2Edwards_2::@constrain(%[[VAL_583]], %[[VAL_585]]) : (!struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, !array.type<2 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_586:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_440]][@idx_0] : <[@idx_0: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:          %[[VAL_587:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_0$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_588:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_0$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_589:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_587]], @base = %[[VAL_588]] }  : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_590:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_589]][@e] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<249 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_591:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_589]][@base] : <[@e: !array.type<249 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @SegmentMulFix_0::@SegmentMulFix_0::@constrain(%[[VAL_586]], %[[VAL_590]], %[[VAL_591]]) : (!struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, !array.type<249 x !felt.type<"bn128">>, !array.type<2 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          %[[VAL_592:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_440]][@idx_1] : <[@idx_0: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, @idx_1: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>]>, !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:          %[[VAL_593:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_1$e] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_594:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_441]][@idx_1$base] : <[@idx_0$e: !array.type<249 x !felt.type<"bn128">>, @idx_0$base: !array.type<2 x !felt.type<"bn128">>, @idx_1$e: !array.type<6 x !felt.type<"bn128">>, @idx_1$base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_595:[0-9a-zA-Z_.-]+]] = pod.new { @e = %[[VAL_593]], @base = %[[VAL_594]] }  : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_596:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_595]][@e] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_597:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_595]][@base] : <[@e: !array.type<6 x !felt.type<"bn128">>, @base: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @SegmentMulFix_1::@SegmentMulFix_1::@constrain(%[[VAL_592]], %[[VAL_596]], %[[VAL_597]]) : (!struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, !array.type<6 x !felt.type<"bn128">>, !array.type<2 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Montgomery2Edwards_2 {
// CHECK-NEXT:      struct.def @Montgomery2Edwards_2 {
// CHECK-NEXT:        struct.member @out : !array.type<2 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_598:[0-9a-zA-Z_.-]+]]: !array.type<2 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_599:[0-9a-zA-Z_.-]+]] = struct.new : <@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:          function.return %[[VAL_599]] : !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_600:[0-9a-zA-Z_.-]+]]: !struct.type<@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, %[[VAL_601:[0-9a-zA-Z_.-]+]]: !array.type<2 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_602:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_600]][@out] : <@Montgomery2Edwards_2::@Montgomery2Edwards_2<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @SegmentMulFix_0 {
// CHECK-NEXT:      struct.def @SegmentMulFix_0 {
// CHECK-NEXT:        struct.member @dbl : !array.type<2 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_603:[0-9a-zA-Z_.-]+]]: !array.type<249 x !felt.type<"bn128">> {function.arg_name = "e"}, %[[VAL_604:[0-9a-zA-Z_.-]+]]: !array.type<2 x !felt.type<"bn128">> {function.arg_name = "base"}) -> !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_605:[0-9a-zA-Z_.-]+]] = struct.new : <@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:          function.return %[[VAL_605]] : !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_606:[0-9a-zA-Z_.-]+]]: !struct.type<@SegmentMulFix_0::@SegmentMulFix_0<[]>>, %[[VAL_607:[0-9a-zA-Z_.-]+]]: !array.type<249 x !felt.type<"bn128">> {function.arg_name = "e"}, %[[VAL_608:[0-9a-zA-Z_.-]+]]: !array.type<2 x !felt.type<"bn128">> {function.arg_name = "base"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_609:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_606]][@dbl] : <@SegmentMulFix_0::@SegmentMulFix_0<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @SegmentMulFix_1 {
// CHECK-NEXT:      struct.def @SegmentMulFix_1 {
// CHECK-NEXT:        struct.member @dbl : !array.type<2 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_610:[0-9a-zA-Z_.-]+]]: !array.type<6 x !felt.type<"bn128">> {function.arg_name = "e"}, %[[VAL_611:[0-9a-zA-Z_.-]+]]: !array.type<2 x !felt.type<"bn128">> {function.arg_name = "base"}) -> !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_612:[0-9a-zA-Z_.-]+]] = struct.new : <@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:          function.return %[[VAL_612]] : !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_613:[0-9a-zA-Z_.-]+]]: !struct.type<@SegmentMulFix_1::@SegmentMulFix_1<[]>>, %[[VAL_614:[0-9a-zA-Z_.-]+]]: !array.type<6 x !felt.type<"bn128">> {function.arg_name = "e"}, %[[VAL_615:[0-9a-zA-Z_.-]+]]: !array.type<2 x !felt.type<"bn128">> {function.arg_name = "base"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_616:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_613]][@dbl] : <@SegmentMulFix_1::@SegmentMulFix_1<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
