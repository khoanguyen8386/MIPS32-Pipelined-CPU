// tb_misc: signext, sl2, adder and eqcmp (branch target and branch decision)
`timescale 1ns/1ps
module tb_misc;
  reg  [15:0] imm;
  reg  [31:0] pcplus4, a, b;
  wire [31:0] se, sh, target;
  wire        eq;
  integer errors = 0;
  signext u1(imm, se);
  sl2     u2(se, sh);
  adder   u3(pcplus4, sh, target);
  eqcmp   u4(a, b, eq);
  task t(input [15:0] i, input [31:0] p, input [31:0] et, input [8*30:1] name);
    begin
      imm = i; pcplus4 = p; #1;
      if (target !== et) begin errors = errors + 1; $display("FAIL %0s: target=%h expected %h", name, target, et); end
      else $display("ok   %-26s SignImm=%h  PCBranch=%h", name, se, target);
    end
  endtask
  initial begin
    t(16'h000a, 32'h1c, 32'h44, "beq $5,$7,end   (0x18)");     // mipstest: target 0x44
    t(16'h0001, 32'h24, 32'h28, "beq $4,$0,around (0x20)");     // target 0x28
    t(16'hfffe, 32'h30, 32'h28, "backward offset -2");
    t(16'h8000, 32'h00020000, 32'h00000000, "most negative offset");
    a = 32'd11; b = 32'd3;  #1; $display("ok   eqcmp 11 == 3  -> %b", eq); if (eq !== 0) errors = errors + 1;
    a = 32'd7;  b = 32'd7;  #1; $display("ok   eqcmp  7 == 7  -> %b", eq); if (eq !== 1) errors = errors + 1;
    if (errors == 0) $display("PASS tb_misc"); else $display("FAIL tb_misc: %0d errors", errors);
    $finish;
  end
endmodule
