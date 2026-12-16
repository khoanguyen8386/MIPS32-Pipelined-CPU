// top: pipelined MIPS processor with instruction and data memories
module top #(parameter MEMFILE = "memfile.dat")
            (input         clk, reset,
             output [31:0] WriteDataM, DataAdrM,
             output        MemWriteM);
  wire [31:0] PCF, InstrF, ReadDataM;
  mips mips(clk, reset, PCF, InstrF, MemWriteM, DataAdrM, WriteDataM, ReadDataM);
  imem #(MEMFILE) imem(PCF[7:2], InstrF);
  dmem dmem(clk, MemWriteM, DataAdrM, WriteDataM, ReadDataM);
endmodule
