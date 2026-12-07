module carry_tdc
#(
  parameter          P_DLY_DW = 7 
)
(
  input  wire                                   clk             , 
  input  wire                                   rst             , 

  input  wire          [P_DLY_DW -1:0]          i_dly_num       , 
  input  wire                                   i_dly_src       , 
  output wire                                    o_sync_src , 
  output wire                                    o_dly_dst   
);

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
reg           [P_DLY_DW -1:0]          r_dly_num_d1 = 'd0 ; 
reg                                    r_dly_src_d1 = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
wire                          w_lut60_dout ; 
wire                          w_carry_dly0 ; 
wire          [3 :0]          w_carry0_cin ; 
wire          [3 :0]          w_carry0_sel ; 
wire          [3 :0]          w_carry0_co ; 

wire                          w_lut61_dout ; 
wire                          w_carry_dly1 ; 
wire          [3 :0]          w_carry1_cin ; 
wire          [3 :0]          w_carry1_sel ; 
wire          [3 :0]          w_carry1_co ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//##[P_DLY_DW]
always@(posedge clk) begin
  r_dly_num_d1 <= i_dly_num;
end

//##[1]
always@(posedge clk) begin
  r_dly_src_d1 <= i_dly_src;
end

assign w_lut60_dout = |r_dly_num_d1[4:0];

//##[4]
assign w_carry0_cin = {r_dly_src_d1,r_dly_src_d1,r_dly_src_d1,r_dly_src_d1};
assign w_carry0_sel = {w_lut60_dout,w_lut60_dout,w_lut60_dout,w_lut60_dout};

CARRY4
CARRY4_inst1
(
     .CO     ( w_carry0_co  ),// 4-bit carry out
     .O      (              ),// 4-bit carry chain XOR data out

     .CI     ( 'd0          ),// 1-bit carry cascade input
     .CYINIT ( 'd0          ),// 1-bit carry initialization
     .DI     ( w_carry0_sel ),// 4-bit carry-MUX data in
     .S      ( w_carry0_cin ) // 4-bit carry-MUX select input
);

//##[1]
assign w_carry_dly0 = w_carry0_co[3];

//##[1]
assign w_lut61_dout = &r_dly_num_d1[4:0];

//##[4]
assign w_carry1_cin = {w_carry_dly0,w_carry_dly0,w_carry_dly0,w_carry_dly0};
assign w_carry1_sel = {w_lut61_dout,w_lut61_dout,w_lut61_dout,w_lut61_dout};

CARRY4
CARRY4_inst2
(
     .CO     ( w_carry1_co  ),// 4-bit carry out
     .O      (              ),// 4-bit carry chain XOR data out

     .CI     ( 'd0          ),// 1-bit carry cascade input
     .CYINIT ( 'd0          ),// 1-bit carry initialization
     .DI     ( w_carry1_sel ),// 4-bit carry-MUX data in
     .S      ( w_carry1_cin ) // 4-bit carry-MUX select input
);


assign o_dly_dst = w_carry1_co[3];

endmodule
