// testbench: textbook test (Harris & Harris, HDL Example 7.12)
//   success if 7 is written to address 84
`timescale 1ns/1ps
module testbench;
  reg         clk, reset;
  wire [31:0] writedata, dataadr;
  wire        memwrite;
  integer     cycle;

  top dut(clk, reset, writedata, dataadr, memwrite);

  initial begin
    cycle = 0;
    reset = 1; #22; reset = 0;
  end
  always begin clk = 1; #5; clk = 0; #5; end
  always @(posedge clk) if (!reset) cycle = cycle + 1;

  always @(negedge clk)
    if (memwrite) begin
      if (dataadr === 84 && writedata === 7) begin
        $display("Simulation succeeded (cycle %0d)", cycle);
        $finish;
      end else if (dataadr !== 80) begin
        $display("Simulation failed: wrote %0d to address %0d", writedata, dataadr);
        $finish;
      end
    end
  initial begin #2000; $display("TIMEOUT"); $finish; end
endmodule
