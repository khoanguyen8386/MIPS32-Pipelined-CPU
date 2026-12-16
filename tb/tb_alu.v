// tb_alu: directed cases and 2000 random vectors against a reference model
`timescale 1ns/1ps
module tb_alu;
  reg  [31:0] a, b;
  reg  [2:0]  f;
  wire [31:0] y;
  wire        zero;
  reg  [31:0] e;
  integer errors = 0, n = 0, i;
  reg  [2:0] ops [0:6];
  alu dut(a, b, f, y, zero);
  function [31:0] model(input [31:0] a, b, input [2:0] f);
    case (f)
      3'b000: model = a & b;
      3'b001: model = a | b;
      3'b010: model = a + b;
      3'b100: model = a & ~b;
      3'b101: model = a | ~b;
      3'b110: model = a - b;
      3'b111: model = ($signed(a) < $signed(b)) ? 1 : 0;
      default: model = 32'bx;
    endcase
  endfunction
  task t(input [31:0] ta, tb, input [2:0] tf);
    begin
      a = ta; b = tb; f = tf; #1; e = model(ta, tb, tf); n = n + 1;
      if (y !== e || zero !== (e == 0)) begin errors = errors + 1;
        $display("FAIL f=%b a=%h b=%h y=%h expected %h", f, a, b, y, e); end
    end
  endtask
  initial begin
    ops[0] = 3'b000; ops[1] = 3'b001; ops[2] = 3'b010; ops[3] = 3'b100; ops[4] = 3'b101; ops[5] = 3'b110; ops[6] = 3'b111;
    t(32'd2, 32'd3, 3'b010);                 $display("add 2 + 3           = %0d", y);
    t(32'd5, 32'd5, 3'b110);                 $display("sub 5 - 5           = %0d  zero = %b", y, zero);
    t(32'hFFFF_FFF6, 32'd2, 3'b111);         $display("slt -10 < 2         = %0d", y);
    t(32'h7FFF_FFFF, 32'h8000_0000, 3'b111); $display("slt 0x7FFFFFFF < 0x80000000 = %0d  (overflow case)", y);
    t(32'h8000_0000, 32'h7FFF_FFFF, 3'b111); $display("slt 0x80000000 < 0x7FFFFFFF = %0d  (overflow case)", y);
    t(32'hF0F0_F0F0, 32'h0FF0_0FF0, 3'b000); $display("and                 = %h", y);
    t(32'hF0F0_F0F0, 32'h0FF0_0FF0, 3'b001); $display("or                  = %h", y);
    for (i = 0; i < 2000; i = i + 1)
      t($random, (i % 7 == 0) ? a : $random, ops[$unsigned($random) % 7]);
    $display("%0d vectors checked", n);
    if (errors == 0) $display("PASS tb_alu"); else $display("FAIL tb_alu: %0d errors", errors);
    $finish;
  end
endmodule
