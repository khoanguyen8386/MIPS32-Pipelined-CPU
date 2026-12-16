// hazard: Lab 9 - hazard unit, part 1: forwarding to the Execute stage only
module hazard (input      [4:0] rsE, rtE, WriteRegM, WriteRegW,
               input            RegWriteM, RegWriteW,
               output reg [1:0] ForwardAE, ForwardBE);
  always @(*) begin
    if      ((rsE != 0) & (rsE == WriteRegM) & RegWriteM) ForwardAE = 2'b10;
    else if ((rsE != 0) & (rsE == WriteRegW) & RegWriteW) ForwardAE = 2'b01;
    else                                                  ForwardAE = 2'b00;
    if      ((rtE != 0) & (rtE == WriteRegM) & RegWriteM) ForwardBE = 2'b10;
    else if ((rtE != 0) & (rtE == WriteRegW) & RegWriteW) ForwardBE = 2'b01;
    else                                                  ForwardBE = 2'b00;
  end
endmodule
