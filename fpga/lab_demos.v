// lab_demos: board-independent FPGA exercises of Labs 0-4 (pipelined MIPS lab manual)
//   common I/O of both kits: 10 switches, 10 LEDs, 4 hex digits (16 bits),
//   btn_reset, btn_step (already debounced by the board top)
//   choose the exercise with the parameter LAB of the board top
module lab_demos #(parameter LAB = 0)
                 (input         clk,                 // board clock (not used by every lab)
                  input         btn_reset, btn_step,
                  input  [9:0]  sw,
                  output [9:0]  led,
                  output [15:0] hex);
  generate
    if (LAB == 0) begin : lab0                        // tool flow: switches -> LEDs and digits
      assign led = sw;
      assign hex = {6'b0, sw};
    end
    else if (LAB == 1) begin : lab1                   // flopenrc, WIDTH = 8, clock = STEP button
      wire [7:0] q;                                   // sw[7:0] = d, sw[8] = en, sw[9] = clear
      flopenrc #(8) r (btn_step, btn_reset, sw[8], sw[9], sw[7:0], q);
      assign led = {sw[9], sw[8], q};
      assign hex = {8'b0, q};
    end
    else if (LAB == 2) begin : lab2                   // mux3 + adder + eqcmp on 4-bit values
      wire [31:0] a = {28'b0, sw[3:0]}, b = {28'b0, sw[7:4]}, s, y;
      wire        eq;
      adder add (a, b, s);
      mux3 #(32) m (a, b, s, sw[9:8], y);             // sel 00 a, 01 b, 10 a + b
      eqcmp cmp (a, b, eq);
      assign led = {eq, 4'b0, y[4:0]};
      assign hex = {sw[7:4], sw[3:0], y[7:0]};
    end
    else if (LAB == 3) begin : lab3                   // ALU with 4-bit signed operands
      reg  [2:0]  ctl;
      wire [31:0] a = {{28{sw[3]}}, sw[3:0]};
      wire [31:0] b = {{28{sw[7]}}, sw[7:4]};
      wire [31:0] y;
      wire        zero;
      always @(*)
        case (sw[9:8])
          2'b00: ctl = 3'b010;                        // add
          2'b01: ctl = 3'b110;                        // sub
          2'b10: ctl = 3'b000;                        // and
          default: ctl = 3'b111;                      // slt
        endcase
      alu u (a, b, ctl, y, zero);
      assign led = {zero, 5'b0, y[3:0]};
      assign hex = y[15:0];
    end
    else begin : lab4                                 // control unit decoders: instruction chosen by sw[3:0]
      reg  [5:0] op, funct;
      wire       memtoreg, memwrite, branch, alusrc, regdst, regwrite, jump;
      wire [1:0] aluop;
      wire [2:0] alucontrol;
      always @(*) begin
        funct = 6'b000000;
        case (sw[3:0])
          4'd0: begin op = 6'b000000; funct = 6'b100000; end   // add
          4'd1: begin op = 6'b000000; funct = 6'b100010; end   // sub
          4'd2: begin op = 6'b000000; funct = 6'b100100; end   // and
          4'd3: begin op = 6'b000000; funct = 6'b100101; end   // or
          4'd4: begin op = 6'b000000; funct = 6'b101010; end   // slt
          4'd5: op = 6'b100011;                                // lw
          4'd6: op = 6'b101011;                                // sw
          4'd7: op = 6'b000100;                                // beq
          4'd8: op = 6'b001000;                                // addi
          default: op = 6'b000010;                             // j
        endcase
      end
      maindec md (op, memtoreg, memwrite, branch, alusrc, regdst, regwrite, jump, aluop);
      aludec  ad (funct, aluop, alucontrol);
      assign led = {regwrite, regdst, alusrc, branch, memwrite, memtoreg, jump, alucontrol};
      assign hex = {sw[3:0], 2'b00, aluop, 1'b0, alucontrol, 4'b0};
    end
  endgenerate
endmodule
