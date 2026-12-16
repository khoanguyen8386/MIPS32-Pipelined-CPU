// tb_lab: self-checking system testbench for Labs 8 - 11
//   +dir=<folder>  folder produced by mipsgold.py (prog.hex, expected.tv, regs.tv)
//   +trace         print one line per cycle
//   compile with -DLAB9, -DLAB10 or -DLAB11 to print the hazard signals of that lab
//   Every register write and every store is compared with the reference model:
//   value, order and clock cycle.
`timescale 1ns/1ps
module tb_lab;
  reg         clk, reset;
  wire [31:0] WriteData, DataAdr;
  wire        MemWrite;
  reg  [1023:0] dir;
  reg  [8*200:1] f;
  reg  [103:0] exp [0:1023];                // {type, cycle, a, b}
  reg  [31:0]  expregs [0:31];
  integer cycle, nexp, k, errors, i, trace, idle;
  reg  [31:0] instrE, instrM, instrW;        // shadow pipeline (for the trace only)
  wire        flushE;

  top dut(clk, reset, WriteData, DataAdr, MemWrite);
`ifdef LAB10
  assign flushE = dut.mips.h.FlushE;
`elsif LAB11
  assign flushE = dut.mips.h.FlushE;
`else
  assign flushE = 1'b0;
`endif

  initial begin
    if (!$value$plusargs("dir=%s", dir)) dir = "sim/nohazard";
    trace = $test$plusargs("trace");
    for (i = 0; i < 64; i = i + 1) dut.imem.RAM[i] = 32'h00000000;
    $sformat(f, "%0s/prog.hex", dir);    $readmemh(f, dut.imem.RAM);
    for (i = 0; i < 1024; i = i + 1) exp[i] = {104{1'b1}};
    $sformat(f, "%0s/expected.tv", dir); $readmemh(f, exp);
    $sformat(f, "%0s/regs.tv", dir);     $readmemh(f, expregs);
    nexp = 0; while (exp[nexp] !== {104{1'b1}}) nexp = nexp + 1;
    $sformat(f, "%0s/wave.vcd", dir); $dumpfile(f); $dumpvars(0, tb_lab);
    k = 0; errors = 0; idle = 0; cycle = 1;
    reset = 1; #22; reset = 0;
  end
  always begin clk = 1; #5; clk = 0; #5; end
  always @(posedge clk) if (!reset) cycle <= cycle + 1;
  always @(posedge clk) begin
    instrE <= (reset | flushE) ? 32'b0 : dut.mips.dp.InstrD;
    instrM <= reset ? 32'b0 : instrE;
    instrW <= reset ? 32'b0 : instrM;
  end

  task expect_event(input [3:0] t, input [31:0] a, input [31:0] b);
    begin
      if (k >= nexp) begin
        errors = errors + 1;
        $display("ERROR cycle %0d: unexpected %s %0d <- %h", cycle, t == 1 ? "write $" : "store @", a, b);
      end else if (exp[k] !== {t, cycle[31:0], a, b}) begin
        errors = errors + 1;
        $display("ERROR cycle %0d: got      %s %0d <- %h", cycle, t == 1 ? "$" : "M@", a, b);
        $display("        expected cycle %0d: %s %0d <- %h", exp[k][95:64], exp[k][103:96] == 1 ? "$" : "M@", exp[k][63:32], exp[k][31:0]);
      end
      k = k + 1;
    end
  endtask

  always @(negedge clk) if (!reset) begin
    if (trace) begin
      $write("c%3d PCF=%h D=%h E=%h M=%h W=%h", cycle, dut.PCF, dut.mips.dp.InstrD, instrE, instrM, instrW);
`ifdef LAB9
      $write(" | FAE=%b FBE=%b", dut.mips.h.ForwardAE, dut.mips.h.ForwardBE);
`elsif LAB10
      $write(" | FAE=%b FBE=%b Stall=%b FlushE=%b", dut.mips.h.ForwardAE, dut.mips.h.ForwardBE, dut.mips.h.StallD, dut.mips.h.FlushE);
`elsif LAB11
      $write(" | FAE=%b FBE=%b FAD=%b FBD=%b Stall=%b FlushD=%b FlushE=%b", dut.mips.h.ForwardAE, dut.mips.h.ForwardBE,
             dut.mips.h.ForwardAD, dut.mips.h.ForwardBD, dut.mips.h.StallD, dut.mips.h.FlushD, dut.mips.h.FlushE);
`endif
      if (dut.mips.RegWriteW && dut.mips.WriteRegW != 0) $write(" | $%0d <- %0d", dut.mips.WriteRegW, $signed(dut.mips.dp.ResultW));
      if (MemWrite) $write(" | Mem[%0d] <- %0d", DataAdr, $signed(WriteData));
      $write("\n");
    end
    if (dut.mips.RegWriteW && dut.mips.WriteRegW != 0) expect_event(1, dut.mips.WriteRegW, dut.mips.dp.ResultW);
    if (MemWrite) expect_event(2, DataAdr, WriteData);
    if (k >= nexp) idle = idle + 1;
    if (idle == 10 || cycle > 2000) finish;
  end

  task finish;
    begin
      for (i = 1; i < 32; i = i + 1)
        if (dut.mips.dp.rf.regs[i] !== expregs[i]) begin
          errors = errors + 1;
          $display("ERROR final $%0d = %h, expected %h", i, dut.mips.dp.rf.regs[i], expregs[i]);
        end
      if (k < nexp) begin errors = errors + 1; $display("ERROR only %0d of %0d events seen", k, nexp); end
      if (errors == 0) $display("PASS %0s : %0d writes/stores checked", dir, nexp);
      else             $display("FAIL %0s : %0d errors", dir, errors);
      $finish;
    end
  endtask
endmodule
