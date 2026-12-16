// maindec: main decoder (Harris & Harris, Table 7.5)
//   op      instr  RegWrite RegDst ALUSrc Branch MemWrite MemtoReg Jump ALUOp
//   000000  R-type    1       1      0      0      0        0      0    10
//   100011  lw        1       0      1      0      0        1      0    00
//   101011  sw        0       0      1      0      1        0      0    00
//   000100  beq       0       0      0      1      0        0      0    01
//   001000  addi      1       0      1      0      0        0      0    00
//   000010  j         0       0      0      0      0        0      1    00
//   (don't-cares of Table 7.5 are set to 0, so that a bubble decodes to all zeros)
module maindec (input  [5:0] op,
                output       memtoreg, memwrite,
                output       branch, alusrc,
                output       regdst, regwrite,
                output       jump,
                output [1:0] aluop);
  reg [8:0] controls;
  assign {regwrite, regdst, alusrc, branch, memwrite,
          memtoreg, jump, aluop} = controls;
  always @(*)
    case (op)
      6'b000000: controls = 9'b110000010; // R-type (also an all-zero bubble, see note)
      6'b100011: controls = 9'b101001000; // lw
      6'b101011: controls = 9'b001010000; // sw
      6'b000100: controls = 9'b000100001; // beq
      6'b001000: controls = 9'b101000000; // addi
      6'b000010: controls = 9'b000000100; // j
      default:   controls = 9'b000000000; // unsupported opcode: no operation
    endcase
endmodule
