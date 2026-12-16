// hazard: hazard unit (Harris & Harris, Section 7.5.3, Fig. 7.58)
//   forwarding to Execute : ForwardAE, ForwardBE (10 = Memory, 01 = Writeback)
//   forwarding to Decode  : ForwardAD, ForwardBD (from Memory, for the branch comparator)
//   stalls                : lwstall, branchstall -> StallF, StallD, FlushE
//   flush of Decode       : FlushD = PCSrcD | JumpD (taken branch or jump in Decode)
module hazard (input      [4:0] rsD, rtD, rsE, rtE,
               input      [4:0] WriteRegE, WriteRegM, WriteRegW,
               input            RegWriteE, RegWriteM, RegWriteW,
               input            MemtoRegE, MemtoRegM,
               input            BranchD, PCSrcD, JumpD,
               output reg [1:0] ForwardAE, ForwardBE,
               output           ForwardAD, ForwardBD,
               output           StallF, StallD, FlushE, FlushD);
  wire lwstall, branchstall;

  // forwarding to the Execute stage
  always @(*) begin
    if      ((rsE != 0) & (rsE == WriteRegM) & RegWriteM) ForwardAE = 2'b10;
    else if ((rsE != 0) & (rsE == WriteRegW) & RegWriteW) ForwardAE = 2'b01;
    else                                                  ForwardAE = 2'b00;
    if      ((rtE != 0) & (rtE == WriteRegM) & RegWriteM) ForwardBE = 2'b10;
    else if ((rtE != 0) & (rtE == WriteRegW) & RegWriteW) ForwardBE = 2'b01;
    else                                                  ForwardBE = 2'b00;
  end

  // forwarding to the Decode stage (branch comparator)
  assign ForwardAD = (rsD != 0) & (rsD == WriteRegM) & RegWriteM;
  assign ForwardBD = (rtD != 0) & (rtD == WriteRegM) & RegWriteM;

  // stalls
  assign lwstall     = ((rsD == rtE) | (rtD == rtE)) & MemtoRegE;
  assign branchstall = BranchD & RegWriteE & ((WriteRegE == rsD) | (WriteRegE == rtD)) |
                       BranchD & MemtoRegM & ((WriteRegM == rsD) | (WriteRegM == rtD));
  assign StallF = lwstall | branchstall;
  assign StallD = lwstall | branchstall;
  assign FlushE = lwstall | branchstall;

  // flush of the instruction fetched after a taken branch or a jump
  assign FlushD = PCSrcD | JumpD;
endmodule
