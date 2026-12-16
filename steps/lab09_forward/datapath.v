// datapath: Lab 9 - Lab 8 datapath + forwarding multiplexers in the Execute stage
//   added: ForwardAE / ForwardBE multiplexers (3:1) in front of the ALU,
//          RsE, RtE and WriteRegE/M/W outputs for the hazard unit
module datapath (input         clk, reset,
                 output [31:0] PCF,
                 input  [31:0] InstrF,
                 output [5:0]  opD, functD,
                 input  [1:0]  ForwardAE, ForwardBE,
                 input         ALUSrcE, RegDstE,
                 input  [2:0]  ALUControlE,
                 output [4:0]  rsE, rtE, WriteRegE,
                 output [31:0] ALUOutM, WriteDataM,
                 input  [31:0] ReadDataM,
                 output [4:0]  WriteRegM,
                 input         MemtoRegW, RegWriteW,
                 output [4:0]  WriteRegW);
  wire [31:0] PCPlus4F, InstrD, PCPlus4D, RD1D, RD2D, SignImmD;
  wire [4:0]  rsD, rtD, rdD, rdE;
  wire [31:0] RD1E, RD2E, SignImmE, SrcAE, SrcBE, WriteDataE, ALUOutE;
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
  mux3 #(32)  faemux(RD1E, ResultW, ALUOutM, ForwardAE, SrcAE);        // NEW
  mux3 #(32)  fbemux(RD2E, ResultW, ALUOutM, ForwardBE, WriteDataE);   // NEW
  mux2 #(32)  srcbmux(WriteDataE, SignImmE, ALUSrcE, SrcBE);
  alu         alu(SrcAE, SrcBE, ALUControlE, ALUOutE, ZeroE);
  mux2 #(5)   wrmux(rtE, rdE, RegDstE, WriteRegE);

  // ---------------- Memory ----------------
  flopr #(69) regM(clk, reset, {ALUOutE, WriteDataE, WriteRegE}, {ALUOutM, WriteDataM, WriteRegM});

  // ---------------- Writeback ----------------
  flopr #(69) regW(clk, reset, {ALUOutM, ReadDataM, WriteRegM}, {ALUOutW, ReadDataW, WriteRegW});
  mux2 #(32)  resmux(ALUOutW, ReadDataW, MemtoRegW, ResultW);
endmodule
