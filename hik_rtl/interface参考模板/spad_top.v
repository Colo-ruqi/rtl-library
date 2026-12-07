//////////////////////////////////////////////////////////////
//Copyright(C)[2025][HIKVISION]
//Company:      hikvision
//Engineer:     yanruqi
//Created Time: 2025/04/12 00:27
//Design Name: spad_core.v
//Module Name: spad_core.v
//Target Devices: Ultrascale
//Tool Versions: Vivado 2021.2
//Descriprition:
//  Top module of spad core
//Additional Comments :
//      V0.5.0  2025/04/12 yanruqi
//              1.create file
////////////////////////////////////////////////////////////
module spad_core
#(
  parameter          P_SIM_EN         = 0  , 
  parameter          P_DATA_WIDTH     = 16 , 
  parameter          P_DVP_DW         = 12 , 
  parameter          P_LVDS_LANE      = 4  , 
  parameter          P_DFX_LVDS_LANE  = 3  , 
  parameter          P_DATA_WIDTH8    = 8  , 
  parameter          P_DATA_WIDTH16   = 16 , 
  parameter          P_DATA_WIDTH32   = 32 , 

  parameter          P_HP_WR_CMD_AW   = 32 , 
  parameter          P_HP_WR_CMD_BW   = 32 , 
  parameter          P_USR_CLK_FRQ    = 200, 
  parameter          P_LINE_NUM_DW    = 32 , 
  parameter          P_TIMEOUT_SET    = 10 , //unit:1ms
  parameter          P_APB_ADDR_WIDTH = 32 , 
  parameter          P_APB_DATA_WIDTH = 32 , 
  parameter          P_DFX_DW         = 32  
)
(
  input  wire                                           test_clk                   , 
  input  wire                                           test_rst                   , 
  input  wire                                           clk                   , 
  input  wire                                           rst                   , 
//  clk_set.clk_set_slv spad_clk_rst ,
  
///************************************ sa2364 drv port *****************************/
//  output wire                                           trigger_ext           , 
//  output wire                                           start_tdc_ext         , 
//  output wire                                           stop_tdc_ext          , 
  sa2364_drv_port.sa2364_drv_master sa2364_drv ,

///************************************ lvds port ***********************************/
//  input  wire                                           lvds_clk_p            , 
//  input  wire                                           lvds_clk_n            , 
//  input  wire          [P_LVDS_LANE      -1:0]          lvds_data_p           , 
//  input  wire          [P_LVDS_LANE      -1:0]          lvds_data_n           , 

//  input  wire          [P_DFX_LVDS_LANE  -1:0]          lvds_dfx_p            , 
//  input  wire          [P_DFX_LVDS_LANE  -1:0]          lvds_dfx_n            , 
//  output wire          [P_DFX_LVDS_LANE  -1:0]          o_dfx_lvds            , 
  lvds_port.lvds_slv lvds_drv ,

///************************************ dvp port ***********************************/
//  input  wire                                           dvp_clk               , //= ~active dvp vlk 
//  input  wire                                           dvp_vsync             , 
//  input  wire                                           dvp_hsync             , 
//  input  wire          [P_DVP_DW         -1:0]          dvp_data              , 
  dvp_port.dvp_slv dvp_drv ,

///************************************ pl port ***********************************/
//  input  wire                                           apb_clk               , 
//  input  wire                                           apb_rst               , 
//  input  wire          [P_APB_ADDR_WIDTH -1:0]          apb_paddr             , 
//  input  wire                                           apb_psel              , 
//  input  wire                                           apb_penable           , 
//  input  wire                                           apb_pwrite            , 
//  input  wire          [P_APB_DATA_WIDTH -1:0]          apb_pwdata            , 
//  output wire                                           apb_pready            , 
//  output wire          [P_APB_DATA_WIDTH -1:0]          apb_prdata            , 
//  output wire                                           apb_pslverr           , 
  apb_port.apb_slv apb_slv_ctrl ,
//  apb_port apb_slv_ctrl ,

//  input  wire                                           i_hp_wr_cmd_rdy       , 
//  output wire                                           o_hp_wr_cmd_vld       , 
//  output wire          [P_HP_WR_CMD_AW   -1:0]          o_hp_wr_cmd_addr      , 
//  output wire          [P_HP_WR_CMD_BW   -1:0]          o_hp_wr_cmd_byte      , 
//  input  wire                                           i_hp_wr_data_rdy      , 
//  output wire                                           o_hp_wr_data_vld      , 
//  output wire          [P_DATA_WIDTH     -1:0]          o_hp_wr_data          , 
//  input  wire                                           i_dfx_empty_rd        , 
//  input  wire                                           i_dfx_full_wr         , 
  qhp_port.qhp_slv qhp_slv_ctrl ,

  output wire                                           o_usr_rst             , 
  output wire                                           o_cfg_spi_sel         , 
  output wire                                           o_ddr_irq             , 
  output wire                                           o_stop_irq             
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_INFO_VERSION    = 32'h0101_0000               ; 
localparam          LP_INFO_BUILD_DATA = 32'h2025_0711               ; 
localparam          LP_MODE_DW         = 2                           ; 
localparam          LP_SLV_MODE        = 1                           ; 
localparam          LP_TDC_MODE        = 2                           ; 
localparam          LP_FINE_DLY_DW     = 7                           ; 
localparam          LP_LVDS_DLY_DW     = 7                           ; 
localparam          LP_LVDS_SYNC_DW    = 12                          ; 
localparam          LP_TDC_NUM         = P_SIM_EN ? 16'd64 : 16'd1280; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

wire                                          w_work_start                ; 
wire                                          w_work_stop                 ; 
wire          [LP_MODE_DW      -1:0]          w_work_mode                 ; 
wire          [P_DATA_WIDTH8   -1:0]          w_work_frame                ; 
wire [LP_LVDS_DLY_DW-1:0]w_cfg_lvds_tap ;
wire          [P_DATA_WIDTH8   -1:0]          w_cfg_tdc_coarse_dly        ; 
wire          [LP_FINE_DLY_DW  -1:0]          w_cfg_tdc_fine_dly          ; 
wire          [LP_FINE_DLY_DW  -1:0]          w_cfg_tdc_start_compensate  ; 
wire          [P_DATA_WIDTH8   -1:0]          w_pic_num                   ; 
wire          [P_DATA_WIDTH16  -1:0]          w_cfg_slv_trg_width         ; 
wire          [P_DATA_WIDTH32  -1:0]          w_cfg_slv_trg_prd           ; 
wire                                          w_cfg_data_type             ; 
wire          [P_DATA_WIDTH32  -1:0]          w_cfg_data_byte             ; 
wire          [P_DATA_WIDTH32  -1:0]          w_cfg_wr_byte               ; 
wire          [P_DATA_WIDTH16  -1:0]          w_cfg_slot_num              ; 
wire          [LP_LVDS_SYNC_DW -1:0]          w_cfg_vld_sav               ; 
wire          [LP_LVDS_SYNC_DW -1:0]          w_cfg_vld_eav               ; 
wire          [LP_LVDS_SYNC_DW -1:0]          w_cfg_invld_sav             ; 
wire          [LP_LVDS_SYNC_DW -1:0]          w_cfg_invld_eav             ; 
wire                                          w_cfg_lvds_type             ; 
wire                                          w_cfg_lvds_clk_sel          ; 
wire          [P_DATA_WIDTH16  -1:0]          w_cfg_lvds_tdc_pix_num      ; 
wire                                          w_cfg_dvp_sync_pol          ; 
wire          [P_DATA_WIDTH32  -1:0]          w_cfg_wr_baseaddr           ; 
wire          [P_DATA_WIDTH32  -1:0]          w_irq_pack_baseaddr         ; 
wire          [P_DATA_WIDTH32  -1:0]          w_irq_frame_num             ; 
wire                                          w_dfx_prtn                  ; 
wire          [P_DFX_DW        -1:0]          w_dfx_cfg_err               ; 
wire          [P_DFX_DW        -1:0]          w_dfx_sample_err            ; 
wire          [P_DFX_DW        -1:0]          w_dfx_err_frame             ; 
wire          [P_DATA_WIDTH8   -1:0]          w_dfx_sys_state             ; 
wire          [P_DATA_WIDTH8   -1:0]          w_dfx_cur_state             ; 
wire  w_dfx_pack_resi ;

wire                                          w_usr_rst                   ; 
wire                                          w_work_busy                 ; 
wire                                          w_sys_stop                  ; 
wire                                          w_ddr_wr_sof_pre            ; 
//wire                                          w_ddr_wr_done             ; 
wire                                          w_dfx_err_start             ; 

wire                                          w_trigger_ext               ; 
wire                                          w_start_tdc_ext             ; 
wire                                          w_stop_tdc_ext              ; 
wire                                          w_dfx_trg_width_err         ; 
wire                                          w_dfx_trg_prd_err           ; 
wire                                          w_dfx_tdc_fine_err          ; 
wire                                          w_dfx_tdc_coarse_err        ; 

wire [P_DATA_WIDTH32-1:0]w_dfx_vld_min_smp_times ;
wire [P_DATA_WIDTH32-1:0]w_dfx_vld_max_smp_times ;
wire [P_DATA_WIDTH32-1:0]w_dfx_vld_frame_cnt ;
wire [P_DATA_WIDTH32-1:0]w_dfx_smp_cnt ;

wire [P_DATA_WIDTH32-1:0]w_dfx_dvp_max_pix ;
wire [P_DATA_WIDTH32-1:0]w_dfx_dvp_min_pix ;
wire [P_DATA_WIDTH32-1:0]w_dfx_dvp_max_line ;
wire [P_DATA_WIDTH32-1:0]w_dfx_dvp_min_line ;
wire [P_DATA_WIDTH32-1:0]w_dfx_dvp_frame_cnt ;
wire                                          w_dfx_tdc_pix_err           ; 
wire                                          w_ddr_can_in                ; 
wire  w_ddr_wr_busy ;
wire                                          w_fifo_can_rd               ; 
wire                                          w_pack_wr_done              ; 
wire                                          w_slv_stop              ; 
wire                                          w_lvds_sof                  ; 
wire                                          w_lvds_frm_sof              ; 
wire          [P_DATA_WIDTH    -1:0]          w_lvds_recv_data            ; 
wire                                          w_lvds_recv_data_vld        ; 
wire                                          w_dvp_sof                   ; 
wire          [P_DATA_WIDTH    -1:0]          w_dvp_recv_data             ; 
wire                                          w_dvp_recv_data_vld         ; 

wire                                          w_ddr_wr_done               ; 
wire                                          w_ddr_wr_sof                ; 
wire          [P_DATA_WIDTH32  -1:0]          w_ddr_wr_addr_base          ; 
wire                                          w_ddr_data_in_vld           ; 
wire          [P_DATA_WIDTH    -1:0]          w_ddr_data_in               ; 

wire          [P_DATA_WIDTH32  -1:0]          w_dfx_ddr_irq_cnt           ; 
wire                                          w_dfx_wr_byte_err           ; 
wire                                          w_dfx_lvds_fifo_full        ; 
wire                                          w_dfx_lvds_fifo_overflow    ; 
wire                                          w_dfx_dvp_fifo_full         ; 
wire                                          w_dfx_dvp_fifo_overflow     ; 
wire                                          w_dfx_err_empty_rd          ; 
wire                                          w_dfx_err_full_wr           ; 
wire                                          w_dfx_err_timeout           ; 
wire                                          w_dfx_err_rpt_req           ; 
wire                                          w_dfx_err_cfg_invalid       ; 
wire          [P_DFX_DW        -1:0]          w_dfx_sta_fsm               ; 
wire          [P_DFX_DW        -1:0]          w_dfx_mon_runtime           ; 
wire          [P_DFX_DW        -1:0]          w_dfx_mon_wr_byte_cnt       ; 
wire          [P_DFX_DW        -1:0]          w_dfx_mon_len_cnt           ; 
wire          [P_DFX_DW        -1:0]          w_dfx_mon_req_num           ; 
wire          [P_DFX_DW        -1:0]          w_dfx_mon_vld_req_cnt       ; 
wire          [P_DFX_DW        -1:0]          w_dfx_mon_empty_rd_cnt      ; 
wire          [P_DFX_DW        -1:0]          w_dfx_mon_full_wr_cnt       ; 
wire                                          w_dfx_slot_num_err          ; 
wire          [P_DFX_DW        -1:0]          w_dfx_err_irq_cnt           ; 
wire          [P_DFX_DW  -1:0]          w_dfx_lvds_tdc_pix_num      ; 
wire          [P_DFX_DW  -1:0]          w_dfx_lvds_tdc_num          ; 
wire          [P_DFX_DW  -1:0]          w_dfx_lvds_frame_num        ; 
wire [P_DFX_DW-1:0]w_dfx_lvds_smp_cnt ;

wire                                          w_fake_pack_sof             ; 
wire                                          w_fake_frame_sof            ; 
wire                                          w_fake_data_vld             ; 
wire          [P_DATA_WIDTH    -1:0]          w_fake_data                 ; 
wire                                          w_cfg_fake_en               ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//apb_port 
//#(
//     .P_APB_ADDR_WIDTH ( P_APB_ADDR_WIDTH ),
//     .P_APB_DATA_WIDTH ( P_APB_DATA_WIDTH ) 
//)
//spad_apb_inst();

cfg_port 
#(
     .P_DATA_WIDTH8  ( P_DATA_WIDTH8   ),
     .P_DATA_WIDTH16 ( P_DATA_WIDTH16  ),
     .P_DATA_WIDTH32 ( P_DATA_WIDTH32  ),
     .P_LVDS_DLY_DW  ( LP_LVDS_DLY_DW  ),
     .P_MODE_DW      ( LP_MODE_DW      ),
     .P_FINE_DLY_DW  ( LP_FINE_DLY_DW  ),
     .P_LVDS_SYNC_DW ( LP_LVDS_SYNC_DW ) 
)
spad_cfg_inst();

assign w_work_busy = spad_cfg_inst.work_busy;
assign w_work_start = spad_cfg_inst.work_start;
assign w_work_stop = spad_cfg_inst.work_stop;
assign w_usr_rst = spad_cfg_inst.usr_rst;
assign w_work_mode = spad_cfg_inst.work_mode;
assign w_work_frame = spad_cfg_inst.work_frame;
assign w_cfg_tdc_coarse_dly = spad_cfg_inst.cfg_tdc_coarse_dly;
assign w_cfg_tdc_fine_dly = spad_cfg_inst.cfg_tdc_fine_dly;
assign w_cfg_tdc_start_compensate = spad_cfg_inst.cfg_tdc_start_compensate;
assign w_cfg_pic_num = spad_cfg_inst.cfg_pic_num;
assign w_cfg_slv_trg_width = spad_cfg_inst.cfg_slv_trg_width;
assign w_cfg_slv_trg_prd = spad_cfg_inst.cfg_slv_trg_prd;

assign w_cfg_fake_en = spad_cfg_inst.cfg_fake_en;
assign w_cfg_data_type = spad_cfg_inst.cfg_data_type;
assign w_cfg_data_byte = spad_cfg_inst.cfg_data_byte;
assign w_cfg_wr_byte = spad_cfg_inst.cfg_wr_byte;
assign w_cfg_slot_num = spad_cfg_inst.cfg_slot_num;
assign w_cfg_lvds_tap = spad_cfg_inst.cfg_lvds_tap;
assign w_cfg_vld_sav = spad_cfg_inst.cfg_vld_sav;
assign w_cfg_vld_eav = spad_cfg_inst.cfg_vld_eav;
assign w_cfg_invld_sav = spad_cfg_inst.cfg_invld_sav;
assign w_cfg_invld_eav = spad_cfg_inst.cfg_invld_eav;
assign w_cfg_lvds_type = spad_cfg_inst.cfg_lvds_type;
assign w_cfg_lvds_clk_sel = spad_cfg_inst.cfg_lvds_clk_sel;
assign w_cfg_lvds_tdc_pix_num = spad_cfg_inst.cfg_lvds_tdc_pix_num;
assign w_cfg_dvp_sync_pol = spad_cfg_inst.cfg_dvp_sync_pol;
assign w_cfg_wr_baseaddr = spad_cfg_inst.cfg_wr_baseaddr;
//assign w_irq_pack_baseaddr = spad_cfg_inst.irq_pack_baseaddr;

spad_apb_slv
#(
     .P_INFO_VERSION    ( LP_INFO_VERSION    ),// version_num
     .P_INFO_BUILD_DATA ( LP_INFO_BUILD_DATA ),// version_date

     .P_DATA_WIDTH8     ( P_DATA_WIDTH8      ),
     .P_DATA_WIDTH16    ( P_DATA_WIDTH16     ),
     .P_DATA_WIDTH32    ( P_DATA_WIDTH32     ),
     .P_LVDS_DLY_DW     ( LP_LVDS_DLY_DW     ),
     .P_MODE_DW         ( LP_MODE_DW         ),
     .P_FINE_DLY_DW     ( LP_FINE_DLY_DW     ),
     .P_LVDS_SYNC_DW    ( LP_LVDS_SYNC_DW    ),

     .P_APB_ADDR_WIDTH  ( P_APB_ADDR_WIDTH   ),
     .P_APB_DATA_WIDTH  ( P_APB_DATA_WIDTH   ),
     .P_DFX_DW          ( P_DFX_DW           ) 
)
u000_spad_apb_slv
(
  //  APB interface
//     .apb_clk                    ( apb_clk                    ),//[ I] ,                1-bit
//     .apb_rst                    ( apb_rst                    ),//[ I] ,                1-bit
//     .apb_paddr                  ( apb_paddr                  ),//[ I] , P_APB_ADDR_WIDTH-bit
//     .apb_psel                   ( apb_psel                   ),//[ I] ,                1-bit
//     .apb_penable                ( apb_penable                ),//[ I] ,                1-bit
//     .apb_pwrite                 ( apb_pwrite                 ),//[ I] ,                1-bit
//     .apb_pwdata                 ( apb_pwdata                 ),//[ I] , P_APB_DATA_WIDTH-bit
//     .apb_pready                 ( apb_pready                 ),//[ O] ,                1-bit
//     .apb_prdata                 ( apb_prdata                 ),//[ O] , P_APB_DATA_WIDTH-bit
//     .apb_pslverr                ( apb_pslverr                ),//[ O] ,                1-bit
 .apb_slv_dest (apb_slv_ctrl),

  //  cfg cmd
     .i_ddr_wr_done              ( w_ddr_wr_done              ),//[ I] , 1-bit

//     .i_work_busy                ( w_work_busy                ),//[ I] ,                1-bit
//     .o_work_start               ( w_work_start               ),//[ O] ,                1-bit
//     .o_work_stop                ( w_work_stop                ),//[ O] ,                1-bit
//     .o_usr_rst                  ( w_usr_rst                  ),//[ O] ,                1-bit
//     .o_work_mode                ( w_work_mode                ),//[ O] ,        P_MODE_DW-bit
//     .o_work_frame               ( w_work_frame               ),//[ O] ,    P_DATA_WIDTH8-bit
//     .o_cfg_tdc_coarse_dly       ( w_cfg_tdc_coarse_dly       ),//[ O] ,    P_DATA_WIDTH8-bit
//     .o_cfg_tdc_fine_dly         ( w_cfg_tdc_fine_dly         ),//[ O] ,    P_FINE_DLY_DW-bit: only support 0~93
//     .o_cfg_tdc_start_compensate ( w_cfg_tdc_start_compensate ),//[ O] , P_FINE_DLY_DW-bit: only support 0~93
//     .o_cfg_pic_num              ( w_pic_num                  ),//[ O] ,  P_DATA_WIDTH8-bit
//     .o_cfg_slv_trg_width        ( w_cfg_slv_trg_width        ),//[ O] ,   P_DATA_WIDTH16-bit: need lager than 4
//     .o_cfg_slv_trg_prd          ( w_cfg_slv_trg_prd          ),//[ O] ,   P_DATA_WIDTH32-bit: lager than 2500ns
//     .o_cfg_spi_sel              ( o_cfg_spi_sel              ),//[ O] ,                1-bit: spi slave mux,0:SA2364 chip ,1:DAC chip
//  //---------------------- data rcv --------------------------------//
//     .o_cfg_fake_en              ( w_cfg_fake_en              ),//[ O] , 1-bit
//     .o_cfg_data_type            ( w_cfg_data_type            ),//[ O] ,                1-bit: 0:lvds rcv , 1:dvp rcv
//     .o_cfg_data_byte            ( w_cfg_data_byte            ),//[ O] ,   P_DATA_WIDTH32-bit
//     .o_cfg_wr_byte              ( w_cfg_wr_byte              ),//[ O] ,   P_DATA_WIDTH32-bit
//     .o_cfg_slot_num             ( w_cfg_slot_num             ),//[ O] ,   P_DATA_WIDTH16-bit
//     .o_cfg_lvds_tap             ( w_cfg_lvds_tap             ),//[ O] ,   P_LVDS_DLY_DW -bit
//     .o_cfg_vld_sav              ( w_cfg_vld_sav              ),//[ O] ,   P_LVDS_SYNC_DW-bit
//     .o_cfg_vld_eav              ( w_cfg_vld_eav              ),//[ O] ,   P_LVDS_SYNC_DW-bit
//     .o_cfg_invld_sav            ( w_cfg_invld_sav            ),//[ O] ,   P_LVDS_SYNC_DW-bit
//     .o_cfg_invld_eav            ( w_cfg_invld_eav            ),//[ O] ,   P_LVDS_SYNC_DW-bit
//     .o_cfg_lvds_type            ( w_cfg_lvds_type            ),//[ O] ,                1-bit: 0:1C2D ,1:1C4D
//     .o_cfg_lvds_clk_sel         ( w_cfg_lvds_clk_sel         ),//[ O] ,                1-bit: 0:rise send ,1:fall send
//     .o_cfg_lvds_tdc_pix_num     ( w_cfg_lvds_tdc_pix_num     ),//[ O] ,   P_DATA_WIDTH16-bit: use for dfx
//     .o_cfg_dvp_sync_pol         ( w_cfg_dvp_sync_pol         ),//[ O] ,                1-bit: 0:low active ,1:high active
//     .o_cfg_wr_baseaddr          ( w_cfg_wr_baseaddr          ),//[ O] ,   P_DATA_WIDTH32-bit

//  //---------------------- IRQ --------------------------------//
//     .i_irq_pack_baseaddr        ( w_irq_pack_baseaddr        ),//[ I] ,   P_DATA_WIDTH32-bit
//     .i_irq_frame_num            ( w_irq_frame_num            ),//[ I] ,   P_DATA_WIDTH32-bit
  .cfg_apb_slv (spad_cfg_inst),

  //---------------------- DFX --------------------------------//
     .o_dfx_err_start            ( w_dfx_err_start            ),//[ O] ,             1-bit
     .i_dfx_prtn                 ( w_dfx_prtn                 ),//[ I] ,             1-bit
     .i_dfx_sample_err           ( w_dfx_sample_err           ),//[ I] ,      P_DFX_DW-bit
     .i_dfx_cfg_err              ( w_dfx_cfg_err              ),//[ I] ,      P_DFX_DW-bit
     .i_dfx_err_frame            ( w_dfx_err_irq_cnt          ),//[ I] ,      P_DFX_DW-bit
     .i_dfx_tdc_pix_num          ( w_dfx_lvds_tdc_pix_num     ),//[ I] , P_DATA_WIDTH16-bit
     .i_dfx_tdc_num              ( w_dfx_lvds_tdc_num         ),//[ I] , P_DATA_WIDTH16-bit
     .i_dfx_frame_num            ( w_dfx_lvds_frame_num       ),//[ I] , P_DATA_WIDTH16-bit
     .i_dfx_lvds_smp_cnt      ( w_dfx_lvds_smp_cnt      ),//[ I] ,       P_DFX_DW-bit

     .i_dfx_dvp_max_pix          ( w_dfx_dvp_max_pix          ),//[ I] , P_DATA_WIDTH32-bit
     .i_dfx_dvp_min_pix          ( w_dfx_dvp_min_pix          ),//[ I] , P_DATA_WIDTH32-bit
     .i_dfx_dvp_max_line         ( w_dfx_dvp_max_line         ),//[ I] , P_DATA_WIDTH32-bit
     .i_dfx_dvp_min_line         ( w_dfx_dvp_min_line         ),//[ I] , P_DATA_WIDTH32-bit
     .i_dfx_dvp_frame_cnt        ( w_dfx_dvp_frame_cnt        ),//[ I] , P_DATA_WIDTH32-bit

     .i_dfx_sys_state            ( w_dfx_sys_state            ) //[ I] , P_DATA_WIDTH8-bit
);

spad_sch
#(
     .P_USR_CLK_FRQ  ( P_USR_CLK_FRQ  ),
     .P_TIMEOUT_SET  ( P_TIMEOUT_SET  ),//unit:1ms
     .P_DATA_WIDTH   ( P_DATA_WIDTH   ),
     .P_DATA_WIDTH8  ( P_DATA_WIDTH8  ),
     .P_DATA_WIDTH16 ( P_DATA_WIDTH16 ),
     .P_DATA_WIDTH32 ( P_DATA_WIDTH32 ),
     .P_DFX_DW       ( P_DFX_DW       ) 
)
u001_spad_sch
(
     .clk                  ( clk                  ),//[ I] ,             1-bit
     .rst                  ( rst                  ),//[ I] ,             1-bit

     .i_fake_pack_sof      ( w_fake_pack_sof      ),//[ I] ,              1-bit
     .i_fake_frame_sof     ( w_fake_frame_sof     ),//[ I] ,              1-bit
     .i_fake_data_vld      ( w_fake_data_vld      ),//[ I] ,              1-bit
     .i_fake_data          ( w_fake_data          ),//[ I] ,   P_DATA_WIDTH-bit

     .o_sys_stop           ( w_sys_stop           ),//[ O] ,             1-bit
     .o_stop_irq           ( o_stop_irq           ),//[ O] ,             1-bit
     .i_ddr_wr_done        ( w_ddr_wr_done        ),//[ I] , 1-bit

//     .i_fake_en            ( w_cfg_fake_en        ),//[ I] ,              1-bit
//     .i_usr_rst            ( w_usr_rst            ),//[ I] ,             1-bit
//     .i_work_start         ( w_work_start         ),//[ I] ,             1-bit
//     .i_work_stop          ( w_work_stop          ),//[ I] ,             1-bit
//     .o_work_busy          ( w_work_busy          ),//[ O] ,             1-bit
//     .i_work_frame         ( w_work_frame         ),//[ I] ,  P_DATA_WIDTH8-bit
//     .i_cfg_pic_num        ( w_pic_num            ),//[ I] ,  P_DATA_WIDTH8-bit
//     .i_cfg_lvds_type      ( w_cfg_lvds_type      ),//[ I] ,              1-bit: 0:1C2D ,1:1C4D
//     .i_cfg_wr_byte        ( w_cfg_wr_byte        ),//[ I] , P_DATA_WIDTH32-bit
//     .i_cfg_slot_num       ( w_cfg_slot_num       ),//[ I] , P_DATA_WIDTH16-bit
//     .i_cfg_data_byte      ( w_cfg_data_byte      ),//[ I] , P_DATA_WIDTH32-bit
//     .i_cfg_data_type      ( w_cfg_data_type      ),//[ I] ,              1-bit: 0:lvds rcv , 1:dvp rcv
//     .i_cfg_wr_baseaddr    ( w_cfg_wr_baseaddr    ),//[ I] , P_DATA_WIDTH32-bit
     .cfg_sch   (spad_cfg_inst),

     .i_lvds_sof           ( w_lvds_sof           ),//[ I] ,              1-bit
     .i_lvds_frm_sof       ( w_lvds_frm_sof       ),//[ I] ,              1-bit
     .i_lvds_recv_data     ( w_lvds_recv_data     ),//[ I] ,   P_DATA_WIDTH-bit
     .i_lvds_recv_data_vld ( w_lvds_recv_data_vld ),//[ I] ,              1-bit

     .i_dvp_sof            ( w_dvp_sof            ),//[ I] ,              1-bit
     .i_dvp_recv_data      ( w_dvp_recv_data      ),//[ I] ,   P_DATA_WIDTH-bit
     .i_dvp_recv_data_vld  ( w_dvp_recv_data_vld  ),//[ I] ,              1-bit

     .o_ddr_wr_sof         ( w_ddr_wr_sof         ),//[ O] ,              1-bit
     .o_ddr_wr_addr_base   ( w_ddr_wr_addr_base   ),//[ O] , P_DATA_WIDTH32-bit
//     .o_irq_pack_baseaddr  ( w_irq_pack_baseaddr  ),//[ O] , P_DATA_WIDTH32-bit
     .o_ddr_data_in_vld    ( w_ddr_data_in_vld    ),//[ O] ,              1-bit
     .o_ddr_data_in        ( w_ddr_data_in        ),//[ O] ,   P_DATA_WIDTH-bit
     .i_ddr_can_in         ( w_ddr_can_in         ),//[ I] ,              1-bit
     .i_ddr_wr_busy        ( w_ddr_wr_busy        ),//[ I] ,              1-bit
     .o_fifo_can_rd        ( w_fifo_can_rd        ),//[ O] , 1-bit
     .o_pack_wr_done       ( w_pack_wr_done       ),//[ O] , 1-bit
     .o_slv_stop        ( w_slv_stop        ),//[ O] , 1-bit

     .o_ddr_irq_cnt        ( w_dfx_ddr_irq_cnt    ),//[ O] , P_DATA_WIDTH32-bit
     .o_ddr_irq            ( o_ddr_irq            ),//[ O] ,              1-bit
     .o_usr_rst            ( o_usr_rst            ),//[ O] ,              1-bit
     .o_dfx_wr_byte_err    ( w_dfx_wr_byte_err    ),//[ O] ,              1-bit
     .o_dfx_ddr_timeout_err( w_dfx_err_timeout    ),//[ O] ,              1-bit
     .o_dfx_pack_resi      ( w_dfx_pack_resi      ),//[ O] ,              1-bit
     .o_dfx_sys_state      ( w_dfx_cur_state      ) //[ O] ,  P_DATA_WIDTH8-bit
);

spad_drv
#(
     .P_SIM_EN       ( P_SIM_EN        ),
     .P_USR_CLK_FRQ  ( P_USR_CLK_FRQ   ),
     .P_MODE_DW      ( LP_MODE_DW      ),
     .P_SLV_MODE     ( LP_SLV_MODE     ),
     .P_TDC_MODE     ( LP_TDC_MODE     ),
     .P_LVDS_DLY_DW  ( LP_LVDS_DLY_DW  ),
     .P_FINE_DLY_DW  ( LP_FINE_DLY_DW  ),
     .P_LVDS_SYNC_DW ( LP_LVDS_SYNC_DW ),
     .P_LVDS_LANE    ( P_LVDS_LANE     ),
     .P_DVP_DW       ( P_DVP_DW        ),
     .P_DATA_WIDTH   ( P_DATA_WIDTH    ),
     .P_DATA_WIDTH8  ( P_DATA_WIDTH8   ),
     .P_DATA_WIDTH16 ( P_DATA_WIDTH16  ),
     .P_DATA_WIDTH32 ( P_DATA_WIDTH32  ) 
)
u002_spad_drv
(
     .test_clk                        ( test_clk                        ),//[ I] ,              1-bit
     .test_rst                        ( test_rst                        ),//[ I] ,              1-bit
     .clk                        ( clk                        ),//[ I] ,              1-bit
     .rst                        ( rst                        ),//[ I] ,              1-bit
     .i_usr_rst                  ( w_usr_rst                  ),//[ I] ,              1-bit

     .i_work_start               ( w_work_start               ),//[ I] ,              1-bit
     .i_sys_stop                 ( w_sys_stop                 ),//[ I] ,              1-bit
     .i_work_mode                ( w_work_mode                ),//[ I] ,      P_MODE_DW-bit: 0:master ,1:slv ,2:tdc
     .i_work_frame               ( w_work_frame               ),//[ I] ,  P_DATA_WIDTH8-bit
     .i_work_busy                ( w_work_busy                ),//[ I] ,              1-bit
     .i_fifo_can_rd              ( w_fifo_can_rd              ),//[ I] , 1-bit
     .i_pack_wr_done             ( w_pack_wr_done             ),//[ I] , 1-bit
     .i_slv_stop             ( w_slv_stop             ),//[ I] , 1-bit

     .i_cfg_dvp_sync_pol         ( w_cfg_dvp_sync_pol         ),//[ I] ,              1-bit: 0:low active ,1:high active
     .i_cfg_slot_num             ( w_cfg_slot_num             ),//[ I] , P_DATA_WIDTH16-bit
     .i_cfg_lvds_tap             ( w_cfg_lvds_tap             ),//[ I] , P_LVDS_DLY_DW-bit
     .i_cfg_vld_sav              ( w_cfg_vld_sav              ),//[ I] , P_LVDS_SYNC_DW-bit
     .i_cfg_vld_eav              ( w_cfg_vld_eav              ),//[ I] , P_LVDS_SYNC_DW-bit
     .i_cfg_invld_sav            ( w_cfg_invld_sav            ),//[ I] , P_LVDS_SYNC_DW-bit
     .i_cfg_invld_eav            ( w_cfg_invld_eav            ),//[ I] , P_LVDS_SYNC_DW-bit
     .i_cfg_lvds_type            ( w_cfg_lvds_type            ),//[ I] ,              1-bit: 0:1C2D ,1:1C4D
     .i_cfg_lvds_clk_sel         ( w_cfg_lvds_clk_sel         ),//[ I] ,              1-bit: 0:rise send ,1:fall send
     .i_cfg_slv_trg_width        ( w_cfg_slv_trg_width        ),//[ I] , P_DATA_WIDTH16-bit: need lager than 4
     .i_cfg_slv_trg_prd          ( w_cfg_slv_trg_prd          ),//[ I] , P_DATA_WIDTH32-bit: lager than 2500ns
     .i_cfg_tdc_coarse_dly       ( w_cfg_tdc_coarse_dly       ),//[ I] ,  P_DATA_WIDTH8-bit
     .i_cfg_tdc_fine_dly         ( w_cfg_tdc_fine_dly         ),//[ I] ,  P_FINE_DLY_DW-bit: only support 0~93
     .i_cfg_tdc_start_compensate ( w_cfg_tdc_start_compensate ),//[ I] ,  P_FINE_DLY_DW-bit: only support 0~93

     .lvds_clk_p                 (lvds_drv.lvds_clk_p                 ),//[ I] ,              1-bit
     .lvds_clk_n                 (lvds_drv.lvds_clk_n                 ),//[ I] ,              1-bit
     .lvds_data_p                (lvds_drv.lvds_data_p                ),//[ I] ,    P_LVDS_LANE-bit
     .lvds_data_n                (lvds_drv.lvds_data_n                ),//[ I] ,    P_LVDS_LANE-bit
                                                       
     .dvp_clk                    (dvp_drv.dvp_clk                    ),//[ I] ,              1-bit: = ~active dvp vlk
     .dvp_vsync                  (dvp_drv.dvp_vsync                  ),//[ I] ,              1-bit
     .dvp_hsync                  (dvp_drv.dvp_hsync                  ),//[ I] ,              1-bit
     .dvp_data                   (dvp_drv.dvp_data                   ),//[ I] ,       P_DVP_DW-bit

     .o_lvds_sof                 ( w_lvds_sof                 ),//[ O] ,            1-bit
     .o_lvds_frm_sof             ( w_lvds_frm_sof             ),//[ O] , 1-bit
     .o_lvds_recv_data           ( w_lvds_recv_data           ),//[ O] , P_DATA_WIDTH-bit
     .o_lvds_recv_data_vld       ( w_lvds_recv_data_vld       ),//[ O] ,            1-bit

     .o_dvp_sof                  ( w_dvp_sof                  ),//[ O] ,            1-bit
     .o_dvp_recv_data            ( w_dvp_recv_data            ),//[ O] , P_DATA_WIDTH-bit
     .o_dvp_recv_data_vld        ( w_dvp_recv_data_vld        ),//[ O] ,            1-bit

     .o_trigger_ext              ( sa2364_drv.trigger_ext                ),//[ O] ,              1-bit
     .o_start_tdc_ext            ( sa2364_drv.start_tdc_ext              ),//[ O] ,              1-bit
     .o_stop_tdc_ext             ( sa2364_drv.stop_tdc_ext               ),//[ O] ,              1-bit

     .o_dfx_trg_width_err        ( w_dfx_trg_width_err        ),//[ O] ,              1-bit
     .o_dfx_trg_prd_err          ( w_dfx_trg_prd_err          ),//[ O] ,              1-bit
     .o_dfx_tdc_coarse_err       ( w_dfx_tdc_coarse_err       ),//[ O] , 1-bit
     .o_dfx_tdc_fine_err         ( w_dfx_tdc_fine_err         ),//[ O] ,              1-bit

     .o_dfx_tdc_pix_err          ( w_dfx_tdc_pix_err          ),//[ O] , 1-bit
     .o_dfx_vld_min_smp_times    ( w_dfx_vld_min_smp_times    ),//[ O] , P_DATA_WIDTH32-bit
     .o_dfx_vld_max_smp_times    ( w_dfx_vld_max_smp_times    ),//[ O] , P_DATA_WIDTH32-bit
     .o_dfx_vld_frame_cnt        ( w_dfx_vld_frame_cnt        ),//[ O] , P_DATA_WIDTH32-bit
     .o_dfx_smp_cnt              ( w_dfx_smp_cnt              ),//[ O] , P_DATA_WIDTH32-bit
     .o_dfx_lvds_fifo_overflow   ( w_dfx_lvds_fifo_overflow   ),//[ O] ,              1-bit
     .o_dfx_dvp_max_pix          ( w_dfx_dvp_max_pix          ),//[ O] , P_DATA_WIDTH32-bit
     .o_dfx_dvp_min_pix          ( w_dfx_dvp_min_pix          ),//[ O] , P_DATA_WIDTH32-bit
     .o_dfx_dvp_max_line         ( w_dfx_dvp_max_line         ),//[ O] , P_DATA_WIDTH32-bit
     .o_dfx_dvp_min_line         ( w_dfx_dvp_min_line         ),//[ O] , P_DATA_WIDTH32-bit
     .o_dfx_dvp_frame_cnt        ( w_dfx_dvp_frame_cnt        ),//[ O] , P_DATA_WIDTH32-bit
     .o_dfx_dvp_fifo_full        ( w_dfx_dvp_fifo_full        ),//[ O] ,              1-bit
     .o_dfx_dvp_fifo_overflow    ( w_dfx_dvp_fifo_overflow    ) //[ O] ,              1-bit
);

spad_task
#(
     .P_DATA_WIDTH   ( P_DATA_WIDTH    ),
     .P_DATA_WIDTH8  ( P_DATA_WIDTH8   ),
     .P_DATA_WIDTH16 ( P_DATA_WIDTH16  ),
     .P_DATA_WIDTH32 ( P_DATA_WIDTH32  ),
     .P_USR_CLK_FRQ  ( P_USR_CLK_FRQ   ),
     .P_HP_WR_CMD_AW ( P_HP_WR_CMD_AW  ),
     .P_HP_WR_CMD_BW ( P_HP_WR_CMD_BW  ),
     .P_LINE_NUM_DW  ( P_LINE_NUM_DW   ),
     .P_TIMEOUT_SET  ( P_TIMEOUT_SET   ),//unit:1ms
     .P_DFX_DW       ( P_DFX_DW        ) 
)
u003_spad_task
(
     .clk                    ( clk                    ),//[ I] ,              1-bit
     .rst                    ( rst                    ),//[ I] ,              1-bit
                                                       
     .i_cfg_data_byte        ( w_cfg_data_byte        ),//[ I] , P_DATA_WIDTH32-bit
     .i_cfg_wr_byte          ( w_cfg_wr_byte          ),//[ I] , P_DATA_WIDTH32-bit
     .i_cfg_slot_num         ( w_cfg_slot_num         ),//[ I] , P_DATA_WIDTH16-bit
     .i_usr_rst              ( w_usr_rst              ),//[ I] ,              1-bit
     .o_ddr_wr_eof           ( w_ddr_wr_done          ),//[ O] ,              1-bit
     .o_ddr_can_in           ( w_ddr_can_in           ),//[ O] ,              1-bit
     .o_ddr_wr_busy          ( w_ddr_wr_busy          ),//[ O] ,              1-bit

     .i_ddr_data_in_vld      ( w_ddr_data_in_vld      ),//[ I] ,              1-bit
     .i_ddr_data_in          ( w_ddr_data_in          ),//[ I] ,   P_DATA_WIDTH-bit
     .i_ddr_wr_sof           ( w_ddr_wr_sof           ),//[ I] ,              1-bit
     .i_ddr_wr_addr_base     ( w_ddr_wr_addr_base     ),//[ I] , P_DATA_WIDTH32-bit

     .i_hp_wr_cmd_rdy        (qhp_slv_ctrl.hp_wr_cmd_rdy        ),//[ I] ,              1-bit
     .o_hp_wr_cmd_vld        (qhp_slv_ctrl.hp_wr_cmd_vld        ),//[ O] ,              1-bit
     .o_hp_wr_cmd_addr       (qhp_slv_ctrl.hp_wr_cmd_addr       ),//[ O] , P_HP_WR_CMD_AW-bit
     .o_hp_wr_cmd_byte       (qhp_slv_ctrl.hp_wr_cmd_byte       ),//[ O] , P_HP_WR_CMD_BW-bit
     .i_hp_wr_data_rdy       (qhp_slv_ctrl.hp_wr_data_rdy       ),//[ I] ,              1-bit
     .o_hp_wr_data_vld       (qhp_slv_ctrl.hp_wr_data_vld       ),//[ O] ,              1-bit
     .o_hp_wr_data           (qhp_slv_ctrl.hp_wr_data           ),//[ O] ,   P_DATA_WIDTH-bit
     .i_dfx_empty_rd         (qhp_slv_ctrl.dfx_empty_rd         ),//[ I] ,              1-bit
     .i_dfx_full_wr          (qhp_slv_ctrl.dfx_full_wr          ),//[ I] ,              1-bit

     .o_dfx_err_empty_rd     ( w_dfx_err_empty_rd     ),//[ O] ,              1-bit
     .o_dfx_err_full_wr      ( w_dfx_err_full_wr      ),//[ O] ,              1-bit
//     .o_dfx_err_timeout      ( w_dfx_err_timeout      ),//[ O] ,              1-bit
     .o_dfx_err_rpt_req      ( w_dfx_err_rpt_req      ),//[ O] ,              1-bit
     .o_dfx_err_cfg_invalid  ( w_dfx_err_cfg_invalid  ),//[ O] ,              1-bit
     .o_dfx_sta_fsm          ( w_dfx_sta_fsm          ),//[ O] ,       P_DFX_DW-bit
     .o_dfx_mon_runtime      ( w_dfx_mon_runtime      ),//[ O] ,       P_DFX_DW-bit
     .o_dfx_mon_wr_byte_cnt  ( w_dfx_mon_wr_byte_cnt  ),//[ O] ,       P_DFX_DW-bit
     .o_dfx_mon_len_cnt      ( w_dfx_mon_len_cnt      ),//[ O] ,       P_DFX_DW-bit
     .o_dfx_mon_req_num      ( w_dfx_mon_req_num      ),//[ O] ,       P_DFX_DW-bit
     .o_dfx_mon_vld_req_cnt  ( w_dfx_mon_vld_req_cnt  ),//[ O] ,       P_DFX_DW-bit
     .o_dfx_mon_empty_rd_cnt ( w_dfx_mon_empty_rd_cnt ),//[ O] ,       P_DFX_DW-bit
     .o_dfx_mon_full_wr_cnt  ( w_dfx_mon_full_wr_cnt  ) //[ O] ,       P_DFX_DW-bit
);

spad_dfx
#(
     .P_DATA_WIDTH8  ( P_DATA_WIDTH8  ),
     .P_DATA_WIDTH16 ( P_DATA_WIDTH16 ),
     .P_DFX_DW       ( P_DFX_DW       ) 
)
u004_spad_dfx
(
     .clk                      ( clk                      ),//[ I] ,             1-bit
     .rst                      ( o_usr_rst                ),//[ I] ,             1-bit
     .i_work_start             ( w_work_start             ),//[ I] ,             1-bit

     .i_dfx_pack_resi          ( w_dfx_pack_resi          ),//[ I] ,             1-bit
     .i_dfx_sys_state          ( w_dfx_cur_state          ),//[ I] , P_DATA_WIDTH8-bit
     .i_dfx_trg_width_err      ( w_dfx_trg_width_err      ),//[ I] ,             1-bit
     .i_dfx_trg_prd_err        ( w_dfx_trg_prd_err        ),//[ I] ,             1-bit
     .i_dfx_tdc_coarse_err     ( w_dfx_tdc_coarse_err     ),//[ I] ,             1-bit
     .i_dfx_tdc_fine_err       ( w_dfx_tdc_fine_err       ),//[ I] ,             1-bit
     .i_dfx_wr_byte_err        ( w_dfx_wr_byte_err        ),//[ I] ,             1-bit

     .i_dfx_tdc_pix_err        ( w_dfx_tdc_pix_err        ),//[ I] ,             1-bit
     .i_dfx_slot_num_err       ( w_dfx_slot_num_err       ),//[ I] ,             1-bit
     .i_dfx_err_start          ( w_dfx_err_start          ),//[ I] ,             1-bit

     .i_dfx_vld_min_smp_times ( w_dfx_vld_min_smp_times ),//[ I] , P_DATA_WIDTH32-bit
     .i_dfx_vld_max_smp_times ( w_dfx_vld_max_smp_times ),//[ I] , P_DATA_WIDTH32-bit
     .i_dfx_vld_frame_cnt     ( w_dfx_vld_frame_cnt     ),//[ I] , P_DATA_WIDTH32-bit
     .i_dfx_smp_cnt           ( w_dfx_smp_cnt           ),//[ I] , P_DATA_WIDTH32-bit
     .i_dfx_lvds_fifo_full     ( w_dfx_lvds_fifo_full     ),//[ I] ,             1-bit
     .i_dfx_lvds_fifo_overflow ( w_dfx_lvds_fifo_overflow ),//[ I] ,             1-bit
     .i_dfx_dvp_fifo_full      ( w_dfx_dvp_fifo_full      ),//[ I] ,             1-bit
     .i_dfx_dvp_fifo_overflow  ( w_dfx_dvp_fifo_overflow  ),//[ I] ,             1-bit
     .i_dfx_ddr_irq_cnt        ( w_dfx_ddr_irq_cnt        ),//[ I] ,      P_DFX_DW-bit

     .i_dfx_err_empty_rd       ( w_dfx_err_empty_rd       ),//[ I] ,             1-bit
     .i_dfx_err_full_wr        ( w_dfx_err_full_wr        ),//[ I] ,             1-bit
     .i_dfx_err_timeout        ( w_dfx_err_timeout        ),//[ I] ,             1-bit
     .i_dfx_err_rpt_req        ( w_dfx_err_rpt_req        ),//[ I] ,             1-bit
     .i_dfx_err_cfg_invalid    ( w_dfx_err_cfg_invalid    ),//[ I] ,             1-bit
     .i_dfx_sta_fsm            ( w_dfx_sta_fsm            ),//[ I] ,      P_DFX_DW-bit
     .i_dfx_mon_runtime        ( w_dfx_mon_runtime        ),//[ I] ,      P_DFX_DW-bit
     .i_dfx_mon_wr_byte_cnt    ( w_dfx_mon_wr_byte_cnt    ),//[ I] ,      P_DFX_DW-bit
     .i_dfx_mon_len_cnt        ( w_dfx_mon_len_cnt        ),//[ I] ,      P_DFX_DW-bit
     .i_dfx_mon_req_num        ( w_dfx_mon_req_num        ),//[ I] ,      P_DFX_DW-bit
     .i_dfx_mon_vld_req_cnt    ( w_dfx_mon_vld_req_cnt    ),//[ I] ,      P_DFX_DW-bit
     .i_dfx_mon_empty_rd_cnt   ( w_dfx_mon_empty_rd_cnt   ),//[ I] ,      P_DFX_DW-bit
     .i_dfx_mon_full_wr_cnt    ( w_dfx_mon_full_wr_cnt    ),//[ I] ,      P_DFX_DW-bit

     .o_dfx_sample_err         ( w_dfx_sample_err         ),//[ O] ,      P_DFX_DW-bit
     .o_dfx_cfg_err            ( w_dfx_cfg_err            ),//[ O] ,      P_DFX_DW-bit
     .o_dfx_sys_state          ( w_dfx_sys_state          ),//[ O] , P_DATA_WIDTH8-bit
     .o_dfx_err_irq_cnt        ( w_dfx_err_irq_cnt        ),//[ O] ,      P_DFX_DW-bit
     .o_dfx_lvds_tdc_pix_num   ( w_dfx_lvds_tdc_pix_num   ),//[ O] , P_DATA_WIDTH16-bit
     .o_dfx_lvds_tdc_num       ( w_dfx_lvds_tdc_num       ),//[ O] , P_DATA_WIDTH16-bit
     .o_dfx_lvds_frame_num     ( w_dfx_lvds_frame_num     ),//[ O] , P_DATA_WIDTH16-bit
     .o_dfx_lvds_smp_cnt      ( w_dfx_lvds_smp_cnt      ),//[ O] ,       P_DFX_DW-bit
     .o_dfx_prtn               ( w_dfx_prtn               ) //[ O] ,             1-bit
);

spad_fake_core
#(
     .P_SIM_EN       ( P_SIM_EN       ),
     .P_DATA_WIDTH   ( P_DATA_WIDTH   ),
     .P_DATA_WIDTH8  ( P_DATA_WIDTH8  ),
     .P_DATA_WIDTH16 ( P_DATA_WIDTH16 ) 
)
u005_spad_fake_core
(
     .clk             ( clk              ),//[ I] ,              1-bit
     .rst             ( o_usr_rst        ),//[ I] ,              1-bit

     .i_work_start    ( w_work_start     ),//[ I] ,              1-bit
     .i_sys_stop      ( w_sys_stop       ),//[ I] ,              1-bit
     .i_data_can_out  ( w_fifo_can_rd    ),//[ I] ,              1-bit
     .i_cfg_data_type ( w_cfg_data_type  ),//[ I] ,              1-bit
     .i_cfg_lvds_type ( w_cfg_lvds_type  ),//[ I] ,              1-bit
     .i_work_frame    ( w_work_frame     ),//[ I] ,  P_DATA_WIDTH8-bit
     .i_cfg_pic_num   ( w_pic_num        ),//[ I] ,  P_DATA_WIDTH8-bit
     .i_cfg_slot_num  ( w_cfg_slot_num   ),//[ I] , P_DATA_WIDTH16-bit

     .o_frame_sof     ( w_fake_frame_sof ),//[ O] ,              1-bit
     .o_data_vld      ( w_fake_data_vld  ),//[ O] ,              1-bit
     .o_data          ( w_fake_data      ) //[ O] ,   P_DATA_WIDTH-bit
);

genvar i;
generate 

  for(i = 0 ; i < P_DFX_LVDS_LANE; i = i + 1) begin : u_dfx_ibuf
    IBUFDS #(
      .DIFF_TERM   ("FALSE"  ), // Differential Termination
      .IBUF_LOW_PWR("TRUE"   ), // Low power="TRUE", Highest performance="FALSE" 
      .IOSTANDARD  ("DEFAULT")  // Specify the input I/O standard
    ) 
    u006_dfx_ibufds_inst
    (
      .O  (lvds_drv.dfx_lvds[i] ),// Buffer output
      .I  (lvds_drv.lvds_dfx_p[i] ),// Diff_p buffer input (connect directly to top-level port)
      .IB (lvds_drv.lvds_dfx_n[i] ) // Diff_n buffer input (connect directly to top-level port)
    );
  end

endgenerate 

endmodule 

