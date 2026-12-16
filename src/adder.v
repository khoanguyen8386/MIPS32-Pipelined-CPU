// adder: 32-bit adder (PC + 4 and branch target)
module adder (input  [31:0] a, b,
              output [31:0] y);
  assign y = a + b;
endmodule
