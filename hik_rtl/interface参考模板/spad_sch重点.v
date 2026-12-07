//////////////////////////////////////////////////////////////
//Company:      hikvision
//Engineer:     yanruqi
// 
//Created Time: 2025/04/15 00:46
//File Name:    spad_sch.v
//Project Name: spad_core
//Target Devices: Ultrascale
//Tool Versions: Vivado 2021.2
//Descriprition: system schedual module,lock param and provide ctrl signal
//Additional Comments :
//      V0.5.0  2025/04/15 00:46 yanruqi
//              1. create file
////////////////////////////////////////////////////////////
module spad_sch
#(
  parameter          P_USR_CLK_FRQ  = 200, 
  parameter          P_TIMEOUT_SET  = 5, 
  parameter          P_DATA_WIDTH   = 16, 
  parameter          P_DATA_WIDTH8  = 8 , 
  parameter          P_DATA_WIDTH16 = 16, 
  parameter          P_DATA_WIDTH32 = 32, 
  parameter          P_DFX_DW       = 32 
)
(
  input  wire                                         clk                    , 
  input  wire                                         rst                    , 

  input  wire                                         i_fake_pack_sof        , 
  input  wire                                         i_fake_frame_sof       , 
  input  wire                                         i_fake_data_vld        , 
  input  wire          [P_DATA_WIDTH16 -1:0]          i_fake_data            , 

  output wire                                         o_sys_stop             , 
  output wire                                         o_stop_irq             , 
  input  wire                                         i_ddr_wr_done          , 

//  input  wire                                         i_fake_en              , 
//  input  wire                                         i_usr_rst              , 
//  input  wire                                         i_work_start           , 
//  input  wire                                         i_work_stop            , 
//  output wire                                         o_work_busy            , 
//  input  wire          [P_DATA_WIDTH8  -1:0]          i_work_frame           , 
//  input  wire          [P_DATA_WIDTH8  -1:0]          i_cfg_pic_num          , 
//  input  wire                                         i_cfg_lvds_type        , //0:1C2D ,1:1C4D
//  input  wire          [P_DATA_WIDTH32 -1:0]          i_cfg_wr_byte          , 
//  input  wire          [P_DATA_WIDTH16 -1:0]          i_cfg_slot_num         , 
//  input  wire          [P_DATA_WIDTH32 -1:0]          i_cfg_data_byte        , 
//  input  wire                                         i_cfg_data_type        , //0:lvds rcv , 1:dvp rcv
//  input  wire          [P_DATA_WIDTH32 -1:0]          i_cfg_wr_baseaddr      , 
  cfg_port cfg_sch ,

  input  wire                                         i_lvds_sof             , 
  input  wire                                         i_lvds_frm_sof         , 
  input  wire          [P_DATA_WIDTH   -1:0]          i_lvds_recv_data       , 
  input  wire                                         i_lvds_recv_data_vld   , 

  input  wire                                         i_dvp_sof              , 
  input  wire                                         i_dvp_frm_sof          , 
  input  wire          [P_DATA_WIDTH   -1:0]          i_dvp_recv_data        , 
  input  wire                                         i_dvp_recv_data_vld    , 

  output wire                                         o_ddr_wr_sof           , 
  output wire          [P_DATA_WIDTH32 -1:0]          o_ddr_wr_addr_base     , 
//  output wire          [P_DATA_WIDTH32 -1:0]          o_irq_pack_baseaddr    , 
  output wire                                         o_ddr_data_in_vld      , 
  output wire          [P_DATA_WIDTH   -1:0]          o_ddr_data_in          , 
  input  wire                                         i_ddr_can_in           , 
  input  wire                                         i_ddr_wr_busy          , 
  output wire                                         o_fifo_can_rd          , 
  output wire                                         o_pack_wr_done         , 
  output wire                                         o_slv_stop             , 

  output wire          [P_DATA_WIDTH32 -1:0]          o_ddr_irq_cnt          , 
  output wire                                         o_ddr_irq              , 
  output wire                                         o_usr_rst              , 
  output wire                                         o_dfx_wr_byte_err      , 
  output wire                                         o_dfx_ddr_timeout_err  , 
  output wire          [P_DFX_DW       -1:0]          o_dfx_max_vld_time     , 
  output wire          [P_DFX_DW       -1:0]          o_dfx_min_vld_time     , 
  output wire          [P_DFX_DW       -1:0]          o_dfx_max_invld_time   , 
  output wire          [P_DFX_DW       -1:0]          o_dfx_min_invld_time   , 
  output wire                                         o_dfx_pack_resi        , 
  output wire          [P_DATA_WIDTH8  -1:0]          o_dfx_sys_state         
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_IRQ_WDT_NUM    = 25                      ; //175ns
localparam          LP_IRQ_WDT_NUM_DW = $clog2(LP_IRQ_WDT_NUM+1); 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
//************************************ inst port ************************************//
wire                                       w_pic_sof       ; 
wire                                       w_recv_data_vld ; 
wire          [P_DATA_WIDTH -1:0]          w_recv_data     ; 
wire  w_ddr_wr_req ;
wire  w_ddr_wr_acp ;

//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//cfg_port cfg_sch_con(cfg_sch);

//assign cfg_sch_con = cfg_sch;

spad_sys_sch
#(
     .P_DATA_WIDTH   ( P_DATA_WIDTH   ),
     .P_DATA_WIDTH8  ( P_DATA_WIDTH8  ),
     .P_DATA_WIDTH16 ( P_DATA_WIDTH16 ),
     .P_DATA_WIDTH32 ( P_DATA_WIDTH32 ),
     .P_DFX_DW       ( P_DFX_DW       ) 
)
u000_spad_sys_sch
(
     .clk                  ( clk                  ),//[ I] ,              1-bit
     .rst                  ( rst                  ),//[ I] ,              1-bit

     .i_fake_frame_sof     ( i_fake_frame_sof     ),//[ I] ,              1-bit
     .i_fake_data_vld      ( i_fake_data_vld      ),//[ I] ,              1-bit
     .i_fake_data          ( i_fake_data          ),//[ I] , P_DATA_WIDTH16-bit

//     .i_fake_en            ( i_fake_en            ),//[ I] ,              1-bit
//     .i_usr_rst            ( i_usr_rst            ),//[ I] ,              1-bit
//     .i_work_start         ( i_work_start         ),//[ I] ,              1-bit
//     .i_work_stop          ( i_work_stop          ),//[ I] ,              1-bit
//     .o_work_busy          ( o_work_busy          ),//[ O] ,              1-bit
//     .i_work_frame         ( i_work_frame         ),//[ I] ,  P_DATA_WIDTH8-bit
//     .i_cfg_pic_num        ( i_cfg_pic_num        ),//[ I] ,  P_DATA_WIDTH8-bit
//     .i_cfg_data_byte      ( i_cfg_data_byte      ),//[ I] , P_DATA_WIDTH32-bit
//     .i_cfg_data_type      ( i_cfg_data_type      ),//[ I] ,              1-bit: 0:lvds rcv , 1:dvp rcv
     .cfg_sys_sch   (cfg_sch.cfg_slv),

     .o_sys_stop           ( o_sys_stop           ),//[ O] ,              1-bit
     .o_stop_irq           ( o_stop_irq           ),//[ O] ,              1-bit

     .o_pic_sof            ( w_pic_sof            ),//[ O] ,              1-bit
     .o_recv_data_vld      ( w_recv_data_vld      ),//[ O] ,              1-bit
     .o_recv_data          ( w_recv_data          ),//[ O] ,   P_DATA_WIDTH-bit

     .i_ddr_wr_req         ( w_ddr_wr_req         ),//[ I] , 1-bit
     .o_ddr_wr_acp         ( w_ddr_wr_acp         ),//[ O] , 1-bit
     .i_ddr_wr_done        ( i_ddr_wr_done        ),//[ I] ,              1-bit

     .i_lvds_frm_sof       ( i_lvds_frm_sof       ),//[ I] ,              1-bit
     .i_lvds_recv_data     ( i_lvds_recv_data     ),//[ I] ,   P_DATA_WIDTH-bit
     .i_lvds_recv_data_vld ( i_lvds_recv_data_vld ),//[ I] ,              1-bit

     .i_dvp_sof            ( i_dvp_sof            ),//[ I] ,              1-bit
     .i_dvp_recv_data      ( i_dvp_recv_data      ),//[ I] ,   P_DATA_WIDTH-bit
     .i_dvp_recv_data_vld  ( i_dvp_recv_data_vld  ),//[ I] ,              1-bit

     .i_ddr_can_in         ( i_ddr_can_in         ),//[ I] ,              1-bit
     .o_fifo_can_rd        ( o_fifo_can_rd        ),//[ O] ,              1-bit
     .o_pack_wr_done       ( o_pack_wr_done       ),//[ O] ,              1-bit
     .o_slv_stop       ( o_slv_stop       ),//[ O] ,              1-bit

     .o_usr_rst            ( o_usr_rst            ),//[ O] ,              1-bit
     .o_dfx_pack_resi      ( o_dfx_pack_resi      ),//[ O] ,              1-bit
     .o_dfx_sys_state      ( o_dfx_sys_state      ) //[ O] ,  P_DATA_WIDTH8-bit
);

spad_dma_sch
#(
     .P_USR_CLK_FRQ  ( P_USR_CLK_FRQ  ),
     .P_TIMEOUT_SET  ( P_TIMEOUT_SET  ),
     .P_DATA_WIDTH   ( P_DATA_WIDTH   ),
     .P_DATA_WIDTH8  ( P_DATA_WIDTH8  ),
     .P_DATA_WIDTH16 ( P_DATA_WIDTH16 ),
     .P_DATA_WIDTH32 ( P_DATA_WIDTH32 ),
     .P_DFX_DW       ( P_DFX_DW       ) 
)
u001_spad_dma_sch
(
     .clk                  ( clk                  ),//[ I] ,              1-bit
     .rst                  ( rst                  ),//[ I] ,              1-bit

//     .i_usr_rst            ( i_usr_rst            ),//[ I] ,              1-bit
//     .i_work_start         ( i_work_start         ),//[ I] ,              1-bit
//     .i_work_busy          ( o_work_busy    ),//[ I] ,              1-bit
//     .i_cfg_wr_byte        ( i_cfg_wr_byte        ),//[ I] , P_DATA_WIDTH32-bit
//     .i_cfg_data_byte      ( i_cfg_data_byte      ),//[ I] , P_DATA_WIDTH32-bit
//     .i_cfg_wr_baseaddr    ( i_cfg_wr_baseaddr    ),//[ I] , P_DATA_WIDTH32-bit
     .cfg_dma_sch   (cfg_sch.cfg_device),
//     .m_cfg_dma_sch   (cfg_sch_dma),

     .i_sys_stop           ( o_sys_stop           ),//[ O] ,              1-bit
     .i_ddr_wr_done        ( i_ddr_wr_done        ),//[ I] ,              1-bit
     .i_pic_sof            ( w_pic_sof            ),//[ I] ,              1-bit
     .i_recv_data_vld      ( w_recv_data_vld      ),//[ I] ,              1-bit
     .i_recv_data          ( w_recv_data          ),//[ I] ,   P_DATA_WIDTH-bit

     .i_ddr_wr_busy        ( i_ddr_wr_busy        ),//[ I] , 1-bit
     .o_ddr_wr_req         ( w_ddr_wr_req         ),//[ O] , 1-bit
     .i_ddr_wr_acp         ( w_ddr_wr_acp         ),//[ I] , 1-bit
     .o_ddr_wr_sof         ( o_ddr_wr_sof         ),//[ O] ,              1-bit
     .o_ddr_wr_addr_base   ( o_ddr_wr_addr_base   ),//[ O] , P_DATA_WIDTH32-bit
//     .o_irq_pack_baseaddr  ( o_irq_pack_baseaddr  ),//[ O] , P_DATA_WIDTH32-bit
     .o_ddr_data_in_vld    ( o_ddr_data_in_vld    ),//[ O] ,              1-bit
     .o_ddr_data_in        ( o_ddr_data_in        ),//[ O] ,   P_DATA_WIDTH-bit

     .o_ddr_irq_cnt        ( o_ddr_irq_cnt        ),//[ O] , P_DATA_WIDTH32-bit
     .o_ddr_irq            ( o_ddr_irq            ),//[ O] ,              1-bit
     .o_dfx_wr_byte_err    ( o_dfx_wr_byte_err    ),//[ O] ,              1-bit
     .o_dfx_ddr_timeout_err( o_dfx_ddr_timeout_err),//[ O] ,              1-bit
     .o_dfx_max_vld_time   ( o_dfx_max_vld_time   ),//[ O] ,       P_DFX_DW-bit
     .o_dfx_min_vld_time   ( o_dfx_min_vld_time   ),//[ O] ,       P_DFX_DW-bit
     .o_dfx_max_invld_time ( o_dfx_max_invld_time ),//[ O] ,       P_DFX_DW-bit
     .o_dfx_min_invld_time ( o_dfx_min_invld_time ) //[ O] ,       P_DFX_DW-bit
);

endmodule 
