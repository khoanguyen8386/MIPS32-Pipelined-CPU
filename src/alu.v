// alu: 32-bit ALU (Harris & Harris, Table 5.1)
//   F[2:0] | function
//   000    | A AND B
//   001    | A OR  B
//   010    | A + B
//   100    | A AND ~B
//   101    | A OR  ~B
//   110    | A - B
//   111    | SLT (signed)
module alu (input      [31:0] a, b,
            input      [2:0]  f,
            output reg [31:0] y,
            output            zero);
  wire [31:0] bb  = f[2] ? ~b : b;          // conditional invert
  wire [31:0] sum = a + bb + {31'b0, f[2]}; // a - b = a + ~b + 1
  wire        v   = (a[31] == bb[31]) & (sum[31] != a[31]);   // overflow of a + bb
  always @(*)
    case (f[1:0])
      2'b00: y = a & bb;
      2'b01: y = a | bb;
      2'b10: y = sum;
      2'b11: y = {31'b0, sum[31] ^ v};      // slt, correct also on overflow
    endcase
  assign zero = (y == 32'b0);
endmodule
