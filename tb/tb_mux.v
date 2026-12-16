// tb_mux: all select values of mux2 and mux3
`timescale 1ns/1ps
module tb_mux;
  reg  [31:0] d0 = 32'h1111_1111, d1 = 32'h2222_2222, d2 = 32'h3333_3333;
  reg  [1:0]  s;
  wire [31:0] y2, y3;
  reg  [31:0] e3;
  integer errors = 0, i;
  mux2 #(32) m2(d0, d1, s[0], y2);
  mux3 #(32) m3(d0, d1, d2, s, y3);
  initial begin
    for (i = 0; i < 4; i = i + 1) begin
      s = i; #1;
      e3 = (s == 2'b00) ? d0 : (s == 2'b01) ? d1 : d2;
      $display("s=%b  mux3.y=%h (expected %h)   mux2(s=%b).y=%h", s, y3, e3, s[0], y2);
      if (y3 !== e3 || y2 !== (s[0] ? d1 : d0)) errors = errors + 1;
    end
    if (errors == 0) $display("PASS tb_mux"); else $display("FAIL tb_mux: %0d errors", errors);
    $finish;
  end
endmodule
