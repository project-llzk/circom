// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk concrete --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

// LLZK generation verifies that each component input receives its declared array type,
// even when the function's maximum return shape is larger than the selected input.
function vector(n) {
    if (n == 2) {
        return [1, 2];
    } else if (n == 4) {
        return [1, 2, 3, 4];
    } else {
        return [1, 2, 3, 4, 5, 6];
    }
}

function matrix(n) {
    if (n == 1) {
        return [[1, 2]];
    } else {
        return [[1, 2, 3], [4, 5, 6]];
    }
}

template Vector(n) {
    signal input in[n];
    signal output out[n];
    out <== in;
}

template Matrix(n, m) {
    signal input in[n][m];
    signal output out[n][m];
    out <== in;
}

template Main() {
    // Mixed component arrays use a separate dispatch branch for each input shape.
    component vectors[3];
    vectors[0] = Vector(2);
    vectors[1] = Vector(4);
    vectors[2] = Vector(6);
    for (var i = 0; i < 3; i++) {
        vectors[i].in <-- vector(2 * (i + 1));
    }

    component matrices[2];
    matrices[0] = Matrix(1, 2);
    matrices[1] = Matrix(2, 3);
    for (var i = 0; i < 2; i++) {
        matrices[i].in <-- matrix(i + 1);
    }

    // Direct, statically indexed, and uniform-array writes share input adaptation.
    component direct = Vector(2);
    direct.in <-- vector(2);
    component directMatrix = Matrix(1, 2);
    directMatrix.in <-- matrix(1);

    component fixed[2];
    fixed[0] = Vector(2);
    fixed[1] = Vector(4);
    fixed[0].in <-- vector(2);
    fixed[1].in <-- vector(4);

    component uniform[2];
    for (var i = 0; i < 2; i++) {
        uniform[i] = Vector(2);
        uniform[i].in <-- vector(2);
    }
}

component main = Main();

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@Main_5::@Main_5<[]>>} {
// CHECK-NEXT:    module @global {
// CHECK-NEXT:      global.def const @array_const_0 : !array.type<1,2 x !felt.type<"bn128">> = [ 1 : <"bn128">,  2 : <"bn128">]
// CHECK-NEXT:      global.def const @array_const_1 : !array.type<2,3 x !felt.type<"bn128">> = [ 1 : <"bn128">,  2 : <"bn128">,  3 : <"bn128">,  4 : <"bn128">,  5 : <"bn128">,  6 : <"bn128">]
// CHECK-NEXT:      global.def const @array_const_2 : !array.type<2 x !felt.type<"bn128">> = [ 1 : <"bn128">,  2 : <"bn128">]
// CHECK-NEXT:      global.def const @array_const_3 : !array.type<4 x !felt.type<"bn128">> = [ 1 : <"bn128">,  2 : <"bn128">,  3 : <"bn128">,  4 : <"bn128">]
// CHECK-NEXT:      global.def const @array_const_4 : !array.type<6 x !felt.type<"bn128">> = [ 1 : <"bn128">,  2 : <"bn128">,  3 : <"bn128">,  4 : <"bn128">,  5 : <"bn128">,  6 : <"bn128">]
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @matrix_1 {
// CHECK-NEXT:      function.def @matrix_1(%[[VAL_0:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "n"}) -> !array.type<2,3 x !felt.type<"bn128">> attributes {function.allow_non_native_field_ops} {
// CHECK-NEXT:        %[[VAL_1:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:        %[[VAL_2:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_0]], %[[VAL_1]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:        %[[VAL_3:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_2]] -> (!array.type<2,3 x !felt.type<"bn128">>) {
// CHECK-NEXT:          %[[VAL_4:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_0 : !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_5:[0-9a-zA-Z_.-]+]] = array.new  : <2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_6:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_7:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          %[[VAL_8:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          %[[VAL_9:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          scf.for %[[VAL_10:[0-9a-zA-Z_.-]+]] = %[[VAL_6]] to %[[VAL_8]] step %[[VAL_7]] {
// CHECK-NEXT:            scf.for %[[VAL_11:[0-9a-zA-Z_.-]+]] = %[[VAL_6]] to %[[VAL_9]] step %[[VAL_7]] {
// CHECK-NEXT:              %[[VAL_12:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_4]]{{\[}}%[[VAL_10]], %[[VAL_11]]] : <1,2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_5]]{{\[}}%[[VAL_10]], %[[VAL_11]]] = %[[VAL_12]] : <2,3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:          }
// CHECK-NEXT:          scf.yield %[[VAL_5]] : !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:        } else {
// CHECK-NEXT:          %[[VAL_13:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_1 : !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          scf.yield %[[VAL_13]] : !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.return %[[VAL_3]] : !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @vector_0 {
// CHECK-NEXT:      function.def @vector_0(%[[VAL_14:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "n"}) -> !array.type<6 x !felt.type<"bn128">> attributes {function.allow_non_native_field_ops} {
// CHECK-NEXT:        %[[VAL_15:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:        %[[VAL_16:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_14]], %[[VAL_15]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:        %[[VAL_17:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_16]] -> (!array.type<6 x !felt.type<"bn128">>) {
// CHECK-NEXT:          %[[VAL_18:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_2 : !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_19:[0-9a-zA-Z_.-]+]] = array.new  : <6 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_20:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_21:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          %[[VAL_22:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          scf.for %[[VAL_23:[0-9a-zA-Z_.-]+]] = %[[VAL_20]] to %[[VAL_22]] step %[[VAL_21]] {
// CHECK-NEXT:            %[[VAL_24:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_18]]{{\[}}%[[VAL_23]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_19]]{{\[}}%[[VAL_23]]] = %[[VAL_24]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          scf.yield %[[VAL_19]] : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:        } else {
// CHECK-NEXT:          %[[VAL_25:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:          %[[VAL_26:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_14]], %[[VAL_25]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_27:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_26]] -> (!array.type<6 x !felt.type<"bn128">>) {
// CHECK-NEXT:            %[[VAL_28:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_3 : !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_29:[0-9a-zA-Z_.-]+]] = array.new  : <6 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_30:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:            %[[VAL_31:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:            %[[VAL_32:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:            scf.for %[[VAL_33:[0-9a-zA-Z_.-]+]] = %[[VAL_30]] to %[[VAL_32]] step %[[VAL_31]] {
// CHECK-NEXT:              %[[VAL_34:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_28]]{{\[}}%[[VAL_33]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_29]]{{\[}}%[[VAL_33]]] = %[[VAL_34]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            scf.yield %[[VAL_29]] : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          } else {
// CHECK-NEXT:            %[[VAL_35:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_4 : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:            scf.yield %[[VAL_35]] : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          }
// CHECK-NEXT:          scf.yield %[[VAL_27]] : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.return %[[VAL_17]] : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Main_5 {
// CHECK-NEXT:      struct.def @Main_5 {
// CHECK-NEXT:        struct.member @direct : !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:        struct.member @direct$inputs : !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]> {signal}
// CHECK-NEXT:        struct.member @directMatrix : !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:        struct.member @directMatrix$inputs : !pod.type<[@in: !array.type<1,2 x !felt.type<"bn128">>]> {signal}
// CHECK-NEXT:        struct.member @fixed : !pod.type<[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>]>
// CHECK-NEXT:        struct.member @fixed$inputs : !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]> {signal}
// CHECK-NEXT:        struct.member @matrices : !pod.type<[@idx_0: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1: !struct.type<@Matrix_4::@Matrix_4<[]>>]>
// CHECK-NEXT:        struct.member @matrices$inputs : !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]> {signal}
// CHECK-NEXT:        struct.member @uniform : !array.type<2 x !struct.type<@Vector_0::@Vector_0<[]>>>
// CHECK-NEXT:        struct.member @uniform$inputs : !array.type<2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>> {signal}
// CHECK-NEXT:        struct.member @vectors : !pod.type<[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2: !struct.type<@Vector_2::@Vector_2<[]>>]>
// CHECK-NEXT:        struct.member @vectors$inputs : !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]> {signal}
// CHECK-NEXT:        function.def @compute() -> !struct.type<@Main_5::@Main_5<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_36:[0-9a-zA-Z_.-]+]] = struct.new : <@Main_5::@Main_5<[]>>
// CHECK-NEXT:          %[[VAL_37:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_38:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_39:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_38]], @params = %[[VAL_37]] }  : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_40:[0-9a-zA-Z_.-]+]] = pod.new : <[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_41:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_42:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_43:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_42]], @params = %[[VAL_41]] }  : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_44:[0-9a-zA-Z_.-]+]] = pod.new : <[@in: !array.type<1,2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_45:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_46:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:          %[[VAL_47:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0$count = %[[VAL_45]], @idx_1$count = %[[VAL_46]] }  : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>
// CHECK-NEXT:          %[[VAL_48:[0-9a-zA-Z_.-]+]] = pod.new : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_49:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_50:[0-9a-zA-Z_.-]+]] = arith.constant 6 : index
// CHECK-NEXT:          %[[VAL_51:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0$count = %[[VAL_49]], @idx_1$count = %[[VAL_50]] }  : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>
// CHECK-NEXT:          %[[VAL_52:[0-9a-zA-Z_.-]+]] = pod.new : <[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_53:[0-9a-zA-Z_.-]+]] = array.new  : <2 x !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>>
// CHECK-NEXT:          %[[VAL_54:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_55:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_56:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_57:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          scf.for %[[VAL_58:[0-9a-zA-Z_.-]+]] = %[[VAL_56]] to %[[VAL_55]] step %[[VAL_57]] {
// CHECK-NEXT:            %[[VAL_59:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:            %[[VAL_60:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_59]], @params = %[[VAL_54]] }  : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:            array.write %[[VAL_53]]{{\[}}%[[VAL_58]]] = %[[VAL_60]] : <2 x !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_61:[0-9a-zA-Z_.-]+]] = array.new  : <2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          %[[VAL_62:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_63:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:          %[[VAL_64:[0-9a-zA-Z_.-]+]] = arith.constant 6 : index
// CHECK-NEXT:          %[[VAL_65:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0$count = %[[VAL_62]], @idx_1$count = %[[VAL_63]], @idx_2$count = %[[VAL_64]] }  : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>
// CHECK-NEXT:          %[[VAL_66:[0-9a-zA-Z_.-]+]] = pod.new : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_67:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_68:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_69:[0-9a-zA-Z_.-]+]] = %[[VAL_67]], %[[VAL_70:[0-9a-zA-Z_.-]+]] = %[[VAL_65]], %[[VAL_71:[0-9a-zA-Z_.-]+]] = %[[VAL_66]]) : (!felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>) -> (!felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:            %[[VAL_72:[0-9a-zA-Z_.-]+]] = felt.const  3 : <"bn128">
// CHECK-NEXT:            %[[VAL_73:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_69]], %[[VAL_72]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_73]]) %[[VAL_69]], %[[VAL_70]], %[[VAL_71]] : !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_74:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">, %[[VAL_75:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, %[[VAL_76:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>):
// CHECK-NEXT:            %[[VAL_77:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_78:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_79:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_74]], %[[VAL_78]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_80:[0-9a-zA-Z_.-]+]] = felt.mul %[[VAL_77]], %[[VAL_79]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_81:[0-9a-zA-Z_.-]+]] = function.call @vector_0::@vector_0(%[[VAL_80]]) : (!felt.type<"bn128">) -> !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_82:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_74]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_83:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:            %[[VAL_84:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:            %[[VAL_85:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_82]], %[[VAL_84]] : index
// CHECK-NEXT:            %[[VAL_86:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_83]], %[[VAL_85]] : i1, i1
// CHECK-NEXT:            %[[VAL_87:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:            %[[VAL_88:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_82]], %[[VAL_87]] : index
// CHECK-NEXT:            %[[VAL_89:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_83]], %[[VAL_88]] : i1, i1
// CHECK-NEXT:            %[[VAL_90:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:            %[[VAL_91:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_82]], %[[VAL_90]] : index
// CHECK-NEXT:            %[[VAL_92:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_83]], %[[VAL_91]] : i1, i1
// CHECK-NEXT:            %[[VAL_93:[0-9a-zA-Z_.-]+]]:2 = scf.execute_region -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:              %[[VAL_94:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_92]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                %[[VAL_95:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_75]][@idx_2$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, index
// CHECK-NEXT:                %[[VAL_96:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_75]][@idx_2$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !struct.type<@Vector_2::@Vector_2<[]>>
// CHECK-NEXT:                %[[VAL_97:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                %[[VAL_98:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_95]], @comp = %[[VAL_96]], @params = %[[VAL_97]] }  : <[@count: index, @comp: !struct.type<@Vector_2::@Vector_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                %[[VAL_99:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_76]][@idx_2$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_100:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_99]] }  : <[@in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:                pod.write %[[VAL_100]][@in] = %[[VAL_81]] : <[@in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_101:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_100]][@in] : <[@in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                pod.write %[[VAL_76]][@idx_2$in] = %[[VAL_101]] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_102:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_98]][@count] : <[@count: index, @comp: !struct.type<@Vector_2::@Vector_2<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                %[[VAL_103:[0-9a-zA-Z_.-]+]] = arith.constant 6 : index
// CHECK-NEXT:                %[[VAL_104:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_102]], %[[VAL_103]] : index
// CHECK-NEXT:                pod.write %[[VAL_98]][@count] = %[[VAL_104]] : <[@count: index, @comp: !struct.type<@Vector_2::@Vector_2<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                %[[VAL_105:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                %[[VAL_106:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_104]], %[[VAL_105]] : index
// CHECK-NEXT:                scf.if %[[VAL_106]] {
// CHECK-NEXT:                  %[[VAL_107:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_98]][@params] : <[@count: index, @comp: !struct.type<@Vector_2::@Vector_2<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                  %[[VAL_108:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_100]][@in] : <[@in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_109:[0-9a-zA-Z_.-]+]] = function.call @Vector_2::@Vector_2::@compute(%[[VAL_108]]) : (!array.type<6 x !felt.type<"bn128">>) -> !struct.type<@Vector_2::@Vector_2<[]>>
// CHECK-NEXT:                  pod.write %[[VAL_98]][@comp] = %[[VAL_109]] : <[@count: index, @comp: !struct.type<@Vector_2::@Vector_2<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_2::@Vector_2<[]>>
// CHECK-NEXT:                }
// CHECK-NEXT:                %[[VAL_110:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_98]][@count] : <[@count: index, @comp: !struct.type<@Vector_2::@Vector_2<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                pod.write %[[VAL_75]][@idx_2$count] = %[[VAL_110]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, index
// CHECK-NEXT:                %[[VAL_111:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_98]][@comp] : <[@count: index, @comp: !struct.type<@Vector_2::@Vector_2<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_2::@Vector_2<[]>>
// CHECK-NEXT:                pod.write %[[VAL_75]][@idx_2$comp] = %[[VAL_111]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !struct.type<@Vector_2::@Vector_2<[]>>
// CHECK-NEXT:                %[[VAL_112:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_98]][@params] : <[@count: index, @comp: !struct.type<@Vector_2::@Vector_2<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                scf.yield %[[VAL_75]], %[[VAL_76]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:              } else {
// CHECK-NEXT:                %[[VAL_113:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_89]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                  %[[VAL_114:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_75]][@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_115:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_75]][@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:                  %[[VAL_116:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                  %[[VAL_117:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_114]], @comp = %[[VAL_115]], @params = %[[VAL_116]] }  : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                  %[[VAL_118:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_76]][@idx_1$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_119:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_118]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  %[[VAL_120:[0-9a-zA-Z_.-]+]] = array.new  : <4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_121:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:                  %[[VAL_122:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                  %[[VAL_123:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:                  scf.for %[[VAL_124:[0-9a-zA-Z_.-]+]] = %[[VAL_122]] to %[[VAL_121]] step %[[VAL_123]] {
// CHECK-NEXT:                    %[[VAL_125:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_81]]{{\[}}%[[VAL_124]]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                    array.write %[[VAL_120]]{{\[}}%[[VAL_124]]] = %[[VAL_125]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                  }
// CHECK-NEXT:                  pod.write %[[VAL_119]][@in] = %[[VAL_120]] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_126:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_119]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  pod.write %[[VAL_76]][@idx_1$in] = %[[VAL_126]] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_127:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_117]][@count] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_128:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:                  %[[VAL_129:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_127]], %[[VAL_128]] : index
// CHECK-NEXT:                  pod.write %[[VAL_117]][@count] = %[[VAL_129]] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_130:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                  %[[VAL_131:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_129]], %[[VAL_130]] : index
// CHECK-NEXT:                  scf.if %[[VAL_131]] {
// CHECK-NEXT:                    %[[VAL_132:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_117]][@params] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                    %[[VAL_133:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_119]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_134:[0-9a-zA-Z_.-]+]] = function.call @Vector_1::@Vector_1::@compute(%[[VAL_133]]) : (!array.type<4 x !felt.type<"bn128">>) -> !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:                    pod.write %[[VAL_117]][@comp] = %[[VAL_134]] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:                  }
// CHECK-NEXT:                  %[[VAL_135:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_117]][@count] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  pod.write %[[VAL_75]][@idx_1$count] = %[[VAL_135]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_136:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_117]][@comp] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:                  pod.write %[[VAL_75]][@idx_1$comp] = %[[VAL_136]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:                  %[[VAL_137:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_117]][@params] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                  scf.yield %[[VAL_75]], %[[VAL_76]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:                } else {
// CHECK-NEXT:                  %[[VAL_138:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_86]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                    %[[VAL_139:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_75]][@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, index
// CHECK-NEXT:                    %[[VAL_140:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_75]][@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:                    %[[VAL_141:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                    %[[VAL_142:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_139]], @comp = %[[VAL_140]], @params = %[[VAL_141]] }  : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                    %[[VAL_143:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_76]][@idx_0$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_144:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_143]] }  : <[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:                    %[[VAL_145:[0-9a-zA-Z_.-]+]] = array.new  : <2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_146:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:                    %[[VAL_147:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                    %[[VAL_148:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:                    scf.for %[[VAL_149:[0-9a-zA-Z_.-]+]] = %[[VAL_147]] to %[[VAL_146]] step %[[VAL_148]] {
// CHECK-NEXT:                      %[[VAL_150:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_81]]{{\[}}%[[VAL_149]]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                      array.write %[[VAL_145]]{{\[}}%[[VAL_149]]] = %[[VAL_150]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                    }
// CHECK-NEXT:                    pod.write %[[VAL_144]][@in] = %[[VAL_145]] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_151:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_144]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    pod.write %[[VAL_76]][@idx_0$in] = %[[VAL_151]] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_152:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_142]][@count] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    %[[VAL_153:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:                    %[[VAL_154:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_152]], %[[VAL_153]] : index
// CHECK-NEXT:                    pod.write %[[VAL_142]][@count] = %[[VAL_154]] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    %[[VAL_155:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                    %[[VAL_156:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_154]], %[[VAL_155]] : index
// CHECK-NEXT:                    scf.if %[[VAL_156]] {
// CHECK-NEXT:                      %[[VAL_157:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_142]][@params] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                      %[[VAL_158:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_144]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                      %[[VAL_159:[0-9a-zA-Z_.-]+]] = function.call @Vector_0::@Vector_0::@compute(%[[VAL_158]]) : (!array.type<2 x !felt.type<"bn128">>) -> !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:                      pod.write %[[VAL_142]][@comp] = %[[VAL_159]] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:                    }
// CHECK-NEXT:                    %[[VAL_160:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_142]][@count] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    pod.write %[[VAL_75]][@idx_0$count] = %[[VAL_160]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, index
// CHECK-NEXT:                    %[[VAL_161:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_142]][@comp] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:                    pod.write %[[VAL_75]][@idx_0$comp] = %[[VAL_161]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:                    %[[VAL_162:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_142]][@params] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                    scf.yield %[[VAL_75]], %[[VAL_76]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  } else {
// CHECK-NEXT:                    scf.yield %[[VAL_75]], %[[VAL_76]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  }
// CHECK-NEXT:                  scf.yield %[[VAL_138]]#0, %[[VAL_138]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:                }
// CHECK-NEXT:                scf.yield %[[VAL_113]]#0, %[[VAL_113]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:              }
// CHECK-NEXT:              scf.yield %[[VAL_94]]#0, %[[VAL_94]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_163:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_164:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_74]], %[[VAL_163]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_164]], %[[VAL_93]]#0, %[[VAL_93]]#1 : !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_165:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_166:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_167:[0-9a-zA-Z_.-]+]] = %[[VAL_165]], %[[VAL_168:[0-9a-zA-Z_.-]+]] = %[[VAL_51]], %[[VAL_169:[0-9a-zA-Z_.-]+]] = %[[VAL_52]]) : (!felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>) -> (!felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:            %[[VAL_170:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_171:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_167]], %[[VAL_170]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_171]]) %[[VAL_167]], %[[VAL_168]], %[[VAL_169]] : !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_172:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">, %[[VAL_173:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, %[[VAL_174:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>):
// CHECK-NEXT:            %[[VAL_175:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_176:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_172]], %[[VAL_175]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_177:[0-9a-zA-Z_.-]+]] = function.call @matrix_1::@matrix_1(%[[VAL_176]]) : (!felt.type<"bn128">) -> !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_178:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_172]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_179:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:            %[[VAL_180:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:            %[[VAL_181:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_178]], %[[VAL_180]] : index
// CHECK-NEXT:            %[[VAL_182:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_179]], %[[VAL_181]] : i1, i1
// CHECK-NEXT:            %[[VAL_183:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:            %[[VAL_184:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_178]], %[[VAL_183]] : index
// CHECK-NEXT:            %[[VAL_185:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_179]], %[[VAL_184]] : i1, i1
// CHECK-NEXT:            %[[VAL_186:[0-9a-zA-Z_.-]+]]:2 = scf.execute_region -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:              %[[VAL_187:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_185]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                %[[VAL_188:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_173]][@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, index
// CHECK-NEXT:                %[[VAL_189:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_173]][@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !struct.type<@Matrix_4::@Matrix_4<[]>>
// CHECK-NEXT:                %[[VAL_190:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                %[[VAL_191:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_188]], @comp = %[[VAL_189]], @params = %[[VAL_190]] }  : <[@count: index, @comp: !struct.type<@Matrix_4::@Matrix_4<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                %[[VAL_192:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_174]][@idx_1$in] : <[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_193:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_192]] }  : <[@in: !array.type<2,3 x !felt.type<"bn128">>]>
// CHECK-NEXT:                pod.write %[[VAL_193]][@in] = %[[VAL_177]] : <[@in: !array.type<2,3 x !felt.type<"bn128">>]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_194:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_193]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                pod.write %[[VAL_174]][@idx_1$in] = %[[VAL_194]] : <[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_195:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_191]][@count] : <[@count: index, @comp: !struct.type<@Matrix_4::@Matrix_4<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                %[[VAL_196:[0-9a-zA-Z_.-]+]] = arith.constant 6 : index
// CHECK-NEXT:                %[[VAL_197:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_195]], %[[VAL_196]] : index
// CHECK-NEXT:                pod.write %[[VAL_191]][@count] = %[[VAL_197]] : <[@count: index, @comp: !struct.type<@Matrix_4::@Matrix_4<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                %[[VAL_198:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                %[[VAL_199:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_197]], %[[VAL_198]] : index
// CHECK-NEXT:                scf.if %[[VAL_199]] {
// CHECK-NEXT:                  %[[VAL_200:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_191]][@params] : <[@count: index, @comp: !struct.type<@Matrix_4::@Matrix_4<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                  %[[VAL_201:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_193]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_202:[0-9a-zA-Z_.-]+]] = function.call @Matrix_4::@Matrix_4::@compute(%[[VAL_201]]) : (!array.type<2,3 x !felt.type<"bn128">>) -> !struct.type<@Matrix_4::@Matrix_4<[]>>
// CHECK-NEXT:                  pod.write %[[VAL_191]][@comp] = %[[VAL_202]] : <[@count: index, @comp: !struct.type<@Matrix_4::@Matrix_4<[]>>, @params: !pod.type<[]>]>, !struct.type<@Matrix_4::@Matrix_4<[]>>
// CHECK-NEXT:                }
// CHECK-NEXT:                %[[VAL_203:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_191]][@count] : <[@count: index, @comp: !struct.type<@Matrix_4::@Matrix_4<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                pod.write %[[VAL_173]][@idx_1$count] = %[[VAL_203]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, index
// CHECK-NEXT:                %[[VAL_204:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_191]][@comp] : <[@count: index, @comp: !struct.type<@Matrix_4::@Matrix_4<[]>>, @params: !pod.type<[]>]>, !struct.type<@Matrix_4::@Matrix_4<[]>>
// CHECK-NEXT:                pod.write %[[VAL_173]][@idx_1$comp] = %[[VAL_204]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !struct.type<@Matrix_4::@Matrix_4<[]>>
// CHECK-NEXT:                %[[VAL_205:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_191]][@params] : <[@count: index, @comp: !struct.type<@Matrix_4::@Matrix_4<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                scf.yield %[[VAL_173]], %[[VAL_174]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>
// CHECK-NEXT:              } else {
// CHECK-NEXT:                %[[VAL_206:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_182]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                  %[[VAL_207:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_173]][@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_208:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_173]][@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:                  %[[VAL_209:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                  %[[VAL_210:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_207]], @comp = %[[VAL_208]], @params = %[[VAL_209]] }  : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                  %[[VAL_211:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_174]][@idx_0$in] : <[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_212:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_211]] }  : <[@in: !array.type<1,2 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  %[[VAL_213:[0-9a-zA-Z_.-]+]] = array.new  : <1,2 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_214:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:                  %[[VAL_215:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:                  %[[VAL_216:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                  %[[VAL_217:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:                  scf.for %[[VAL_218:[0-9a-zA-Z_.-]+]] = %[[VAL_216]] to %[[VAL_214]] step %[[VAL_217]] {
// CHECK-NEXT:                    scf.for %[[VAL_219:[0-9a-zA-Z_.-]+]] = %[[VAL_216]] to %[[VAL_215]] step %[[VAL_217]] {
// CHECK-NEXT:                      %[[VAL_220:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_177]]{{\[}}%[[VAL_218]], %[[VAL_219]]] : <2,3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                      array.write %[[VAL_213]]{{\[}}%[[VAL_218]], %[[VAL_219]]] = %[[VAL_220]] : <1,2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                    }
// CHECK-NEXT:                  }
// CHECK-NEXT:                  pod.write %[[VAL_212]][@in] = %[[VAL_213]] : <[@in: !array.type<1,2 x !felt.type<"bn128">>]>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_221:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_212]][@in] : <[@in: !array.type<1,2 x !felt.type<"bn128">>]>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:                  pod.write %[[VAL_174]][@idx_0$in] = %[[VAL_221]] : <[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_222:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_210]][@count] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_223:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:                  %[[VAL_224:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_222]], %[[VAL_223]] : index
// CHECK-NEXT:                  pod.write %[[VAL_210]][@count] = %[[VAL_224]] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_225:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                  %[[VAL_226:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_224]], %[[VAL_225]] : index
// CHECK-NEXT:                  scf.if %[[VAL_226]] {
// CHECK-NEXT:                    %[[VAL_227:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_210]][@params] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                    %[[VAL_228:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_212]][@in] : <[@in: !array.type<1,2 x !felt.type<"bn128">>]>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_229:[0-9a-zA-Z_.-]+]] = function.call @Matrix_3::@Matrix_3::@compute(%[[VAL_228]]) : (!array.type<1,2 x !felt.type<"bn128">>) -> !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:                    pod.write %[[VAL_210]][@comp] = %[[VAL_229]] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:                  }
// CHECK-NEXT:                  %[[VAL_230:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_210]][@count] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  pod.write %[[VAL_173]][@idx_0$count] = %[[VAL_230]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_231:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_210]][@comp] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:                  pod.write %[[VAL_173]][@idx_0$comp] = %[[VAL_231]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:                  %[[VAL_232:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_210]][@params] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                  scf.yield %[[VAL_173]], %[[VAL_174]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>
// CHECK-NEXT:                } else {
// CHECK-NEXT:                  scf.yield %[[VAL_173]], %[[VAL_174]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>
// CHECK-NEXT:                }
// CHECK-NEXT:                scf.yield %[[VAL_206]]#0, %[[VAL_206]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>
// CHECK-NEXT:              }
// CHECK-NEXT:              scf.yield %[[VAL_187]]#0, %[[VAL_187]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_233:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_234:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_172]], %[[VAL_233]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_234]], %[[VAL_186]]#0, %[[VAL_186]]#1 : !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_235:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:          %[[VAL_236:[0-9a-zA-Z_.-]+]] = function.call @vector_0::@vector_0(%[[VAL_235]]) : (!felt.type<"bn128">) -> !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_237:[0-9a-zA-Z_.-]+]] = array.new  : <2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_238:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_239:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_240:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          scf.for %[[VAL_241:[0-9a-zA-Z_.-]+]] = %[[VAL_239]] to %[[VAL_238]] step %[[VAL_240]] {
// CHECK-NEXT:            %[[VAL_242:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_236]]{{\[}}%[[VAL_241]]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_237]]{{\[}}%[[VAL_241]]] = %[[VAL_242]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          pod.write %[[VAL_40]][@in] = %[[VAL_237]] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_243:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_39]][@count] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_244:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_245:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_243]], %[[VAL_244]] : index
// CHECK-NEXT:          pod.write %[[VAL_39]][@count] = %[[VAL_245]] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_246:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_247:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_245]], %[[VAL_246]] : index
// CHECK-NEXT:          scf.if %[[VAL_247]] {
// CHECK-NEXT:            %[[VAL_248:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_39]][@params] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:            %[[VAL_249:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_40]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_250:[0-9a-zA-Z_.-]+]] = function.call @Vector_0::@Vector_0::@compute(%[[VAL_249]]) : (!array.type<2 x !felt.type<"bn128">>) -> !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:            pod.write %[[VAL_39]][@comp] = %[[VAL_250]] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_251:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          %[[VAL_252:[0-9a-zA-Z_.-]+]] = function.call @matrix_1::@matrix_1(%[[VAL_251]]) : (!felt.type<"bn128">) -> !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_253:[0-9a-zA-Z_.-]+]] = array.new  : <1,2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_254:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          %[[VAL_255:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_256:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_257:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          scf.for %[[VAL_258:[0-9a-zA-Z_.-]+]] = %[[VAL_256]] to %[[VAL_254]] step %[[VAL_257]] {
// CHECK-NEXT:            scf.for %[[VAL_259:[0-9a-zA-Z_.-]+]] = %[[VAL_256]] to %[[VAL_255]] step %[[VAL_257]] {
// CHECK-NEXT:              %[[VAL_260:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_252]]{{\[}}%[[VAL_258]], %[[VAL_259]]] : <2,3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_253]]{{\[}}%[[VAL_258]], %[[VAL_259]]] = %[[VAL_260]] : <1,2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:          }
// CHECK-NEXT:          pod.write %[[VAL_44]][@in] = %[[VAL_253]] : <[@in: !array.type<1,2 x !felt.type<"bn128">>]>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_261:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_43]][@count] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_262:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_263:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_261]], %[[VAL_262]] : index
// CHECK-NEXT:          pod.write %[[VAL_43]][@count] = %[[VAL_263]] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_264:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_265:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_263]], %[[VAL_264]] : index
// CHECK-NEXT:          scf.if %[[VAL_265]] {
// CHECK-NEXT:            %[[VAL_266:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_43]][@params] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:            %[[VAL_267:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_44]][@in] : <[@in: !array.type<1,2 x !felt.type<"bn128">>]>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_268:[0-9a-zA-Z_.-]+]] = function.call @Matrix_3::@Matrix_3::@compute(%[[VAL_267]]) : (!array.type<1,2 x !felt.type<"bn128">>) -> !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:            pod.write %[[VAL_43]][@comp] = %[[VAL_268]] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_269:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:          %[[VAL_270:[0-9a-zA-Z_.-]+]] = function.call @vector_0::@vector_0(%[[VAL_269]]) : (!felt.type<"bn128">) -> !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_271:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_48]][@idx_0$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_272:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_271]] }  : <[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_273:[0-9a-zA-Z_.-]+]] = array.new  : <2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_274:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_275:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_276:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          scf.for %[[VAL_277:[0-9a-zA-Z_.-]+]] = %[[VAL_275]] to %[[VAL_274]] step %[[VAL_276]] {
// CHECK-NEXT:            %[[VAL_278:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_270]]{{\[}}%[[VAL_277]]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_273]]{{\[}}%[[VAL_277]]] = %[[VAL_278]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          pod.write %[[VAL_272]][@in] = %[[VAL_273]] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_279:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_272]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          pod.write %[[VAL_48]][@idx_0$in] = %[[VAL_279]] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_280:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_47]][@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>, index
// CHECK-NEXT:          %[[VAL_281:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_47]][@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          %[[VAL_282:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_283:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_280]], @comp = %[[VAL_281]], @params = %[[VAL_282]] }  : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_284:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_48]][@idx_0$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_285:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_284]] }  : <[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_286:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_283]][@count] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_287:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_288:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_286]], %[[VAL_287]] : index
// CHECK-NEXT:          pod.write %[[VAL_283]][@count] = %[[VAL_288]] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_289:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_290:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_288]], %[[VAL_289]] : index
// CHECK-NEXT:          scf.if %[[VAL_290]] {
// CHECK-NEXT:            %[[VAL_291:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_283]][@params] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:            %[[VAL_292:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_285]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_293:[0-9a-zA-Z_.-]+]] = function.call @Vector_0::@Vector_0::@compute(%[[VAL_292]]) : (!array.type<2 x !felt.type<"bn128">>) -> !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:            pod.write %[[VAL_283]][@comp] = %[[VAL_293]] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_294:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_283]][@count] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          pod.write %[[VAL_47]][@idx_0$count] = %[[VAL_294]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>, index
// CHECK-NEXT:          %[[VAL_295:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_283]][@comp] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          pod.write %[[VAL_47]][@idx_0$comp] = %[[VAL_295]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          %[[VAL_296:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_283]][@params] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:          %[[VAL_297:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:          %[[VAL_298:[0-9a-zA-Z_.-]+]] = function.call @vector_0::@vector_0(%[[VAL_297]]) : (!felt.type<"bn128">) -> !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_299:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_48]][@idx_1$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_300:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_299]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_301:[0-9a-zA-Z_.-]+]] = array.new  : <4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_302:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:          %[[VAL_303:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_304:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          scf.for %[[VAL_305:[0-9a-zA-Z_.-]+]] = %[[VAL_303]] to %[[VAL_302]] step %[[VAL_304]] {
// CHECK-NEXT:            %[[VAL_306:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_298]]{{\[}}%[[VAL_305]]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_301]]{{\[}}%[[VAL_305]]] = %[[VAL_306]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          pod.write %[[VAL_300]][@in] = %[[VAL_301]] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_307:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_300]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          pod.write %[[VAL_48]][@idx_1$in] = %[[VAL_307]] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_308:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_47]][@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>, index
// CHECK-NEXT:          %[[VAL_309:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_47]][@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:          %[[VAL_310:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_311:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_308]], @comp = %[[VAL_309]], @params = %[[VAL_310]] }  : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_312:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_48]][@idx_1$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_313:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_312]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_314:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_311]][@count] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_315:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:          %[[VAL_316:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_314]], %[[VAL_315]] : index
// CHECK-NEXT:          pod.write %[[VAL_311]][@count] = %[[VAL_316]] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_317:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_318:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_316]], %[[VAL_317]] : index
// CHECK-NEXT:          scf.if %[[VAL_318]] {
// CHECK-NEXT:            %[[VAL_319:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_311]][@params] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:            %[[VAL_320:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_313]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_321:[0-9a-zA-Z_.-]+]] = function.call @Vector_1::@Vector_1::@compute(%[[VAL_320]]) : (!array.type<4 x !felt.type<"bn128">>) -> !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:            pod.write %[[VAL_311]][@comp] = %[[VAL_321]] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_322:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_311]][@count] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          pod.write %[[VAL_47]][@idx_1$count] = %[[VAL_322]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>, index
// CHECK-NEXT:          %[[VAL_323:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_311]][@comp] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:          pod.write %[[VAL_47]][@idx_1$comp] = %[[VAL_323]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:          %[[VAL_324:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_311]][@params] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:          %[[VAL_325:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_326:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_327:[0-9a-zA-Z_.-]+]] = %[[VAL_325]], %[[VAL_328:[0-9a-zA-Z_.-]+]] = %[[VAL_53]], %[[VAL_329:[0-9a-zA-Z_.-]+]] = %[[VAL_61]]) : (!felt.type<"bn128">, !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>>, !array.type<2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>) -> (!felt.type<"bn128">, !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>>, !array.type<2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>) {
// CHECK-NEXT:            %[[VAL_330:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_331:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_327]], %[[VAL_330]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_331]]) %[[VAL_327]], %[[VAL_328]], %[[VAL_329]] : !felt.type<"bn128">, !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>>, !array.type<2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_332:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">, %[[VAL_333:[0-9a-zA-Z_.-]+]]: !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>>, %[[VAL_334:[0-9a-zA-Z_.-]+]]: !array.type<2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>):
// CHECK-NEXT:            %[[VAL_335:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_336:[0-9a-zA-Z_.-]+]] = function.call @vector_0::@vector_0(%[[VAL_335]]) : (!felt.type<"bn128">) -> !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_337:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_332]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_338:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_334]]{{\[}}%[[VAL_337]]] : <2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:            %[[VAL_339:[0-9a-zA-Z_.-]+]] = array.new  : <2 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_340:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:            %[[VAL_341:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:            %[[VAL_342:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:            scf.for %[[VAL_343:[0-9a-zA-Z_.-]+]] = %[[VAL_341]] to %[[VAL_340]] step %[[VAL_342]] {
// CHECK-NEXT:              %[[VAL_344:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_336]]{{\[}}%[[VAL_343]]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_339]]{{\[}}%[[VAL_343]]] = %[[VAL_344]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            pod.write %[[VAL_338]][@in] = %[[VAL_339]] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_345:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_332]] : !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_334]]{{\[}}%[[VAL_345]]] = %[[VAL_338]] : <2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:            %[[VAL_346:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_332]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_347:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_333]]{{\[}}%[[VAL_346]]] : <2 x !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:            %[[VAL_348:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_332]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_349:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_334]]{{\[}}%[[VAL_348]]] : <2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:            %[[VAL_350:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_347]][@count] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:            %[[VAL_351:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:            %[[VAL_352:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_350]], %[[VAL_351]] : index
// CHECK-NEXT:            pod.write %[[VAL_347]][@count] = %[[VAL_352]] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:            %[[VAL_353:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:            %[[VAL_354:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_352]], %[[VAL_353]] : index
// CHECK-NEXT:            scf.if %[[VAL_354]] {
// CHECK-NEXT:              %[[VAL_355:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_347]][@params] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:              %[[VAL_356:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_349]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_357:[0-9a-zA-Z_.-]+]] = function.call @Vector_0::@Vector_0::@compute(%[[VAL_356]]) : (!array.type<2 x !felt.type<"bn128">>) -> !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:              pod.write %[[VAL_347]][@comp] = %[[VAL_357]] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_358:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_332]] : !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_333]]{{\[}}%[[VAL_358]]] = %[[VAL_347]] : <2 x !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:            %[[VAL_359:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_360:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_332]], %[[VAL_359]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_360]], %[[VAL_333]], %[[VAL_334]] : !felt.type<"bn128">, !array.type<2 x !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>>, !array.type<2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_36]][@direct$inputs] = %[[VAL_40]] : <@Main_5::@Main_5<[]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_361:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_39]][@comp] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_36]][@direct] = %[[VAL_361]] : <@Main_5::@Main_5<[]>>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_36]][@directMatrix$inputs] = %[[VAL_44]] : <@Main_5::@Main_5<[]>>, !pod.type<[@in: !array.type<1,2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_362:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_43]][@comp] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_36]][@directMatrix] = %[[VAL_362]] : <@Main_5::@Main_5<[]>>, !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_36]][@fixed$inputs] = %[[VAL_48]] : <@Main_5::@Main_5<[]>>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_363:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_47]][@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>, index
// CHECK-NEXT:          %[[VAL_364:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_47]][@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          %[[VAL_365:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_366:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_363]], @comp = %[[VAL_364]], @params = %[[VAL_365]] }  : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_367:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_366]][@comp] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          %[[VAL_368:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_47]][@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>, index
// CHECK-NEXT:          %[[VAL_369:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_47]][@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:          %[[VAL_370:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_371:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_368]], @comp = %[[VAL_369]], @params = %[[VAL_370]] }  : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_372:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_371]][@comp] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:          %[[VAL_373:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0 = %[[VAL_367]], @idx_1 = %[[VAL_372]] }  : <[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>]>
// CHECK-NEXT:          struct.writem %[[VAL_36]][@fixed] = %[[VAL_373]] : <@Main_5::@Main_5<[]>>, !pod.type<[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>]>
// CHECK-NEXT:          struct.writem %[[VAL_36]][@matrices$inputs] = %[[VAL_166]]#2 : <@Main_5::@Main_5<[]>>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_374:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_166]]#1[@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, index
// CHECK-NEXT:          %[[VAL_375:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_166]]#1[@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:          %[[VAL_376:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_377:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_374]], @comp = %[[VAL_375]], @params = %[[VAL_376]] }  : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_378:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_377]][@comp] : <[@count: index, @comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @params: !pod.type<[]>]>, !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:          %[[VAL_379:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_166]]#1[@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, index
// CHECK-NEXT:          %[[VAL_380:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_166]]#1[@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !struct.type<@Matrix_4::@Matrix_4<[]>>
// CHECK-NEXT:          %[[VAL_381:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_382:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_379]], @comp = %[[VAL_380]], @params = %[[VAL_381]] }  : <[@count: index, @comp: !struct.type<@Matrix_4::@Matrix_4<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_383:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_382]][@comp] : <[@count: index, @comp: !struct.type<@Matrix_4::@Matrix_4<[]>>, @params: !pod.type<[]>]>, !struct.type<@Matrix_4::@Matrix_4<[]>>
// CHECK-NEXT:          %[[VAL_384:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0 = %[[VAL_378]], @idx_1 = %[[VAL_383]] }  : <[@idx_0: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1: !struct.type<@Matrix_4::@Matrix_4<[]>>]>
// CHECK-NEXT:          struct.writem %[[VAL_36]][@matrices] = %[[VAL_384]] : <@Main_5::@Main_5<[]>>, !pod.type<[@idx_0: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1: !struct.type<@Matrix_4::@Matrix_4<[]>>]>
// CHECK-NEXT:          struct.writem %[[VAL_36]][@uniform$inputs] = %[[VAL_326]]#2 : <@Main_5::@Main_5<[]>>, !array.type<2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          %[[VAL_385:[0-9a-zA-Z_.-]+]] = array.new  : <2 x !struct.type<@Vector_0::@Vector_0<[]>>>
// CHECK-NEXT:          %[[VAL_386:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_387:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_388:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          scf.for %[[VAL_389:[0-9a-zA-Z_.-]+]] = %[[VAL_387]] to %[[VAL_386]] step %[[VAL_388]] {
// CHECK-NEXT:            %[[VAL_390:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_326]]#1{{\[}}%[[VAL_389]]] : <2 x !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>>, !pod.type<[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:            %[[VAL_391:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_390]][@comp] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:            array.write %[[VAL_385]]{{\[}}%[[VAL_389]]] = %[[VAL_391]] : <2 x !struct.type<@Vector_0::@Vector_0<[]>>>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_36]][@uniform] = %[[VAL_385]] : <@Main_5::@Main_5<[]>>, !array.type<2 x !struct.type<@Vector_0::@Vector_0<[]>>>
// CHECK-NEXT:          struct.writem %[[VAL_36]][@vectors$inputs] = %[[VAL_68]]#2 : <@Main_5::@Main_5<[]>>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_392:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_68]]#1[@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, index
// CHECK-NEXT:          %[[VAL_393:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_68]]#1[@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          %[[VAL_394:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_395:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_392]], @comp = %[[VAL_393]], @params = %[[VAL_394]] }  : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_396:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_395]][@comp] : <[@count: index, @comp: !struct.type<@Vector_0::@Vector_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          %[[VAL_397:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_68]]#1[@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, index
// CHECK-NEXT:          %[[VAL_398:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_68]]#1[@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:          %[[VAL_399:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_400:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_397]], @comp = %[[VAL_398]], @params = %[[VAL_399]] }  : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_401:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_400]][@comp] : <[@count: index, @comp: !struct.type<@Vector_1::@Vector_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:          %[[VAL_402:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_68]]#1[@idx_2$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, index
// CHECK-NEXT:          %[[VAL_403:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_68]]#1[@idx_2$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@Vector_2::@Vector_2<[]>>]>, !struct.type<@Vector_2::@Vector_2<[]>>
// CHECK-NEXT:          %[[VAL_404:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_405:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_402]], @comp = %[[VAL_403]], @params = %[[VAL_404]] }  : <[@count: index, @comp: !struct.type<@Vector_2::@Vector_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_406:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_405]][@comp] : <[@count: index, @comp: !struct.type<@Vector_2::@Vector_2<[]>>, @params: !pod.type<[]>]>, !struct.type<@Vector_2::@Vector_2<[]>>
// CHECK-NEXT:          %[[VAL_407:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0 = %[[VAL_396]], @idx_1 = %[[VAL_401]], @idx_2 = %[[VAL_406]] }  : <[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2: !struct.type<@Vector_2::@Vector_2<[]>>]>
// CHECK-NEXT:          struct.writem %[[VAL_36]][@vectors] = %[[VAL_407]] : <@Main_5::@Main_5<[]>>, !pod.type<[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2: !struct.type<@Vector_2::@Vector_2<[]>>]>
// CHECK-NEXT:          function.return %[[VAL_36]] : !struct.type<@Main_5::@Main_5<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_408:[0-9a-zA-Z_.-]+]]: !struct.type<@Main_5::@Main_5<[]>>) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_409:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_408]][@direct] : <@Main_5::@Main_5<[]>>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          %[[VAL_410:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_408]][@direct$inputs] : <@Main_5::@Main_5<[]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_411:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_408]][@directMatrix] : <@Main_5::@Main_5<[]>>, !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:          %[[VAL_412:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_408]][@directMatrix$inputs] : <@Main_5::@Main_5<[]>>, !pod.type<[@in: !array.type<1,2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_413:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_408]][@fixed] : <@Main_5::@Main_5<[]>>, !pod.type<[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>]>
// CHECK-NEXT:          %[[VAL_414:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_408]][@fixed$inputs] : <@Main_5::@Main_5<[]>>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_415:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_408]][@matrices] : <@Main_5::@Main_5<[]>>, !pod.type<[@idx_0: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1: !struct.type<@Matrix_4::@Matrix_4<[]>>]>
// CHECK-NEXT:          %[[VAL_416:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_408]][@matrices$inputs] : <@Main_5::@Main_5<[]>>, !pod.type<[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_417:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_408]][@uniform] : <@Main_5::@Main_5<[]>>, !array.type<2 x !struct.type<@Vector_0::@Vector_0<[]>>>
// CHECK-NEXT:          %[[VAL_418:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_408]][@uniform$inputs] : <@Main_5::@Main_5<[]>>, !array.type<2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>
// CHECK-NEXT:          %[[VAL_419:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_408]][@vectors] : <@Main_5::@Main_5<[]>>, !pod.type<[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2: !struct.type<@Vector_2::@Vector_2<[]>>]>
// CHECK-NEXT:          %[[VAL_420:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_408]][@vectors$inputs] : <@Main_5::@Main_5<[]>>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_421:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_422:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_423:[0-9a-zA-Z_.-]+]] = %[[VAL_421]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_424:[0-9a-zA-Z_.-]+]] = felt.const  3 : <"bn128">
// CHECK-NEXT:            %[[VAL_425:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_423]], %[[VAL_424]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_425]]) %[[VAL_423]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_426:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_427:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_428:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_426]], %[[VAL_427]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_428]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_429:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_430:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_431:[0-9a-zA-Z_.-]+]] = %[[VAL_429]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_432:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_433:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_431]], %[[VAL_432]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_433]]) %[[VAL_431]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_434:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_435:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_436:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_434]], %[[VAL_435]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_436]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_437:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_438:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_439:[0-9a-zA-Z_.-]+]] = %[[VAL_437]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_440:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_441:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_439]], %[[VAL_440]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_441]]) %[[VAL_439]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_442:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_443:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_444:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_442]], %[[VAL_443]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_444]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_445:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_410]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @Vector_0::@Vector_0::@constrain(%[[VAL_409]], %[[VAL_445]]) : (!struct.type<@Vector_0::@Vector_0<[]>>, !array.type<2 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          %[[VAL_446:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_412]][@in] : <[@in: !array.type<1,2 x !felt.type<"bn128">>]>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @Matrix_3::@Matrix_3::@constrain(%[[VAL_411]], %[[VAL_446]]) : (!struct.type<@Matrix_3::@Matrix_3<[]>>, !array.type<1,2 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          %[[VAL_447:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_413]][@idx_0] : <[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          %[[VAL_448:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_414]][@idx_0$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_449:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_448]] }  : <[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_450:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_449]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @Vector_0::@Vector_0::@constrain(%[[VAL_447]], %[[VAL_450]]) : (!struct.type<@Vector_0::@Vector_0<[]>>, !array.type<2 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          %[[VAL_451:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_413]][@idx_1] : <[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:          %[[VAL_452:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_414]][@idx_1$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_453:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_452]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_454:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_453]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @Vector_1::@Vector_1::@constrain(%[[VAL_451]], %[[VAL_454]]) : (!struct.type<@Vector_1::@Vector_1<[]>>, !array.type<4 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          %[[VAL_455:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_415]][@idx_0] : <[@idx_0: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:          %[[VAL_456:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_416]][@idx_0$in] : <[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_457:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_456]] }  : <[@in: !array.type<1,2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_458:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_457]][@in] : <[@in: !array.type<1,2 x !felt.type<"bn128">>]>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @Matrix_3::@Matrix_3::@constrain(%[[VAL_455]], %[[VAL_458]]) : (!struct.type<@Matrix_3::@Matrix_3<[]>>, !array.type<1,2 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          %[[VAL_459:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_415]][@idx_1] : <[@idx_0: !struct.type<@Matrix_3::@Matrix_3<[]>>, @idx_1: !struct.type<@Matrix_4::@Matrix_4<[]>>]>, !struct.type<@Matrix_4::@Matrix_4<[]>>
// CHECK-NEXT:          %[[VAL_460:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_416]][@idx_1$in] : <[@idx_0$in: !array.type<1,2 x !felt.type<"bn128">>, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_461:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_460]] }  : <[@in: !array.type<2,3 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_462:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_461]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @Matrix_4::@Matrix_4::@constrain(%[[VAL_459]], %[[VAL_462]]) : (!struct.type<@Matrix_4::@Matrix_4<[]>>, !array.type<2,3 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          %[[VAL_463:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_464:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_465:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          scf.for %[[VAL_466:[0-9a-zA-Z_.-]+]] = %[[VAL_464]] to %[[VAL_463]] step %[[VAL_465]] {
// CHECK-NEXT:            %[[VAL_467:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_417]]{{\[}}%[[VAL_466]]] : <2 x !struct.type<@Vector_0::@Vector_0<[]>>>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:            %[[VAL_468:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_418]]{{\[}}%[[VAL_466]]] : <2 x !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>>, !pod.type<[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:            %[[VAL_469:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_468]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:            function.call @Vector_0::@Vector_0::@constrain(%[[VAL_467]], %[[VAL_469]]) : (!struct.type<@Vector_0::@Vector_0<[]>>, !array.type<2 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_470:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_419]][@idx_0] : <[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2: !struct.type<@Vector_2::@Vector_2<[]>>]>, !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          %[[VAL_471:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_420]][@idx_0$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_472:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_471]] }  : <[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_473:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_472]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @Vector_0::@Vector_0::@constrain(%[[VAL_470]], %[[VAL_473]]) : (!struct.type<@Vector_0::@Vector_0<[]>>, !array.type<2 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          %[[VAL_474:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_419]][@idx_1] : <[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2: !struct.type<@Vector_2::@Vector_2<[]>>]>, !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:          %[[VAL_475:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_420]][@idx_1$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_476:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_475]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_477:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_476]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @Vector_1::@Vector_1::@constrain(%[[VAL_474]], %[[VAL_477]]) : (!struct.type<@Vector_1::@Vector_1<[]>>, !array.type<4 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          %[[VAL_478:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_419]][@idx_2] : <[@idx_0: !struct.type<@Vector_0::@Vector_0<[]>>, @idx_1: !struct.type<@Vector_1::@Vector_1<[]>>, @idx_2: !struct.type<@Vector_2::@Vector_2<[]>>]>, !struct.type<@Vector_2::@Vector_2<[]>>
// CHECK-NEXT:          %[[VAL_479:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_420]][@idx_2$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_480:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_479]] }  : <[@in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_481:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_480]][@in] : <[@in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @Vector_2::@Vector_2::@constrain(%[[VAL_478]], %[[VAL_481]]) : (!struct.type<@Vector_2::@Vector_2<[]>>, !array.type<6 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Matrix_3 {
// CHECK-NEXT:      struct.def @Matrix_3 {
// CHECK-NEXT:        struct.member @out : !array.type<1,2 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_482:[0-9a-zA-Z_.-]+]]: !array.type<1,2 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@Matrix_3::@Matrix_3<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_483:[0-9a-zA-Z_.-]+]] = struct.new : <@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_483]][@out] = %[[VAL_482]] : <@Matrix_3::@Matrix_3<[]>>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_483]] : !struct.type<@Matrix_3::@Matrix_3<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_484:[0-9a-zA-Z_.-]+]]: !struct.type<@Matrix_3::@Matrix_3<[]>>, %[[VAL_485:[0-9a-zA-Z_.-]+]]: !array.type<1,2 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_486:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_484]][@out] : <@Matrix_3::@Matrix_3<[]>>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:          constrain.eq %[[VAL_486]], %[[VAL_485]] : !array.type<1,2 x !felt.type<"bn128">>, !array.type<1,2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Matrix_4 {
// CHECK-NEXT:      struct.def @Matrix_4 {
// CHECK-NEXT:        struct.member @out : !array.type<2,3 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_487:[0-9a-zA-Z_.-]+]]: !array.type<2,3 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@Matrix_4::@Matrix_4<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_488:[0-9a-zA-Z_.-]+]] = struct.new : <@Matrix_4::@Matrix_4<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_488]][@out] = %[[VAL_487]] : <@Matrix_4::@Matrix_4<[]>>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_488]] : !struct.type<@Matrix_4::@Matrix_4<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_489:[0-9a-zA-Z_.-]+]]: !struct.type<@Matrix_4::@Matrix_4<[]>>, %[[VAL_490:[0-9a-zA-Z_.-]+]]: !array.type<2,3 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_491:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_489]][@out] : <@Matrix_4::@Matrix_4<[]>>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          constrain.eq %[[VAL_491]], %[[VAL_490]] : !array.type<2,3 x !felt.type<"bn128">>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Vector_0 {
// CHECK-NEXT:      struct.def @Vector_0 {
// CHECK-NEXT:        struct.member @out : !array.type<2 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_492:[0-9a-zA-Z_.-]+]]: !array.type<2 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@Vector_0::@Vector_0<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_493:[0-9a-zA-Z_.-]+]] = struct.new : <@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_493]][@out] = %[[VAL_492]] : <@Vector_0::@Vector_0<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_493]] : !struct.type<@Vector_0::@Vector_0<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_494:[0-9a-zA-Z_.-]+]]: !struct.type<@Vector_0::@Vector_0<[]>>, %[[VAL_495:[0-9a-zA-Z_.-]+]]: !array.type<2 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_496:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_494]][@out] : <@Vector_0::@Vector_0<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          constrain.eq %[[VAL_496]], %[[VAL_495]] : !array.type<2 x !felt.type<"bn128">>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Vector_1 {
// CHECK-NEXT:      struct.def @Vector_1 {
// CHECK-NEXT:        struct.member @out : !array.type<4 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_497:[0-9a-zA-Z_.-]+]]: !array.type<4 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@Vector_1::@Vector_1<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_498:[0-9a-zA-Z_.-]+]] = struct.new : <@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_498]][@out] = %[[VAL_497]] : <@Vector_1::@Vector_1<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_498]] : !struct.type<@Vector_1::@Vector_1<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_499:[0-9a-zA-Z_.-]+]]: !struct.type<@Vector_1::@Vector_1<[]>>, %[[VAL_500:[0-9a-zA-Z_.-]+]]: !array.type<4 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_501:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_499]][@out] : <@Vector_1::@Vector_1<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          constrain.eq %[[VAL_501]], %[[VAL_500]] : !array.type<4 x !felt.type<"bn128">>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Vector_2 {
// CHECK-NEXT:      struct.def @Vector_2 {
// CHECK-NEXT:        struct.member @out : !array.type<6 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_502:[0-9a-zA-Z_.-]+]]: !array.type<6 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@Vector_2::@Vector_2<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_503:[0-9a-zA-Z_.-]+]] = struct.new : <@Vector_2::@Vector_2<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_503]][@out] = %[[VAL_502]] : <@Vector_2::@Vector_2<[]>>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_503]] : !struct.type<@Vector_2::@Vector_2<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_504:[0-9a-zA-Z_.-]+]]: !struct.type<@Vector_2::@Vector_2<[]>>, %[[VAL_505:[0-9a-zA-Z_.-]+]]: !array.type<6 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_506:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_504]][@out] : <@Vector_2::@Vector_2<[]>>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          constrain.eq %[[VAL_506]], %[[VAL_505]] : !array.type<6 x !felt.type<"bn128">>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
