// dmem_dbg: data memory with a debug read port (word address) for the FPGA display
module dmem_dbg (input         clk, we,
                 input  [31:0] a, wd,
                 output [31:0] rd,
                 input  [5:0]  dbg_wa,          // debug word address
                 output [31:0] dbg_rd);
  (* ramstyle = "logic" *) reg [31:0] RAM [0:63];
  integer i;
  initial for (i = 0; i < 64; i = i + 1) RAM[i] = 32'b0;
  assign rd     = RAM[a[7:2]];
  assign dbg_rd = RAM[dbg_wa];
  always @(posedge clk)
    if (we) RAM[a[7:2]] <= wd;
endmodule
