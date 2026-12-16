// dmem: data memory (64 words, combinational read, synchronous write)
module dmem (input         clk, we,
             input  [31:0] a, wd,
             output [31:0] rd);
  reg [31:0] RAM [0:63];
  assign rd = RAM[a[7:2]];   // word aligned
  always @(posedge clk)
    if (we) RAM[a[7:2]] <= wd;
endmodule
