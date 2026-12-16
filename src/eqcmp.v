// eqcmp: equality comparator used for the branch decision in Decode
module eqcmp (input  [31:0] a, b,
              output        y);
  assign y = (a == b);
endmodule
