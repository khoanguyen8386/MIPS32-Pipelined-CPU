// regfile: 32 x 32 register file, $0 = 0
//   two combinational read ports, one write port
//   Pipelined processor: written on the FALLING clock edge, so that a value
//   written in the first half of a cycle (Writeback) can be read in the
//   second half of the same cycle (Decode)
module regfile (input         clk,
                input         we3,
                input  [4:0]  ra1, ra2, wa3,
                input  [31:0] wd3,
                output [31:0] rd1, rd2);
  reg [31:0] regs [31:0];
  always @(negedge clk)
    if (we3) regs[wa3] <= wd3;
  assign rd1 = (ra1 != 0) ? regs[ra1] : 32'b0;
  assign rd2 = (ra2 != 0) ? regs[ra2] : 32'b0;
endmodule
