// tb_cpu_board: Lab 13 - simulation of the FPGA wrapper before programming the board.
//   The STEP button is pressed 26 times; after each press the testbench prints
//   what the board shows: PC (sel = 000), InstrD (sel = 001) and the hazard LEDs.
`timescale 1ns/1ps
module tb_cpu_board;
  reg         clk = 0, btn_reset = 1, btn_step = 0;
  reg  [2:0]  sel = 0;
  reg  [4:0]  addr = 0;
  wire [31:0] value;
  wire [7:0]  hz;
  wire        mw, done, cclk;
  integer     n, i;
  reg  [31:0] pc, ins;
  cpu_board #(.DIV(4), .DB(2), .MEMFILE("fpga/mipstest.hex")) dut(clk, btn_reset, btn_step, 1'b0, sel, addr,
                                                                  value, hz, mw, done, cclk);
  always #10 clk = ~clk;                         // 50 MHz board clock
  task press; begin btn_step = 1; repeat (12) @(posedge clk); btn_step = 0; repeat (12) @(posedge clk); end endtask
  initial begin
    $dumpfile("sim/tb_cpu_board.vcd"); $dumpvars(0, tb_cpu_board);
    repeat (12) @(posedge clk); btn_reset = 0; repeat (12) @(posedge clk);
    $display("step | PCF      InstrD   | StallD FlushE FlushD FwdAE FwdBE FwdD | MemWrite done");
    for (n = 1; n <= 26; n = n + 1) begin
      sel = 0; #1 pc = value; sel = 1; #1 ins = value;
      $display("%4d | %h %h |   %b      %b      %b     %b    %b    %b   |    %b      %b",
               n - 1, pc, ins, hz[0], hz[1], hz[2], hz[4:3], hz[6:5], hz[7], mw, done);
      press;
    end
    // read back registers and the data memory through the debug ports
    sel = 3; for (i = 2; i <= 7; i = i + 1) begin addr = i; #1 $display("R[%0d] = %h", i, value); end
    sel = 4; addr = 21; #1 $display("Mem[84] = %h   (addr = 21 words)", value);
    sel = 5; #1 $display("cycles = %0d, done = %b", value, done);
    if (done) $display("PASS tb_cpu_board"); else $display("FAIL tb_cpu_board");
    $finish;
  end
endmodule
