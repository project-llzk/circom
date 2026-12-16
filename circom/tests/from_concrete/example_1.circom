// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk concrete --llzk_plaintext --llzk_strip_debug_info -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --enable-var-scope
// END.

pragma circom 2.0.0;

template A(n) {
  signal output x;
  x <== n;
}

template B() {
  component a[2];
  a[0] = A(1);
  a[1] = A(2);
}

component main = B();

// CHECK-LABEL: module attributes {llzk.lang = "circom", llzk.main = !struct.type<@B_2::@B_2<[]>>} {
// CHECK-NEXT:    poly.template @A_0 {
// CHECK-NEXT:      struct.def @A_0 {
// CHECK-NEXT:        struct.member @x : !felt.type<"bn128"> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute() -> !struct.type<@A_0::@A_0<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_0:[0-9a-zA-Z_.-]+]] = struct.new : <@A_0::@A_0<[]>>
// CHECK-NEXT:          %[[VAL_1:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          struct.writem %[[VAL_0]][@x] = %[[VAL_1]] : <@A_0::@A_0<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          function.return %[[VAL_0]] : !struct.type<@A_0::@A_0<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_2:[0-9a-zA-Z_.-]+]]: !struct.type<@A_0::@A_0<[]>>) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_3:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_2]][@x] : <@A_0::@A_0<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_4:[0-9a-zA-Z_.-]+]] = felt.const  1 : <"bn128">
// CHECK-NEXT:          constrain.eq %[[VAL_3]], %[[VAL_4]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @A_1 {
// CHECK-NEXT:      struct.def @A_1 {
// CHECK-NEXT:        struct.member @x : !felt.type<"bn128"> {llzk.pub, signal}
// CHECK-NEXT:        function.def @compute() -> !struct.type<@A_1::@A_1<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_5:[0-9a-zA-Z_.-]+]] = struct.new : <@A_1::@A_1<[]>>
// CHECK-NEXT:          %[[VAL_6:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:          struct.writem %[[VAL_5]][@x] = %[[VAL_6]] : <@A_1::@A_1<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          function.return %[[VAL_5]] : !struct.type<@A_1::@A_1<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_7:[0-9a-zA-Z_.-]+]]: !struct.type<@A_1::@A_1<[]>>) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_8:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_7]][@x] : <@A_1::@A_1<[]>>, !felt.type<"bn128">
// CHECK-NEXT:          %[[VAL_9:[0-9a-zA-Z_.-]+]] = felt.const  2 : <"bn128">
// CHECK-NEXT:          constrain.eq %[[VAL_8]], %[[VAL_9]] : !felt.type<"bn128">, !felt.type<"bn128">
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:    poly.template @B_2 {
// CHECK-NEXT:      struct.def @B_2 {
// CHECK-NEXT:        struct.member @a : !pod.type<[@idx_0: !struct.type<@A_0::@A_0<[]>>, @idx_1: !struct.type<@A_1::@A_1<[]>>]>
// CHECK-NEXT:        struct.member @a$inputs : !pod.type<[]>
// CHECK-NEXT:        function.def @compute() -> !struct.type<@B_2::@B_2<[]>> attributes {function.allow_non_native_field_ops, function.allow_witness} {
// CHECK-NEXT:          %[[VAL_10:[0-9a-zA-Z_.-]+]] = struct.new : <@B_2::@B_2<[]>>
// CHECK-NEXT:          %[[VAL_11:[0-9a-zA-Z_.-]+]] = function.call @A_0::@A_0::@compute() : () -> !struct.type<@A_0::@A_0<[]>>
// CHECK-NEXT:          %[[VAL_12:[0-9a-zA-Z_.-]+]] = function.call @A_1::@A_1::@compute() : () -> !struct.type<@A_1::@A_1<[]>>
// CHECK-NEXT:          %[[VAL_13:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0$comp = %[[VAL_11]], @idx_1$comp = %[[VAL_12]] }  : <[@idx_0$count: index, @idx_0$comp: !struct.type<@A_0::@A_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@A_1::@A_1<[]>>]>
// CHECK-NEXT:          %[[VAL_14:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          struct.writem %[[VAL_10]][@a$inputs] = %[[VAL_14]] : <@B_2::@B_2<[]>>, !pod.type<[]>
// CHECK-NEXT:          %[[VAL_15:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_13]][@idx_0$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@A_0::@A_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@A_1::@A_1<[]>>]>, index
// CHECK-NEXT:          %[[VAL_16:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_13]][@idx_0$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@A_0::@A_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@A_1::@A_1<[]>>]>, !struct.type<@A_0::@A_0<[]>>
// CHECK-NEXT:          %[[VAL_17:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_18:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_15]], @comp = %[[VAL_16]], @params = %[[VAL_17]] }  : <[@count: index, @comp: !struct.type<@A_0::@A_0<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_19:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_18]][@comp] : <[@count: index, @comp: !struct.type<@A_0::@A_0<[]>>, @params: !pod.type<[]>]>, !struct.type<@A_0::@A_0<[]>>
// CHECK-NEXT:          %[[VAL_20:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_13]][@idx_1$count] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@A_0::@A_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@A_1::@A_1<[]>>]>, index
// CHECK-NEXT:          %[[VAL_21:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_13]][@idx_1$comp] : <[@idx_0$count: index, @idx_0$comp: !struct.type<@A_0::@A_0<[]>>, @idx_1$count: index, @idx_1$comp: !struct.type<@A_1::@A_1<[]>>]>, !struct.type<@A_1::@A_1<[]>>
// CHECK-NEXT:          %[[VAL_22:[0-9a-zA-Z_.-]+]] = pod.new : <[]>
// CHECK-NEXT:          %[[VAL_23:[0-9a-zA-Z_.-]+]] = pod.new { @count = %[[VAL_20]], @comp = %[[VAL_21]], @params = %[[VAL_22]] }  : <[@count: index, @comp: !struct.type<@A_1::@A_1<[]>>, @params: !pod.type<[]>]>
// CHECK-NEXT:          %[[VAL_24:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_23]][@comp] : <[@count: index, @comp: !struct.type<@A_1::@A_1<[]>>, @params: !pod.type<[]>]>, !struct.type<@A_1::@A_1<[]>>
// CHECK-NEXT:          %[[VAL_25:[0-9a-zA-Z_.-]+]] = pod.new { @idx_0 = %[[VAL_19]], @idx_1 = %[[VAL_24]] }  : <[@idx_0: !struct.type<@A_0::@A_0<[]>>, @idx_1: !struct.type<@A_1::@A_1<[]>>]>
// CHECK-NEXT:          struct.writem %[[VAL_10]][@a] = %[[VAL_25]] : <@B_2::@B_2<[]>>, !pod.type<[@idx_0: !struct.type<@A_0::@A_0<[]>>, @idx_1: !struct.type<@A_1::@A_1<[]>>]>
// CHECK-NEXT:          function.return %[[VAL_10]] : !struct.type<@B_2::@B_2<[]>>
// CHECK-NEXT:        }
// CHECK-NEXT:        function.def @constrain(%[[VAL_26:[0-9a-zA-Z_.-]+]]: !struct.type<@B_2::@B_2<[]>>) attributes {function.allow_constraint, function.allow_non_native_field_ops} {
// CHECK-NEXT:          %[[VAL_27:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_26]][@a] : <@B_2::@B_2<[]>>, !pod.type<[@idx_0: !struct.type<@A_0::@A_0<[]>>, @idx_1: !struct.type<@A_1::@A_1<[]>>]>
// CHECK-NEXT:          %[[VAL_28:[0-9a-zA-Z_.-]+]] = struct.readm %[[VAL_26]][@a$inputs] : <@B_2::@B_2<[]>>, !pod.type<[]>
// CHECK-NEXT:          %[[VAL_29:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_27]][@idx_0] : <[@idx_0: !struct.type<@A_0::@A_0<[]>>, @idx_1: !struct.type<@A_1::@A_1<[]>>]>, !struct.type<@A_0::@A_0<[]>>
// CHECK-NEXT:          function.call @A_0::@A_0::@constrain(%[[VAL_29]]) : (!struct.type<@A_0::@A_0<[]>>) -> ()
// CHECK-NEXT:          %[[VAL_30:[0-9a-zA-Z_.-]+]] = pod.read %[[VAL_27]][@idx_1] : <[@idx_0: !struct.type<@A_0::@A_0<[]>>, @idx_1: !struct.type<@A_1::@A_1<[]>>]>, !struct.type<@A_1::@A_1<[]>>
// CHECK-NEXT:          function.call @A_1::@A_1::@constrain(%[[VAL_30]]) : (!struct.type<@A_1::@A_1<[]>>) -> ()
// CHECK-NEXT:          function.return
// CHECK-NEXT:        }
// CHECK-NEXT:      }
// CHECK-NEXT:    }
// CHECK-NEXT:  }
