module cbb_multi_ram
#(
  parameter          P_CHANNEL_NUM  = 1, 
  parameter          P_DATA_DW      = 1, 
  parameter          P_BRAM_ADDR_DW = 5 
)
(
  input  wire                                         clk               , 
  input  wire                                         rst               , 
  input  wire                                         i_channel_we1     , 
  input  wire                                         i_channel_rd1     , 
  input  wire          [P_DATA_DW      -1:0]          i_channel_din1    , 
  input  wire          [P_BRAM_ADDR_DW -1:0]          i_channel_addr1   , 
  output wire                                         o_dx1         ,
  output wire                                         o_dx2         ,
  output wire                                         o_dy1         ,
  output wire                                         o_dy2         ,

  input  wire                                         i_channel_we2     , 
  input  wire                                         i_channel_rd2     , 
  input  wire          [P_DATA_DW      -1:0]          i_channel_din2    , 
  input  wire          [P_BRAM_ADDR_DW -1:0]          i_channel_addr2   , 

  output wire          [P_DATA_DW      -1:0]          o_channel_dout1   , 
  output wire          [P_DATA_DW      -1:0]          o_channel_dout2   , 
  output wire                                         o_bv_vld           
);

//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam     LP_IBC_STATE       = 8                  ;
localparam     LP_IBCFALLB_STATE  = 9                  ;

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                     r_fallback_en         = 'd0 ;

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//*********************************** inst port ***********************************//
wire w_con;

//*********************************** inst port ***********************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//   LUT6_2 #(
//      .INIT(64'hffffffff_00000000) // Specify LUT Contents
//   )
//   ram
//   (
//      .O6(w_carry_sel), // 1-bit LUT6 output
//      .O5(ram_dout), // 1-bit lower LUT5 output
//      .I0(w_ram_addr[0]), // 1-bit LUT input
//      .I1(w_ram_addr[1]), // 1-bit LUT input
//      .I2(w_ram_addr[2]), // 1-bit LUT input
//      .I3(w_ram_addr[3]), // 1-bit LUT input
//      .I4(w_ram_addr[4]), // 1-bit LUT input
//      .I5(w_ram_addr[5])  // 1-bit LUT input (fast MUX select only available to O6 output)
//   );

//   CFGLUT5 #(
//      .INIT(32'hffffffff),    // Initial logic function
//      .IS_CLK_INVERTED(1'b0)  // Optional inversion for CLK
//   )
//   CFGLUT5_inst (
//      .CDO(CDO), // 1-bit output: Reconfiguration cascade
//      .O5(O5),   // 1-bit output: 4-LUT
//      .O6(O6),   // 1-bit output: 5-LUT
//      .CDI(CDI), // 1-bit input: Reconfiguration data
//      .CE('d0),   // 1-bit input: Reconfiguration enable
//      .CLK(clk), // 1-bit input: Clock
//      // LUT Inputs inputs: Logic inputs
//      .I0(w_ram_addr[0]),
//      .I1(w_ram_addr[1]),
//      .I2(w_ram_addr[2]),
//      .I3(w_ram_addr[3]),
//      .I4(w_ram_addr[4]) 
//   );

   CFGLUT5 #(
      .INIT(32'hffffffff),    // Initial logic function
      .IS_CLK_INVERTED(1'b0)  // Optional inversion for CLK
   )
   CFGLUT5_inst1 (
      .CDO(w_con), // 1-bit output: Reconfiguration cascade
      .O5(o_dx1),   // 1-bit output: 4-LUT
      .O6(o_dx2),   // 1-bit output: 5-LUT
      .CDI(i_channel_din1), // 1-bit input: Reconfiguration data
      .CE(i_channel_we1),   // 1-bit input: Reconfiguration enable
      .CLK(clk), // 1-bit input: Clock
      // LUT Inputs inputs: Logic inputs
      .I0(i_channel_addr1[0]),
      .I1(i_channel_addr1[1]),
      .I2(i_channel_addr1[2]),
      .I3(i_channel_addr1[3]),
      .I4(i_channel_addr1[4]) 
   );



   CFGLUT5 #(
      .INIT(32'hffffffff),    // Initial logic function
      .IS_CLK_INVERTED(1'b0)  // Optional inversion for CLK
   )
   CFGLUT5_inst2 (
      .CDO(o_channel_dout1), // 1-bit output: Reconfiguration cascade
      .O5(o_dy1),   // 1-bit output: 4-LUT
      .O6(o_dy2),   // 1-bit output: 5-LUT
      .CDI(w_con), // 1-bit input: Reconfiguration data
      .CE(i_channel_we1),   // 1-bit input: Reconfiguration enable
      .CLK(clk), // 1-bit input: Clock
      // LUT Inputs inputs: Logic inputs
      .I0(i_channel_addr1[0]),
      .I1(i_channel_addr1[1]),
      .I2(i_channel_addr1[2]),
      .I3(i_channel_addr1[3]),
      .I4(i_channel_addr1[4]) 
   );


endmodule
