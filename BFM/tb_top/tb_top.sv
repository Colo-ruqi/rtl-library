//`timescale 1ns / 1ps
`timescale 1ns / 100fs
//`timescale 1ps/100fs
`define SIM_EN

`include "ddr3_param.vh"

module tb_top;

//**************************************************************************//
//DDR Reset Generation
//**************************************************************************//
reg                                ddr_sys_rst_n;
wire                               ddr_sys_rst             ; 

wire          [DQ_WIDTH  -1:0]          ddr3_dq_fpga        ; 
wire          [DQS_WIDTH -1:0]          ddr3_dqs_p_fpga     ; 
wire          [DQS_WIDTH -1:0]          ddr3_dqs_n_fpga     ; 
wire          [ROW_WIDTH -1:0]          ddr3_addr_fpga      ; 
wire          [3         -1:0]          ddr3_ba_fpga        ; 
wire                                    ddr3_ras_n_fpga     ; 
wire                                    ddr3_cas_n_fpga     ; 
wire                                    ddr3_we_n_fpga      ; 
wire                                    ddr3_reset_n        ; 
wire          [1         -1:0]          ddr3_cke_fpga       ; 
wire          [1         -1:0]          ddr3_ck_p_fpga      ; 
wire          [1         -1:0]          ddr3_ck_n_fpga      ; 
wire          [DM_WIDTH  -1:0]          ddr3_dm_fpga        ; 
wire          [ODT_WIDTH -1:0]          ddr3_odt_fpga       ; 
wire                                    init_calib_complete ; 

initial begin
  ddr_sys_rst_n = 1'b0;
  #(RESET_PERIOD/1000.0);//switch to ns
    ddr_sys_rst_n = 1'b1;
 end

 assign ddr_sys_rst = (RST_ACTIVE == "LOW") ? ddr_sys_rst_n : (RST_ACTIVE == "HIGH") ? ~ddr_sys_rst_n : 1'bz;

//**************************************************************************//
//DDR Clock Generation
//**************************************************************************//
reg                          ddr_sys_clk_i    ; 
reg                          ddr_clk_ref_i    ; 

  initial
    ddr_sys_clk_i = 1'b0;
  always
    ddr_sys_clk_i = #(CLKIN_PERIOD/2.0/1000.0) ~ddr_sys_clk_i;//switch to ns


  initial
    ddr_clk_ref_i = 1'b0;
  always
    ddr_clk_ref_i = #(REFCLK_PERIOD/1000.0) ~ddr_clk_ref_i;//switch to ns


//**************************************************************************//
//        USER PART
//**************************************************************************//
logic  w_c0_user_ctrl_cmd_en;
logic  w_c0_user_tready     ;
logic [31:0] w_c0_user_data_length;
logic [31:0] w_c0_user_startaddr  ;
logic [31:0] w_c0_user_skipaddr   ;





ddr3_ctrl#(
     .U_DLY          ( 1          ),
     .C0_ADDR_WIDTH  ( 29  ),
     .C0_DATA_WIDTH  ( 128  ),
     .C0_MASK_WIDTH  ( 16  ),
     .C0_BL_SIZE     ( 8     ),
     .C0_USER_NUM    ( 2    ),// 靠WR_USER_NUM + RD_USER_NUM
     .C0_WR_USER_NUM ( 1 ),// 靠ddr_user_wr_if靠靠
     .C0_RD_USER_NUM ( 1 ) // 靠ddr_user_rd_if靠靠
)(
     .clk_ref_i              ( ddr_clk_ref_i            ),//[ I] ,                              1-bit
     .c0_sys_clk_i           ( ddr_sys_clk_i         ),//[ I] ,                              1-bit
                                
     .sys_rst                ( ddr_sys_rst              ),//[ I] ,                              1-bit
    
//     .device_temp_i          ( w_device_temp_i        ),//[ I] ,                             12-bit
		                        
     .c0_ddr3_dq      ( ddr3_dq_fpga    ),//[IO] ,                             32-bit
     .c0_ddr3_dqs_n   ( ddr3_dqs_n_fpga ),//[IO] ,                              4-bit
     .c0_ddr3_dqs_p   ( ddr3_dqs_p_fpga ),//[IO] ,                              4-bit
     .c0_ddr3_reset_n ( ddr3_reset_n    ),//[ O] ,                              1-bit
     .c0_ddr3_we_n    ( ddr3_we_n_fpga  ),//[ O] ,                              1-bit
     .c0_ddr3_ras_n   ( ddr3_ras_n_fpga ),//[ O] ,                              1-bit
     .c0_ddr3_cas_n   ( ddr3_cas_n_fpga ),//[ O] ,                              1-bit
     .c0_ddr3_cke     ( ddr3_cke_fpga   ),//[ O] ,                              1-bit
     .c0_ddr3_ck_p    ( ddr3_ck_p_fpga  ),//[ O] ,                              1-bit
     .c0_ddr3_ck_n    ( ddr3_ck_n_fpga  ),//[ O] ,                              1-bit
     .c0_ddr3_cs_n    (                 ),//[ O] ,                              1-bit
     .c0_ddr3_odt     ( ddr3_odt_fpga   ),//[ O] ,                              1-bit
     .c0_ddr3_ba      ( ddr3_ba_fpga    ),//[ O] ,                              3-bit
     .c0_ddr3_dm      ( ddr3_dm_fpga    ),//[ O] ,                              4-bit
     .c0_ddr3_addr    ( ddr3_addr_fpga  ),//[ O] ,                             15-bit
	                            
     .c0_ui_clk              ( s_usr_clk             ),//[ O] ,                              1-bit
     .c0_ui_clk_sync_rst     ( s_ddr_clk_sync_rst    ),//[ O] ,                              1-bit
     .c0_init_calib_complete ( init_calib_complete ),//[ O] ,                              1-bit
     .c0_device_temp         (        ),//[ O] ,                             12-bit
	
//--**********************************************************************    
     .c0_user_clk_i          ( s_usr_clk        ),//[ I] ,                    C0_USER_NUM-bit
     .c0_user_rst_i          ( s_ddr_clk_sync_rst        ),//[ I] ,                    C0_USER_NUM-bit
    
     .c0_user_ctrl_cmd_en    ( w_c0_user_ctrl_cmd_en  ),//[ I] ,                    C0_USER_NUM-bit: 靠靠
     .c0_user_tready         ( w_c0_user_tready       ),//[ O] ,                    C0_USER_NUM-bit: 靠靠
     .c0_user_data_length    ( w_c0_user_data_length  ),//[ I] ,                 32*C0_USER_NUM-bit: 靠靠
     .c0_user_startaddr      ( w_c0_user_startaddr    ),//[ I] ,                 32*C0_USER_NUM-bit: 靠靠
     .c0_user_skipaddr       ( w_c0_user_skipaddr     ),//[ I] ,                 32*C0_USER_NUM-bit: 靠靠
    
     .c0_user_data_wr_en     ( w_c0_user_data_wr_en   ),//[ I] ,                 C0_WR_USER_NUM-bit
     .c0_user_data           ( w_c0_user_data         ),//[ I] ,   C0_DATA_WIDTH*C0_WR_USER_NUM-bit
    
     .c0_user_rdata_c        ( w_c0_user_rdata_c      ),//[ O] , C0_DATA_WIDTH*(C0_RD_USER_NUM)-bit
     .c0_user_rvld_c         ( w_c0_user_rvld_c       ) //[ O] ,               (C0_RD_USER_NUM)-bit
);

  //===========================================================================
  //                         DDR DIVIDE
  //===========================================================================


ddr3_bfm
u_ddr3_bfm
(
     .ddr_sys_rst_n       ( ddr_sys_rst_n       ),//[ I] ,         1-bit
     .ddr3_dq_fpga        ( ddr3_dq_fpga        ),//[IO] ,  DQ_WIDTH-bit
     .ddr3_dqs_p_fpga     ( ddr3_dqs_p_fpga     ),//[IO] , DQS_WIDTH-bit
     .ddr3_dqs_n_fpga     ( ddr3_dqs_n_fpga     ),//[IO] , DQS_WIDTH-bit
     .ddr3_addr_fpga      ( ddr3_addr_fpga      ),//[ I] , ROW_WIDTH-bit
     .ddr3_ba_fpga        ( ddr3_ba_fpga        ),//[ I] ,         4-bit
     .ddr3_ras_n_fpga     ( ddr3_ras_n_fpga     ),//[ I] ,         1-bit
     .ddr3_cas_n_fpga     ( ddr3_cas_n_fpga     ),//[ I] ,         1-bit
     .ddr3_we_n_fpga      ( ddr3_we_n_fpga      ),//[ I] ,         1-bit
     .ddr3_reset_n        ( ddr3_reset_n        ),//[ I] ,         1-bit
     .ddr3_cke_fpga       ( ddr3_cke_fpga       ),//[ I] ,         2-bit
     .ddr3_ck_p_fpga      ( ddr3_ck_p_fpga      ),//[ I] ,         2-bit
     .ddr3_ck_n_fpga      ( ddr3_ck_n_fpga      ),//[ I] ,         2-bit
     .ddr3_dm_fpga        ( ddr3_dm_fpga        ),//[ I] ,  DM_WIDTH-bit
     .ddr3_odt_fpga       ( ddr3_odt_fpga       ),//[ I] , ODT_WIDTH-bit
     .init_calib_complete ( init_calib_complete ) //[ I] ,         1-bit
);

//aurora_8b10b_rx_test your_instance_name (
//  .m_axi_rx_tdata(m_axi_rx_tdata),                  // output wire [0 : 15] m_axi_rx_tdata
//  .m_axi_rx_tkeep(m_axi_rx_tkeep),                  // output wire [0 : 1] m_axi_rx_tkeep
//  .m_axi_rx_tlast(m_axi_rx_tlast),                  // output wire m_axi_rx_tlast
//  .m_axi_rx_tvalid(m_axi_rx_tvalid),                // output wire m_axi_rx_tvalid
//  .rx_hard_err(rx_hard_err),                        // output wire rx_hard_err
//  .soft_err(soft_err),                              // output wire soft_err
//  .frame_err(frame_err),                            // output wire frame_err
//  .rx_channel_up(rx_channel_up),                    // output wire rx_channel_up
//  .rx_lane_up(rx_lane_up),                          // output wire [0 : 0] rx_lane_up

//  .rx_system_reset(rx_system_reset),                // input wire rx_system_reset
//  .gt_reset(gt_reset),                              // input wire gt_reset
//  .loopback(loopback),                              // input wire [2 : 0] loopback
//  .rxp(rxp),                                        // input wire [0 : 0] rxp
//  .rxn(rxn),                                        // input wire [0 : 0] rxn
//  .drpclk_in(drpclk_in),                            // input wire drpclk_in
//  .drpaddr_in(drpaddr_in),                          // input wire [8 : 0] drpaddr_in
//  .drpen_in(drpen_in),                              // input wire drpen_in
//  .drpdi_in(drpdi_in),                              // input wire [15 : 0] drpdi_in

//  .drprdy_out(drprdy_out),                          // output wire drprdy_out
//  .drpdo_out(drpdo_out),                            // output wire [15 : 0] drpdo_out
//  .drpwe_in(drpwe_in),                              // input wire drpwe_in
//  .power_down(power_down),                          // input wire power_down
//  .tx_lock(tx_lock),                                // output wire tx_lock
//  .rx_resetdone_out(rx_resetdone_out),              // output wire rx_resetdone_out
//  .link_reset_out(link_reset_out),                  // output wire link_reset_out
//  .gt0_qplllock_in(gt0_qplllock_in),                // input wire gt0_qplllock_in
//  .gt0_qpllrefclklost_in(gt0_qpllrefclklost_in),    // input wire gt0_qpllrefclklost_in
//  .gt0_qpllreset_out(gt0_qpllreset_out),            // output wire gt0_qpllreset_out
//  .gt_qpllclk_quad1_in(gt_qpllclk_quad1_in),        // input wire gt_qpllclk_quad1_in
//  .gt_qpllrefclk_quad1_in(gt_qpllrefclk_quad1_in),  // input wire gt_qpllrefclk_quad1_in
//  .init_clk_in(init_clk_in),                        // input wire init_clk_in
//  .pll_not_locked(pll_not_locked),                  // input wire pll_not_locked
//  .tx_out_clk(tx_out_clk),                          // output wire tx_out_clk
//  .sys_reset_out(sys_reset_out),                    // output wire sys_reset_out
//  .user_clk(user_clk),                              // input wire user_clk
//  .sync_clk(sync_clk),                              // input wire sync_clk
//  .gt_refclk1(gt_refclk1)                          // input wire gt_refclk1
//);

/* GTKWave */
initial
begin            
    $dumpfile("wave.vcd"); //生成的vcd文件名称
    $dumpvars(0, tb_top);  //tb模块名称
end
/* GTKWave */

endmodule
