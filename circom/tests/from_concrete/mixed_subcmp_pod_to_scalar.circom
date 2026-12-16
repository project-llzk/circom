// REQUIRES: circom
// RUN: rm -rf %t && mkdir %t && %circom --stabilize --llzk concrete --llzk_plaintext --llzk_strip_debug_info --llzk_passes='builtin.module(llzk-pod-to-scalar)' -o %t %s | sed -n 's/.*Written successfully:.* \(.*\)/\1/p' | xargs cat | FileCheck %s --implicit-check-not=pod.
// END.

// Regression test: an array of subcomponents with different templates (a mixed subcomponent
// array), written through dynamic indices inside nested loops. Its memory and input pods must
// lower fully with llzk-pod-to-scalar.

pragma circom 2.0.0;

template Sum(n) {
  signal input in[n];
  signal output out;
  var s = 0;
  for (var i = 0; i < n; i++) { s += in[i]; }
  out <== s;
}

template Scale(k) {
  signal input in;
  signal output out;
  out <== in * k;
}

template Main(n) {
  signal input x[n];
  signal output y[n];
  signal output z[n];
  component sums[n];
  component scales[n];
  for (var i = 0; i < n; i++) {
    sums[i] = Sum(i + 1);
    scales[i] = Scale(i + 2);
  }
  for (var i = 0; i < n; i++) {
    for (var j = 0; j <= i; j++) {
      sums[i].in[j] <== x[j];
    }
    scales[i].in <== sums[i].out;
    y[i] <== sums[i].out;
    z[i] <== scales[i].out;
  }
}

component main = Main(3);

// CHECK-LABEL: struct.def @Main_6 {
// CHECK: function.def @compute(
// CHECK: function.call @Sum_
// CHECK: function.call @Scale_
// CHECK: function.def @constrain(
