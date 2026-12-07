//////////////////////////////////////////////////////////////
//Company:      hikvision
//Engineer:     yanruqi
// 
//Created Time: 2025/04/23 17:56
//File Name:    spad_coarse_dly.v
//Project Name: spad_core
//Target Devices: Ultrascale
//Tool Versions: Vivado 2021.2
//Descriprition: implement arbitrary integer clk input delay function
//               max i_dly_num = 127
//Additional Comments :
//      V0.5.0  2025/04/23 17:56 yanruqi
//              1. create file
////////////////////////////////////////////////////////////
module spad_coarse_dly
#(
parameter  P_DLY_DW = 7
)
(
  input  wire                                   clk             , 
  input  wire                                   rst             , 

  input  wire          [P_DLY_DW -1:0]          i_dly_num       , 
  input  wire                                   i_dly_src       , 
  output reg                                    o_sync_src = 'd0, 
  output reg                                    o_dly_dst  = 'd0 
);
//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//************************************ inst port ************************************//
wire              w_srl_cascade0 ;
wire              w_srl_dout0 ;

wire              w_srl_cascade1 ;
wire              w_srl_dout1 ;

wire              w_srl_cascade2 ;
wire              w_srl_dout2 ;

wire              w_srl_cascade3 ;
wire              w_srl_dout3 ;

wire              w_mux7_dout0 ;
wire              w_mux7_dout1 ;
wire              w_mux8_dout ;
//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

SRLC32E #(
   .INIT(32'h00000000) // Initial Value of Shift Register
) 
u000_SRLC32E
(
     .Q   ( w_srl_dout0              ),// SRL data output
     .Q31 ( w_srl_cascade0           ),// SRL cascade output pin
     .A   ( i_dly_num[P_DLY_DW -3:0] ),// 5-bit shift depth select input
     .CE  ( 'd1                      ),// Clock enable input
     .CLK ( clk                      ),// Clock input
     .D   ( i_dly_src                ) // SRL data input
);

SRLC32E #(
   .INIT(32'h00000000) // Initial Value of Shift Register
) 
u001_SRLC32E
(
     .Q   ( w_srl_dout1              ),// SRL data output
     .Q31 ( w_srl_cascade1           ),// SRL cascade output pin
     .A   ( i_dly_num[P_DLY_DW -3:0] ),// 5-bit shift depth select input
     .CE  ( 'd1                      ),// Clock enable input
     .CLK ( clk                      ),// Clock input
     .D   ( w_srl_cascade0           ) // SRL data input
);

SRLC32E #(
   .INIT(32'h00000000) // Initial Value of Shift Register
) 
u002_SRLC32E
(
     .Q   ( w_srl_dout2              ),// SRL data output
     .Q31 ( w_srl_cascade2           ),// SRL cascade output pin
     .A   ( i_dly_num[P_DLY_DW -3:0] ),// 5-bit shift depth select input
     .CE  ( 'd1                      ),// Clock enable input
     .CLK ( clk                      ),// Clock input
     .D   ( w_srl_cascade1           ) // SRL data input
);

SRLC32E #(
   .INIT(32'h00000000) // Initial Value of Shift Register
) 
u003_SRLC32E
(
     .Q   ( w_srl_dout3              ),// SRL data output
     .Q31 ( w_srl_cascade3           ),// SRL cascade output pin
     .A   ( i_dly_num[P_DLY_DW -3:0] ),// 5-bit shift depth select input
     .CE  ( 'd1                      ),// Clock enable input
     .CLK ( clk                      ),// Clock input
     .D   ( w_srl_cascade2           ) // SRL data input
);

MUXF7 
u004_muxf7
(
     .O  ( w_mux7_dout0  ),// Output of MUX to general routing
     .I0 ( w_srl_dout0  ),// Input (tie to LUT6 O6 pin)
     .I1 ( w_srl_dout1  ),// Input (tie to LUT6 O6 pin)
     .S  ( i_dly_num[5] ) // Input select to MUX
);

MUXF7 
u005_muxf7
(
     .O  ( w_mux7_dout1  ),// Output of MUX to general routing
     .I0 ( w_srl_dout2  ),// Input (tie to LUT6 O6 pin)
     .I1 ( w_srl_dout3  ),// Input (tie to LUT6 O6 pin)
     .S  ( i_dly_num[5] ) // Input select to MUX
);

MUXF8 
u006_muxf8
(
     .O  ( w_mux8_dout  ),// Output of MUX to general routing
     .I0 ( w_mux7_dout0 ),// Input (tie to LUT6 O6 pin)
     .I1 ( w_mux7_dout1 ),// Input (tie to LUT6 O6 pin)
     .S  ( i_dly_num[6] ) // Input select to MUX
);

always@(posedge clk) begin
  o_dly_dst  <= w_mux8_dout;
  o_sync_src <= i_dly_src;
end

endmodule

