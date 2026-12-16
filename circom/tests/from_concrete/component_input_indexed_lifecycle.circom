// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk concrete --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

// A function call keeps row assignments intact instead of expanding array literals
// into separate scalar writes before LLZK generation.
function make_row(x) {
    return [x, x + 1, x + 2];
}

template Grid(n) {
    signal input in[n][3];
    signal input bias;
    signal output out;
    out <== in[0][0] + bias;
}

template Main() {
    component direct = Grid(2);
    direct.in[0] <-- make_row(1);
    direct.in[1][0] <-- 4;
    direct.in[1][1] <-- 5;
    direct.in[1][2] <-- 6;
    direct.bias <-- 7;
    direct.out === 8;

    component mixed[2];
    mixed[0] = Grid(1);
    mixed[1] = Grid(2);
    for (var i = 0; i < 2; i++) {
        for (var row = 0; row <= i; row++) {
            mixed[i].in[row] <-- make_row(1);
        }
        mixed[i].bias <-- 7;
        mixed[i].out === 8;
    }
}

component main = Main();

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@Main_2::@Main_2<[]>>} {
// CHECK-NEXT:    poly.template @make_row_0 {
// CHECK-NEXT:      function.def @make_row_0(%[[VAL_0:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "x"}) -> !array.type<3 x !felt.type<"bn128">> attributes {function.allow_non_native_field_ops} {
// CHECK-NEXT:        %[[VAL_1:[0-9a-zA-Z_.-]+]] = llzk.nondet : !array.type<3 x !felt.type<"bn128">>
// CHECK-NEXT:        %[[VAL_2:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:        %[[VAL_3:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_2]] : !felt.type<"bn128">
// CHECK-NEXT:        array.write %[[VAL_1]]{{\[}}%[[VAL_3]]] = %[[VAL_0]] : <3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:        %[[VAL_4:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:        %[[VAL_5:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_0]], %[[VAL_4]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:        %[[VAL_6:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:        %[[VAL_7:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_6]] : !felt.type<"bn128">
// CHECK-NEXT:        array.write %[[VAL_1]]{{\[}}%[[VAL_7]]] = %[[VAL_5]] : <3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:        %[[VAL_8:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:        %[[VAL_9:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_0]], %[[VAL_8]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:        %[[VAL_10:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:        %[[VAL_11:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_10]] : !felt.type<"bn128">
// CHECK-NEXT:        array.write %[[VAL_1]]{{\[}}%[[VAL_11]]] = %[[VAL_9]] : <3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:        function.return %[[VAL_1]] : !array.type<3 x !felt.type<"bn128">>
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Grid_0 {
// CHECK-NEXT:      struct.def @Grid_0 {
// CHECK-NEXT:        struct.member @out : !felt.type<"bn128"> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_12:[0-9a-zA-Z_.-]+]]: !array.type<2,3 x !felt.type<"bn128">> {function.arg_name = "in"}, %[[VAL_13:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "bias"}) -> !struct.type<@Grid_0::@Grid_0<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_14:[0-9a-zA-Z_.-]+]] = struct.new : <@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:          %[[VAL_15:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_16:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_15]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_17:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_18:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_17]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_19:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_12]]{{\[}}%[[VAL_16]], %[[VAL_18]]] : <2,3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_20:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_19]], %[[VAL_13]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          struct.writem %[[VAL_14]][@out] = %[[VAL_20]] : <@Grid_0::@Grid_0<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          function.return %[[VAL_14]] : !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_21:[0-9a-zA-Z_.-]+]]: !struct.type<@Grid_0::@Grid_0<[]>>, %[[VAL_22:[0-9a-zA-Z_.-]+]]: !array.type<2,3 x !felt.type<"bn128">> {function.arg_name = "in"}, %[[VAL_23:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "bias"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_24:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_21]][@out] : <@Grid_0::@Grid_0<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_25:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_26:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_25]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_27:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_28:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_27]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_29:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_22]]{{\[}}%[[VAL_26]], %[[VAL_28]]] : <2,3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_30:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_29]], %[[VAL_23]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          constrain.eq %[[VAL_24]], %[[VAL_30]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Grid_1 {
// CHECK-NEXT:      struct.def @Grid_1 {
// CHECK-NEXT:        struct.member @out : !felt.type<"bn128"> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute(%[[VAL_31:[0-9a-zA-Z_.-]+]]: !array.type<1,3 x !felt.type<"bn128">> {function.arg_name = "in"}, %[[VAL_32:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "bias"}) -> !struct.type<@Grid_1::@Grid_1<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_33:[0-9a-zA-Z_.-]+]] = struct.new : <@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:          %[[VAL_34:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_35:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_34]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_36:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_37:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_36]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_38:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_31]]{{\[}}%[[VAL_35]], %[[VAL_37]]] : <1,3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_39:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_38]], %[[VAL_32]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          struct.writem %[[VAL_33]][@out] = %[[VAL_39]] : <@Grid_1::@Grid_1<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          function.return %[[VAL_33]] : !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_40:[0-9a-zA-Z_.-]+]]: !struct.type<@Grid_1::@Grid_1<[]>>, %[[VAL_41:[0-9a-zA-Z_.-]+]]: !array.type<1,3 x !felt.type<"bn128">> {function.arg_name = "in"}, %[[VAL_42:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128"> {function.arg_name = "bias"}) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_43:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_40]][@out] : <@Grid_1::@Grid_1<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_44:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_45:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_44]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_46:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_47:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_46]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_48:[0-9a-zA-Z_.-]+]] = array.read %[[VAL_41]]{{\[}}%[[VAL_45]], %[[VAL_47]]] : <1,3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_49:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_48]], %[[VAL_42]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          constrain.eq %[[VAL_43]], %[[VAL_49]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @Main_2 {
// CHECK-NEXT:      struct.def @Main_2 {
// CHECK-NEXT:        struct.member @direct : !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:        struct.member @direct$inputs : !pod.type<[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]> {signal}
// CHECK-NEXT:        struct.member @mixed : !pod.type<[@idx_0: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1: !struct.type<@Grid_0::@Grid_0<[]>>]>
// CHECK-NEXT:        struct.member @mixed$inputs : !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]> {signal}
// CHECK-NEXT:        function.def @compute() -> !struct.type<@Main_2::@Main_2<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_50:[0-9a-zA-Z_.-]+]] = struct.new : <@Main_2::@Main_2<[]>>
// CHECK-NEXT:          %[[VAL_51:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_52:[0-9a-zA-Z_.-]+]] = arith.constant 7 : index
// CHECK-NEXT:          %[[VAL_53:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_52]], @params = %[[VAL_51]] }  : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_54:[0-9a-zA-Z_.-]+]] = pod.new : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>
// CHECK-NEXT:          %[[VAL_55:[0-9a-zA-Z_.-]+]] = arith.constant 4 : index
// CHECK-NEXT:          %[[VAL_56:[0-9a-zA-Z_.-]+]] = arith.constant 7 : index
// CHECK-NEXT:          %[[VAL_57:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0$count = %[[VAL_55]], @idx_1$count = %[[VAL_56]] }  : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>
// CHECK-NEXT:          %[[VAL_58:[0-9a-zA-Z_.-]+]] = pod.new : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:          %[[VAL_59:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          %[[VAL_60:[0-9a-zA-Z_.-]+]] = function.call @make_row_0::@make_row_0(%[[VAL_59]]) : (!felt.type<"bn128">) -> !array.type<3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_61:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_62:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_63:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_62]] : !felt.type<"bn128">
// CHECK-NEXT:          array.insert %[[VAL_61]]{{\[}}%[[VAL_63]]] = %[[VAL_60]] : <2,3 x !felt.type<"bn128">>, <3 x !felt.type<"bn128">>
// CHECK-NEXT:          pod.write %[[VAL_54]][@in] = %[[VAL_61]] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_64:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_53]][@count] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_65:[0-9a-zA-Z_.-]+]] = arith.constant 3 : index
// CHECK-NEXT:          %[[VAL_66:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_64]], %[[VAL_65]] : index
// CHECK-NEXT:          pod.write %[[VAL_53]][@count] = %[[VAL_66]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_67:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_68:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_66]], %[[VAL_67]] : index
// CHECK-NEXT:          scf.if %[[VAL_68]] {
// CHECK-NEXT:            %[[VAL_69:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_53]][@params] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:            %[[VAL_70:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_71:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@bias] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_72:[0-9a-zA-Z_.-]+]] = function.call @Grid_0::@Grid_0::@compute(%[[VAL_70]], %[[VAL_71]]) : (!array.type<2,3 x !felt.type<"bn128">>, !felt.type<"bn128">) -> !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:            pod.write %[[VAL_53]][@comp] = %[[VAL_72]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_73:[0-9a-zA-Z_.-]+]] = felt.const  4 : <"bn128">
// CHECK-NEXT:          %[[VAL_74:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_75:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          %[[VAL_76:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_75]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_77:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_78:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_77]] : !felt.type<"bn128">
// CHECK-NEXT:          array.write %[[VAL_74]]{{\[}}%[[VAL_76]], %[[VAL_78]]] = %[[VAL_73]] : <2,3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          pod.write %[[VAL_54]][@in] = %[[VAL_74]] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_79:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_53]][@count] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_80:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          %[[VAL_81:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_79]], %[[VAL_80]] : index
// CHECK-NEXT:          pod.write %[[VAL_53]][@count] = %[[VAL_81]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_82:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_83:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_81]], %[[VAL_82]] : index
// CHECK-NEXT:          scf.if %[[VAL_83]] {
// CHECK-NEXT:            %[[VAL_84:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_53]][@params] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:            %[[VAL_85:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_86:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@bias] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_87:[0-9a-zA-Z_.-]+]] = function.call @Grid_0::@Grid_0::@compute(%[[VAL_85]], %[[VAL_86]]) : (!array.type<2,3 x !felt.type<"bn128">>, !felt.type<"bn128">) -> !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:            pod.write %[[VAL_53]][@comp] = %[[VAL_87]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_88:[0-9a-zA-Z_.-]+]] = felt.const  5 : <"bn128">
// CHECK-NEXT:          %[[VAL_89:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_90:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          %[[VAL_91:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_90]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_92:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          %[[VAL_93:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_92]] : !felt.type<"bn128">
// CHECK-NEXT:          array.write %[[VAL_89]]{{\[}}%[[VAL_91]], %[[VAL_93]]] = %[[VAL_88]] : <2,3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          pod.write %[[VAL_54]][@in] = %[[VAL_89]] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_94:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_53]][@count] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_95:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          %[[VAL_96:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_94]], %[[VAL_95]] : index
// CHECK-NEXT:          pod.write %[[VAL_53]][@count] = %[[VAL_96]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_97:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_98:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_96]], %[[VAL_97]] : index
// CHECK-NEXT:          scf.if %[[VAL_98]] {
// CHECK-NEXT:            %[[VAL_99:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_53]][@params] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:            %[[VAL_100:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_101:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@bias] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_102:[0-9a-zA-Z_.-]+]] = function.call @Grid_0::@Grid_0::@compute(%[[VAL_100]], %[[VAL_101]]) : (!array.type<2,3 x !felt.type<"bn128">>, !felt.type<"bn128">) -> !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:            pod.write %[[VAL_53]][@comp] = %[[VAL_102]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_103:[0-9a-zA-Z_.-]+]] = felt.const  6 : <"bn128">
// CHECK-NEXT:          %[[VAL_104:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_105:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          %[[VAL_106:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_105]] : !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_107:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:          %[[VAL_108:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_107]] : !felt.type<"bn128">
// CHECK-NEXT:          array.write %[[VAL_104]]{{\[}}%[[VAL_106]], %[[VAL_108]]] = %[[VAL_103]] : <2,3 x !felt.type<"bn128">>, !felt.type<"bn128">
// CHECK-NEXT:          pod.write %[[VAL_54]][@in] = %[[VAL_104]] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_109:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_53]][@count] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_110:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          %[[VAL_111:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_109]], %[[VAL_110]] : index
// CHECK-NEXT:          pod.write %[[VAL_53]][@count] = %[[VAL_111]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_112:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_113:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_111]], %[[VAL_112]] : index
// CHECK-NEXT:          scf.if %[[VAL_113]] {
// CHECK-NEXT:            %[[VAL_114:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_53]][@params] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:            %[[VAL_115:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_116:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@bias] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_117:[0-9a-zA-Z_.-]+]] = function.call @Grid_0::@Grid_0::@compute(%[[VAL_115]], %[[VAL_116]]) : (!array.type<2,3 x !felt.type<"bn128">>, !felt.type<"bn128">) -> !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:            pod.write %[[VAL_53]][@comp] = %[[VAL_117]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_118:[0-9a-zA-Z_.-]+]] = felt.const  7 : <"bn128">
// CHECK-NEXT:          pod.write %[[VAL_54]][@bias] = %[[VAL_118]] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_119:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_53]][@count] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_120:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:          %[[VAL_121:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_119]], %[[VAL_120]] : index
// CHECK-NEXT:          pod.write %[[VAL_53]][@count] = %[[VAL_121]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:          %[[VAL_122:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:          %[[VAL_123:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_121]], %[[VAL_122]] : index
// CHECK-NEXT:          scf.if %[[VAL_123]] {
// CHECK-NEXT:            %[[VAL_124:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_53]][@params] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:            %[[VAL_125:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:            %[[VAL_126:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_54]][@bias] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_127:[0-9a-zA-Z_.-]+]] = function.call @Grid_0::@Grid_0::@compute(%[[VAL_125]], %[[VAL_126]]) : (!array.type<2,3 x !felt.type<"bn128">>, !felt.type<"bn128">) -> !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:            pod.write %[[VAL_53]][@comp] = %[[VAL_127]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_128:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_129:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_130:[0-9a-zA-Z_.-]+]] = %[[VAL_128]], %[[VAL_131:[0-9a-zA-Z_.-]+]] = %[[VAL_57]], %[[VAL_132:[0-9a-zA-Z_.-]+]] = %[[VAL_58]]) : (!felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>) -> (!felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>) {
// CHECK-NEXT:            %[[VAL_133:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_134:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_130]], %[[VAL_133]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_134]]) %[[VAL_130]], %[[VAL_131]], %[[VAL_132]] : !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_135:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">, %[[VAL_136:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, %[[VAL_137:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>):
// CHECK-NEXT:            %[[VAL_138:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_139:[0-9a-zA-Z_.-]+]]:3 = scf.while (%[[VAL_140:[0-9a-zA-Z_.-]+]] = %[[VAL_136]], %[[VAL_141:[0-9a-zA-Z_.-]+]] = %[[VAL_137]], %[[VAL_142:[0-9a-zA-Z_.-]+]] = %[[VAL_138]]) : (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">) -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">) {
// CHECK-NEXT:              %[[VAL_143:[0-9a-zA-Z_.-]+]] = bool.cmp le(%[[VAL_142]], %[[VAL_135]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_143]]) %[[VAL_140]], %[[VAL_141]], %[[VAL_142]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_144:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, %[[VAL_145:[0-9a-zA-Z_.-]+]]: !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, %[[VAL_146:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_147:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_148:[0-9a-zA-Z_.-]+]] = function.call @make_row_0::@make_row_0(%[[VAL_147]]) : (!felt.type<"bn128">) -> !array.type<3 x !felt.type<"bn128">>
// CHECK-NEXT:              %[[VAL_149:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_135]] : !felt.type<"bn128">
// CHECK-NEXT:              %[[VAL_150:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:              %[[VAL_151:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:              %[[VAL_152:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_149]], %[[VAL_151]] : index
// CHECK-NEXT:              %[[VAL_153:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_150]], %[[VAL_152]] : i1, i1
// CHECK-NEXT:              %[[VAL_154:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:              %[[VAL_155:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_149]], %[[VAL_154]] : index
// CHECK-NEXT:              %[[VAL_156:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_150]], %[[VAL_155]] : i1, i1
// CHECK-NEXT:              %[[VAL_157:[0-9a-zA-Z_.-]+]]:2 = scf.execute_region -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>) {
// CHECK-NEXT:                %[[VAL_158:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_156]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>) {
// CHECK-NEXT:                  %[[VAL_159:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_144]][@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_160:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_144]][@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:                  %[[VAL_161:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                  %[[VAL_162:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_159]], @comp = %[[VAL_160]], @params = %[[VAL_161]] }  : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                  %[[VAL_163:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_145]][@idx_1$in] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_164:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_145]][@idx_1$bias] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                  %[[VAL_165:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_163]], @bias = %[[VAL_164]] }  : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>
// CHECK-NEXT:                  %[[VAL_166:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_165]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_167:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_146]] : !felt.type<"bn128">
// CHECK-NEXT:                  array.insert %[[VAL_166]]{{\[}}%[[VAL_167]]] = %[[VAL_148]] : <2,3 x !felt.type<"bn128">>, <3 x !felt.type<"bn128">>
// CHECK-NEXT:                  pod.write %[[VAL_165]][@in] = %[[VAL_166]] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_168:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_165]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                  pod.write %[[VAL_145]][@idx_1$in] = %[[VAL_168]] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_169:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_165]][@bias] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                  pod.write %[[VAL_145]][@idx_1$bias] = %[[VAL_169]] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                  %[[VAL_170:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_162]][@count] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_171:[0-9a-zA-Z_.-]+]] = arith.constant 3 : index
// CHECK-NEXT:                  %[[VAL_172:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_170]], %[[VAL_171]] : index
// CHECK-NEXT:                  pod.write %[[VAL_162]][@count] = %[[VAL_172]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_173:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                  %[[VAL_174:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_172]], %[[VAL_173]] : index
// CHECK-NEXT:                  scf.if %[[VAL_174]] {
// CHECK-NEXT:                    %[[VAL_175:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_162]][@params] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                    %[[VAL_176:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_165]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_177:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_165]][@bias] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                    %[[VAL_178:[0-9a-zA-Z_.-]+]] = function.call @Grid_0::@Grid_0::@compute(%[[VAL_176]], %[[VAL_177]]) : (!array.type<2,3 x !felt.type<"bn128">>, !felt.type<"bn128">) -> !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:                    pod.write %[[VAL_162]][@comp] = %[[VAL_178]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:                  }
// CHECK-NEXT:                  %[[VAL_179:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_162]][@count] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  pod.write %[[VAL_144]][@idx_1$count] = %[[VAL_179]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_180:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_162]][@comp] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:                  pod.write %[[VAL_144]][@idx_1$comp] = %[[VAL_180]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:                  %[[VAL_181:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_162]][@params] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                  scf.yield %[[VAL_144]], %[[VAL_145]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:                } else {
// CHECK-NEXT:                  %[[VAL_182:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_153]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>) {
// CHECK-NEXT:                    %[[VAL_183:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_144]][@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, index
// CHECK-NEXT:                    %[[VAL_184:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_144]][@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:                    %[[VAL_185:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                    %[[VAL_186:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_183]], @comp = %[[VAL_184]], @params = %[[VAL_185]] }  : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                    %[[VAL_187:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_145]][@idx_0$in] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !array.type<1,3 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_188:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_145]][@idx_0$bias] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                    %[[VAL_189:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_187]], @bias = %[[VAL_188]] }  : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>
// CHECK-NEXT:                    %[[VAL_190:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_189]][@in] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<1,3 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_191:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_146]] : !felt.type<"bn128">
// CHECK-NEXT:                    array.insert %[[VAL_190]]{{\[}}%[[VAL_191]]] = %[[VAL_148]] : <1,3 x !felt.type<"bn128">>, <3 x !felt.type<"bn128">>
// CHECK-NEXT:                    pod.write %[[VAL_189]][@in] = %[[VAL_190]] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<1,3 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_192:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_189]][@in] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<1,3 x !felt.type<"bn128">>
// CHECK-NEXT:                    pod.write %[[VAL_145]][@idx_0$in] = %[[VAL_192]] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !array.type<1,3 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_193:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_189]][@bias] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                    pod.write %[[VAL_145]][@idx_0$bias] = %[[VAL_193]] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                    %[[VAL_194:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_186]][@count] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    %[[VAL_195:[0-9a-zA-Z_.-]+]] = arith.constant 3 : index
// CHECK-NEXT:                    %[[VAL_196:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_194]], %[[VAL_195]] : index
// CHECK-NEXT:                    pod.write %[[VAL_186]][@count] = %[[VAL_196]] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    %[[VAL_197:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                    %[[VAL_198:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_196]], %[[VAL_197]] : index
// CHECK-NEXT:                    scf.if %[[VAL_198]] {
// CHECK-NEXT:                      %[[VAL_199:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_186]][@params] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                      %[[VAL_200:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_189]][@in] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<1,3 x !felt.type<"bn128">>
// CHECK-NEXT:                      %[[VAL_201:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_189]][@bias] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                      %[[VAL_202:[0-9a-zA-Z_.-]+]] = function.call @Grid_1::@Grid_1::@compute(%[[VAL_200]], %[[VAL_201]]) : (!array.type<1,3 x !felt.type<"bn128">>, !felt.type<"bn128">) -> !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:                      pod.write %[[VAL_186]][@comp] = %[[VAL_202]] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:                    }
// CHECK-NEXT:                    %[[VAL_203:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_186]][@count] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                    pod.write %[[VAL_144]][@idx_0$count] = %[[VAL_203]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, index
// CHECK-NEXT:                    %[[VAL_204:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_186]][@comp] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:                    pod.write %[[VAL_144]][@idx_0$comp] = %[[VAL_204]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:                    %[[VAL_205:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_186]][@params] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                    scf.yield %[[VAL_144]], %[[VAL_145]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:                  } else {
// CHECK-NEXT:                    scf.yield %[[VAL_144]], %[[VAL_145]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:                  }
// CHECK-NEXT:                  scf.yield %[[VAL_182]]#0, %[[VAL_182]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:                }
// CHECK-NEXT:                scf.yield %[[VAL_158]]#0, %[[VAL_158]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:              }
// CHECK-NEXT:              %[[VAL_206:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_207:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_146]], %[[VAL_206]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_157]]#0, %[[VAL_157]]#1, %[[VAL_207]] : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_208:[0-9a-zA-Z_.-]+]] = felt.const  7 : <"bn128">
// CHECK-NEXT:            %[[VAL_209:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_135]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_210:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:            %[[VAL_211:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:            %[[VAL_212:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_209]], %[[VAL_211]] : index
// CHECK-NEXT:            %[[VAL_213:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_210]], %[[VAL_212]] : i1, i1
// CHECK-NEXT:            %[[VAL_214:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:            %[[VAL_215:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_209]], %[[VAL_214]] : index
// CHECK-NEXT:            %[[VAL_216:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_210]], %[[VAL_215]] : i1, i1
// CHECK-NEXT:            %[[VAL_217:[0-9a-zA-Z_.-]+]]:2 = scf.execute_region -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>) {
// CHECK-NEXT:              %[[VAL_218:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_216]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>) {
// CHECK-NEXT:                %[[VAL_219:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]]#0[@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, index
// CHECK-NEXT:                %[[VAL_220:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]]#0[@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:                %[[VAL_221:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                %[[VAL_222:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_219]], @comp = %[[VAL_220]], @params = %[[VAL_221]] }  : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                %[[VAL_223:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]]#1[@idx_1$in] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_224:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]]#1[@idx_1$bias] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                %[[VAL_225:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_223]], @bias = %[[VAL_224]] }  : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>
// CHECK-NEXT:                pod.write %[[VAL_225]][@bias] = %[[VAL_208]] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                %[[VAL_226:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_225]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                pod.write %[[VAL_139]]#1[@idx_1$in] = %[[VAL_226]] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                %[[VAL_227:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_225]][@bias] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                pod.write %[[VAL_139]]#1[@idx_1$bias] = %[[VAL_227]] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                %[[VAL_228:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_222]][@count] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                %[[VAL_229:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:                %[[VAL_230:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_228]], %[[VAL_229]] : index
// CHECK-NEXT:                pod.write %[[VAL_222]][@count] = %[[VAL_230]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                %[[VAL_231:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                %[[VAL_232:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_230]], %[[VAL_231]] : index
// CHECK-NEXT:                scf.if %[[VAL_232]] {
// CHECK-NEXT:                  %[[VAL_233:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_222]][@params] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                  %[[VAL_234:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_225]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_235:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_225]][@bias] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                  %[[VAL_236:[0-9a-zA-Z_.-]+]] = function.call @Grid_0::@Grid_0::@compute(%[[VAL_234]], %[[VAL_235]]) : (!array.type<2,3 x !felt.type<"bn128">>, !felt.type<"bn128">) -> !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:                  pod.write %[[VAL_222]][@comp] = %[[VAL_236]] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:                }
// CHECK-NEXT:                %[[VAL_237:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_222]][@count] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                pod.write %[[VAL_139]]#0[@idx_1$count] = %[[VAL_237]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, index
// CHECK-NEXT:                %[[VAL_238:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_222]][@comp] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:                pod.write %[[VAL_139]]#0[@idx_1$comp] = %[[VAL_238]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:                %[[VAL_239:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_222]][@params] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                scf.yield %[[VAL_139]]#0, %[[VAL_139]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:              } else {
// CHECK-NEXT:                %[[VAL_240:[0-9a-zA-Z_.-]+]]:2 = scf.if %[[VAL_213]] -> (!pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>) {
// CHECK-NEXT:                  %[[VAL_241:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]]#0[@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_242:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]]#0[@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:                  %[[VAL_243:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:                  %[[VAL_244:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_241]], @comp = %[[VAL_242]], @params = %[[VAL_243]] }  : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:                  %[[VAL_245:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]]#1[@idx_0$in] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !array.type<1,3 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_246:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_139]]#1[@idx_0$bias] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                  %[[VAL_247:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_245]], @bias = %[[VAL_246]] }  : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>
// CHECK-NEXT:                  pod.write %[[VAL_247]][@bias] = %[[VAL_208]] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                  %[[VAL_248:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_247]][@in] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<1,3 x !felt.type<"bn128">>
// CHECK-NEXT:                  pod.write %[[VAL_139]]#1[@idx_0$in] = %[[VAL_248]] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !array.type<1,3 x !felt.type<"bn128">>
// CHECK-NEXT:                  %[[VAL_249:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_247]][@bias] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                  pod.write %[[VAL_139]]#1[@idx_0$bias] = %[[VAL_249]] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                  %[[VAL_250:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_244]][@count] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_251:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:                  %[[VAL_252:[0-9a-zA-Z_.-]+]] = arith.subi %[[VAL_250]], %[[VAL_251]] : index
// CHECK-NEXT:                  pod.write %[[VAL_244]][@count] = %[[VAL_252]] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  %[[VAL_253:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:                  %[[VAL_254:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_252]], %[[VAL_253]] : index
// CHECK-NEXT:                  scf.if %[[VAL_254]] {
// CHECK-NEXT:                    %[[VAL_255:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_244]][@params] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                    %[[VAL_256:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_247]][@in] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<1,3 x !felt.type<"bn128">>
// CHECK-NEXT:                    %[[VAL_257:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_247]][@bias] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:                    %[[VAL_258:[0-9a-zA-Z_.-]+]] = function.call @Grid_1::@Grid_1::@compute(%[[VAL_256]], %[[VAL_257]]) : (!array.type<1,3 x !felt.type<"bn128">>, !felt.type<"bn128">) -> !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:                    pod.write %[[VAL_244]][@comp] = %[[VAL_258]] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:                  }
// CHECK-NEXT:                  %[[VAL_259:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_244]][@count] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, index
// CHECK-NEXT:                  pod.write %[[VAL_139]]#0[@idx_0$count] = %[[VAL_259]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, index
// CHECK-NEXT:                  %[[VAL_260:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_244]][@comp] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:                  pod.write %[[VAL_139]]#0[@idx_0$comp] = %[[VAL_260]] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:                  %[[VAL_261:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_244]][@params] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, !pod.type<[]>
// CHECK-NEXT:                  scf.yield %[[VAL_139]]#0, %[[VAL_139]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:                } else {
// CHECK-NEXT:                  scf.yield %[[VAL_139]]#0, %[[VAL_139]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:                }
// CHECK-NEXT:                scf.yield %[[VAL_240]]#0, %[[VAL_240]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:              }
// CHECK-NEXT:              scf.yield %[[VAL_218]]#0, %[[VAL_218]]#1 : !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_262:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_263:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_135]], %[[VAL_262]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_263]], %[[VAL_217]]#0, %[[VAL_217]]#1 : !felt.type<"bn128">, !pod.type<[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:          }
// CHECK-NEXT:          struct.writem %[[VAL_50]][@direct$inputs] = %[[VAL_54]] : <@Main_2::@Main_2<[]>>, !pod.type<[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>
// CHECK-NEXT:          %[[VAL_264:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_53]][@comp] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_50]][@direct] = %[[VAL_264]] : <@Main_2::@Main_2<[]>>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:          struct.writem %[[VAL_50]][@mixed$inputs] = %[[VAL_129]]#2 : <@Main_2::@Main_2<[]>>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:          %[[VAL_265:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_129]]#1[@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, index
// CHECK-NEXT:          %[[VAL_266:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_129]]#1[@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:          %[[VAL_267:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_268:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_265]], @comp = %[[VAL_266]], @params = %[[VAL_267]] }  : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_269:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_268]][@comp] : <[@count: index, @comp: !struct.type<@Grid_1::@Grid_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:          %[[VAL_270:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_129]]#1[@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, index
// CHECK-NEXT:          %[[VAL_271:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_129]]#1[@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:          %[[VAL_272:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_273:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_270]], @comp = %[[VAL_271]], @params = %[[VAL_272]] }  : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_274:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_273]][@comp] : <[@count: index, @comp: !struct.type<@Grid_0::@Grid_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:          %[[VAL_275:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0 = %[[VAL_269]], @idx_1 = %[[VAL_274]] }  : <[@idx_0: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1: !struct.type<@Grid_0::@Grid_0<[]>>]>
// CHECK-NEXT:          struct.writem %[[VAL_50]][@mixed] = %[[VAL_275]] : <@Main_2::@Main_2<[]>>, !pod.type<[@idx_0: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1: !struct.type<@Grid_0::@Grid_0<[]>>]>
// CHECK-NEXT:          function.return %[[VAL_50]] : !struct.type<@Main_2::@Main_2<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_276:[0-9a-zA-Z_.-]+]]: !struct.type<@Main_2::@Main_2<[]>>) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_277:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_276]][@direct] : <@Main_2::@Main_2<[]>>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:          %[[VAL_278:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_276]][@direct$inputs] : <@Main_2::@Main_2<[]>>, !pod.type<[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>
// CHECK-NEXT:          %[[VAL_279:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_276]][@mixed] : <@Main_2::@Main_2<[]>>, !pod.type<[@idx_0: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1: !struct.type<@Grid_0::@Grid_0<[]>>]>
// CHECK-NEXT:          %[[VAL_280:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_276]][@mixed$inputs] : <@Main_2::@Main_2<[]>>, !pod.type<[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>
// CHECK-NEXT:          %[[VAL_281:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_277]][@out] : <@Grid_0::@Grid_0<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_282:[0-9a-zA-Z_.-]+]] = felt.const  8 : <"bn128">
// CHECK-NEXT:          constrain.eq %[[VAL_281]], %[[VAL_282]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_283:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:          %[[VAL_284:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_285:[0-9a-zA-Z_.-]+]] = %[[VAL_283]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:            %[[VAL_286:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:            %[[VAL_287:[0-9a-zA-Z_.-]+]] = bool.cmp lt(%[[VAL_285]], %[[VAL_286]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.condition(%[[VAL_287]]) %[[VAL_285]] : !felt.type<"bn128">
// CHECK-NEXT:          } do {
// CHECK-NEXT:          ^bb0(%[[VAL_288:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:            %[[VAL_289:[0-9a-zA-Z_.-]+]] = felt.const  0 : <"bn128">
// CHECK-NEXT:            %[[VAL_290:[0-9a-zA-Z_.-]+]] = scf.while (%[[VAL_291:[0-9a-zA-Z_.-]+]] = %[[VAL_289]]) : (!felt.type<"bn128">) -> !felt.type<"bn128"> {
// CHECK-NEXT:              %[[VAL_292:[0-9a-zA-Z_.-]+]] = bool.cmp le(%[[VAL_291]], %[[VAL_288]]) : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.condition(%[[VAL_292]]) %[[VAL_291]] : !felt.type<"bn128">
// CHECK-NEXT:            } do {
// CHECK-NEXT:            ^bb0(%[[VAL_293:[0-9a-zA-Z_.-]+]]: !felt.type<"bn128">):
// CHECK-NEXT:              %[[VAL_294:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:              %[[VAL_295:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_293]], %[[VAL_294]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:              scf.yield %[[VAL_295]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_296:[0-9a-zA-Z_.-]+]] = cast.toindex %[[VAL_288]] : !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_297:[0-9a-zA-Z_.-]+]] = arith.constant true
// CHECK-NEXT:            %[[VAL_298:[0-9a-zA-Z_.-]+]] = arith.constant 0 : index
// CHECK-NEXT:            %[[VAL_299:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_296]], %[[VAL_298]] : index
// CHECK-NEXT:            %[[VAL_300:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_297]], %[[VAL_299]] : i1, i1
// CHECK-NEXT:            %[[VAL_301:[0-9a-zA-Z_.-]+]] = arith.constant 1 : index
// CHECK-NEXT:            %[[VAL_302:[0-9a-zA-Z_.-]+]] = arith.cmpi eq, %[[VAL_296]], %[[VAL_301]] : index
// CHECK-NEXT:            %[[VAL_303:[0-9a-zA-Z_.-]+]] = bool.and %[[VAL_297]], %[[VAL_302]] : i1, i1
// CHECK-NEXT:            %[[VAL_304:[0-9a-zA-Z_.-]+]] = scf.execute_region -> !felt.type<"bn128"> {
// CHECK-NEXT:              %[[VAL_305:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_303]] -> (!felt.type<"bn128">) {
// CHECK-NEXT:                %[[VAL_306:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_279]][@idx_1] : <[@idx_0: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:                %[[VAL_307:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_306]][@out] : <@Grid_0::@Grid_0<[]>>, !felt.type<"bn128">
// CHECK-NEXT:                scf.yield %[[VAL_307]] : !felt.type<"bn128">
// CHECK-NEXT:              } else {
// CHECK-NEXT:                %[[VAL_308:[0-9a-zA-Z_.-]+]] = scf.if %[[VAL_300]] -> (!felt.type<"bn128">) {
// CHECK-NEXT:                  %[[VAL_309:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_279]][@idx_0] : <[@idx_0: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:                  %[[VAL_310:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_309]][@out] : <@Grid_1::@Grid_1<[]>>, !felt.type<"bn128">
// CHECK-NEXT:                  scf.yield %[[VAL_310]] : !felt.type<"bn128">
// CHECK-NEXT:                } else {
// CHECK-NEXT:                  %[[VAL_311:[0-9a-zA-Z_.-]+]] = llzk.nondet : !felt.type<"bn128">
// CHECK-NEXT:                  scf.yield %[[VAL_311]] : !felt.type<"bn128">
// CHECK-NEXT:                }
// CHECK-NEXT:                scf.yield %[[VAL_308]] : !felt.type<"bn128">
// CHECK-NEXT:              }
// CHECK-NEXT:              scf.yield %[[VAL_305]] : !felt.type<"bn128">
// CHECK-NEXT:            }
// CHECK-NEXT:            %[[VAL_312:[0-9a-zA-Z_.-]+]] = felt.const  8 : <"bn128">
// CHECK-NEXT:            constrain.eq %[[VAL_304]], %[[VAL_312]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            %[[VAL_313:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:            %[[VAL_314:[0-9a-zA-Z_.-]+]] = felt.add %[[VAL_288]], %[[VAL_313]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:            scf.yield %[[VAL_314]] : !felt.type<"bn128">
// CHECK-NEXT:          }
// CHECK-NEXT:          %[[VAL_315:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_278]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_316:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_278]][@bias] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:          function.call @Grid_0::@Grid_0::@constrain(%[[VAL_277]], %[[VAL_315]], %[[VAL_316]]) : (!struct.type<@Grid_0::@Grid_0<[]>>, !array.type<2,3 x !felt.type<"bn128">>, !felt.type<"bn128">) -> ()
// CHECK-NEXT:          %[[VAL_317:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_279]][@idx_0] : <[@idx_0: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_1::@Grid_1<[]>>
// CHECK-NEXT:          %[[VAL_318:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_280]][@idx_0$in] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !array.type<1,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_319:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_280]][@idx_0$bias] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_320:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_318]], @bias = %[[VAL_319]] }  : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>
// CHECK-NEXT:          %[[VAL_321:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_320]][@in] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<1,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_322:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_320]][@bias] : <[@in: !array.type<1,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:          function.call @Grid_1::@Grid_1::@constrain(%[[VAL_317]], %[[VAL_321]], %[[VAL_322]]) : (!struct.type<@Grid_1::@Grid_1<[]>>, !array.type<1,3 x !felt.type<"bn128">>, !felt.type<"bn128">) -> ()
// CHECK-NEXT:          %[[VAL_323:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_279]][@idx_1] : <[@idx_0: !struct.type<@Grid_1::@Grid_1<[]>>, @idx_1: !struct.type<@Grid_0::@Grid_0<[]>>]>, !struct.type<@Grid_0::@Grid_0<[]>>
// CHECK-NEXT:          %[[VAL_324:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_280]][@idx_1$in] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_325:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_280]][@idx_1$bias] : <[@idx_0$in: !array.type<1,3 x !felt.type<"bn128">>, @idx_0$bias: !felt.type<"bn128">, @idx_1$in: !array.type<2,3 x !felt.type<"bn128">>, @idx_1$bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_326:[0-9a-zA-Z_.-]+]] = pod.new { @in = %[[VAL_324]], @bias = %[[VAL_325]] }  : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>
// CHECK-NEXT:          %[[VAL_327:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_326]][@in] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !array.type<2,3 x !felt.type<"bn128">>
// CHECK-NEXT:          %[[VAL_328:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_326]][@bias] : <[@in: !array.type<2,3 x !felt.type<"bn128">>, @bias: !felt.type<"bn128">]>, !felt.type<"bn128">
// CHECK-NEXT:          function.call @Grid_0::@Grid_0::@constrain(%[[VAL_323]], %[[VAL_327]], %[[VAL_328]]) : (!struct.type<@Grid_0::@Grid_0<[]>>, !array.type<2,3 x !felt.type<"bn128">>, !felt.type<"bn128">) -> ()
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
