// tb_decoders: main decoder (Table 7.5) and ALU decoder (Table 7.2)
`timescale 1ns/1ps
module tb_decoders;
  reg  [5:0] op, funct;
  wire       memtoreg, memwrite, branch, alusrc, regdst, regwrite, jump;
  wire [1:0] aluop;
  wire [2:0] alucontrol;
  integer errors = 0;
  maindec md(op, memtoreg, memwrite, branch, alusrc, regdst, regwrite, jump, aluop);
  aludec  ad(funct, aluop, alucontrol);
  // expected {RegWrite, RegDst, ALUSrc, Branch, MemWrite, MemtoReg, Jump, ALUControl}
  task t(input [5:0] o, input [5:0] fn, input [9:0] e, input [8*7:1] name);
    reg [9:0] got;
    begin
      op = o; funct = fn; #1;
      got = {regwrite, regdst, alusrc, branch, memwrite, memtoreg, jump, alucontrol};
      if (got !== e) begin errors = errors + 1; $display("FAIL %-6s got %b expected %b", name, got, e); end
      else $display("ok   %-6s RegWrite=%b RegDst=%b ALUSrc=%b Branch=%b MemWrite=%b MemtoReg=%b Jump=%b ALUControl=%b",
                    name, regwrite, regdst, alusrc, branch, memwrite, memtoreg, jump, alucontrol);
    end
  endtask
  initial begin
    //  op         funct       RW RD AS Br MW M2R J ALUC
    t(6'b000000, 6'b100000, 10'b1_1_0_0_0_0_0_010, "add");
    t(6'b000000, 6'b100010, 10'b1_1_0_0_0_0_0_110, "sub");
    t(6'b000000, 6'b100100, 10'b1_1_0_0_0_0_0_000, "and");
    t(6'b000000, 6'b100101, 10'b1_1_0_0_0_0_0_001, "or");
    t(6'b000000, 6'b101010, 10'b1_1_0_0_0_0_0_111, "slt");
    t(6'b100011, 6'b000000, 10'b1_0_1_0_0_1_0_010, "lw");
    t(6'b101011, 6'b000000, 10'b0_0_1_0_1_0_0_010, "sw");
    t(6'b000100, 6'b000000, 10'b0_0_0_1_0_0_0_110, "beq");
    t(6'b001000, 6'b100010, 10'b1_0_1_0_0_0_0_010, "addi");   // funct bits = immediate: must add
    t(6'b000010, 6'b000000, 10'b0_0_0_0_0_0_1_010, "j");
    t(6'b000000, 6'b000000, 10'b1_1_0_0_0_0_0_010, "nop");    // sll $0,$0,0: writes $0 only
    if (errors == 0) $display("PASS tb_decoders"); else $display("FAIL tb_decoders: %0d errors", errors);
    $finish;
  end
endmodule
