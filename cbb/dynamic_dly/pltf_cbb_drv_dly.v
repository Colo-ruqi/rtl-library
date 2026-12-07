//////////////////////////////////////////////////////////////
//Copyright(C)[2025][HIKVISION]
//Company:      hikvision
//Engineer:     yanruqi
//Created Time: 2025/05/30 18:43
//Design Name: pltf_cbb_drv_dly.v
//Module Name: 
//Target Devices: Ultrascale
//Tool Versions: Vivado 2021.2
//Descriprition:
//  
//Additional Comments :
//      V0.5.0  2025/05/30 18:43 yanruqi
//              1. create file
////////////////////////////////////////////////////////////
module pltf_cbb_drv_dly
#(
  parameter          P_FINE_EN  = 1  , //1:enable  fine dly function
                                       //0:disable fine dly function
  parameter          P_CLK_FREQ = 200, // IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0, 390-410).
  parameter          P_DLY_DW   = 7   
)
(
  input  wire                                   clk                       , 
  input  wire                                   rst                       , 

  input  wire                                   i_dly_load                , 
  input  wire          [P_DLY_DW -1:0]          i_coarse_dly              , //only support 7 bit:0~127,unit:a clk
  input  wire          [P_DLY_DW -1:0]          i_fine_dly                , //only support 7 bit:0~93 ,unit:78ps
  input  wire                                   i_dly_src                 , 
  output wire                                   o_sync_src                , 
  output wire                                   o_dly_dst                 , 

  output reg                                    o_dfx_cfg_coarse_err = 'd0, 
  output reg                                    o_dfx_cfg_fine_err   = 'd0 
);

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//************************************ inst port ************************************//
wire                         w_coarse_sync_src ; 
wire                         w_coarse_dly_dst  ; 

wire                         w_fine_sync_src   ; 
wire                         w_fine_dly_dst    ; 

//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

drv_dly_coarse
u000_drv_dly_coarse
(
     .clk        ( clk               ),//[ I] ,        1-bit
     .rst        ( rst               ),//[ I] ,        1-bit

     .i_dly_num  ( i_coarse_dly      ),//[ I] , P_DLY_DW-bit: only support 7 bit:0~127 ,unit:a clk
     .i_dly_src  ( i_dly_src         ),//[ I] ,        1-bit
     .o_sync_src ( w_coarse_sync_src ),//[ O] ,        1-bit
     .o_dly_dst  ( w_coarse_dly_dst  ) //[ O] ,        1-bit
);

generate
  if(P_FINE_EN) begin : u_enable_fine_dly
  
    drv_dly_fine
    #(
         .P_CLK_FREQ   ( P_CLK_FREQ   ),// IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0, 390-410).
         .P_DLY_DW     ( P_DLY_DW     ) 
    )
    u001_drv_dly_fine
    (
         .clk        ( clk              ),//[ I] ,        1-bit
         .rst        ( rst              ),//[ I] ,        1-bit
    
         .i_dly_load ( i_dly_load       ),//[ I] ,        1-bit
         .i_dly_num  ( i_fine_dly       ),//[ I] , P_DLY_DW-bit: only support 7 bit:0~93 ,unit:78ps
         .i_dly_src  ( w_coarse_dly_dst ),//[ I] ,        1-bit
    
         .o_sync_src ( w_fine_sync_src  ),//[ O] ,        1-bit
         .o_dly_dst  ( w_fine_dly_dst   ) //[ O] ,        1-bit
    );

    assign o_sync_src = w_fine_sync_src;
    assign o_dly_dst  = w_fine_dly_dst;

  end
  else begin : u_disable_fine_dly

    assign o_sync_src = w_coarse_sync_src;
    assign o_dly_dst  = w_coarse_dly_dst;

  end
endgenerate

//##[1]
always@(posedge clk) begin
  o_dfx_cfg_fine_err   <= i_dly_load && (i_fine_dly   > 'd93);
  o_dfx_cfg_coarse_err <= i_dly_load && (i_coarse_dly > 'd127);
end

endmodule 
