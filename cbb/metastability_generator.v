module metastability_generator
#(
  parameter          P_CLK_FREQ = 200, // IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0, 390-410).
  parameter          P_DLY_DW   = 7   
)
(
  input  wire                                   clk                       , 
  input  wire                                   rst                       , 

  input  wire                                   i_dly_load                , 
//  input  wire          [P_DLY_DW -1:0]          i_coarse_dly              , //only support 7 bit:0~127,unit:a clk
  input  wire          [P_DLY_DW -1:0]          i_fine_dly                , //only support 7 bit:0~93 ,unit:78ps
  input  wire          [2          :0]          i_div_sel                 ,
  output                                        o_capture_signal          , 
  output reg                                    o_metastability_monitor   ,
  output reg                                    o_cdc_signal              ,
  output reg                                    o_cdc_signal_d1           ,
  output reg                                    o_cdc_signal_d2
);

reg s_clk_div = 'd0;
reg [7:0] s_clk_cnt = 'd0;

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

always@(posedge clk)
begin
  s_clk_cnt <= s_clk_cnt + 'd1;
end

always@(posedge clk)
begin
  s_clk_div <= rst ? 'd0 : s_clk_cnt[i_div_sel];
end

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
     .i_dly_src  ( s_clk_div        ),//[ I] ,        1-bit

     .o_sync_src (                  ),//[ O] ,        1-bit
     .o_dly_dst  ( o_capture_signal ) //[ O] ,        1-bit
);

always@(posedge clk)
begin
  o_metastability_monitor <= o_capture_signal;
  o_cdc_signal            <= o_metastability_monitor;
  o_cdc_signal_d1         <= o_cdc_signal;
  o_cdc_signal_d2         <= o_cdc_signal_d1;
end

endmodule 
