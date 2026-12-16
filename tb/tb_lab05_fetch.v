// tb_lab05_fetch: Lab 5 - Fetch stage. Prints and checks PCF, InstrF, PCPlus4F every cycle.
`timescale 1ns/1ps
module tb_lab05_fetch;
  reg clk, reset;
  wire [31:0] PCF, InstrF, PCPlus4F;
  reg  [95:0] exp [0:13];
  integer cycle, errors;
  fetch #("sim/lab05/prog.hex") dut(clk, reset, PCF, InstrF, PCPlus4F);
  initial begin
    $readmemh("sim/lab05/expected.hex", exp);
    $dumpfile("sim/lab05/wave.vcd"); $dumpvars(0, tb_lab05_fetch);
    errors = 0; cycle = 1;
    reset = 1; #22 reset = 0;
  end
  always begin clk = 1; #5; clk = 0; #5; end
  always @(posedge clk) if (!reset) cycle <= cycle + 1;
  always @(negedge clk) if (!reset) begin
    if (cycle == 1) $display("cycle  PCF       InstrF    PCPlus4F");
    $display("%4d   %h  %h  %h  %s", cycle, PCF, InstrF, PCPlus4F,
             ({PCF, InstrF, PCPlus4F} === exp[cycle-1]) ? "ok" : "MISMATCH");
    if ({PCF, InstrF, PCPlus4F} !== exp[cycle-1]) errors = errors + 1;
    if (cycle == 14) begin
      if (errors == 0) $display("PASS tb_lab05_fetch"); else $display("FAIL tb_lab05_fetch: %0d errors", errors);
      $finish;
    end
  end
endmodule
