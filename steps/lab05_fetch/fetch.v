// fetch: Lab 5 - the Fetch stage of the pipelined MIPS processor
//   PC register, PC + 4 adder and instruction memory.
//   No branches and no stalls yet: the PC simply advances by 4 every cycle.
module fetch #(parameter MEMFILE = "memfile.dat")
              (input         clk, reset,
               output [31:0] PCF, InstrF, PCPlus4F);
  flopr #(32)    pcreg(clk, reset, PCPlus4F, PCF);      // PC register
  adder          pcadd(PCF, 32'd4, PCPlus4F);           // PC + 4
  imem #(MEMFILE) imem(PCF[7:2], InstrF);               // instruction memory (64 words)
endmodule
