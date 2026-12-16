// decode: Lab 6 - Fetch and Decode stages
//   added: Decode pipeline register, register file, sign extension
//   The register file is not yet written (no Writeback stage): the testbench
//   preloads it.
module decode #(parameter MEMFILE = "memfile.dat")
               (input         clk, reset,
                output [31:0] PCF, InstrF, InstrD, PCPlus4D,
                output [31:0] RD1D, RD2D, SignImmD,
                output [4:0]  rsD, rtD, rdD);
  wire [31:0] PCPlus4F;
  // ---------------- Fetch ----------------
  flopr #(32)     pcreg(clk, reset, PCPlus4F, PCF);
  adder           pcadd(PCF, 32'd4, PCPlus4F);
  imem #(MEMFILE) imem(PCF[7:2], InstrF);
  // ---------------- Decode ----------------
  flopenrc #(64)  regD(clk, reset, 1'b1, 1'b0, {InstrF, PCPlus4F}, {InstrD, PCPlus4D});
  assign rsD = InstrD[25:21];
  assign rtD = InstrD[20:16];
  assign rdD = InstrD[15:11];
  regfile         rf(clk, 1'b0, rsD, rtD, 5'd0, 32'd0, RD1D, RD2D);   // write port unused
  signext         se(InstrD[15:0], SignImmD);
endmodule
