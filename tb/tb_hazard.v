// tb_hazard: directed tests of forwarding, stall and flush logic
`timescale 1ns/1ps
module tb_hazard;
  reg  [4:0] rsD, rtD, rsE, rtE, WriteRegE, WriteRegM, WriteRegW;
  reg        RegWriteE, RegWriteM, RegWriteW, MemtoRegE, MemtoRegM, BranchD, PCSrcD, JumpD;
  wire [1:0] FAE, FBE;
  wire       FAD, FBD, StallF, StallD, FlushE, FlushD;
  integer errors = 0;
  hazard dut(rsD, rtD, rsE, rtE, WriteRegE, WriteRegM, WriteRegW, RegWriteE, RegWriteM, RegWriteW,
             MemtoRegE, MemtoRegM, BranchD, PCSrcD, JumpD, FAE, FBE, FAD, FBD, StallF, StallD, FlushE, FlushD);
  // inputs: {rsD rtD rsE rtE WRE WRM WRW} {RWE RWM RWW M2RE M2RM BrD PCSrcD JumpD}
  // expected: {FAE FBE FAD FBD StallF StallD FlushE FlushD}
  task t(input [34:0] regs, input [7:0] ctl, input [9:0] e, input [8*32:1] name);
    begin
      {rsD, rtD, rsE, rtE, WriteRegE, WriteRegM, WriteRegW} = regs;
      {RegWriteE, RegWriteM, RegWriteW, MemtoRegE, MemtoRegM, BranchD, PCSrcD, JumpD} = ctl; #1;
      if ({FAE, FBE, FAD, FBD, StallF, StallD, FlushE, FlushD} !== e) begin
        errors = errors + 1;
        $display("FAIL %-30s FAE=%b FBE=%b FAD=%b FBD=%b StallF=%b StallD=%b FlushE=%b FlushD=%b", name, FAE, FBE, FAD, FBD, StallF, StallD, FlushE, FlushD);
      end else
        $display("ok   %-30s FAE=%b FBE=%b FAD=%b FBD=%b StallF=%b StallD=%b FlushE=%b FlushD=%b", name, FAE, FBE, FAD, FBD, StallF, StallD, FlushE, FlushD);
    end
  endtask
  initial begin
    //        rsD   rtD   rsE   rtE   WRE   WRM   WRW     RWE RWM RWW M2RE M2RM BrD PCS J      FAE  FBE  FAD FBD SF SD FE FD
    t({5'd1, 5'd2, 5'd3, 5'd4, 5'd5, 5'd6, 5'd7}, 8'b1_1_1_0_0_0_0_0, 10'b00_00_0_0_0_0_0_0, "no hazard");
    t({5'd1, 5'd2, 5'd6, 5'd4, 5'd5, 5'd6, 5'd7}, 8'b1_1_1_0_0_0_0_0, 10'b10_00_0_0_0_0_0_0, "rsE = WriteRegM: FAE = 10");
    t({5'd1, 5'd2, 5'd3, 5'd7, 5'd5, 5'd6, 5'd7}, 8'b1_1_1_0_0_0_0_0, 10'b00_01_0_0_0_0_0_0, "rtE = WriteRegW: FBE = 01");
    t({5'd1, 5'd2, 5'd6, 5'd6, 5'd5, 5'd6, 5'd6}, 8'b1_1_1_0_0_0_0_0, 10'b10_10_0_0_0_0_0_0, "M and W match: M has priority");
    t({5'd1, 5'd2, 5'd6, 5'd4, 5'd5, 5'd6, 5'd7}, 8'b1_0_1_0_0_0_0_0, 10'b00_00_0_0_0_0_0_0, "RegWriteM = 0: no forward");
    t({5'd0, 5'd0, 5'd0, 5'd0, 5'd5, 5'd0, 5'd0}, 8'b1_1_1_0_0_0_0_0, 10'b00_00_0_0_0_0_0_0, "$0 never forwarded");
    t({5'd9, 5'd2, 5'd3, 5'd9, 5'd9, 5'd6, 5'd7}, 8'b1_1_1_1_0_0_0_0, 10'b00_00_0_0_1_1_1_0, "lw in E, rsD = rtE: lwstall");
    t({5'd1, 5'd9, 5'd3, 5'd9, 5'd9, 5'd6, 5'd7}, 8'b1_1_1_1_0_0_0_0, 10'b00_00_0_0_1_1_1_0, "lw in E, rtD = rtE: lwstall");
    t({5'd9, 5'd2, 5'd3, 5'd9, 5'd9, 5'd6, 5'd7}, 8'b1_1_1_0_0_0_0_0, 10'b00_00_0_0_0_0_0_0, "R-type in E: no stall");
    t({5'd6, 5'd2, 5'd3, 5'd4, 5'd5, 5'd6, 5'd7}, 8'b1_1_1_0_0_1_0_0, 10'b00_00_1_0_0_0_0_0, "beq, rsD = WriteRegM: FAD");
    t({5'd1, 5'd6, 5'd3, 5'd4, 5'd5, 5'd6, 5'd7}, 8'b1_1_1_0_0_1_0_0, 10'b00_00_0_1_0_0_0_0, "beq, rtD = WriteRegM: FBD");
    t({5'd5, 5'd2, 5'd3, 5'd4, 5'd5, 5'd6, 5'd7}, 8'b1_1_1_0_0_1_0_0, 10'b00_00_0_0_1_1_1_0, "beq, ALU result in E: stall");
    t({5'd1, 5'd6, 5'd3, 5'd4, 5'd5, 5'd6, 5'd7}, 8'b1_1_1_0_1_1_0_0, 10'b00_00_0_1_1_1_1_0, "beq, lw result in M: stall");
    t({5'd5, 5'd2, 5'd3, 5'd4, 5'd5, 5'd6, 5'd7}, 8'b1_1_1_0_0_0_0_0, 10'b00_00_0_0_0_0_0_0, "no branch: no branch stall");
    t({5'd1, 5'd2, 5'd3, 5'd4, 5'd5, 5'd6, 5'd7}, 8'b1_1_1_0_0_1_1_0, 10'b00_00_0_0_0_0_0_1, "branch taken: FlushD");
    t({5'd1, 5'd2, 5'd3, 5'd4, 5'd5, 5'd6, 5'd7}, 8'b1_1_1_0_0_0_0_1, 10'b00_00_0_0_0_0_0_1, "jump: FlushD");
    if (errors == 0) $display("PASS tb_hazard"); else $display("FAIL tb_hazard: %0d errors", errors);
    $finish;
  end
endmodule
