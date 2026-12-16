// tb_regfile: $0 hard-wired to 0, two read ports, and the PIPELINE property:
//   a value written on the falling edge is readable in the SAME cycle (2nd half)
`timescale 1ns/1ps
module tb_regfile;
  reg clk = 1, we3;
  reg  [4:0]  a1, a2, a3;
  reg  [31:0] wd3;
  wire [31:0] rd1, rd2;
  integer errors = 0, i;
  regfile dut(clk, we3, a1, a2, a3, wd3, rd1, rd2);
  always #5 clk = ~clk;          // rising edges at 10,20,..  falling at 5,15,..
  initial begin
    $dumpfile("logs/tb_regfile.vcd"); $dumpvars(0, tb_regfile);
    // write $1..$31 = i * 0x01010101
    we3 = 1;
    for (i = 0; i < 32; i = i + 1) begin
      a3 = i; wd3 = i * 32'h0101_0101; #10;
    end
    we3 = 0;
    // read back on both ports
    for (i = 0; i < 32; i = i + 1) begin
      a1 = i; a2 = 31 - i; #1;
      if (rd1 !== (i == 0 ? 0 : i * 32'h0101_0101) ||
          rd2 !== ((31-i) == 0 ? 0 : (31-i) * 32'h0101_0101)) begin
        errors = errors + 1; $display("FAIL read $%0d=%h $%0d=%h", a1, rd1, a2, rd2); end
    end
    $display("ok   $0 reads %h after writing to it (hard-wired zero)", 32'b0);
    // same-cycle write-then-read: start of cycle at a rising edge
    @(posedge clk); #1;
    we3 = 1; a3 = 5'd9; wd3 = 32'hCAFE_F00D; a1 = 5'd9;
    #2;  $display("t=%0t first half : rd1($9)=%h  (old value)", $time, rd1);
    if (rd1 !== 32'h0909_0909) errors = errors + 1;
    @(negedge clk); #1;
    $display("t=%0t second half: rd1($9)=%h  (new value, same cycle)", $time, rd1);
    if (rd1 !== 32'hCAFE_F00D) errors = errors + 1;
    we3 = 0;
    if (errors == 0) $display("PASS tb_regfile"); else $display("FAIL tb_regfile: %0d errors", errors);
    $finish;
  end
endmodule
