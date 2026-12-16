// cpu_board: board-independent part of Lab 13 - the pipelined MIPS on an FPGA kit
//   clocking : run = 0 -> one CPU clock per press of the STEP button
//              run = 1 -> slow automatic clock (board clock / 2^(DIV+1))
//   display  : sel chooses the 32-bit value shown on the seven-segment digits
//     000 PCF   001 InstrD   010 ALUOutM   011 R[addr]   100 Mem[addr*4]
//     101 cycle counter   110 DataAdrM   111 WriteDataM
//   hazard   : hz = {ForwardAD|ForwardBD, ForwardBE, ForwardAE, FlushD, FlushE, StallD}
//   done     : set when the program writes 7 to address 84 (the textbook test)
module cpu_board #(parameter DIV = 24, parameter DB = 20, parameter MEMFILE = "mipstest.hex")
                 (input         clk,              // board clock
                  input         btn_reset, btn_step,
                  input         run,
                  input  [2:0]  sel,
                  input  [4:0]  addr,
                  output [31:0] value,            // value to display
                  output [7:0]  hz,               // hazard signals
                  output        memwrite_led, done_led, cpu_clk_led);
  wire        reset, step, cpu_clk;
  reg  [DIV:0] div = 0;
  wire [31:0] pc, instr, readdata, aluout, writedata, regval, memval, instrd;
  wire        memwrite;
  wire [1:0]  fae, fbe;
  wire        fad, fbd, stalld, flushd, flushe;
  reg  [31:0] cycles;
  reg         done;
  debounce #(DB) dbr (clk, btn_reset, reset);
  debounce #(DB) dbs (clk, btn_step,  step);
  always @(posedge clk) div <= div + 1'b1;
  assign cpu_clk = run ? div[DIV] : step;          // a generated clock (see the manual)
  mips_dbg cpu (cpu_clk, reset, pc, instr, memwrite, aluout, writedata, readdata,
                addr, regval, instrd, fae, fbe, fad, fbd, stalld, flushd, flushe);
  imem #(MEMFILE) imem (pc[7:2], instr);
  dmem_dbg dmem (cpu_clk, memwrite, aluout, writedata, readdata, {1'b0, addr}, memval);
  always @(posedge cpu_clk or posedge reset)
    if (reset) begin cycles <= 0; done <= 0; end
    else begin
      cycles <= cycles + 1;
      if (memwrite && aluout == 84 && writedata == 7) done <= 1;
    end
  reg [31:0] v;
  always @(*)
    case (sel)
      3'd0: v = pc;       3'd1: v = instrd;  3'd2: v = aluout;   3'd3: v = regval;
      3'd4: v = memval;   3'd5: v = cycles;  3'd6: v = aluout;   default: v = writedata;
    endcase
  assign value = v;
  assign hz = {fad | fbd, fbe, fae, flushd, flushe, stalld};
  assign memwrite_led = memwrite;  assign done_led = done;  assign cpu_clk_led = cpu_clk;
endmodule
