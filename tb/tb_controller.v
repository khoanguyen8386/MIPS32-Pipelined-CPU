// tb_controller: Lab 4 - the pipelined control unit
//   One instruction type enters Decode every cycle. The control signals must
//   appear in the Execute stage one cycle later, in Memory two cycles later and
//   in Writeback three cycles later. In cycle 6 FlushE is asserted: the
//   instruction entering Execute becomes a bubble (all control signals 0).
`timescale 1ns/1ps
module tb_controller;
  reg        clk, reset, FlushE, EqualD;
  reg  [5:0] opD, functD;
  wire       PCSrcD, BranchD, JumpD, MemtoRegE, ALUSrcE, RegDstE, RegWriteE;
  wire [2:0] ALUControlE;
  wire       MemtoRegM, MemWriteM, RegWriteM, MemtoRegW, RegWriteW;
  reg  [5:0] ops [0:8];
  reg  [5:0] fns [0:8];
  reg  [8*5:1] names [0:8];
  reg  [16:0] exp [0:8];
  integer c, errors;
  controller dut(clk, reset, opD, functD, EqualD, PCSrcD, BranchD, JumpD, FlushE,
                 MemtoRegE, ALUSrcE, RegDstE, RegWriteE, ALUControlE,
                 MemtoRegM, MemWriteM, RegWriteM, MemtoRegW, RegWriteW);
  wire [16:0] got = {RegWriteE, MemtoRegE, ALUSrcE, RegDstE, ALUControlE, RegWriteM, MemtoRegM, MemWriteM,
                     RegWriteW, MemtoRegW, BranchD, JumpD, PCSrcD, 2'b00};
  always #5 clk = ~clk;
  initial begin
    $dumpfile("sim/tb_controller.vcd"); $dumpvars(0, tb_controller);
    // instruction in Decode in cycle c
    ops[0] = 6'b100011; fns[0] = 0;          names[0] = "lw";
    ops[1] = 6'b000000; fns[1] = 6'b100010;  names[1] = "sub";
    ops[2] = 6'b101011; fns[2] = 0;          names[2] = "sw";
    ops[3] = 6'b001000; fns[3] = 0;          names[3] = "addi";
    ops[4] = 6'b000100; fns[4] = 0;          names[4] = "beq";
    ops[5] = 6'b000000; fns[5] = 6'b101010;  names[5] = "slt";   // FlushE = 1 in this cycle
    ops[6] = 6'b000010; fns[6] = 0;          names[6] = "j";
    ops[7] = 6'b000000; fns[7] = 0;          names[7] = "nop";
    ops[8] = 6'b000000; fns[8] = 0;          names[8] = "nop";
    // expected {RegWriteE MemtoRegE ALUSrcE RegDstE ALUControlE | RegWriteM MemtoRegM MemWriteM | RegWriteW MemtoRegW | BranchD JumpD PCSrcD 00}
    //  E stage holds the instruction of the previous cycle, M two cycles back, W three cycles back
    // expected: E holds the instruction of the previous cycle, M two cycles back, W three cycles back.
    // The Decode register contains 0 (nop = sll $0,$0,0, an R-type) before lw arrives.
    //          E: RegW MtoR ASrc RDst ALUCtl  M: RegW MtoR MemW  W: RegW MtoR  Br J PCSrc 00
    exp[0] = 17'b1001_010_000_00_000_00;  // E: nop     M: reset   W: reset   D: lw
    exp[1] = 17'b1110_010_100_00_000_00;  // E: lw      M: nop     W: reset   D: sub
    exp[2] = 17'b1001_110_110_10_000_00;  // E: sub     M: lw      W: nop     D: sw
    exp[3] = 17'b0010_010_100_11_000_00;  // E: sw      M: sub     W: lw      D: addi
    exp[4] = 17'b1010_010_001_10_101_00;  // E: addi    M: sw      W: sub     D: beq, EqualD = 1 -> PCSrcD = 1
    exp[5] = 17'b0000_110_100_00_000_00;  // E: beq     M: addi    W: sw      D: slt, FlushE = 1
    exp[6] = 17'b0000_000_000_10_010_00;  // E: bubble  M: beq     W: addi    D: j
    exp[7] = 17'b0000_010_000_00_000_00;  // E: j       M: bubble  W: beq     D: nop
    exp[8] = 17'b1001_010_000_00_000_00;  // E: nop     M: j       W: bubble  D: nop
    errors = 0; clk = 0; reset = 1; FlushE = 0; EqualD = 1; opD = 0; functD = 0;
    #12 reset = 0;
    @(posedge clk); #1;
    $display("cyc  D     | E: RegW MtoR ASrc RDst ALUCtl | M: RegW MtoR MemW | W: RegW MtoR | Br J PCSrc");
    for (c = 0; c < 9; c = c + 1) begin
      opD = ops[c]; functD = fns[c]; FlushE = (c == 5);
      @(negedge clk);
      $display("%2d   %-5s |      %b    %b    %b    %b   %b    |      %b    %b    %b   |      %b    %b   |  %b %b  %b    %s",
               c + 1, names[c], RegWriteE, MemtoRegE, ALUSrcE, RegDstE, ALUControlE, RegWriteM, MemtoRegM, MemWriteM,
               RegWriteW, MemtoRegW, BranchD, JumpD, PCSrcD, (got === exp[c]) ? "ok" : "MISMATCH");
      if (got !== exp[c]) errors = errors + 1;
      @(posedge clk); #1;
    end
    if (errors == 0) $display("PASS tb_controller"); else $display("FAIL tb_controller: %0d errors", errors);
    $finish;
  end
endmodule
