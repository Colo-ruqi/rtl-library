//////////////////////////////////////////////////////////////
//Company:      hikvision
//Engineer:     yanruqi
// 
//Created Time: 2025/04/12 00:53
//File Name:    spad_apb_slv.v
//Project Name: spad_core
//Target Devices: Ultrascale
//Tool Versions: Vivado 2021.2
//Descriprition:
//  APB module ,user configure param and read dfx
//Additional Comments :
//      V0.5.0  2025/04/12 00:53 yanruqi
//              1. create file
////////////////////////////////////////////////////////////
module spad_apb_slv
#(
  parameter          P_INFO_VERSION    = 32'h0001_0000, // version_num
  parameter          P_INFO_BUILD_DATA = 32'h2023_0817, // version_date

  parameter          P_DATA_WIDTH8     = 8            , 
  parameter          P_DATA_WIDTH16    = 16           , 
  parameter          P_DATA_WIDTH32    = 32           , 

  parameter          P_LVDS_DLY_DW  = 3 , 
  parameter          P_MODE_DW         = 1            , 
  parameter          P_FINE_DLY_DW     = 5            , 
  parameter          P_LVDS_SYNC_DW    = 7           , 

  parameter          P_APB_ADDR_WIDTH  = 32           , 
  parameter          P_APB_DATA_WIDTH  = 32           , 
  parameter          P_DFX_DW          = 32            
)
(
  //  APB interface
//  input  wire                                           apb_clk                     , 
//  input  wire                                           apb_rst                     , 
//  input  wire          [P_APB_ADDR_WIDTH -1:0]          apb_paddr                   , 
//  input  wire                                           apb_psel                    , 
//  input  wire                                           apb_penable                 , 
//  input  wire                                           apb_pwrite                  , 
//  input  wire          [P_APB_DATA_WIDTH -1:0]          apb_pwdata                  , 
//  output reg                                            apb_pready             = 'd0, 
//  output reg           [P_APB_DATA_WIDTH -1:0]          apb_prdata             = 'd0, 
//  output reg                                            apb_pslverr            = 'd0, 
  apb_port.apb_slv apb_slv_dest ,
  
//  //  cfg cmd
  input  wire                                           i_ddr_wr_done               , 
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  input  wire                                           cfg_apb_slv.work_busy                 , 
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg                                            cfg_apb_slv.work_start           = 'd0, 
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg                                            cfg_apb_slv.work_stop            = 'd0, 
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg                                            cfg_apb_slv.usr_rst              = 'd0, 
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_MODE_DW        -1:0]          cfg_apb_slv.work_mode            = 'd0, //0:master ,1:slv ,2:tdc
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DATA_WIDTH8    -1:0]          cfg_apb_slv.work_frame           = 'd0, 

//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DATA_WIDTH8    -1:0]          cfg_apb_slv.cfg_tdc_coarse_dly   = 'd0, 
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_FINE_DLY_DW    -1:0]          cfg_apb_slv.cfg_tdc_fine_dly     = 'd0, //only support 0~93
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_FINE_DLY_DW    -1:0]          cfg_apb_slv.cfg_tdc_start_compensate     = 'd0, //only support 0~93
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DATA_WIDTH8    -1:0]          cfg_apb_slv.cfg_pic_num          = 'd0,
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DATA_WIDTH16   -1:0]          cfg_apb_slv.cfg_slv_trg_width    = 'd0, //need lager than 4
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DATA_WIDTH32   -1:0]          cfg_apb_slv.cfg_slv_trg_prd      = 'd0, //lager than 2500ns
//  output wire                                           cfg_apb_slv.cfg_spi_sel               , //spi slave mux,0:SA2364 chip ,1:DAC chip

//  //---------------------- data rcv --------------------------------//
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg                                            cfg_apb_slv.cfg_fake_en          = 'd0,
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg                                            cfg_apb_slv.cfg_data_type        = 'd0, //0:lvds rcv , 1:dvp rcv
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DATA_WIDTH32   -1:0]          cfg_apb_slv.cfg_data_byte        = 'd0, 
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DATA_WIDTH32   -1:0]          cfg_apb_slv.cfg_wr_byte          = 'd0, 
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DATA_WIDTH16   -1:0]          cfg_apb_slv.cfg_slot_num         = 'd0, 
//  output reg           [P_LVDS_DLY_DW    -1:0]          cfg_apb_slv.cfg_lvds_tap         = 'd0, 
//  output reg           [P_LVDS_SYNC_DW   -1:0]          cfg_apb_slv.cfg_vld_sav          = 'd0, 
//  output reg           [P_LVDS_SYNC_DW   -1:0]          cfg_apb_slv.cfg_vld_eav          = 'd0, 
//  output reg           [P_LVDS_SYNC_DW   -1:0]          cfg_apb_slv.cfg_invld_sav        = 'd0, 
//  output reg           [P_LVDS_SYNC_DW   -1:0]          cfg_apb_slv.cfg_invld_eav        = 'd0, 
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg                                            cfg_apb_slv.cfg_lvds_type        = 'd0, //0:1C2D ,1:1C4D
//  output reg                                            cfg_apb_slv.cfg_lvds_clk_sel     = 'd0, //0:rise edge first ,0:fall edge first
//  output reg           [P_DATA_WIDTH16   -1:0]          cfg_apb_slv.cfg_lvds_tdc_pix_num = 'd0, //use for dfx
//  output reg                                            cfg_apb_slv.cfg_dvp_sync_pol     = 'd0, //0:low active ,1:high active
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DATA_WIDTH32   -1:0]          cfg_apb_slv.cfg_wr_baseaddr      = 'd0, 

//  //---------------------- IRQ --------------------------------//
//(* dont_touch="true" *)(* MARK_DEBUG="true" *)  input  wire          [P_DATA_WIDTH32   -1:0]          cfg_apb_slv.irq_pack_baseaddr         , 
//  input  wire          [P_DATA_WIDTH32   -1:0]          cfg_apb_slv.i_irq_frame_num             , 
  cfg_port.cfg_master cfg_apb_slv ,

  //---------------------- DFX --------------------------------//
  output wire                                           o_dfx_err_start             , 
  input  wire                                           i_dfx_prtn                  , 
  input  wire          [P_DFX_DW   -1:0]          i_dfx_sample_err            , 
  input  wire          [P_DFX_DW   -1:0]          i_dfx_cfg_err               , 
  input  wire          [P_DFX_DW   -1:0]          i_dfx_err_frame             , 
  input  wire          [P_DFX_DW   -1:0]          i_dfx_tdc_pix_num           , 
  input  wire          [P_DFX_DW   -1:0]          i_dfx_tdc_num               , 
  input  wire          [P_DFX_DW   -1:0]          i_dfx_frame_num             , 
  input  wire          [P_DFX_DW   -1:0]          i_dfx_lvds_smp_cnt          , 

  input  wire          [P_DFX_DW   -1:0]          i_dfx_dvp_max_pix            , 
  input  wire          [P_DFX_DW   -1:0]          i_dfx_dvp_min_pix            , 
  input  wire          [P_DFX_DW   -1:0]          i_dfx_dvp_max_line           , 
  input  wire          [P_DFX_DW   -1:0]          i_dfx_dvp_min_line           , 
  input  wire          [P_DFX_DW   -1:0]          i_dfx_dvp_frame_cnt          , 
  input  wire          [P_DATA_WIDTH8    -1:0]          i_dfx_sys_state              
);

//==============================================================================
//  PARAMETER
//==============================================================================
// APB address bit range choose
localparam          LP_SUB_APB_ADDR_LSB          = 0       ; // apb addr
localparam          LP_SUB_APB_ADDR_MSB          = 12      ; // apb addr

// num of pulse and param register type
localparam          LP_PARAM_REG_NUM             = 25      ; // parameter 
localparam          LP_PULSE_REG_NUM             = 3       ; // pulse 

//  APB address
localparam          LP_ADDR_BUILD_DATA           = 'h000   ; //  RO
localparam          LP_ADDR_BUILD_VER            = 'h004   ; //  RO

//cmd
localparam          LP_ADDR_WORK_START           = 'h010   ; //  WO
localparam          LP_ADDR_WORK_STOP            = 'h014   ; //  WO
localparam          LP_ADDR_WORK_BUSY            = 'h018   ; //  RO
localparam          LP_ADDR_WORK_MODE            = 'h01C   ; //  R/W
localparam          LP_ADDR_WORK_FRAME           = 'h020   ; //  R/W
localparam          LP_ADDR_CFG_INIT             = 'h024   ; //  WO
localparam          LP_ADDR_FAKE_FLG             = 'h028   ; //  R/W
localparam          LP_ADDR_ONE_FRAME            = 'h02C   ; //  R/W

//param of sense
localparam          LP_ADDR_CFG_TDC_COARSE_DLY   = 'h100   ; //  R/W
localparam          LP_ADDR_CFG_TDC_FINE_DLY     = 'h104   ; //  R/W
localparam          LP_ADDR_CFG_SLV_TRG_WIDTH    = 'h108   ; //  R/W
localparam          LP_ADDR_CFG_SLV_TRG_PRD      = 'h10C   ; //  R/W
localparam          LP_ADDR_CFG_SPI_SEL          = 'h110   ; //  R/W
localparam          LP_ADDR_CFG_TDC_START_COMPS  = 'h114   ; //  R/W

localparam          LP_ADDR_CFG_DATA_TYPE        = 'h200   ; //  R/W
localparam          LP_ADDR_CFG_DATA_BYTE        = 'h204   ; //  R/W
localparam          LP_ADDR_CFG_WR_BYTE          = 'h208   ; //  R/W
localparam          LP_ADDR_CFG_SLOT_NUM         = 'h20C   ; //  R/W
localparam          LP_ADDR_CFG_VLD_SAV          = 'h210   ; //  R/W
localparam          LP_ADDR_CFG_VLD_EAV          = 'h214   ; //  R/W
localparam          LP_ADDR_CFG_INVLD_SAV        = 'h218   ; //  R/W
localparam          LP_ADDR_CFG_INVLD_EAV        = 'h21C   ; //  R/W
localparam          LP_ADDR_CFG_LVDS_TYPE        = 'h220   ; //  R/W
localparam          LP_ADDR_CFG_LVDS_CLK_SEL     = 'h224   ; //  R/W
localparam          LP_ADDR_CFG_LVDS_TDC_PIX_NUM = 'h228   ; //  R/W
localparam          LP_ADDR_CFG_DVP_SYNC_POL     = 'h22C   ; //  R/W
localparam          LP_ADDR_CFG_WR_BASEADDR      = 'h230   ; //  R/W
localparam          LP_ADDR_CFG_PIC_NUM          = 'h234   ; //  R/W
localparam          LP_ADDR_CFG_LVDS_DLY         = 'h238   ; //  R/W

//IRQ
localparam          LP_ADDR_IRQ_PACK_BASEADDR    = 'h300   ; //  RO
localparam          LP_ADDR_IRQ_FRAME_NUM        = 'h304   ; //  RO

//DFX
localparam          LP_ADDR_DFX_PRTN             = 'h400   ; //  RO
localparam          LP_ADDR_DFX_CFG_ERR          = 'h404   ; //  RO
localparam          LP_ADDR_DFX_SAMPLE_ERR       = 'h408   ; //  RO
localparam          LP_ADDR_DFX_LVDS_PIX_NUM     = 'h40C   ; //  RO
localparam          LP_ADDR_DFX_LVDS_LINE_NUM    = 'h410   ; //  RO
localparam          LP_ADDR_DFX_LVDS_FRAME_NUM   = 'h414   ; //  RO
localparam          LP_ADDR_DFX_SYS_STATE        = 'h418   ; //  RO
localparam          LP_ADDR_DFX_LVDS_SMP_CNT     = 'h41C   ; //  RO

localparam          LP_ADDR_DFX_DVP_MAX_PIX      = 'h420   ; //  RO
localparam          LP_ADDR_DFX_DVP_MIN_PIX      = 'h424   ; //  RO
localparam          LP_ADDR_DFX_DVP_MAX_LINE     = 'h428   ; //  RO
localparam          LP_ADDR_DFX_DVP_MIN_LINE     = 'h42C   ; //  RO
localparam          LP_ADDR_DFX_DVP_FAME         = 'h430   ; //  RO

//APB initial value 
localparam          LP_INIT_WORK_MODE            = 'd0     ; // W/R
localparam          LP_INIT_WORK_FRAME           = 'd0     ; // W/R
localparam          LP_INIT_TDC_COARSE_DLY       = 'd1     ; // W/R
localparam          LP_INIT_TDC_FINE_DLY         = 'd0     ; // W/R
localparam          LP_INIT_TDC_START_COMPS      = 'd0     ; // W/R
localparam          LP_INIT_SLV_TRG_WIDTH        = 'd8     ; // W/R
localparam          LP_INIT_SLV_TRG_PRD          = 'd500000; // W/R
localparam          LP_INIT_SPI_SEL              = 'd0     ; // W/R
localparam          LP_INIT_DATA_TYPE            = 'd0     ; // W/R
localparam          LP_INIT_DATA_BYTE            = 'h3C00000; // W/R
localparam          LP_INIT_WR_BYTE              = 'h3C00000; // W/R
localparam          LP_INIT_SLOT_NUM             = 'd1     ; // W/R
localparam          LP_INIT_VLD_SAV              = 'h800   ; // W/R
localparam          LP_INIT_VLD_EAV              = 'h9D0   ; // W/R
localparam          LP_INIT_INVLD_SAV            = 'hAB0   ; // W/R
localparam          LP_INIT_INVLD_EAV            = 'hB60   ; // W/R
localparam          LP_INIT_LVDS_TYPE            = 'd1     ; // W/R
localparam          LP_INIT_LVDS_CLK_SEL         = 'd0     ; // W/R
localparam          LP_INIT_LVDS_TDC_PIX_NUM     = 'd96    ; // W/R
localparam          LP_INIT_DVP_SYNC_POL         = 'd0     ; // W/R
localparam          LP_INIT_WR_BASEADDR          = 'h1000_0000; // W/R
localparam          LP_INIT_FAKE_EN              = 'd0     ; // W/R
localparam          LP_INIT_ONE_FRAME            = 'd0     ; // W/R
localparam          LP_INIT_PIC_NUM              = 'd1     ; // W/R
localparam          LP_INIT_LVDS_DLY             = 'd0     ; // W/R

//------------------------------------------------------------------------------
//  Write Register Select
//------------------------------------------------------------------------------
reg           [LP_PULSE_REG_NUM -1:0]          r_pulse_reg                             = 'd0 ; 
reg           [P_APB_DATA_WIDTH -1:0]          r_param_reg      [0:LP_PARAM_REG_NUM-1]       ; 
reg                                            r_work_start                            = 'd0 ; 
reg                                            r_work_start_d1                         = 'd0 ; 
reg                                            r_work_start_d2                         = 'd0 ; 
reg                                            r_work_start_d3                         = 'd0 ; 
reg                                            r_usr_rst_tmp                           = 'd0 ; 
reg                                            r_one_frame                             = 'd0 ; 
reg                                            r_start_err                             = 'd0 ; 
reg                                            r_err_stop                              = 'd0 ; 
reg                                            r_apb_pready                              = 'd0 ; 
reg           [P_APB_DATA_WIDTH -1:0]          r_apb_prdata             = 'd0;
reg                                            r_apb_pslverr                              = 'd0 ; 

//------------------------------------------------------------------------------
//  Write or Read Operationss
//------------------------------------------------------------------------------
wire                                           w_apb_wr_ops                             ; 
wire                                           w_apb_rd_ops                             ; 
wire          [LP_PULSE_REG_NUM -1:0]          w_sel_pulse_reg                          ; 
wire          [LP_PARAM_REG_NUM -1:0]          w_sel_param_reg                          ; 
wire          [P_APB_DATA_WIDTH -1:0]          w_param_init_val  [0:LP_PARAM_REG_NUM-1] ; 

//==============================================================================
//  LOGIC PART
//==============================================================================
//##[1]
assign w_apb_wr_ops = apb_slv_dest.apb_psel &   apb_slv_dest.apb_penable  &   apb_slv_dest.apb_pwrite    ; // start write
assign w_apb_rd_ops = apb_slv_dest.apb_psel & (~apb_slv_dest.apb_penable) & (~apb_slv_dest.apb_pwrite)   ; // start read

//##[LP_PULSE_REG_NUM]
//  select APB address
assign w_sel_pulse_reg[ 0]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_WORK_START  );  //  WO
assign w_sel_pulse_reg[ 1]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_WORK_STOP   );  //  WO
assign w_sel_pulse_reg[ 2]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_INIT    );  //  WO

//##[LP_PARAM_REG_NUM]
assign w_sel_param_reg[ 0]   = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_WORK_MODE   );  //  WR
assign w_sel_param_reg[ 1]   = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_WORK_FRAME   );  //  WR
assign w_sel_param_reg[ 2]   = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_TDC_COARSE_DLY   );  //  WR
assign w_sel_param_reg[ 3]   = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_TDC_FINE_DLY     );  //  WR
assign w_sel_param_reg[ 4]   = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_SLV_TRG_WIDTH    );  //  WR
assign w_sel_param_reg[ 5]   = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_SLV_TRG_PRD      );  //  WR
assign w_sel_param_reg[ 6]   = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_SPI_SEL          );  //  WR
assign w_sel_param_reg[ 7]   = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_DATA_TYPE        );  //  WR
assign w_sel_param_reg[ 8]   = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_DATA_BYTE        );  //  WR
assign w_sel_param_reg[ 9]   = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_WR_BYTE          );  //  WR
assign w_sel_param_reg[ 10]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_SLOT_NUM         );  //  WR
assign w_sel_param_reg[ 11]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_VLD_SAV          );  //  WR
assign w_sel_param_reg[ 12]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_VLD_EAV          );  //  WR
assign w_sel_param_reg[ 13]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_INVLD_SAV        );  //  WR
assign w_sel_param_reg[ 14]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_INVLD_EAV        );  //  WR
assign w_sel_param_reg[ 15]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_LVDS_TYPE        );  //  WR
assign w_sel_param_reg[ 16]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_LVDS_CLK_SEL     );  //  WR
assign w_sel_param_reg[ 17]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_LVDS_TDC_PIX_NUM );  //  WR
assign w_sel_param_reg[ 18]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_DVP_SYNC_POL     );  //  WR
assign w_sel_param_reg[ 19]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_WR_BASEADDR      );  //  WR
assign w_sel_param_reg[ 20]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_FAKE_FLG             );  //  WR
assign w_sel_param_reg[ 21]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_ONE_FRAME            );  //  WR
assign w_sel_param_reg[ 22]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_TDC_START_COMPS  );  //  WR
assign w_sel_param_reg[ 23]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_PIC_NUM  );  //  WR
assign w_sel_param_reg[ 24]  = ( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] == LP_ADDR_CFG_LVDS_DLY  );  //  WR

//##[P_APB_DATA_WIDTH,0,LP_PARAM_REG_NUM]
// init param
assign w_param_init_val[0]   = LP_INIT_WORK_MODE    ;             
assign w_param_init_val[1]   = LP_INIT_WORK_FRAME   ;             
assign w_param_init_val[2]   = LP_INIT_TDC_COARSE_DLY    ;             
assign w_param_init_val[3]   = LP_INIT_TDC_FINE_DLY      ;             
assign w_param_init_val[4]   = LP_INIT_SLV_TRG_WIDTH     ;             
assign w_param_init_val[5]   = LP_INIT_SLV_TRG_PRD       ;             
assign w_param_init_val[6]   = LP_INIT_SPI_SEL           ;             
assign w_param_init_val[7]   = LP_INIT_DATA_TYPE         ;             
assign w_param_init_val[8]   = LP_INIT_DATA_BYTE         ;             
assign w_param_init_val[9]   = LP_INIT_WR_BYTE           ;             
assign w_param_init_val[10]  = LP_INIT_SLOT_NUM          ;             
assign w_param_init_val[11]  = LP_INIT_VLD_SAV           ;             
assign w_param_init_val[12]  = LP_INIT_VLD_EAV           ;             
assign w_param_init_val[13]  = LP_INIT_INVLD_SAV         ;             
assign w_param_init_val[14]  = LP_INIT_INVLD_EAV         ;             
assign w_param_init_val[15]  = LP_INIT_LVDS_TYPE         ;             
assign w_param_init_val[16]  = LP_INIT_LVDS_CLK_SEL      ;             
assign w_param_init_val[17]  = LP_INIT_LVDS_TDC_PIX_NUM  ;             
assign w_param_init_val[18]  = LP_INIT_DVP_SYNC_POL      ;             
assign w_param_init_val[19]  = LP_INIT_WR_BASEADDR       ;             
assign w_param_init_val[20]  = LP_INIT_FAKE_EN       ;             
assign w_param_init_val[21]  = LP_INIT_ONE_FRAME     ;             
assign w_param_init_val[22]  = LP_INIT_TDC_START_COMPS   ;             
assign w_param_init_val[23]  = LP_INIT_PIC_NUM       ;             
assign w_param_init_val[24]  = LP_INIT_LVDS_DLY       ;             
           
//------------------------------------------------------------------------------
//  Write Pulse and Param Mapping
//------------------------------------------------------------------------------

// r_pulse_reg end for 0   
genvar i;                                                                                     
generate                                                                        

  //##[LP_PULSE_REG_NUM]
  for(i = 0; i < LP_PULSE_REG_NUM; i = i + 1)                                                      
  begin: pulse_reg_acquire
    always @(posedge apb_slv_dest.apb_clk)
    begin
      if(apb_slv_dest.apb_rst || r_usr_rst_tmp)
      begin
        r_pulse_reg[i] <= 'd0;
      end
      else if(w_apb_wr_ops & w_sel_pulse_reg[i])
      begin
        r_pulse_reg[i] <= apb_slv_dest.apb_pwdata[0];
      end
      else
      begin
        r_pulse_reg[i] <= 'd0;
      end
    end
  end

  // r_param_reg end for keep 
  //##[P_APB_DATA_WIDTH,0,LP_PARAM_REG_NUM]
  for( i = 0; i < LP_PARAM_REG_NUM; i = i + 1 )
  begin: param_reg_acquire
    always @(posedge apb_slv_dest.apb_clk)
    begin
      if(apb_slv_dest.apb_rst || r_usr_rst_tmp)
      begin
        r_param_reg[i] <= w_param_init_val[i];
      end
      else if(w_apb_wr_ops & w_sel_param_reg[i])  // addr is right and wr_ops is ready, deliver pwadata to r_param_reg
      begin
        r_param_reg[i] <= apb_slv_dest.apb_pwdata;             // width is the same, and send data to the number i reg
      end
      else
      begin
        r_param_reg[i] <= r_param_reg[i];
      end
    end
  end

endgenerate

//##[1]
always @(posedge apb_slv_dest.apb_clk)
begin 
    r_work_start    <= cfg_apb_slv.work_busy ? 'd0 : r_pulse_reg[0];
    r_work_start_d1 <= r_work_start;
    r_work_start_d2 <= r_work_start_d1;
    r_work_start_d3 <= r_work_start_d2;
end

always @(posedge apb_slv_dest.apb_clk)
begin 
    cfg_apb_slv.work_start  <= r_work_start;
    cfg_apb_slv.work_stop   <= r_one_frame ? i_ddr_wr_done : (r_pulse_reg[1] | r_err_stop);
    r_usr_rst_tmp <= r_pulse_reg[2];
end

always@(posedge apb_slv_dest.apb_clk) begin
  cfg_apb_slv.usr_rst <= r_usr_rst_tmp;
end

always @(posedge apb_slv_dest.apb_clk)
begin
    if(apb_slv_dest.apb_rst || r_usr_rst_tmp)
    begin
      cfg_apb_slv.work_mode            <= LP_INIT_WORK_MODE        ; 
      cfg_apb_slv.work_frame           <= LP_INIT_WORK_FRAME       ; 
      cfg_apb_slv.cfg_tdc_coarse_dly   <= LP_INIT_TDC_COARSE_DLY   ; 
      cfg_apb_slv.cfg_tdc_fine_dly     <= LP_INIT_TDC_FINE_DLY     ; 
      cfg_apb_slv.cfg_slv_trg_width    <= LP_INIT_SLV_TRG_WIDTH    ; 
      cfg_apb_slv.cfg_slv_trg_prd      <= LP_INIT_SLV_TRG_PRD      ; 
      cfg_apb_slv.cfg_data_type        <= LP_INIT_DATA_TYPE        ; 
      cfg_apb_slv.cfg_data_byte        <= LP_INIT_DATA_BYTE        ; 
      cfg_apb_slv.cfg_wr_byte          <= LP_INIT_WR_BYTE          ; 
      cfg_apb_slv.cfg_slot_num         <= LP_INIT_SLOT_NUM         ; 
      cfg_apb_slv.cfg_vld_sav          <= LP_INIT_VLD_SAV          ; 
      cfg_apb_slv.cfg_vld_eav          <= LP_INIT_VLD_EAV          ; 
      cfg_apb_slv.cfg_invld_sav        <= LP_INIT_INVLD_SAV        ; 
      cfg_apb_slv.cfg_invld_eav        <= LP_INIT_INVLD_EAV        ; 
      cfg_apb_slv.cfg_lvds_type        <= LP_INIT_LVDS_TYPE        ; 
      cfg_apb_slv.cfg_lvds_clk_sel     <= LP_INIT_LVDS_CLK_SEL     ; 
      cfg_apb_slv.cfg_lvds_tdc_pix_num <= LP_INIT_LVDS_TDC_PIX_NUM ; 
      cfg_apb_slv.cfg_dvp_sync_pol     <= LP_INIT_DVP_SYNC_POL     ; 
      cfg_apb_slv.cfg_wr_baseaddr      <= LP_INIT_WR_BASEADDR      ; 
      cfg_apb_slv.cfg_fake_en          <= LP_INIT_FAKE_EN          ; 
      r_one_frame            <= LP_INIT_ONE_FRAME        ; 
      cfg_apb_slv.cfg_tdc_start_compensate <= LP_INIT_TDC_START_COMPS ; 
      cfg_apb_slv.cfg_pic_num          <= LP_INIT_PIC_NUM ; 
      cfg_apb_slv.cfg_lvds_tap         <= LP_INIT_LVDS_DLY ; 
    end
    else if(r_work_start)    
    begin
      cfg_apb_slv.work_mode            <= r_param_reg[0] [P_MODE_DW        -1:0];              
      cfg_apb_slv.work_frame           <= r_param_reg[1] [P_DATA_WIDTH8    -1:0];              
      cfg_apb_slv.cfg_tdc_coarse_dly   <= r_param_reg[2] [P_DATA_WIDTH8    -1:0];              
      cfg_apb_slv.cfg_tdc_fine_dly     <= r_param_reg[3] [P_FINE_DLY_DW    -1:0];              
      cfg_apb_slv.cfg_slv_trg_width    <= r_param_reg[4] [P_DATA_WIDTH16   -1:0];              
      cfg_apb_slv.cfg_slv_trg_prd      <= r_param_reg[5] [P_DATA_WIDTH32   -1:0];              
      cfg_apb_slv.cfg_data_type        <= r_param_reg[7] [0];              
      cfg_apb_slv.cfg_data_byte        <= r_param_reg[8] [P_DATA_WIDTH32   -1:0];              
      cfg_apb_slv.cfg_wr_byte          <= r_param_reg[9] [P_DATA_WIDTH32   -1:0];              
      cfg_apb_slv.cfg_slot_num         <= r_param_reg[10][P_DATA_WIDTH16   -1:0];              
      cfg_apb_slv.cfg_vld_sav          <= r_param_reg[11][P_LVDS_SYNC_DW   -1:0];              
      cfg_apb_slv.cfg_vld_eav          <= r_param_reg[12][P_LVDS_SYNC_DW   -1:0];              
      cfg_apb_slv.cfg_invld_sav        <= r_param_reg[13][P_LVDS_SYNC_DW   -1:0];              
      cfg_apb_slv.cfg_invld_eav        <= r_param_reg[14][P_LVDS_SYNC_DW   -1:0];              
      cfg_apb_slv.cfg_lvds_type        <= r_param_reg[15][0];              
      cfg_apb_slv.cfg_lvds_clk_sel     <= r_param_reg[16][0];              
      cfg_apb_slv.cfg_lvds_tdc_pix_num <= r_param_reg[17][P_DATA_WIDTH16   -1:0];              
      cfg_apb_slv.cfg_dvp_sync_pol     <= r_param_reg[18][0];              
      cfg_apb_slv.cfg_wr_baseaddr      <= r_param_reg[19][P_DATA_WIDTH32   -1:0];              
      cfg_apb_slv.cfg_fake_en          <= r_param_reg[20][0];              
      r_one_frame            <= r_param_reg[21][0];              
      cfg_apb_slv.cfg_tdc_start_compensate <= r_param_reg[22] [P_FINE_DLY_DW    -1:0];              
      cfg_apb_slv.cfg_pic_num          <= r_param_reg[23][P_DATA_WIDTH8    -1:0]; 
      cfg_apb_slv.cfg_lvds_tap         <= r_param_reg[24][P_LVDS_DLY_DW    -1:0]; 
    end 
    else   
    begin
      cfg_apb_slv.work_mode            <= cfg_apb_slv.work_mode           ;
      cfg_apb_slv.work_frame           <= cfg_apb_slv.work_frame          ;
      cfg_apb_slv.cfg_tdc_coarse_dly   <= cfg_apb_slv.cfg_tdc_coarse_dly  ;
      cfg_apb_slv.cfg_tdc_fine_dly     <= cfg_apb_slv.cfg_tdc_fine_dly    ;
      cfg_apb_slv.cfg_slv_trg_width    <= cfg_apb_slv.cfg_slv_trg_width   ;
      cfg_apb_slv.cfg_slv_trg_prd      <= cfg_apb_slv.cfg_slv_trg_prd     ;
      cfg_apb_slv.cfg_data_type        <= cfg_apb_slv.cfg_data_type       ;
      cfg_apb_slv.cfg_data_byte        <= cfg_apb_slv.cfg_data_byte       ;
      cfg_apb_slv.cfg_wr_byte          <= cfg_apb_slv.cfg_wr_byte         ;
      cfg_apb_slv.cfg_slot_num         <= cfg_apb_slv.cfg_slot_num        ;
      cfg_apb_slv.cfg_vld_sav          <= cfg_apb_slv.cfg_vld_sav         ;
      cfg_apb_slv.cfg_vld_eav          <= cfg_apb_slv.cfg_vld_eav         ;
      cfg_apb_slv.cfg_invld_sav        <= cfg_apb_slv.cfg_invld_sav       ;
      cfg_apb_slv.cfg_invld_eav        <= cfg_apb_slv.cfg_invld_eav       ;
      cfg_apb_slv.cfg_lvds_type        <= cfg_apb_slv.cfg_lvds_type       ;
      cfg_apb_slv.cfg_lvds_clk_sel     <= cfg_apb_slv.cfg_lvds_clk_sel    ;
      cfg_apb_slv.cfg_lvds_tdc_pix_num <= cfg_apb_slv.cfg_lvds_tdc_pix_num;
      cfg_apb_slv.cfg_dvp_sync_pol     <= cfg_apb_slv.cfg_dvp_sync_pol    ;
      cfg_apb_slv.cfg_wr_baseaddr      <= cfg_apb_slv.cfg_wr_baseaddr     ;
      cfg_apb_slv.cfg_fake_en          <= cfg_apb_slv.cfg_fake_en;              
      r_one_frame            <= r_one_frame;              
      cfg_apb_slv.cfg_tdc_start_compensate <= cfg_apb_slv.cfg_tdc_start_compensate;
      cfg_apb_slv.cfg_pic_num          <= cfg_apb_slv.cfg_pic_num;              
      cfg_apb_slv.cfg_lvds_tap         <= cfg_apb_slv.cfg_lvds_tap;              
    end 
end

assign cfg_apb_slv.cfg_spi_sel = r_param_reg[6][0];

//------------------------------------------------------------------------------
//  Read register
//------------------------------------------------------------------------------
always@(posedge apb_slv_dest.apb_clk )
begin
  if(apb_slv_dest.apb_rst || r_usr_rst_tmp)
  begin
    r_apb_prdata <= 'b0; 
  end
  else if( w_apb_rd_ops )
  begin
    case( apb_slv_dest.apb_paddr[LP_SUB_APB_ADDR_MSB-1 : LP_SUB_APB_ADDR_LSB] )
      LP_ADDR_BUILD_DATA : r_apb_prdata <= P_INFO_BUILD_DATA ;
      LP_ADDR_BUILD_VER  : r_apb_prdata <= P_INFO_VERSION    ;
      LP_ADDR_WORK_BUSY  : r_apb_prdata <= cfg_apb_slv.work_busy ;
      LP_ADDR_WORK_MODE  : r_apb_prdata <= cfg_apb_slv.work_mode ;
      LP_ADDR_WORK_FRAME : r_apb_prdata <= cfg_apb_slv.work_frame ;
      LP_ADDR_CFG_TDC_COARSE_DLY : r_apb_prdata <= cfg_apb_slv.cfg_tdc_coarse_dly;
      LP_ADDR_CFG_TDC_FINE_DLY   : r_apb_prdata <= cfg_apb_slv.cfg_tdc_fine_dly  ;
      LP_ADDR_CFG_TDC_START_COMPS: r_apb_prdata <= cfg_apb_slv.cfg_tdc_start_compensate;
      LP_ADDR_CFG_SLV_TRG_WIDTH  : r_apb_prdata <= cfg_apb_slv.cfg_slv_trg_width ;
      LP_ADDR_CFG_SLV_TRG_PRD    : r_apb_prdata <= cfg_apb_slv.cfg_slv_trg_prd   ;
      LP_ADDR_CFG_SPI_SEL        : r_apb_prdata <= cfg_apb_slv.cfg_spi_sel       ;
      LP_ADDR_CFG_DATA_TYPE        : r_apb_prdata <= cfg_apb_slv.cfg_data_type       ;
      LP_ADDR_CFG_DATA_BYTE        : r_apb_prdata <= cfg_apb_slv.cfg_data_byte       ;
      LP_ADDR_CFG_WR_BYTE          : r_apb_prdata <= cfg_apb_slv.cfg_wr_byte         ;
      LP_ADDR_CFG_SLOT_NUM         : r_apb_prdata <= cfg_apb_slv.cfg_slot_num        ;
      LP_ADDR_CFG_VLD_SAV          : r_apb_prdata <= cfg_apb_slv.cfg_vld_sav         ;
      LP_ADDR_CFG_VLD_EAV          : r_apb_prdata <= cfg_apb_slv.cfg_vld_eav         ;
      LP_ADDR_CFG_INVLD_SAV        : r_apb_prdata <= cfg_apb_slv.cfg_invld_sav       ;
      LP_ADDR_CFG_INVLD_EAV        : r_apb_prdata <= cfg_apb_slv.cfg_invld_eav       ;
      LP_ADDR_CFG_LVDS_TYPE        : r_apb_prdata <= cfg_apb_slv.cfg_lvds_type       ;
      LP_ADDR_CFG_LVDS_CLK_SEL     : r_apb_prdata <= cfg_apb_slv.cfg_lvds_clk_sel    ;
      LP_ADDR_CFG_LVDS_TDC_PIX_NUM : r_apb_prdata <= cfg_apb_slv.cfg_lvds_tdc_pix_num;
      LP_ADDR_CFG_DVP_SYNC_POL     : r_apb_prdata <= cfg_apb_slv.cfg_dvp_sync_pol    ;
      LP_ADDR_CFG_WR_BASEADDR      : r_apb_prdata <= cfg_apb_slv.cfg_wr_baseaddr     ;
      LP_ADDR_IRQ_PACK_BASEADDR : r_apb_prdata <= cfg_apb_slv.irq_pack_baseaddr;
      LP_ADDR_IRQ_FRAME_NUM     : r_apb_prdata <= i_dfx_err_frame    ;
      LP_ADDR_DFX_PRTN       : r_apb_prdata <= i_dfx_prtn      ;
      LP_ADDR_DFX_CFG_ERR    : r_apb_prdata <= i_dfx_cfg_err   ;
      LP_ADDR_DFX_SAMPLE_ERR : r_apb_prdata <= i_dfx_sample_err;
      LP_ADDR_DFX_LVDS_PIX_NUM  : r_apb_prdata <= i_dfx_tdc_pix_num ;
      LP_ADDR_DFX_LVDS_LINE_NUM : r_apb_prdata <= i_dfx_tdc_num ;
      LP_ADDR_DFX_LVDS_FRAME_NUM: r_apb_prdata <= i_dfx_frame_num ;
      LP_ADDR_DFX_SYS_STATE  : r_apb_prdata <= i_dfx_sys_state ;
      LP_ADDR_FAKE_FLG       : r_apb_prdata <= cfg_apb_slv.cfg_fake_en       ;
      LP_ADDR_ONE_FRAME      : r_apb_prdata <= r_one_frame     ;
      LP_ADDR_CFG_PIC_NUM    : r_apb_prdata <= cfg_apb_slv.cfg_pic_num   ;
      LP_ADDR_CFG_LVDS_DLY   : r_apb_prdata <= cfg_apb_slv.cfg_lvds_tap   ;
      LP_ADDR_DFX_LVDS_SMP_CNT : r_apb_prdata <= i_dfx_lvds_smp_cnt   ;
      LP_ADDR_DFX_DVP_MAX_PIX  : r_apb_prdata <= i_dfx_dvp_max_pix     ;
      LP_ADDR_DFX_DVP_MIN_PIX  : r_apb_prdata <= i_dfx_dvp_min_pix     ;
      LP_ADDR_DFX_DVP_MAX_LINE : r_apb_prdata <= i_dfx_dvp_max_line    ;
      LP_ADDR_DFX_DVP_MIN_LINE : r_apb_prdata <= i_dfx_dvp_min_line    ;
      LP_ADDR_DFX_DVP_FAME     : r_apb_prdata <= i_dfx_dvp_frame_cnt   ;
      default            : r_apb_prdata <= 'hdead_beef; 
    endcase
  end
  else
  begin
    r_apb_prdata <= 'hdead_beef;
  end
end

always@(posedge apb_slv_dest.apb_clk ) 
begin
  if( r_apb_pready ) begin
    r_apb_pready  <= 'd0;
    r_apb_pslverr <= 'd0;
  end
  else if( apb_slv_dest.apb_psel ) begin
    r_apb_pready  <= 'd1;
    r_apb_pslverr <= 'd0;
  end
  else begin
    r_apb_pready  <= 'd0;
    r_apb_pslverr <= 'd0;
  end
end

assign apb_slv_dest.apb_pready = r_apb_pready;
assign apb_slv_dest.apb_pslverr = r_apb_pslverr;
assign apb_slv_dest.apb_prdata = r_apb_prdata;

//************************************************************************************
//**                       DFX LOGIC                                                **
//************************************************************************************

//##[1]
always@(posedge apb_slv_dest.apb_clk) begin
  r_start_err <= cfg_apb_slv.work_busy & r_pulse_reg[0];
end

always@(posedge apb_slv_dest.apb_clk) begin
  if(r_work_start_d3 && (i_dfx_cfg_err[1] || i_dfx_cfg_err[2] || i_dfx_cfg_err[3] || i_dfx_cfg_err[4] || i_dfx_cfg_err[5])) begin
    r_err_stop <= 'd1;
  end
  else begin
    r_err_stop <= 'd0;
  end
end

assign o_dfx_err_start = r_start_err;

endmodule
