// datapath_dbg: the Lab 11 datapath with debug outputs for the FPGA board
//   (identical to src/datapath.v except for the debug ports and regfile_dbg)
module datapath_dbg (input         clk, reset,
                 // Fetch
                 input         StallF,
                 output [31:0] PCF,
                 input  [31:0] InstrF,
                 // Decode
                 input         StallD, FlushD,
                 input         PCSrcD, JumpD,
                 input         ForwardAD, ForwardBD,
                 output [5:0]  opD, functD,
                 output        EqualD,
                 output [4:0]  rsD, rtD,
                 // Execute
                 input         FlushE,
                 input  [1:0]  ForwardAE, ForwardBE,
                 input         ALUSrcE, RegDstE,
                 input  [2:0]  ALUControlE,
                 output [4:0]  rsE, rtE, WriteRegE,
                 // Memory
                 output [31:0] ALUOutM, WriteDataM,
                 input  [31:0] ReadDataM,
                 output [4:0]  WriteRegM,
                 // Writeback
                 input         MemtoRegW, RegWriteW,
                 output [4:0]  WriteRegW,
                 // debug
                 input  [4:0]  dbg_ra,
                 output [31:0] dbg_rd, InstrD_o);
  // Fetch
  wire [31:0] PCNextF, PCNextBrF, PCPlus4F;
  // Decode
  wire [31:0] InstrD, PCPlus4D, RD1D, RD2D, SrcAD, SrcBD, SignImmD, SignImmShD, PCBranchD, PCJumpD;
  wire [4:0]  rdD;
  // Execute
  wire [31:0] RD1E, RD2E, SignImmE, SrcAE, SrcBE, WriteDataE, ALUOutE;
  wire [4:0]  rdE;
  wire        ZeroE;
  // Writeback
  wire [31:0] ALUOutW, ReadDataW, ResultW;

  // ---------------- Fetch ----------------
  mux2    #(32) pcbrmux(PCPlus4F, PCBranchD, PCSrcD, PCNextBrF);
  mux2    #(32) pcmux(PCNextBrF, PCJumpD, JumpD, PCNextF);
  flopenr #(32) pcreg(clk, reset, ~StallF, PCNextF, PCF);
  adder         pcadd(PCF, 32'd4, PCPlus4F);

  // ---------------- Decode ----------------
  flopenrc #(64) regD(clk, reset, ~StallD, FlushD, {InstrF, PCPlus4F}, {InstrD, PCPlus4D});
  assign opD    = InstrD[31:26];
  assign functD = InstrD[5:0];
  assign rsD    = InstrD[25:21];
  assign rtD    = InstrD[20:16];
  assign rdD    = InstrD[15:11];

  regfile_dbg rf(clk, RegWriteW, rsD, rtD, WriteRegW, ResultW, RD1D, RD2D, dbg_ra, dbg_rd);
  assign InstrD_o = InstrD;
  mux2  #(32) fadmux(RD1D, ALUOutM, ForwardAD, SrcAD);
  mux2  #(32) fbdmux(RD2D, ALUOutM, ForwardBD, SrcBD);
  eqcmp       comp(SrcAD, SrcBD, EqualD);
  signext     se(InstrD[15:0], SignImmD);
  sl2         immsh(SignImmD, SignImmShD);
  adder       pcbradd(PCPlus4D, SignImmShD, PCBranchD);
  assign PCJumpD = {PCPlus4D[31:28], InstrD[25:0], 2'b00};

  // ---------------- Execute ----------------
  floprc #(111) regE(clk, reset, FlushE,
                     {RD1D, RD2D, rsD, rtD, rdD, SignImmD},
                     {RD1E, RD2E, rsE, rtE, rdE, SignImmE});
  mux3 #(32) faemux(RD1E, ResultW, ALUOutM, ForwardAE, SrcAE);
  mux3 #(32) fbemux(RD2E, ResultW, ALUOutM, ForwardBE, WriteDataE);
  mux2 #(32) srcbmux(WriteDataE, SignImmE, ALUSrcE, SrcBE);
  alu        alu(SrcAE, SrcBE, ALUControlE, ALUOutE, ZeroE);
  mux2 #(5)  wrmux(rtE, rdE, RegDstE, WriteRegE);

  // ---------------- Memory ----------------
  flopr #(69) regM(clk, reset, {ALUOutE, WriteDataE, WriteRegE}, {ALUOutM, WriteDataM, WriteRegM});

  // ---------------- Writeback ----------------
  flopr #(69) regW(clk, reset, {ALUOutM, ReadDataM, WriteRegM}, {ALUOutW, ReadDataW, WriteRegW});
  mux2 #(32) resmux(ALUOutW, ReadDataW, MemtoRegW, ResultW);
endmodule
