// REQUIRES: circom, llzk-opt
// RUN: mkdir -p %t.bn128 %t.goldilocks %t.bls12381
// RUN: %circom --llzk=templated --prime bn128 -o %t.bn128 %s
// RUN: llzk-opt --canonicalize %t.bn128/*_llzk/*.llzk | FileCheck %s
// RUN: %circom --llzk=templated --prime goldilocks -o %t.goldilocks %s
// RUN: llzk-opt --canonicalize %t.goldilocks/*_llzk/*.llzk | FileCheck %s
// RUN: %circom --llzk=templated --prime bls12381 --llzk_passes='builtin.module(canonicalize)' -o %t.bls12381 %s
// RUN: llzk-opt %t.bls12381/*_llzk/*.llzk | FileCheck %s
// END.

pragma circom 2.0.0;

template SignedComparisons() {
    signal output boundary;
    signal output signs;
    signal output equal;

    // Integer division of the residue p - 1 gives the largest signed value.
    var largest = (-1) \ 2;
    var smallest = largest + 1;
    boundary <-- (smallest < largest) && (smallest <= largest)
              && (largest > smallest) && (largest >= smallest);
    signs <-- (-1 < 0) && (0 > -1) && !(0 <= -1) && !(-1 >= 0)
           && (smallest < -1) && (largest > 0);
    equal <-- (-1 <= -1) && (-1 >= -1) && !(-1 < -1) && !(-1 > -1)
           && (-1 == 0 - 1) && (-1 != 0);
}

component main = SignedComparisons();

// CHECK-LABEL: function.def @compute(
// CHECK: %[[ONE:[0-9a-zA-Z_.-]+]] = felt.const 1 :
// CHECK-DAG: struct.writem %{{.*}}[@boundary] = %[[ONE]] :
// CHECK-DAG: struct.writem %{{.*}}[@signs] = %[[ONE]] :
// CHECK-DAG: struct.writem %{{.*}}[@equal] = %[[ONE]] :
