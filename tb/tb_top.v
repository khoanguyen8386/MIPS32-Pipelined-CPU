// tb_top: self-checking testbench for the pipelined MIPS processor
//   +dir=<folder>  folder made by rvgold.py (prog.hex, expected.tv, regs.tv)
//   +trace         print one line per clock cycle (pipeline contents)
//   Checks EVERY register write and EVERY store: value, order AND clock cycle.
`timescale 1ns/1ps
module tb_top;
  reg         clk, reset;
  wire [31:0] WriteData, DataAdr;
  wire        MemWrite;
  reg  [1023:0] dir;
  reg  [8*200:1] f;
  reg  [103:0] exp [0:1023];      // {type(4), cycle(32), a(32), b(32)}
  reg  [31:0]  expregs [0:31];
  integer cycle, nexp, k, errors, i, trace, idle, last;
  // coverage counters
  integer cFAE10, cFAE01, cFBE10, cFBE01, cFAD, cFBD, cStall, cFlush, cWr, cSt;
  // shadow pipeline: which instruction word is in E, M, W (for the trace only)
  reg [31:0] instrE, instrM, instrW;

  top dut(clk, reset, WriteData, DataAdr, MemWrite);

  initial begin
    if (!$value$plusargs("dir=%s", dir)) dir = "sim/mipstest";
    trace = $test$plusargs("trace");
    $sformat(f, "%0s/prog.hex", dir);    for (i = 0; i < 64; i = i + 1) dut.imem.RAM[i] = 32'h00000000;
    $readmemh(f, dut.imem.RAM);
    for (i = 0; i < 1024; i = i + 1) exp[i] = {104{1'b1}};
    $sformat(f, "%0s/expected.tv", dir); $readmemh(f, exp);
    $sformat(f, "%0s/regs.tv", dir);     $readmemh(f, expregs);
    nexp = 0; while (exp[nexp] !== {104{1'b1}}) nexp = nexp + 1;
    $sformat(f, "%0s/wave.vcd", dir); $dumpfile(f); $dumpvars(0, tb_top);
    {cFAE10, cFAE01, cFBE10, cFBE01, cFAD, cFBD, cStall, cFlush, cWr, cSt} = 0;
    k = 0; errors = 0; idle = 0; cycle = 1;
    reset = 1; #22; reset = 0;
  end

  always begin clk = 1; #5; clk = 0; #5; end
  always @(posedge clk) if (!reset) cycle <= cycle + 1;

  // shadow pipeline (mirrors flush/stall so the trace shows instruction words)
  always @(posedge clk) begin
    instrE <= (reset | dut.mips.h.FlushE) ? 32'b0 : dut.mips.dp.InstrD;
    instrM <= reset ? 32'b0 : instrE;
    instrW <= reset ? 32'b0 : instrM;
  end

  task expect_event(input [3:0] t, input [31:0] a, input [31:0] b);
    begin
      if (k >= nexp) begin
        errors = errors + 1;
        $display("ERROR cycle %0d: unexpected %s  %0d <- %h", cycle, t == 1 ? "write x" : "store @", a, b);
      end else if (exp[k] !== {t, cycle[31:0], a, b}) begin
        errors = errors + 1;
        $display("ERROR cycle %0d: got  %s %0d <- %h", cycle, t == 1 ? "x" : "M@", a, b);
        $display("                expected type %0d at cycle %0d: %0d <- %h",
                 exp[k][103:96], exp[k][95:64], exp[k][63:32], exp[k][31:0]);
      end
      k = k + 1; last = cycle;
    end
  endtask

  // monitor: sample at the falling edge (register file writes here)
  always @(negedge clk) if (!reset) begin
    if (trace)
      $display("c%3d PCF=%h InstrD=%h E=%h M=%h W=%h | FAE=%b FBE=%b FAD=%b FBD=%b StallF=%b FlushD=%b FlushE=%b | %s",
        cycle, dut.PCF, dut.mips.dp.InstrD, instrE, instrM, instrW,
        dut.mips.h.ForwardAE, dut.mips.h.ForwardBE, dut.mips.h.ForwardAD, dut.mips.h.ForwardBD,
        dut.mips.h.StallF, dut.mips.h.FlushD, dut.mips.h.FlushE,
        (dut.mips.RegWriteW && dut.mips.WriteRegW != 0) ? "WB" : (MemWrite ? "ST" : "  "));
    // coverage
    if (dut.mips.h.ForwardAE == 2'b10) cFAE10 = cFAE10 + 1;
    if (dut.mips.h.ForwardAE == 2'b01) cFAE01 = cFAE01 + 1;
    if (dut.mips.h.ForwardBE == 2'b10) cFBE10 = cFBE10 + 1;
    if (dut.mips.h.ForwardBE == 2'b01) cFBE01 = cFBE01 + 1;
    if (dut.mips.h.ForwardAD) cFAD = cFAD + 1;
    if (dut.mips.h.ForwardBD) cFBD = cFBD + 1;
    if (dut.mips.h.StallF)  cStall = cStall + 1;
    if (dut.mips.h.FlushD)  cFlush = cFlush + 1;
    // checks
    if (dut.mips.RegWriteW && dut.mips.WriteRegW != 0) begin
      cWr = cWr + 1; expect_event(1, dut.mips.WriteRegW, dut.mips.dp.ResultW);
    end
    if (MemWrite) begin
      cSt = cSt + 1; expect_event(2, DataAdr, WriteData);
    end
    if (k >= nexp) idle = idle + 1;
    if (idle == 12 || cycle > 20000) finish;
  end

  task finish;
    begin
      for (i = 1; i < 32; i = i + 1)
        if (dut.mips.dp.rf.regs[i] !== expregs[i]) begin
          errors = errors + 1;
          $display("ERROR final x%0d = %h, expected %h", i, dut.mips.dp.rf.regs[i], expregs[i]);
        end
      if (k < nexp) begin errors = errors + 1; $display("ERROR only %0d of %0d events seen", k, nexp); end
      $display("coverage: writes=%0d stores=%0d FwdAE(M)=%0d FwdAE(W)=%0d FwdBE(M)=%0d FwdBE(W)=%0d FwdAD=%0d FwdBD=%0d stalls=%0d flushes=%0d",
               cWr, cSt, cFAE10, cFAE01, cFBE10, cFBE01, cFAD, cFBD, cStall, cFlush);
      if (errors == 0) $display("PASS %0s : %0d events checked, last one in cycle %0d", dir, nexp, last);
      else             $display("FAIL %0s : %0d errors", dir, errors);
      $finish;
    end
  endtask
endmodule
