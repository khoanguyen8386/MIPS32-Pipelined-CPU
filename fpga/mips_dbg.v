// mips_dbg: the Lab 11 processor with debug outputs for the FPGA board
module mips_dbg (input         clk, reset,
             output [31:0] PCF,
             input  [31:0] InstrF,
             output        MemWriteM,
             output [31:0] ALUOutM, WriteDataM,
             input  [31:0] ReadDataM,
             // debug
             input  [4:0]  dbg_ra,
             output [31:0] dbg_rd, InstrD,
             output [1:0]  ForwardAE, ForwardBE,
             output        ForwardAD, ForwardBD, StallD, FlushD, FlushE);
  wire [5:0] opD, functD;
  wire       EqualD, PCSrcD, BranchD, JumpD;
  wire       MemtoRegE, ALUSrcE, RegDstE, RegWriteE;
  wire [2:0] ALUControlE;
  wire       MemtoRegM, RegWriteM, MemtoRegW, RegWriteW;
  wire [4:0] rsD, rtD, rsE, rtE, WriteRegE, WriteRegM, WriteRegW;
  wire       StallF;

  controller c(clk, reset, opD, functD, EqualD, PCSrcD, BranchD, JumpD,
               FlushE, MemtoRegE, ALUSrcE, RegDstE, RegWriteE, ALUControlE,
               MemtoRegM, MemWriteM, RegWriteM, MemtoRegW, RegWriteW);

  datapath_dbg dp(clk, reset, StallF, PCF, InstrF,
              StallD, FlushD, PCSrcD, JumpD, ForwardAD, ForwardBD, opD, functD, EqualD, rsD, rtD,
              FlushE, ForwardAE, ForwardBE, ALUSrcE, RegDstE, ALUControlE, rsE, rtE, WriteRegE,
              ALUOutM, WriteDataM, ReadDataM, WriteRegM,
              MemtoRegW, RegWriteW, WriteRegW, dbg_ra, dbg_rd, InstrD);

  hazard h(rsD, rtD, rsE, rtE, WriteRegE, WriteRegM, WriteRegW,
           RegWriteE, RegWriteM, RegWriteW, MemtoRegE, MemtoRegM,
           BranchD, PCSrcD, JumpD,
           ForwardAE, ForwardBE, ForwardAD, ForwardBD, StallF, StallD, FlushE, FlushD);
endmodule
