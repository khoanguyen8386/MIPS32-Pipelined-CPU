// controller: pipelined control unit
//   Decode   : main decoder and ALU decoder; PCSrcD = BranchD & EqualD
//   Execute  : floprc control register (cleared by FlushE -> bubble)
//   Memory   : flopr control register
//   Writeback: flopr control register
module controller (input        clk, reset,
                   input  [5:0] opD, functD,
                   input        EqualD,
                   output       PCSrcD, BranchD, JumpD,
                   input        FlushE,
                   output       MemtoRegE, ALUSrcE, RegDstE, RegWriteE,
                   output [2:0] ALUControlE,
                   output       MemtoRegM, MemWriteM, RegWriteM,
                   output       MemtoRegW, RegWriteW);
  wire [1:0] ALUOpD;
  wire       MemtoRegD, MemWriteD, ALUSrcD, RegDstD, RegWriteD;
  wire [2:0] ALUControlD;
  wire       MemWriteE;

  // Decode stage
  maindec md(opD, MemtoRegD, MemWriteD, BranchD, ALUSrcD, RegDstD, RegWriteD, JumpD, ALUOpD);
  aludec  ad(functD, ALUOpD, ALUControlD);
  assign PCSrcD = BranchD & EqualD;

  // Execute stage control register
  floprc #(8) regE(clk, reset, FlushE,
                   {MemtoRegD, MemWriteD, ALUSrcD, RegDstD, RegWriteD, ALUControlD},
                   {MemtoRegE, MemWriteE, ALUSrcE, RegDstE, RegWriteE, ALUControlE});
  // Memory stage control register
  flopr #(3) regM(clk, reset,
                  {MemtoRegE, MemWriteE, RegWriteE},
                  {MemtoRegM, MemWriteM, RegWriteM});
  // Writeback stage control register
  flopr #(2) regW(clk, reset,
                  {MemtoRegM, RegWriteM},
                  {MemtoRegW, RegWriteW});
endmodule
