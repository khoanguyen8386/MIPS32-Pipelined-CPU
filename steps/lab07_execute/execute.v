// execute: Lab 7 - Fetch, Decode and Execute stages
//   added: control unit (main decoder, ALU decoder) in Decode,
//          Execute pipeline register (data and control), SrcB multiplexer,
//          ALU and RegDst multiplexer
//   The register file is still preloaded by the testbench.
module execute #(parameter MEMFILE = "memfile.dat")
                (input         clk, reset,
                 output [31:0] PCF, InstrD,
                 output [31:0] RD1E, RD2E, SignImmE, SrcBE, ALUOutE,
                 output [4:0]  WriteRegE,
                 output [2:0]  ALUControlE,
                 output        ALUSrcE, RegDstE, RegWriteE, MemtoRegE, MemWriteE);
  wire [31:0] InstrF, PCPlus4F, PCPlus4D, RD1D, RD2D, SignImmD;
  wire [4:0]  rsD, rtD, rdD, rsE, rtE, rdE;
  wire        MemtoRegD, MemWriteD, BranchD, ALUSrcD, RegDstD, RegWriteD, JumpD;
  wire [1:0]  ALUOpD;
  wire [2:0]  ALUControlD;
  wire        ZeroE;
  // ---------------- Fetch ----------------
  flopr #(32)     pcreg(clk, reset, PCPlus4F, PCF);
  adder           pcadd(PCF, 32'd4, PCPlus4F);
  imem #(MEMFILE) imem(PCF[7:2], InstrF);
  // ---------------- Decode ----------------
  flopenrc #(64)  regD(clk, reset, 1'b1, 1'b0, {InstrF, PCPlus4F}, {InstrD, PCPlus4D});
  assign rsD = InstrD[25:21];
  assign rtD = InstrD[20:16];
  assign rdD = InstrD[15:11];
  regfile         rf(clk, 1'b0, rsD, rtD, 5'd0, 32'd0, RD1D, RD2D);
  signext         se(InstrD[15:0], SignImmD);
  maindec         md(InstrD[31:26], MemtoRegD, MemWriteD, BranchD, ALUSrcD, RegDstD, RegWriteD, JumpD, ALUOpD);
  aludec          ad(InstrD[5:0], ALUOpD, ALUControlD);
  // ---------------- Execute ----------------
  floprc #(111)   regE(clk, reset, 1'b0, {RD1D, RD2D, rsD, rtD, rdD, SignImmD},
                                         {RD1E, RD2E, rsE, rtE, rdE, SignImmE});
  floprc #(8)     ctlE(clk, reset, 1'b0, {MemtoRegD, MemWriteD, ALUSrcD, RegDstD, RegWriteD, ALUControlD},
                                         {MemtoRegE, MemWriteE, ALUSrcE, RegDstE, RegWriteE, ALUControlE});
  mux2 #(32)      srcbmux(RD2E, SignImmE, ALUSrcE, SrcBE);
  alu             alu(RD1E, SrcBE, ALUControlE, ALUOutE, ZeroE);
  mux2 #(5)       wrmux(rtE, rdE, RegDstE, WriteRegE);
endmodule
