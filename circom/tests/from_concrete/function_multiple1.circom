// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk concrete --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.
// Source: https://github.com/costa-group/circom_tests/blob/e71231a7ed131417ae7dd23848aef865cd1947db/incomplete_assignments/correct/function_multiple1/function_multiple1.circom

function multiple_sizes(x){
    if (x == 0){
        return [99,99];
    } else if(x == 1){
        return [1, 1, 1, 1];
    } else{
        return [2, 2, 2, 2, 2, 2];
    }
}

template B(n){
    signal input in[n];
    signal output out[n];
    out <== in;
}

template A(){
    signal x[3] <== [0, 1, 2];

    component comp[3];

    var sizes[3] = [2,4,6];
    comp[0] = B(sizes[0]); // B(2)
    comp[1] = B(sizes[1]); // B(4)
    comp[2] = B(sizes[2]); // B(6)

    signal vale3 <== 3;

    var var0[2] = [99,99];
    var var1[4] = [1, 1, 1, 1];
    var var2[6] = [2, 2, 2, 2, 2, 2];

    for (var iter = 0; iter < 3; iter++){
        // `multiple_sizes` returns `!array.type<6 x !felt.type<"bn128">>` regardless but...
        // comp[0].in has size 2
        // comp[1].in has size 4
        // comp[2].in has size 6
        comp[iter].in <-- multiple_sizes(iter);

        //log("Real output:");
        for (var i = 0; i < sizes[iter]; i++){
            //log("Output[", i, "]", comp[iter].out[i]);
        }

        if (iter == 0){
            comp[iter].out === var0;
        }
        if (iter == 1){
            comp[iter].out === var1;
        }
        if (iter == 2){
            comp[iter].out === var2;
        }
    }

}

component main = A();

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@A_3::@A_3<[]>>} {
// CHECK-NEXT:    module @global {
// CHECK-NEXT:      global.def const @array_const_0 : !array.type<2 x !felt.type<"bn128">> = [ 99 : <"bn128">,  99 : <"bn128">]
// CHECK-NEXT:      global.def const @array_const_1 : !array.type<4 x !felt.type<"bn128">> = [ 1 : <"bn128">,  1 : <"bn128">,  1 : <"bn128">,  1 : <"bn128">]
// CHECK-NEXT:      global.def const @array_const_2 : !array.type<6 x !felt.type<"bn128">> = [ 2 : <"bn128">,  2 : <"bn128">,  2 : <"bn128">,  2 : <"bn128">,  2 : <"bn128">,  2 : <"bn128">]
// CHECK-NEXT:      global.def const @array_const_3 : !array.type<3 x !felt.type<"bn128">> = [ 2 : <"bn128">,  4 : <"bn128">,  6 : <"bn128">]
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @multiple_sizes_0 {
// CHECK-NEXT:      function.def @multiple_sizes_0(%[[VAL_0:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "x"}) -> !array.type<6 x !felt.type<"bn128">> attributes {function.allow_non_native_field_ops} {
// CHECK-NEXT:        %[[VAL_1:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:        %[[VAL_2:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_0]], %[[VAL_1]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:        %[[VAL_3:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_2]] -> (!array.type<6 x !felt.type<"bn128">>) {
// CHECK-NEXT:          %[[VAL_4:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_0 : !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_5:[0-9a-zA-Z_.-]+]] = array.new  : <6 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_6:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_7:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          %[[VAL_8:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          scf.for %[[VAL_9:[0-9a-zA-Z_.-]+]] = %[[VAL_6]] to %[[VAL_8]] step %[[VAL_7]] {
// CHECK-NEXT:            %[[VAL_10:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_4]]{{\[}}%[[VAL_9]]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            array.write %[[VAL_5]]{{\[}}%[[VAL_9]]] = %[[VAL_10]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          scf.yield %[[VAL_5]] : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:        } else {
// CHECK-NEXT:          %[[VAL_11:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          %[[VAL_12:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_0]], %[[VAL_11]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_13:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_12]] -> (!array.type<6 x !felt.type<"bn128">>) {
// CHECK-NEXT:            %[[VAL_14:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_1 : !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_15:[0-9a-zA-Z_.-]+]] = array.new  : <6 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_16:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:            %[[VAL_17:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:            %[[VAL_18:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:            scf.for %[[VAL_19:[0-9a-zA-Z_.-]+]] = %[[VAL_16]] to %[[VAL_18]] step %[[VAL_17]] {
// CHECK-NEXT:              %[[VAL_20:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_14]]{{\[}}%[[VAL_19]]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              array.write %[[VAL_15]]{{\[}}%[[VAL_19]]] = %[[VAL_20]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            scf.yield %[[VAL_15]] : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          } else {
// CHECK-NEXT:            %[[VAL_21:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_2 : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:            scf.yield %[[VAL_21]] : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          }
// CHECK-NEXT:          scf.yield %[[VAL_13]] : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.return %[[VAL_3]] : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @A_3 {
// CHECK-NEXT:      struct.def @A_3 {
// CHECK-NEXT:        struct.member @x : !array.type<3 x !felt.type<"bn128">> {signal}
// CHECK-NEXT:        struct.member @vale3 : !felt.type<"bn128"> {signal}
// CHECK-NEXT:        struct.member @comp : !pod.type<[@idx_0: !struct.type<@B_0::@B_0<[]>>, @idx_1: !struct.type<@B_1::@B_1<[]>>, @idx_2: !struct.type<@B_2::@B_2<[]>>]>
// CHECK-NEXT:        struct.member @comp$inputs : !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]> {signal}
// CHECK-NEXT:        function.def @compute() -> !struct.type<@A_3::@A_3<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_22:[0-9a-zA-Z_.-]+]] = struct.new : <@A_3::@A_3<[]>>
// CHECK-NEXT:          %[[VAL_23:[0-9a-zA-Z_.-]+]] = llzk.nondet : !array.type<3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_24:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:          %[[VAL_25:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:          %[[VAL_26:[0-9a-zA-Z_.-]+]] = arith.constant 6 : index
// CHECK-NEXT:          %[[VAL_27:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0$count = %[[VAL_24]], @idx_1$count = %[[VAL_25]], @idx_2$count = %[[VAL_26]] }  : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>
// CHECK-NEXT:          %[[VAL_28:[0-9a-zA-Z_.-]+]] = pod.new : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_29:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_30:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_31:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_30]] : !felt.type<"bn128">
// CHECK-NEXT:          array.write %[[VAL_23]]{{\[}}%[[VAL_31]]] = %[[VAL_29]] : <3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_32:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          %[[VAL_33:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          %[[VAL_34:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_33]] : !felt.type<"bn128">
// CHECK-NEXT:          array.write %[[VAL_23]]{{\[}}%[[VAL_34]]] = %[[VAL_32]] : <3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_35:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:          %[[VAL_36:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:          %[[VAL_37:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_36]] : !felt.type<"bn128">
// CHECK-NEXT:          array.write %[[VAL_23]]{{\[}}%[[VAL_37]]] = %[[VAL_35]] : <3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_38:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_3 : !array.type<3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_39:[0-9a-zA-Z_.-]+]] = felt.const  3 : <"bn128">
// CHECK-NEXT:          struct.writem %[[VAL_22]][@vale3] = %[[VAL_39]] : <@A_3::@A_3<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_40:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_0 : !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_41:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_1 : !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_42:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_2 : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_43:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_44:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_45:[0-9a-zA-Z_.-]+]] = %[[VAL_27]], %[[VAL_46:[0-9a-zA-Z_.-]+]] = %[[VAL_28]], %[[VAL_47:[0-9a-zA-Z_.-]+]] = %[[VAL_43]]) : (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !felt.type<"bn128">) -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !felt.type<"bn128">) {
// CHECK-NEXT:            %[[VAL_48:[0-9a-zA-Z_.-]+]] = felt.const  3 : <"bn128">
// CHECK-NEXT:            %[[VAL_49:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_47]], %[[VAL_48]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_49]]) %[[VAL_45]], %[[VAL_46]], %[[VAL_47]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_50:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, %[[VAL_51:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, %[[VAL_52:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_53:[0-9a-zA-Z_.-]+]] = function.call @multiple_sizes_0::@multiple_sizes_0(%[[VAL_52]]) : (!felt.type<"bn128">) -> !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_54:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_52]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_55:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:            %[[VAL_56:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:            %[[VAL_57:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_54]], %[[VAL_56]] : index
// CHECK-NEXT:            %[[VAL_58:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_55]], %[[VAL_57]] : i1, i1
// CHECK-NEXT:            %[[VAL_59:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:            %[[VAL_60:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_54]], %[[VAL_59]] : index
// CHECK-NEXT:            %[[VAL_61:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_55]], %[[VAL_60]] : i1, i1
// CHECK-NEXT:            %[[VAL_62:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:            %[[VAL_63:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_54]], %[[VAL_62]] : index
// CHECK-NEXT:            %[[VAL_64:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_55]], %[[VAL_63]] : i1, i1
// CHECK-NEXT:            %[[VAL_65:[0-9a-zA-Z_.-]+]]:2 = scf.execute_region -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:              %[[VAL_66:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_64]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                %[[VAL_67:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_50]][@idx_2$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, index
// CHECK-NEXT:                %[[VAL_68:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_50]][@idx_2$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_2::@B_2<[]>>
// CHECK-NEXT:                %[[VAL_69:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                %[[VAL_70:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_67]], @comp = %[[VAL_68]], @params = %[[VAL_69]] }  : <[@count: index, @comp: !struct.type<@B_2::@B_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                %[[VAL_71:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_51]][@idx_2$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_72:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_71]] }  : <[@in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:                pod.write %[[VAL_72]][@in] = %[[VAL_53]] : <[@in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_73:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_72]][@in] : <[@in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                pod.write %[[VAL_51]][@idx_2$in] = %[[VAL_73]] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_74:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_70]][@count] : <[@count: index, @comp: !struct.type<@B_2::@B_2<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                %[[VAL_75:[0-9a-zA-Z_.-]+]] = arith.constant 6 : index
// CHECK-NEXT:                %[[VAL_76:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_74]], %[[VAL_75]] : index
// CHECK-NEXT:                pod.write %[[VAL_70]][@count] = %[[VAL_76]] : <[@count: index, @comp: !struct.type<@B_2::@B_2<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                %[[VAL_77:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                %[[VAL_78:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_76]], %[[VAL_77]] : index
// CHECK-NEXT:                scf.if %[[VAL_78]] {
// CHECK-NEXT:                  %[[VAL_79:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_70]][@params] : <[@count: index, @comp: !struct.type<@B_2::@B_2<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                  %[[VAL_80:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_72]][@in] : <[@in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_81:[0-9a-zA-Z_.-]+]] = function.call @B_2::@B_2::@compute(%[[VAL_80]]) : (!array.type<6 x !felt.type<"bn128">>) -> !struct.type<@B_2::@B_2<[]>>
// CHECK-NEXT:                  pod.write %[[VAL_70]][@comp] = %[[VAL_81]] : <[@count: index, @comp: !struct.type<@B_2::@B_2<[]>>, @params: !pod.type<[]>]>, !struct.type<@B_2::@B_2<[]>>
// CHECK-NEXT:                }
// CHECK-NEXT:                %[[VAL_82:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_70]][@count] : <[@count: index, @comp: !struct.type<@B_2::@B_2<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                pod.write %[[VAL_50]][@idx_2$count] = %[[VAL_82]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, index
// CHECK-NEXT:                %[[VAL_83:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_70]][@comp] : <[@count: index, @comp: !struct.type<@B_2::@B_2<[]>>, @params: !pod.type<[]>]>, !struct.type<@B_2::@B_2<[]>>
// CHECK-NEXT:                pod.write %[[VAL_50]][@idx_2$comp] = %[[VAL_83]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_2::@B_2<[]>>
// CHECK-NEXT:                %[[VAL_84:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_70]][@params] : <[@count: index, @comp: !struct.type<@B_2::@B_2<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                scf.yield %[[VAL_50]], %[[VAL_51]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:              } else {
// CHECK-NEXT:                %[[VAL_85:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_61]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                  %[[VAL_86:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_50]][@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_87:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_50]][@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_1::@B_1<[]>>
// CHECK-NEXT:                  %[[VAL_88:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                  %[[VAL_89:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_86]], @comp = %[[VAL_87]], @params = %[[VAL_88]] }  : <[@count: index, @comp: !struct.type<@B_1::@B_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                  %[[VAL_90:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_51]][@idx_1$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_91:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_90]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  %[[VAL_92:[0-9a-zA-Z_.-]+]] = array.new  : <4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_93:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:                  %[[VAL_94:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                  %[[VAL_95:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:                  scf.for %[[VAL_96:[0-9a-zA-Z_.-]+]] = %[[VAL_94]] to %[[VAL_93]] step %[[VAL_95]] {
// CHECK-NEXT:                    %[[VAL_97:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_53]]{{\[}}%[[VAL_96]]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                    array.write %[[VAL_92]]{{\[}}%[[VAL_96]]] = %[[VAL_97]] : <4 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                  }
// CHECK-NEXT:                  pod.write %[[VAL_91]][@in] = %[[VAL_92]] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_98:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_91]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  pod.write %[[VAL_51]][@idx_1$in] = %[[VAL_98]] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_99:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_89]][@count] : <[@count: index, @comp: !struct.type<@B_1::@B_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_100:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:                  %[[VAL_101:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_99]], %[[VAL_100]] : index
// CHECK-NEXT:                  pod.write %[[VAL_89]][@count] = %[[VAL_101]] : <[@count: index, @comp: !struct.type<@B_1::@B_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_102:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                  %[[VAL_103:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_101]], %[[VAL_102]] : index
// CHECK-NEXT:                  scf.if %[[VAL_103]] {
// CHECK-NEXT:                    %[[VAL_104:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_89]][@params] : <[@count: index, @comp: !struct.type<@B_1::@B_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                    %[[VAL_105:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_91]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_106:[0-9a-zA-Z_.-]+]] = function.call @B_1::@B_1::@compute(%[[VAL_105]]) : (!array.type<4 x !felt.type<"bn128">>) -> !struct.type<@B_1::@B_1<[]>>
// CHECK-NEXT:                    pod.write %[[VAL_89]][@comp] = %[[VAL_106]] : <[@count: index, @comp: !struct.type<@B_1::@B_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@B_1::@B_1<[]>>
// CHECK-NEXT:                  }
// CHECK-NEXT:                  %[[VAL_107:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_89]][@count] : <[@count: index, @comp: !struct.type<@B_1::@B_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  pod.write %[[VAL_50]][@idx_1$count] = %[[VAL_107]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_108:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_89]][@comp] : <[@count: index, @comp: !struct.type<@B_1::@B_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@B_1::@B_1<[]>>
// CHECK-NEXT:                  pod.write %[[VAL_50]][@idx_1$comp] = %[[VAL_108]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_1::@B_1<[]>>
// CHECK-NEXT:                  %[[VAL_109:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_89]][@params] : <[@count: index, @comp: !struct.type<@B_1::@B_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                  scf.yield %[[VAL_50]], %[[VAL_51]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:                } else {
// CHECK-NEXT:                  %[[VAL_110:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_58]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>) {
// CHECK-NEXT:                    %[[VAL_111:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_50]][@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, index
// CHECK-NEXT:                    %[[VAL_112:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_50]][@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_0::@B_0<[]>>
// CHECK-NEXT:                    %[[VAL_113:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                    %[[VAL_114:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_111]], @comp = %[[VAL_112]], @params = %[[VAL_113]] }  : <[@count: index, @comp: !struct.type<@B_0::@B_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                    %[[VAL_115:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_51]][@idx_0$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_116:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_115]] }  : <[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:                    %[[VAL_117:[0-9a-zA-Z_.-]+]] = array.new  : <2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_118:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:                    %[[VAL_119:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                    %[[VAL_120:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:                    scf.for %[[VAL_121:[0-9a-zA-Z_.-]+]] = %[[VAL_119]] to %[[VAL_118]] step %[[VAL_120]] {
// CHECK-NEXT:                      %[[VAL_122:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_53]]{{\[}}%[[VAL_121]]] : <6 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                      array.write %[[VAL_117]]{{\[}}%[[VAL_121]]] = %[[VAL_122]] : <2 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:                    }
// CHECK-NEXT:                    pod.write %[[VAL_116]][@in] = %[[VAL_117]] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_123:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_116]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    pod.write %[[VAL_51]][@idx_0$in] = %[[VAL_123]] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_124:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_114]][@count] : <[@count: index, @comp: !struct.type<@B_0::@B_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    %[[VAL_125:[0-9a-zA-Z_.-]+]] = arith.constant 2 : index
// CHECK-NEXT:                    %[[VAL_126:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_124]], %[[VAL_125]] : index
// CHECK-NEXT:                    pod.write %[[VAL_114]][@count] = %[[VAL_126]] : <[@count: index, @comp: !struct.type<@B_0::@B_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    %[[VAL_127:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                    %[[VAL_128:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_126]], %[[VAL_127]] : index
// CHECK-NEXT:                    scf.if %[[VAL_128]] {
// CHECK-NEXT:                      %[[VAL_129:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_114]][@params] : <[@count: index, @comp: !struct.type<@B_0::@B_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                      %[[VAL_130:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_116]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:                      %[[VAL_131:[0-9a-zA-Z_.-]+]] = function.call @B_0::@B_0::@compute(%[[VAL_130]]) : (!array.type<2 x !felt.type<"bn128">>) -> !struct.type<@B_0::@B_0<[]>>
// CHECK-NEXT:                      pod.write %[[VAL_114]][@comp] = %[[VAL_131]] : <[@count: index, @comp: !struct.type<@B_0::@B_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@B_0::@B_0<[]>>
// CHECK-NEXT:                    }
// CHECK-NEXT:                    %[[VAL_132:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_114]][@count] : <[@count: index, @comp: !struct.type<@B_0::@B_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    pod.write %[[VAL_50]][@idx_0$count] = %[[VAL_132]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, index
// CHECK-NEXT:                    %[[VAL_133:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_114]][@comp] : <[@count: index, @comp: !struct.type<@B_0::@B_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@B_0::@B_0<[]>>
// CHECK-NEXT:                    pod.write %[[VAL_50]][@idx_0$comp] = %[[VAL_133]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_0::@B_0<[]>>
// CHECK-NEXT:                    %[[VAL_134:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_114]][@params] : <[@count: index, @comp: !struct.type<@B_0::@B_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                    scf.yield %[[VAL_50]], %[[VAL_51]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  } else {
// CHECK-NEXT:                    scf.yield %[[VAL_50]], %[[VAL_51]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:                  }
// CHECK-NEXT:                  scf.yield %[[VAL_110]]#0, %[[VAL_110]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:                }
// CHECK-NEXT:                scf.yield %[[VAL_85]]#0, %[[VAL_85]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:              }
// CHECK-NEXT:              scf.yield %[[VAL_66]]#0, %[[VAL_66]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_135:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_136:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_137:[0-9a-zA-Z_.-]+]] = %[[VAL_135]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:              %[[VAL_138:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_52]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_139:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_38]]{{\[}}%[[VAL_138]]] : <3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_140:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_137]], %[[VAL_139]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_140]]) %[[VAL_137]] : !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_141:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_142:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_143:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_141]], %[[VAL_142]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_143]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_144:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_145:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_52]], %[[VAL_144]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.if %[[VAL_145]] {
// CHECK-NEXT:            } else {
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_146:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_147:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_52]], %[[VAL_146]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.if %[[VAL_147]] {
// CHECK-NEXT:            } else {
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_148:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_149:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_52]], %[[VAL_148]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.if %[[VAL_149]] {
// CHECK-NEXT:            } else {
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_150:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_151:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_52]], %[[VAL_150]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_65]]#0, %[[VAL_65]]#1, %[[VAL_151]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_22]][@comp$inputs] = %[[VAL_44]]#1 : <@A_3::@A_3<[]>>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_152:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_44]]#0[@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, index
// CHECK-NEXT:          %[[VAL_153:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_44]]#0[@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_0::@B_0<[]>>
// CHECK-NEXT:          %[[VAL_154:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_155:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_152]], @comp = %[[VAL_153]], @params = %[[VAL_154]] }  : <[@count: index, @comp: !struct.type<@B_0::@B_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_156:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_155]][@comp] : <[@count: index, @comp: !struct.type<@B_0::@B_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@B_0::@B_0<[]>>
// CHECK-NEXT:          %[[VAL_157:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_44]]#0[@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, index
// CHECK-NEXT:          %[[VAL_158:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_44]]#0[@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_1::@B_1<[]>>
// CHECK-NEXT:          %[[VAL_159:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_160:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_157]], @comp = %[[VAL_158]], @params = %[[VAL_159]] }  : <[@count: index, @comp: !struct.type<@B_1::@B_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_161:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_160]][@comp] : <[@count: index, @comp: !struct.type<@B_1::@B_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@B_1::@B_1<[]>>
// CHECK-NEXT:          %[[VAL_162:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_44]]#0[@idx_2$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, index
// CHECK-NEXT:          %[[VAL_163:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_44]]#0[@idx_2$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@B_0::@B_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@B_1::@B_1<[]>>, @idx_2$count: index, @idx_2$comp: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_2::@B_2<[]>>
// CHECK-NEXT:          %[[VAL_164:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_165:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_162]], @comp = %[[VAL_163]], @params = %[[VAL_164]] }  : <[@count: index, @comp: !struct.type<@B_2::@B_2<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_166:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_165]][@comp] : <[@count: index, @comp: !struct.type<@B_2::@B_2<[]>>, @params: !pod.type<[]>]>, !struct.type<@B_2::@B_2<[]>>
// CHECK-NEXT:          %[[VAL_167:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0 = %[[VAL_156]], @idx_1 = %[[VAL_161]], @idx_2 = %[[VAL_166]] }  : <[@idx_0: !struct.type<@B_0::@B_0<[]>>, @idx_1: !struct.type<@B_1::@B_1<[]>>, @idx_2: !struct.type<@B_2::@B_2<[]>>]>
// CHECK-NEXT:          struct.writem %[[VAL_22]][@comp] = %[[VAL_167]] : <@A_3::@A_3<[]>>, !pod.type<[@idx_0: !struct.type<@B_0::@B_0<[]>>, @idx_1: !struct.type<@B_1::@B_1<[]>>, @idx_2: !struct.type<@B_2::@B_2<[]>>]>
// CHECK-NEXT:          struct.writem %[[VAL_22]][@x] = %[[VAL_23]] : <@A_3::@A_3<[]>>, !array.type<3 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_22]] : !struct.type<@A_3::@A_3<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_168:[0-9a-zA-Z_.-]+]]: !struct.type<@A_3::@A_3<[]>>) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_169:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_168]][@x] : <@A_3::@A_3<[]>>, !array.type<3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_170:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_168]][@vale3] : <@A_3::@A_3<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_171:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_168]][@comp] : <@A_3::@A_3<[]>>, !pod.type<[@idx_0: !struct.type<@B_0::@B_0<[]>>, @idx_1: !struct.type<@B_1::@B_1<[]>>, @idx_2: !struct.type<@B_2::@B_2<[]>>]>
// CHECK-NEXT:          %[[VAL_172:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_168]][@comp$inputs] : <@A_3::@A_3<[]>>, !pod.type<[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_173:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_174:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_175:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_174]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_176:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_169]]{{\[}}%[[VAL_175]]] : <3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          constrain.eq %[[VAL_176]], %[[VAL_173]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_177:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          %[[VAL_178:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          %[[VAL_179:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_178]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_180:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_169]]{{\[}}%[[VAL_179]]] : <3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          constrain.eq %[[VAL_180]], %[[VAL_177]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_181:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:          %[[VAL_182:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:          %[[VAL_183:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_182]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_184:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_169]]{{\[}}%[[VAL_183]]] : <3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          constrain.eq %[[VAL_184]], %[[VAL_181]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_185:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_3 : !array.type<3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_186:[0-9a-zA-Z_.-]+]] = felt.const  3 : <"bn128">
// CHECK-NEXT:          constrain.eq %[[VAL_170]], %[[VAL_186]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_187:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_0 : !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_188:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_1 : !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_189:[0-9a-zA-Z_.-]+]] = global.read const @global::@array_const_2 : !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_190:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_191:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_192:[0-9a-zA-Z_.-]+]] = %[[VAL_190]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_193:[0-9a-zA-Z_.-]+]] = felt.const  3 : <"bn128">
// CHECK-NEXT:            %[[VAL_194:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_192]], %[[VAL_193]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_194]]) %[[VAL_192]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_195:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_196:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_197:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_198:[0-9a-zA-Z_.-]+]] = %[[VAL_196]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:              %[[VAL_199:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_195]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_200:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_185]]{{\[}}%[[VAL_199]]] : <3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_201:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_198]], %[[VAL_200]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_201]]) %[[VAL_198]] : !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_202:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_203:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_204:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_202]], %[[VAL_203]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_204]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_205:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_206:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_195]], %[[VAL_205]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.if %[[VAL_206]] {
// CHECK-NEXT:              %[[VAL_207:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_171]][@idx_0] : <[@idx_0: !struct.type<@B_0::@B_0<[]>>, @idx_1: !struct.type<@B_1::@B_1<[]>>, @idx_2: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_0::@B_0<[]>>
// CHECK-NEXT:              %[[VAL_208:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_207]][@out] : <@B_0::@B_0<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:              constrain.eq %[[VAL_208]], %[[VAL_187]] : !array.type<2 x !felt.type<"bn128">>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:            } else {
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_209:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_210:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_195]], %[[VAL_209]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.if %[[VAL_210]] {
// CHECK-NEXT:              %[[VAL_211:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_171]][@idx_1] : <[@idx_0: !struct.type<@B_0::@B_0<[]>>, @idx_1: !struct.type<@B_1::@B_1<[]>>, @idx_2: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_1::@B_1<[]>>
// CHECK-NEXT:              %[[VAL_212:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_211]][@out] : <@B_1::@B_1<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:              constrain.eq %[[VAL_212]], %[[VAL_188]] : !array.type<4 x !felt.type<"bn128">>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:            } else {
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_213:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_214:[0-9a-zA-Z_.-]+]] = bool.cmp eq(%[[VAL_195]], %[[VAL_213]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.if %[[VAL_214]] {
// CHECK-NEXT:              %[[VAL_215:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_171]][@idx_2] : <[@idx_0: !struct.type<@B_0::@B_0<[]>>, @idx_1: !struct.type<@B_1::@B_1<[]>>, @idx_2: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_2::@B_2<[]>>
// CHECK-NEXT:              %[[VAL_216:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_215]][@out] : <@B_2::@B_2<[]>>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:              constrain.eq %[[VAL_216]], %[[VAL_189]] : !array.type<6 x !felt.type<"bn128">>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:            } else {
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_217:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_218:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_195]], %[[VAL_217]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_218]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_219:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_171]][@idx_0] : <[@idx_0: !struct.type<@B_0::@B_0<[]>>, @idx_1: !struct.type<@B_1::@B_1<[]>>, @idx_2: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_0::@B_0<[]>>
// CHECK-NEXT:          %[[VAL_220:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_172]][@idx_0$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_221:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_220]] }  : <[@in: !array.type<2 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_222:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_221]][@in] : <[@in: !array.type<2 x !felt.type<"bn128">>]>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @B_0::@B_0::@constrain(%[[VAL_219]], %[[VAL_222]]) : (!struct.type<@B_0::@B_0<[]>>, !array.type<2 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          %[[VAL_223:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_171]][@idx_1] : <[@idx_0: !struct.type<@B_0::@B_0<[]>>, @idx_1: !struct.type<@B_1::@B_1<[]>>, @idx_2: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_1::@B_1<[]>>
// CHECK-NEXT:          %[[VAL_224:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_172]][@idx_1$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_225:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_224]] }  : <[@in: !array.type<4 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_226:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_225]][@in] : <[@in: !array.type<4 x !felt.type<"bn128">>]>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @B_1::@B_1::@constrain(%[[VAL_223]], %[[VAL_226]]) : (!struct.type<@B_1::@B_1<[]>>, !array.type<4 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          %[[VAL_227:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_171]][@idx_2] : <[@idx_0: !struct.type<@B_0::@B_0<[]>>, @idx_1: !struct.type<@B_1::@B_1<[]>>, @idx_2: !struct.type<@B_2::@B_2<[]>>]>, !struct.type<@B_2::@B_2<[]>>
// CHECK-NEXT:          %[[VAL_228:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_172]][@idx_2$in] : <[@idx_0$in: !array.type<2 x !felt.type<"bn128">>, @idx_1$in: !array.type<4 x !felt.type<"bn128">>, @idx_2$in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_229:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_228]] }  : <[@in: !array.type<6 x !felt.type<"bn128">>]>
// CHECK-NEXT:          %[[VAL_230:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_229]][@in] : <[@in: !array.type<6 x !felt.type<"bn128">>]>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          function.call @B_2::@B_2::@constrain(%[[VAL_227]], %[[VAL_230]]) : (!struct.type<@B_2::@B_2<[]>>, !array.type<6 x !felt.type<"bn128">>) -> ()
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @B_0 {
// CHECK-NEXT:      struct.def @B_0 {
// CHECK-NEXT:        struct.member @out : !array.type<2 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_231:[0-9a-zA-Z_.-]+]]: !array.type<2 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@B_0::@B_0<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_232:[0-9a-zA-Z_.-]+]] = struct.new : <@B_0::@B_0<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_232]][@out] = %[[VAL_231]] : <@B_0::@B_0<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_232]] : !struct.type<@B_0::@B_0<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_233:[0-9a-zA-Z_.-]+]]: !struct.type<@B_0::@B_0<[]>>, %[[VAL_234:[0-9a-zA-Z_.-]+]]: !array.type<2 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_235:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_233]][@out] : <@B_0::@B_0<[]>>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          constrain.eq %[[VAL_235]], %[[VAL_234]] : !array.type<2 x !felt.type<"bn128">>, !array.type<2 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @B_1 {
// CHECK-NEXT:      struct.def @B_1 {
// CHECK-NEXT:        struct.member @out : !array.type<4 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_236:[0-9a-zA-Z_.-]+]]: !array.type<4 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@B_1::@B_1<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_237:[0-9a-zA-Z_.-]+]] = struct.new : <@B_1::@B_1<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_237]][@out] = %[[VAL_236]] : <@B_1::@B_1<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_237]] : !struct.type<@B_1::@B_1<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_238:[0-9a-zA-Z_.-]+]]: !struct.type<@B_1::@B_1<[]>>, %[[VAL_239:[0-9a-zA-Z_.-]+]]: !array.type<4 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_240:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_238]][@out] : <@B_1::@B_1<[]>>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          constrain.eq %[[VAL_240]], %[[VAL_239]] : !array.type<4 x !felt.type<"bn128">>, !array.type<4 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @B_2 {
// CHECK-NEXT:      struct.def @B_2 {
// CHECK-NEXT:        struct.member @out : !array.type<6 x !felt.type<"bn128">> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_241:[0-9a-zA-Z_.-]+]]: !array.type<6 x !felt.type<"bn128">> {function.arg_name = "in"}) -> !struct.type<@B_2::@B_2<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_242:[0-9a-zA-Z_.-]+]] = struct.new : <@B_2::@B_2<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_242]][@out] = %[[VAL_241]] : <@B_2::@B_2<[]>>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return %[[VAL_242]] : !struct.type<@B_2::@B_2<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_243:[0-9a-zA-Z_.-]+]]: !struct.type<@B_2::@B_2<[]>>, %[[VAL_244:[0-9a-zA-Z_.-]+]]: !array.type<6 x !felt.type<"bn128">> {function.arg_name = "in"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_245:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_243]][@out] : <@B_2::@B_2<[]>>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          constrain.eq %[[VAL_245]], %[[VAL_244]] : !array.type<6 x !felt.type<"bn128">>, !array.type<6 x !felt.type<"bn128">>
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
