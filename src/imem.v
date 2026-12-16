// imem: instruction memory (64 words, combinational read)
module imem #(parameter MEMFILE = "memfile.dat")
             (input  [5:0]  a,
              output [31:0] rd);
  reg [31:0] RAM [0:63];
  integer i;
  initial begin
    for (i = 0; i < 64; i = i + 1) RAM[i] = 32'h00000000;   // nop (sll $0, $0, 0)
    $readmemh(MEMFILE, RAM);
  end
  assign rd = RAM[a];
endmodule
