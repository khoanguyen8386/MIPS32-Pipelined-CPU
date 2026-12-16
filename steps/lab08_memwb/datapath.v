// datapath: Lab 8 - complete five-stage datapath WITHOUT hazard handling
//   added: Memory and Writeback pipeline registers, result multiplexer and the
//          write-back path to the register file (WriteRegW, ResultW)
//   not yet: forwarding, stalls, branches and jumps (the PC always advances by 4)
module datapath (input         clk, reset,
                 output [31:0] PCF,
                 input  [31:0] InstrF,
                 output [5:0]  opD, functD,
                 input         ALUSrcE, RegDstE,
                 input  [2:0]  ALUControlE,
                 output [31:0] ALUOutM, WriteDataM,
                 input  [31:0] ReadDataM,
                 input         MemtoRegW, RegWriteW,
                 output [4:0]  WriteRegW);
  wire [31:0] PCPlus4F, InstrD, PCPlus4D, RD1D, RD2D, SignImmD;
  wire [4:0]  rsD, rtD, rdD, rsE, rtE, rdE, WriteRegE, WriteRegM;
  wire [31:0] RD1E, RD2E, SignImmE, SrcBE, ALUOutE;
  wire        ZeroE;
  wire [31:0] ALUOutW, ReadDataW, ResultW;

  // ---------------- Fetch ----------------
  flopr #(32) pcreg(clk, reset, PCPlus4F, PCF);
  adder       pcadd(PCF, 32'd4, PCPlus4F);

  // ---------------- Decode ----------------
  flopr #(64) regD(clk, reset, {InstrF, PCPlus4F}, {InstrD, PCPlus4D});
  assign opD    = InstrD[31:26];
  assign functD = InstrD[5:0];
  assign rsD    = InstrD[25:21];
  assign rtD    = InstrD[20:16];
  assign rdD    = InstrD[15:11];
  regfile     rf(clk, RegWriteW, rsD, rtD, WriteRegW, ResultW, RD1D, RD2D);
  signext     se(InstrD[15:0], SignImmD);

  // ---------------- Execute ----------------
  flopr #(111) regE(clk, reset, {RD1D, RD2D, rsD, rtD, rdD, SignImmD},
                                {RD1E, RD2E, rsE, rtE, rdE, SignImmE});
  mux2 #(32)  srcbmux(RD2E, SignImmE, ALUSrcE, SrcBE);
  alu         alu(RD1E, SrcBE, ALUControlE, ALUOutE, ZeroE);
  mux2 #(5)   wrmux(rtE, rdE, RegDstE, WriteRegE);

  // ---------------- Memory ----------------
  flopr #(69) regM(clk, reset, {ALUOutE, RD2E, WriteRegE}, {ALUOutM, WriteDataM, WriteRegM});

  // ---------------- Writeback ----------------
  flopr #(69) regW(clk, reset, {ALUOutM, ReadDataM, WriteRegM}, {ALUOutW, ReadDataW, WriteRegW});
  mux2 #(32)  resmux(ALUOutW, ReadDataW, MemtoRegW, ResultW);
endmodule
