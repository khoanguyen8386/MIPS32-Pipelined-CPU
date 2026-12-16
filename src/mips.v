// mips: pipelined MIPS processor = controller + datapath + hazard unit
module mips (input         clk, reset,
             output [31:0] PCF,
             input  [31:0] InstrF,
             output        MemWriteM,
             output [31:0] ALUOutM, WriteDataM,
             input  [31:0] ReadDataM);
  wire [5:0] opD, functD;
  wire       EqualD, PCSrcD, BranchD, JumpD;
  wire       MemtoRegE, ALUSrcE, RegDstE, RegWriteE;
  wire [2:0] ALUControlE;
  wire       MemtoRegM, RegWriteM, MemtoRegW, RegWriteW;
  wire [4:0] rsD, rtD, rsE, rtE, WriteRegE, WriteRegM, WriteRegW;
  wire [1:0] ForwardAE, ForwardBE;
  wire       ForwardAD, ForwardBD, StallF, StallD, FlushE, FlushD;

  controller c(clk, reset, opD, functD, EqualD, PCSrcD, BranchD, JumpD,
               FlushE, MemtoRegE, ALUSrcE, RegDstE, RegWriteE, ALUControlE,
               MemtoRegM, MemWriteM, RegWriteM, MemtoRegW, RegWriteW);

  datapath dp(clk, reset, StallF, PCF, InstrF,
              StallD, FlushD, PCSrcD, JumpD, ForwardAD, ForwardBD, opD, functD, EqualD, rsD, rtD,
              FlushE, ForwardAE, ForwardBE, ALUSrcE, RegDstE, ALUControlE, rsE, rtE, WriteRegE,
              ALUOutM, WriteDataM, ReadDataM, WriteRegM,
              MemtoRegW, RegWriteW, WriteRegW);

  hazard h(rsD, rtD, rsE, rtE, WriteRegE, WriteRegM, WriteRegW,
           RegWriteE, RegWriteM, RegWriteW, MemtoRegE, MemtoRegM,
           BranchD, PCSrcD, JumpD,
           ForwardAE, ForwardBE, ForwardAD, ForwardBD, StallF, StallD, FlushE, FlushD);
endmodule
