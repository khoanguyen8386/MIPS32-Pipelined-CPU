// hazard: Lab 10 - hazard unit, part 2: forwarding + load-use stall
module hazard (input      [4:0] rsD, rtD, rsE, rtE, WriteRegM, WriteRegW,
               input            RegWriteM, RegWriteW, MemtoRegE,
               output reg [1:0] ForwardAE, ForwardBE,
               output           StallF, StallD, FlushE);
  wire lwstall;
  always @(*) begin
    if      ((rsE != 0) & (rsE == WriteRegM) & RegWriteM) ForwardAE = 2'b10;
    else if ((rsE != 0) & (rsE == WriteRegW) & RegWriteW) ForwardAE = 2'b01;
    else                                                  ForwardAE = 2'b00;
    if      ((rtE != 0) & (rtE == WriteRegM) & RegWriteM) ForwardBE = 2'b10;
    else if ((rtE != 0) & (rtE == WriteRegW) & RegWriteW) ForwardBE = 2'b01;
    else                                                  ForwardBE = 2'b00;
  end
  // NEW: load-use hazard -> stall Fetch and Decode, bubble into Execute
  assign lwstall = ((rsD == rtE) | (rtD == rtE)) & MemtoRegE;
  assign StallF  = lwstall;
  assign StallD  = lwstall;
  assign FlushE  = lwstall;
endmodule
