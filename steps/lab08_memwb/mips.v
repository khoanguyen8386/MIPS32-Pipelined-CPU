// mips: Lab 8 - controller + datapath, no hazard unit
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
  wire [4:0] WriteRegW;

  controller c(clk, reset, opD, functD, 1'b0, PCSrcD, BranchD, JumpD,
               1'b0, MemtoRegE, ALUSrcE, RegDstE, RegWriteE, ALUControlE,
               MemtoRegM, MemWriteM, RegWriteM, MemtoRegW, RegWriteW);
  datapath dp(clk, reset, PCF, InstrF, opD, functD, ALUSrcE, RegDstE, ALUControlE,
              ALUOutM, WriteDataM, ReadDataM, MemtoRegW, RegWriteW, WriteRegW);
endmodule
