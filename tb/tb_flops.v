// tb_flops: self-checking test of flopr, flopenr, floprc and flopenrc
`timescale 1ns/1ps
module tb_flops;
  reg clk = 0, reset, en, clear;
  reg  [7:0] d;
  wire [7:0] q_r, q_en, q_rc, q_enc;
  integer errors = 0;
  flopr    #(8) u1(clk, reset, d, q_r);
  flopenr  #(8) u2(clk, reset, en, d, q_en);
  floprc   #(8) u3(clk, reset, clear, d, q_rc);
  flopenrc #(8) u4(clk, reset, en, clear, d, q_enc);
  always #5 clk = ~clk;
  task check(input [7:0] er, een, erc, eenc, input [127:0] msg);
    begin
      if ({q_r, q_en, q_rc, q_enc} !== {er, een, erc, eenc}) begin
        errors = errors + 1;
        $display("FAIL %0s: r=%h en=%h rc=%h enrc=%h  expected %h %h %h %h", msg, q_r, q_en, q_rc, q_enc, er, een, erc, eenc);
      end else
        $display("ok   %0s: r=%h en=%h rc=%h enrc=%h", msg, q_r, q_en, q_rc, q_enc);
    end
  endtask
  initial begin
    $dumpfile("logs/tb_flops.vcd"); $dumpvars(0, tb_flops);
    reset = 1; en = 1; clear = 0; d = 8'hAA; #12;
    check(0, 0, 0, 0, "reset    ");
    reset = 0; @(negedge clk);                       // load AA
    check(8'hAA, 8'hAA, 8'hAA, 8'hAA, "load     ");
    d = 8'h55; en = 0; @(negedge clk);               // en = 0: hold (stall)
    check(8'h55, 8'hAA, 8'h55, 8'hAA, "stall    ");
    en = 1; clear = 1; d = 8'h77; @(negedge clk);    // clear: zero (flush)
    check(8'h77, 8'h77, 8'h00, 8'h00, "flush    ");
    en = 1; clear = 0; d = 8'h3C; @(negedge clk);
    check(8'h3C, 8'h3C, 8'h3C, 8'h3C, "load     ");
    en = 0; clear = 1; d = 8'h99; @(negedge clk);    // stalled: clear is ignored
    check(8'h99, 8'h3C, 8'h00, 8'h3C, "stall+clr");
    clear = 0; en = 1; #1 reset = 1; #1;             // asynchronous reset
    check(0, 0, 0, 0, "async rst");
    if (errors == 0) $display("PASS tb_flops"); else $display("FAIL tb_flops: %0d errors", errors);
    $finish;
  end
endmodule
