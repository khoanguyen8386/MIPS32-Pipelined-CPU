// mips: Lab 9 - controller + datapath + hazard unit (forwarding only)
module mips (input         clk, reset,
             output [31:0] PCF,
             input  [31:0] InstrF,
             output        MemWriteM,
             output [31:0] ALUOutM, WriteDataM,
             input  [31:0] ReadDataM);
  wire [5:0] opD, functD;
  wire       PCSrcD, BranchD, JumpD;
  wire       MemtoRegE, ALUSrcE, RegDstE, RegWriteE;
  wire [2:0] ALUControlE;
  wire       MemtoRegM, RegWriteM, MemtoRegW, RegWriteW;
  wire [4:0] rsE, rtE, WriteRegE, WriteRegM, WriteRegW;
  wire [1:0] ForwardAE, ForwardBE;

  controller c(clk, reset, opD, functD, 1'b0, PCSrcD, BranchD, JumpD,
               1'b0, MemtoRegE, ALUSrcE, RegDstE, RegWriteE, ALUControlE,
               MemtoRegM, MemWriteM, RegWriteM, MemtoRegW, RegWriteW);
  datapath dp(clk, reset, PCF, InstrF, opD, functD, ForwardAE, ForwardBE,
              ALUSrcE, RegDstE, ALUControlE, rsE, rtE, WriteRegE,
              ALUOutM, WriteDataM, ReadDataM, WriteRegM, MemtoRegW, RegWriteW, WriteRegW);
  hazard h(rsE, rtE, WriteRegM, WriteRegW, RegWriteM, RegWriteW, ForwardAE, ForwardBE);
endmodule
