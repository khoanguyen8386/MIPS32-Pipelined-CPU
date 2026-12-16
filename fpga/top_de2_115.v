`timescale 1ns/1ps
// ============================================================================
//  DSD Lab 7 - 5-Stage Pipelined MIPS Top-Level for Terasic DE2-115
//  Device : Intel Cyclone IV E EP4CE115F29C7 (50 MHz)
//  Controls:
//    KEY[0] = reset (active low)   KEY[1] = single-step (active low)
//    SW[9]  = run (1 = auto ~1.5 Hz, 0 = step)
//    SW[7:5]= display select (0:PCF, 1:InstrD, 2:ALUOutM, 3:R[addr],
//                             4:Mem[addr*4], 5:cycles, 6:DataAdrM, 7:WriteDataM)
//    SW[4:0]= register / word memory address
//  Displays:
//    HEX7..HEX0 = full 32-bit selected value (8 hex digits)
//    LEDR[2:0]  = {FlushD, FlushE, StallD}   LEDR[3] = ForwardAD|ForwardBD
//    LEDR[5:4]  = ForwardAE                  LEDR[7:6] = ForwardBE
//    LEDR[15]   = cpu_clk   LEDR[16] = MemWrite   LEDR[17] = done (Mem[84]=7)
//    LEDG[2:0]  = SW[7:5] (sel)   LEDG[7] = cpu_clk   LEDG[8] = done
// ============================================================================
module top_de2_115 (input         CLOCK_50,
                    input  [3:0]  KEY,
                    input  [17:0] SW,
                    output [17:0] LEDR,
                    output [8:0]  LEDG,
                    output [6:0]  HEX0, HEX1, HEX2, HEX3,
                    output [6:0]  HEX4, HEX5, HEX6, HEX7);
  wire [31:0] value;
  wire [7:0]  hz;    // {ForwardAD|ForwardBD, ForwardBE[1:0], ForwardAE[1:0], FlushD, FlushE, StallD}
  wire        mw, done, cclk;

  cpu_board #(.DIV(23), .DB(19), .MEMFILE("mipstest.hex")) board (
    .clk(CLOCK_50), .btn_reset(~KEY[0]), .btn_step(~KEY[1]),
    .run(SW[9]), .sel(SW[7:5]), .addr(SW[4:0]),
    .value(value), .hz(hz),
    .memwrite_led(mw), .done_led(done), .cpu_clk_led(cclk)
  );

  hex7seg h0 (value[3:0],   HEX0);
  hex7seg h1 (value[7:4],   HEX1);
  hex7seg h2 (value[11:8],  HEX2);
  hex7seg h3 (value[15:12], HEX3);
  hex7seg h4 (value[19:16], HEX4);
  hex7seg h5 (value[23:20], HEX5);
  hex7seg h6 (value[27:24], HEX6);
  hex7seg h7 (value[31:28], HEX7);

  assign LEDR = {done, mw, cclk, 7'b0, hz[6:5], hz[4:3], hz[7], hz[2:0]};
  assign LEDG = {done, cclk, 4'b0, SW[7:5]};
endmodule
