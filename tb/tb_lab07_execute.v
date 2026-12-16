// tb_lab07_execute: Lab 7 - Fetch + Decode + Execute (control unit included).
//   The register file is preloaded; checks the ALU result, SrcB, WriteRegE and the
//   control signals in the Execute stage every cycle.
`timescale 1ns/1ps
module tb_lab07_execute;
  reg clk, reset;
  wire [31:0] PCF, InstrD, RD1E, RD2E, SignImmE, SrcBE, ALUOutE;
  wire [4:0]  WriteRegE;
  wire [2:0]  ALUControlE;
  wire        ALUSrcE, RegDstE, RegWriteE, MemtoRegE, MemWriteE;
  reg  [83:0] exp [0:13];
  wire [83:0] got = {ALUOutE, SrcBE, 3'b0, WriteRegE, 1'b0, ALUControlE,
                     3'b0, ALUSrcE, RegDstE, RegWriteE, MemtoRegE, MemWriteE};
  integer cycle, errors, i;
  execute #("sim/lab07/prog.hex") dut(clk, reset, PCF, InstrD, RD1E, RD2E, SignImmE, SrcBE, ALUOutE,
                                      WriteRegE, ALUControlE, ALUSrcE, RegDstE, RegWriteE, MemtoRegE, MemWriteE);
  initial begin
    $readmemh("sim/lab07/expected.hex", exp);
    $dumpfile("sim/lab07/wave.vcd"); $dumpvars(0, tb_lab07_execute);
    for (i = 0; i < 32; i = i + 1) dut.rf.regs[i] = 0;
    dut.rf.regs[1] = 5;  dut.rf.regs[2] = 12; dut.rf.regs[3] = 3;  dut.rf.regs[4] = 7;
    dut.rf.regs[5] = 11; dut.rf.regs[6] = -10; dut.rf.regs[7] = 32'h80;
    errors = 0; cycle = 1;
    reset = 1; #22 reset = 0;
  end
  always begin clk = 1; #5; clk = 0; #5; end
  always @(posedge clk) if (!reset) cycle <= cycle + 1;
  always @(negedge clk) if (!reset) begin
    if (cycle == 1) $display("cycle  ALUCtl ALUSrc RegDst RegWr MtoR MemWr  SrcAE     SrcBE     ALUOutE   WriteRegE");
    $display("%4d    %b     %b      %b      %b     %b    %b     %h  %h  %h  %2d  %s", cycle, ALUControlE, ALUSrcE, RegDstE,
             RegWriteE, MemtoRegE, MemWriteE, RD1E, SrcBE, ALUOutE, WriteRegE, (got === exp[cycle-1]) ? "ok" : "MISMATCH");
    if (got !== exp[cycle-1]) errors = errors + 1;
    if (cycle == 14) begin
      if (errors == 0) $display("PASS tb_lab07_execute"); else $display("FAIL tb_lab07_execute: %0d errors", errors);
      $finish;
    end
  end
endmodule
