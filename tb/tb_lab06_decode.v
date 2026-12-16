// tb_lab06_decode: Lab 6 - Fetch + Decode. The register file is preloaded.
`timescale 1ns/1ps
module tb_lab06_decode;
  reg clk, reset;
  wire [31:0] PCF, InstrF, InstrD, PCPlus4D, RD1D, RD2D, SignImmD;
  wire [4:0]  rsD, rtD, rdD;
  reg  [151:0] exp [0:13];
  wire [151:0] got = {InstrD, RD1D, RD2D, SignImmD, 3'b0, rsD, 3'b0, rtD, 3'b0, rdD};
  integer cycle, errors, i;
  decode #("sim/lab06/prog.hex") dut(clk, reset, PCF, InstrF, InstrD, PCPlus4D, RD1D, RD2D, SignImmD, rsD, rtD, rdD);
  initial begin
    $readmemh("sim/lab06/expected.hex", exp);
    $dumpfile("sim/lab06/wave.vcd"); $dumpvars(0, tb_lab06_decode);
    // preload the register file ($1..$7), all other registers 0
    for (i = 0; i < 32; i = i + 1) dut.rf.regs[i] = 0;
    dut.rf.regs[1] = 5;  dut.rf.regs[2] = 12; dut.rf.regs[3] = 3;  dut.rf.regs[4] = 7;
    dut.rf.regs[5] = 11; dut.rf.regs[6] = -10; dut.rf.regs[7] = 32'h80;
    errors = 0; cycle = 1;
    reset = 1; #22 reset = 0;
  end
  always begin clk = 1; #5; clk = 0; #5; end
  always @(posedge clk) if (!reset) cycle <= cycle + 1;
  always @(negedge clk) if (!reset) begin
    if (cycle == 1) $display("cycle  InstrD    rs rt rd  RD1D      RD2D      SignImmD");
    $display("%4d   %h  %2d %2d %2d  %h  %h  %h  %s", cycle, InstrD, rsD, rtD, rdD, RD1D, RD2D, SignImmD,
             (got === exp[cycle-1]) ? "ok" : "MISMATCH");
    if (got !== exp[cycle-1]) errors = errors + 1;
    if (cycle == 14) begin
      if (errors == 0) $display("PASS tb_lab06_decode"); else $display("FAIL tb_lab06_decode: %0d errors", errors);
      $finish;
    end
  end
endmodule
