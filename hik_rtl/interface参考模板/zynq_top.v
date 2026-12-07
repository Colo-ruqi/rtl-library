////////////////////////////////////////////////////////////////////////////////
// Company        : hikvision
// Engineer       : dourui
// Create Date    : 2023/11/02 10:20:56
// File Name      : xc7z035_top
// Project Name   : fpga_xc7z035
// Target Devices : xilinx zynq700
// Tool Versions  : Vivado 2021.2
// Description    : Top module for Xilinx ZYN7035 platform based on RH-13002 board
//                   consist of system common part and user logic part
//  
// Revision       :  V0.5.0   dourui  2023.11.02
//                   File Created
//  
////////////////////////////////////////////////////////////////////////////////
module xc7z035_top
(
//////// PS FUNCTION RELATED PORT
//  PS part DDR MIO (keep and don't change)
  inout  wire          [14 :0]          ps_mio_ddr_addr            , 
  inout  wire          [2  :0]          ps_mio_ddr_ba              , 
  inout  wire                           ps_mio_ddr_cas_n           , 
  inout  wire                           ps_mio_ddr_ck_n            , 
  inout  wire                           ps_mio_ddr_ck_p            , 
  inout  wire                           ps_mio_ddr_cke             , 
  inout  wire                           ps_mio_ddr_cs_n            , 
  inout  wire          [3  :0]          ps_mio_ddr_dm              , 
  inout  wire          [31 :0]          ps_mio_ddr_dq              , 
  inout  wire          [3  :0]          ps_mio_ddr_dqs_n           , 
  inout  wire          [3  :0]          ps_mio_ddr_dqs_p           , 
  inout  wire                           ps_mio_ddr_odt             , 
  inout  wire                           ps_mio_ddr_ras_n           , 
  inout  wire                           ps_mio_ddr_reset_n         , 
  inout  wire                           ps_mio_ddr_we_n            , 
//  PS part FIXED MIO (keep and don't change)
  inout  wire                           ps_mio_fixed_io_ddr_vrn    , 
  inout  wire                           ps_mio_fixed_io_ddr_vrp    , 
  inout  wire          [53 :0]          ps_mio_fixed_io_mio        , 
  inout  wire                           ps_mio_fixed_io_ps_clk     , 
  inout  wire                           ps_mio_fixed_io_ps_porb    , 
  inout  wire                           ps_mio_fixed_io_ps_srstb   , 

//////// PL FUNCTION RELATED PORT
  input  wire                           pl_clk                     , //25MHz/50MHz
  output wire                           sa2364_clk                 , //25MHz
  
/************************************ sa2364 drv port *****************************/
  output wire                           pl_trigger_ext             , 
  output wire                           pl_start_tdc_ext           , 
  output wire                           pl_stop_tdc_ext            , 

/************************************ lvds port ***********************************/
  input  wire                           lvds_clk_p                 , 
  input  wire                           lvds_clk_n                 , 
  input  wire          [3  :0]          lvds_data_p                , 
  input  wire          [3  :0]          lvds_data_n                , 

  input  wire          [2  :0]          lvds_dfx_p                 , 
  input  wire          [2  :0]          lvds_dfx_n                 , 
  output wire          [2  :0]          dfx_lvds                   , 

/************************************ dvp port ***********************************/
  input  wire                           dvp_clk                    , //= ~active dvp vlk 
  input  wire                           dvp_vsync                  , 
  input  wire                           dvp_hsync                  , 
  input  wire          [11 :0]          dvp_data                   , 

/**************************************** emio i2c ********************************/
  inout  wire                           i2c_sck                    , 
  inout  wire                           i2c_sda                    , 

/**************************************** emio spi ********************************/
  output wire                           spi_m_sck                  , 
  output wire                           spi_m_mosi                 , 
  input  wire                           spi_m_miso                 , 
  output wire                           spi_ncs                    , 
  output wire                           spi_dac_cs                 , 

/**************************************** gpio ************************************/
  output wire                           gpio_vbk_en                , 
  input  wire                           gpio_err_int                
);
////////////////////////////////////////////////////////////////////////////////
//  PARAMETER DEFINE
////////////////////////////////////////////////////////////////////////////////
`include "xc7z035_cfg.vh"
localparam    LP_INOUT_NUM              = 41                ; 
localparam    LP_INPUT_NUM              = 32                ; 
localparam    LP_GPIO_MAP_NUM           = 4                 ;
localparam    LP_DVP_DW           = 12                ;
localparam    LP_LVDS_LANE        = 4                ;
localparam    LP_DFX_LVDS_LANE        = 3                ;
////////////////////////////////////////////////////////////////////////////////
//  SIGNAL DEFINE
////////////////////////////////////////////////////////////////////////////////
//------------------------------------------------------------------------------
//  clock and reset
//------------------------------------------------------------------------------
wire                            usr_clk             ; // 200MHz 
wire                            usr_rst             ;  
//wire                            axi_gp_clk          ; // M_AXI_GP clock domain, here use 144MHz
//wire                            axi_gp_rst          ; 
wire                            axi_hp_clk          ; // S_AXI_HP clock domain, here use 144Mhz 
wire                            axi_hp_rst          ; 
//wire                            axi_can_clk         ; // 72MHz 
//wire                            axi_can_rst         ;
//wire      [2  :0]                 lvds_dfx_p         ;
//wire      [2  :0]                 lvds_dfx_n         ;

wire  test_clk ;
wire  test_rst ;

//------------------------------------------------------------------------------
//  PS PART
//------------------------------------------------------------------------------
//  interrupt
wire [PL_PS_INTR_BW-1:0]        pl_ps_intr          ;
//  IO
wire [PS_GPIO_NUM-1:0]          ps_emio_io_i        ;
wire [PS_GPIO_NUM-1:0]          ps_emio_io_o        ;
wire [PS_GPIO_NUM-1:0]          ps_emio_io_t        ;
//  SPI
wire                            ps_emio_spi_0_cs0   ;
wire                            ps_emio_spi_0_cs1   ;
wire                            ps_emio_spi_0_cs2   ;
wire                            ps_emio_spi_0_miso  ;
wire                            ps_emio_spi_0_mosi  ;
wire                            ps_emio_spi_0_sclk  ;
//  IIC
wire                            ps_emio_iic1_scl_t  ;
wire                            ps_emio_iic1_scl_o  ;
wire                            ps_emio_iic1_scl_i  ;
wire                            ps_emio_iic1_sda_i  ;
wire                            ps_emio_iic1_sda_o  ;
wire                            ps_emio_iic1_sda_t  ;
//  AXI-CAN
wire                            ps_can_intr_0       ;
wire                            ps_can_intr_1       ;
wire                            ps_can_intr_2       ;
wire                            ps_can_rx_0         ;
wire                            ps_can_rx_1         ;
wire                            ps_can_rx_2         ;
wire                            ps_can_tx_0         ;
wire                            ps_can_tx_1         ;
wire                            ps_can_tx_2         ;
//  AXI-UART
wire                            ps_uart_intr_0      ;
wire                            ps_uart_intr_1      ;
wire                            ps_uart_intr_2      ;
wire                            ps_uart_intr_3      ;
wire                            ps_uart_intr_4      ;
wire                            ps_uart_intr_5      ;
wire                            ps_uart_rx_0        ;
wire                            ps_uart_rx_1        ;
wire                            ps_uart_rx_2        ;
wire                            ps_uart_rx_3        ;
wire                            ps_uart_rx_4        ;
wire                            ps_uart_rx_5        ;
wire                            ps_uart_tx_0        ;
wire                            ps_uart_tx_1        ;
wire                            ps_uart_tx_2        ;
wire                            ps_uart_tx_3        ;
wire                            ps_uart_tx_4        ;
wire                            ps_uart_tx_5        ;
//  axi-gp interface
wire [AXI_GP_ADDR_WIDTH-1:0]    m_axi_gp_0_araddr   ;
wire [AXI_GP_BT_WIDTH-1:0]      m_axi_gp_0_arburst  ;
wire [AXI_GP_CT_WIDTH-1:0]      m_axi_gp_0_arcache  ;
wire [AXI_GP_ID_WIDTH-1:0]      m_axi_gp_0_arid     ;
wire [AXI_GP_BL_WIDTH-1:0]      m_axi_gp_0_arlen    ;
wire [AXI_GP_LT_WIDTH-1:0]      m_axi_gp_0_arlock   ;
wire [AXI_GP_PT_WIDTH-1:0]      m_axi_gp_0_arprot   ;
wire [AXI_GP_QOS_WIDTH-1:0]     m_axi_gp_0_arqos    ;
wire                            m_axi_gp_0_arready  ;
wire [AXI_GP_BS_WIDTH-1:0]      m_axi_gp_0_arsize   ;
wire                            m_axi_gp_0_arvalid  ;
wire [AXI_GP_ADDR_WIDTH-1:0]    m_axi_gp_0_awaddr   ;
wire [AXI_GP_BT_WIDTH-1:0]      m_axi_gp_0_awburst  ;
wire [AXI_GP_CT_WIDTH-1:0]      m_axi_gp_0_awcache  ;
wire [AXI_GP_ID_WIDTH-1:0]      m_axi_gp_0_awid     ;
wire [AXI_GP_BL_WIDTH-1:0]      m_axi_gp_0_awlen    ;
wire [AXI_GP_LT_WIDTH-1:0]      m_axi_gp_0_awlock   ;
wire [AXI_GP_PT_WIDTH-1:0]      m_axi_gp_0_awprot   ;
wire [AXI_GP_QOS_WIDTH-1:0]     m_axi_gp_0_awqos    ;
wire                            m_axi_gp_0_awready  ;
wire [AXI_GP_BS_WIDTH-1:0]      m_axi_gp_0_awsize   ;
wire                            m_axi_gp_0_awvalid  ;
wire [AXI_GP_ID_WIDTH-1:0]      m_axi_gp_0_bid      ;
wire                            m_axi_gp_0_bready   ;
wire [AXI_GP_RESP_WIDTH-1:0]    m_axi_gp_0_bresp    ;
wire                            m_axi_gp_0_bvalid   ;
wire [AXI_GP_DATA_WIDTH-1:0]    m_axi_gp_0_rdata    ;
wire [AXI_GP_ID_WIDTH-1:0]      m_axi_gp_0_rid      ;
wire                            m_axi_gp_0_rlast    ;
wire                            m_axi_gp_0_rready   ;
wire [AXI_GP_RESP_WIDTH-1:0]    m_axi_gp_0_rresp    ;
wire                            m_axi_gp_0_rvalid   ;
wire [AXI_GP_DATA_WIDTH-1:0]    m_axi_gp_0_wdata    ;
wire [AXI_GP_ID_WIDTH-1:0]      m_axi_gp_0_wid      ;
wire                            m_axi_gp_0_wlast    ;
wire                            m_axi_gp_0_wready   ;
wire [AXI_GP_DATA_WIDTH/8-1:0]  m_axi_gp_0_wstrb    ;
wire                            m_axi_gp_0_wvalid   ;
//  axi-hp0 interface
wire [AXI_HP_FWACNT_WIDTH-1:0]  s_axi_hp_0_fifo_ctrl_wacount     ;
wire [AXI_HP_FWDCNT_WIDTH-1:0]  s_axi_hp_0_fifo_ctrl_wcount      ;
wire                            s_axi_hp_0_fifo_ctrl_wrissuecapen;
wire [AXI_HP_FRACNT_WIDTH-1:0]  s_axi_hp_0_fifo_ctrl_racount     ;
wire [AXI_HP_FRDCNT_WIDTH-1:0]  s_axi_hp_0_fifo_ctrl_rcount      ;
wire                            s_axi_hp_0_fifo_ctrl_rdissuecapen;
wire [AXI_HP_BL_WIDTH-1:0]      s_axi_hp_0_awlen            ;
wire [AXI_HP_BS_WIDTH-1:0]      s_axi_hp_0_awsize           ;
wire [AXI_HP_BT_WIDTH-1:0]      s_axi_hp_0_awburst          ;
wire [AXI_HP_LT_WIDTH-1:0]      s_axi_hp_0_awlock           ;
wire [AXI_HP_PT_WIDTH-1:0]      s_axi_hp_0_awprot           ;
wire [AXI_HP_CT_WIDTH-1:0]      s_axi_hp_0_awcache          ;
wire                            s_axi_hp_0_awready          ;
wire                            s_axi_hp_0_awvalid          ;
wire [AXI_HP_ADDR_WIDTH-1:0]    s_axi_hp_0_awaddr           ;
wire                            s_axi_hp_0_wready           ;
wire                            s_axi_hp_0_wlast            ;
wire                            s_axi_hp_0_wvalid           ;
wire [AXI_HP_DATA_WIDTH-1:0]    s_axi_hp_0_wdata            ;
wire [AXI_HP_DATA_WIDTH/8-1:0]  s_axi_hp_0_wstrb            ;
wire                            s_axi_hp_0_bready           ;
wire                            s_axi_hp_0_bvalid           ;
wire [AXI_HP_RESP_WIDTH-1:0]    s_axi_hp_0_bresp            ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_0_awid             ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_0_bid              ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_0_wid              ;
wire [AXI_HP_QOS_WIDTH-1:0]     s_axi_hp_0_awqos            ;
wire [AXI_HP_BL_WIDTH-1:0]      s_axi_hp_0_arlen            ;
wire [AXI_HP_BS_WIDTH-1:0]      s_axi_hp_0_arsize           ;
wire [AXI_HP_BT_WIDTH-1:0]      s_axi_hp_0_arburst          ;
wire [AXI_HP_LT_WIDTH-1:0]      s_axi_hp_0_arlock           ;
wire [AXI_HP_PT_WIDTH-1:0]      s_axi_hp_0_arprot           ;
wire [AXI_HP_CT_WIDTH-1:0]      s_axi_hp_0_arcache          ;
wire                            s_axi_hp_0_arready          ;
wire                            s_axi_hp_0_arvalid          ;
wire [AXI_HP_ADDR_WIDTH-1:0]    s_axi_hp_0_araddr           ;
wire                            s_axi_hp_0_rready           ;
wire                            s_axi_hp_0_rlast            ;
wire                            s_axi_hp_0_rvalid           ;
wire [AXI_HP_DATA_WIDTH-1:0]    s_axi_hp_0_rdata            ;
wire [AXI_HP_RESP_WIDTH-1:0]    s_axi_hp_0_rresp            ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_0_arid             ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_0_rid              ;
wire [AXI_HP_QOS_WIDTH-1:0]     s_axi_hp_0_arqos            ;
//  axi-hp1 interface
wire [AXI_HP_FWACNT_WIDTH-1:0]  s_axi_hp_1_fifo_ctrl_wacount     ;
wire [AXI_HP_FWDCNT_WIDTH-1:0]  s_axi_hp_1_fifo_ctrl_wcount      ;
wire                            s_axi_hp_1_fifo_ctrl_wrissuecapen;
wire [AXI_HP_FRACNT_WIDTH-1:0]  s_axi_hp_1_fifo_ctrl_racount     ;
wire [AXI_HP_FRDCNT_WIDTH-1:0]  s_axi_hp_1_fifo_ctrl_rcount      ;
wire                            s_axi_hp_1_fifo_ctrl_rdissuecapen;
wire [AXI_HP_BL_WIDTH-1:0]      s_axi_hp_1_awlen            ;
wire [AXI_HP_BS_WIDTH-1:0]      s_axi_hp_1_awsize           ;
wire [AXI_HP_BT_WIDTH-1:0]      s_axi_hp_1_awburst          ;
wire [AXI_HP_LT_WIDTH-1:0]      s_axi_hp_1_awlock           ;
wire [AXI_HP_PT_WIDTH-1:0]      s_axi_hp_1_awprot           ;
wire [AXI_HP_CT_WIDTH-1:0]      s_axi_hp_1_awcache          ;
wire                            s_axi_hp_1_awready          ;
wire                            s_axi_hp_1_awvalid          ;
wire [AXI_HP_ADDR_WIDTH-1:0]    s_axi_hp_1_awaddr           ;
wire                            s_axi_hp_1_wready           ;
wire                            s_axi_hp_1_wlast            ;
wire                            s_axi_hp_1_wvalid           ;
wire [AXI_HP_DATA_WIDTH-1:0]    s_axi_hp_1_wdata            ;
wire [AXI_HP_DATA_WIDTH/8-1:0]  s_axi_hp_1_wstrb            ;
wire                            s_axi_hp_1_bready           ;
wire                            s_axi_hp_1_bvalid           ;
wire [AXI_HP_RESP_WIDTH-1:0]    s_axi_hp_1_bresp            ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_1_awid             ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_1_bid              ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_1_wid              ;
wire [AXI_HP_QOS_WIDTH-1:0]     s_axi_hp_1_awqos            ;
wire [AXI_HP_BL_WIDTH-1:0]      s_axi_hp_1_arlen            ;
wire [AXI_HP_BS_WIDTH-1:0]      s_axi_hp_1_arsize           ;
wire [AXI_HP_BT_WIDTH-1:0]      s_axi_hp_1_arburst          ;
wire [AXI_HP_LT_WIDTH-1:0]      s_axi_hp_1_arlock           ;
wire [AXI_HP_PT_WIDTH-1:0]      s_axi_hp_1_arprot           ;
wire [AXI_HP_CT_WIDTH-1:0]      s_axi_hp_1_arcache          ;
wire                            s_axi_hp_1_arready          ;
wire                            s_axi_hp_1_arvalid          ;
wire [AXI_HP_ADDR_WIDTH-1:0]    s_axi_hp_1_araddr           ;
wire                            s_axi_hp_1_rready           ;
wire                            s_axi_hp_1_rlast            ;
wire                            s_axi_hp_1_rvalid           ;
wire [AXI_HP_DATA_WIDTH-1:0]    s_axi_hp_1_rdata            ;
wire [AXI_HP_RESP_WIDTH-1:0]    s_axi_hp_1_rresp            ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_1_arid             ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_1_rid              ;
wire [AXI_HP_QOS_WIDTH-1:0]     s_axi_hp_1_arqos            ;
//  axi-hp2 interface
wire [AXI_HP_FWACNT_WIDTH-1:0]  s_axi_hp_2_fifo_ctrl_wacount     ;
wire [AXI_HP_FWDCNT_WIDTH-1:0]  s_axi_hp_2_fifo_ctrl_wcount      ;
wire                            s_axi_hp_2_fifo_ctrl_wrissuecapen;
wire [AXI_HP_FRACNT_WIDTH-1:0]  s_axi_hp_2_fifo_ctrl_racount     ;
wire [AXI_HP_FRDCNT_WIDTH-1:0]  s_axi_hp_2_fifo_ctrl_rcount      ;
wire                            s_axi_hp_2_fifo_ctrl_rdissuecapen;
wire [AXI_HP_BL_WIDTH-1:0]      s_axi_hp_2_awlen            ;
wire [AXI_HP_BS_WIDTH-1:0]      s_axi_hp_2_awsize           ;
wire [AXI_HP_BT_WIDTH-1:0]      s_axi_hp_2_awburst          ;
wire [AXI_HP_LT_WIDTH-1:0]      s_axi_hp_2_awlock           ;
wire [AXI_HP_PT_WIDTH-1:0]      s_axi_hp_2_awprot           ;
wire [AXI_HP_CT_WIDTH-1:0]      s_axi_hp_2_awcache          ;
wire                            s_axi_hp_2_awready          ;
wire                            s_axi_hp_2_awvalid          ;
wire [AXI_HP_ADDR_WIDTH-1:0]    s_axi_hp_2_awaddr           ;
wire                            s_axi_hp_2_wready           ;
wire                            s_axi_hp_2_wlast            ;
wire                            s_axi_hp_2_wvalid           ;
wire [AXI_HP_DATA_WIDTH-1:0]    s_axi_hp_2_wdata            ;
wire [AXI_HP_DATA_WIDTH/8-1:0]  s_axi_hp_2_wstrb            ;
wire                            s_axi_hp_2_bready           ;
wire                            s_axi_hp_2_bvalid           ;
wire [AXI_HP_RESP_WIDTH-1:0]    s_axi_hp_2_bresp            ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_2_awid             ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_2_bid              ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_2_wid              ;
wire [AXI_HP_QOS_WIDTH-1:0]     s_axi_hp_2_awqos            ;
wire [AXI_HP_BL_WIDTH-1:0]      s_axi_hp_2_arlen            ;
wire [AXI_HP_BS_WIDTH-1:0]      s_axi_hp_2_arsize           ;
wire [AXI_HP_BT_WIDTH-1:0]      s_axi_hp_2_arburst          ;
wire [AXI_HP_LT_WIDTH-1:0]      s_axi_hp_2_arlock           ;
wire [AXI_HP_PT_WIDTH-1:0]      s_axi_hp_2_arprot           ;
wire [AXI_HP_CT_WIDTH-1:0]      s_axi_hp_2_arcache          ;
wire                            s_axi_hp_2_arready          ;
wire                            s_axi_hp_2_arvalid          ;
wire [AXI_HP_ADDR_WIDTH-1:0]    s_axi_hp_2_araddr           ;
wire                            s_axi_hp_2_rready           ;
wire                            s_axi_hp_2_rlast            ;
wire                            s_axi_hp_2_rvalid           ;
wire [AXI_HP_DATA_WIDTH-1:0]    s_axi_hp_2_rdata            ;
wire [AXI_HP_RESP_WIDTH-1:0]    s_axi_hp_2_rresp            ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_2_arid             ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_2_rid              ;
wire [AXI_HP_QOS_WIDTH-1:0]     s_axi_hp_2_arqos            ;
//  axi-hp3 interface
wire [AXI_HP_FWACNT_WIDTH-1:0]  s_axi_hp_3_fifo_ctrl_wacount      ;
wire [AXI_HP_FWDCNT_WIDTH-1:0]  s_axi_hp_3_fifo_ctrl_wcount       ;
wire                            s_axi_hp_3_fifo_ctrl_wrissuecapen ;
wire [AXI_HP_FRACNT_WIDTH-1:0]  s_axi_hp_3_fifo_ctrl_racount      ;
wire [AXI_HP_FRDCNT_WIDTH-1:0]  s_axi_hp_3_fifo_ctrl_rcount       ;
wire                            s_axi_hp_3_fifo_ctrl_rdissuecapen ;
wire [AXI_HP_BL_WIDTH-1:0]      s_axi_hp_3_awlen            ;
wire [AXI_HP_BS_WIDTH-1:0]      s_axi_hp_3_awsize           ;
wire [AXI_HP_BT_WIDTH-1:0]      s_axi_hp_3_awburst          ;
wire [AXI_HP_LT_WIDTH-1:0]      s_axi_hp_3_awlock           ;
wire [AXI_HP_PT_WIDTH-1:0]      s_axi_hp_3_awprot           ;
wire [AXI_HP_CT_WIDTH-1:0]      s_axi_hp_3_awcache          ;
wire                            s_axi_hp_3_awready          ;
wire                            s_axi_hp_3_awvalid          ;
wire [AXI_HP_ADDR_WIDTH-1:0]    s_axi_hp_3_awaddr           ;
wire                            s_axi_hp_3_wready           ;
wire                            s_axi_hp_3_wlast            ;
wire                            s_axi_hp_3_wvalid           ;
wire [AXI_HP_DATA_WIDTH-1:0]    s_axi_hp_3_wdata            ;
wire [AXI_HP_DATA_WIDTH/8-1:0]  s_axi_hp_3_wstrb            ;
wire                            s_axi_hp_3_bready           ;
wire                            s_axi_hp_3_bvalid           ;
wire [AXI_HP_RESP_WIDTH-1:0]    s_axi_hp_3_bresp            ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_3_awid             ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_3_bid              ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_3_wid              ;
wire [AXI_HP_QOS_WIDTH-1:0]     s_axi_hp_3_awqos            ;
wire [AXI_HP_BL_WIDTH-1:0]      s_axi_hp_3_arlen            ;
wire [AXI_HP_BS_WIDTH-1:0]      s_axi_hp_3_arsize           ;
wire [AXI_HP_BT_WIDTH-1:0]      s_axi_hp_3_arburst          ;
wire [AXI_HP_LT_WIDTH-1:0]      s_axi_hp_3_arlock           ;
wire [AXI_HP_PT_WIDTH-1:0]      s_axi_hp_3_arprot           ;
wire [AXI_HP_CT_WIDTH-1:0]      s_axi_hp_3_arcache          ;
wire                            s_axi_hp_3_arready          ;
wire                            s_axi_hp_3_arvalid          ;
wire [AXI_HP_ADDR_WIDTH-1:0]    s_axi_hp_3_araddr           ;
wire                            s_axi_hp_3_rready           ;
wire                            s_axi_hp_3_rlast            ;
wire                            s_axi_hp_3_rvalid           ;
wire [AXI_HP_DATA_WIDTH-1:0]    s_axi_hp_3_rdata            ;
wire [AXI_HP_RESP_WIDTH-1:0]    s_axi_hp_3_rresp            ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_3_arid             ;
wire [AXI_HP_ID_WIDTH-1:0]      s_axi_hp_3_rid              ;
wire [AXI_HP_QOS_WIDTH-1:0]     s_axi_hp_3_arqos            ;
//------------------------------------------------------------------------------
// HP_INTERFACE part
//------------------------------------------------------------------------------
wire                                    w_hp00_rd_rst                         ; 
wire                                    w_hp00_rd_cmd_rdy                     ; 
wire                                    w_hp00_rd_cmd_vld                     ; 
wire    [P_HP00_RD_CMD_AW-1 : 0]        w_hp00_rd_cmd_addr                    ; 
wire    [P_HP00_RD_CMD_BW-1 : 0]        w_hp00_rd_cmd_byte                    ; 
wire                                    w_hp00_rd_data_rdy                    ; 
wire                                    w_hp00_rd_data_en                     ; 
wire                                    w_hp00_rd_data_vld                    ; 
wire    [P_HP00_RD_FIFO_DW-1 : 0]       w_hp00_rd_data                        ; 
// 
wire                                    w_hp00_wr_rst                         ; 
wire                                    w_hp00_wr_cmd_rdy                     ; 
wire                                    w_hp00_wr_cmd_vld                     ; 
wire    [P_HP00_WR_CMD_AW-1 : 0]        w_hp00_wr_cmd_addr                    ; 
wire    [P_HP00_WR_CMD_BW-1 : 0]        w_hp00_wr_cmd_byte                    ; 
wire                                    w_hp00_wr_data_rdy                    ; 
wire                                    w_hp00_wr_data_vld                    ; 
wire    [P_HP00_WR_FIFO_DW-1 : 0]       w_hp00_wr_data                        ; 
//
wire                                    w_hp01_rd_rst                         ; 
wire                                    w_hp01_rd_cmd_rdy                     ; 
wire                                    w_hp01_rd_cmd_vld                     ; 
wire    [P_HP01_RD_CMD_AW-1 : 0]        w_hp01_rd_cmd_addr                    ; 
wire    [P_HP01_RD_CMD_BW-1 : 0]        w_hp01_rd_cmd_byte                    ; 
wire                                    w_hp01_rd_data_rdy                    ; 
wire                                    w_hp01_rd_data_en                     ; 
wire                                    w_hp01_rd_data_vld                    ; 
wire    [P_HP01_RD_FIFO_DW-1 : 0]       w_hp01_rd_data                        ; 
// 
wire                                    w_hp01_wr_rst                         ; 
wire                                    w_hp01_wr_cmd_rdy                     ; 
wire                                    w_hp01_wr_cmd_vld                     ; 
wire    [P_HP01_WR_CMD_AW-1 : 0]        w_hp01_wr_cmd_addr                    ; 
wire    [P_HP01_WR_CMD_BW-1 : 0]        w_hp01_wr_cmd_byte                    ; 
wire                                    w_hp01_wr_data_rdy                    ; 
wire                                    w_hp01_wr_data_vld                    ; 
wire    [P_HP01_WR_FIFO_DW-1 : 0]       w_hp01_wr_data                        ; 
//
wire                                    w_hp02_rd_rst                         ; 
wire                                    w_hp02_rd_cmd_rdy                     ; 
wire                                    w_hp02_rd_cmd_vld                     ; 
wire    [P_HP02_RD_CMD_AW-1 : 0]        w_hp02_rd_cmd_addr                    ; 
wire    [P_HP02_RD_CMD_BW-1 : 0]        w_hp02_rd_cmd_byte                    ; 
wire                                    w_hp02_rd_data_rdy                    ; 
wire                                    w_hp02_rd_data_en                     ; 
wire                                    w_hp02_rd_data_vld                    ; 
wire    [P_HP02_RD_FIFO_DW-1 : 0]       w_hp02_rd_data                        ; 
// 
wire                                    w_hp02_wr_rst                         ; 
wire                                    w_hp02_wr_cmd_rdy                     ; 
wire                                    w_hp02_wr_cmd_vld                     ; 
wire    [P_HP02_WR_CMD_AW-1 : 0]        w_hp02_wr_cmd_addr                    ; 
wire    [P_HP02_WR_CMD_BW-1 : 0]        w_hp02_wr_cmd_byte                    ; 
wire                                    w_hp02_wr_data_rdy                    ; 
wire                                    w_hp02_wr_data_vld                    ; 
wire    [P_HP02_WR_FIFO_DW-1 : 0]       w_hp02_wr_data                        ; 
//
wire                                    w_hp03_rd_rst                         ; 
wire                                    w_hp03_rd_cmd_rdy                     ; 
wire                                    w_hp03_rd_cmd_vld                     ; 
wire    [P_HP03_RD_CMD_AW-1 : 0]        w_hp03_rd_cmd_addr                    ; 
wire    [P_HP03_RD_CMD_BW-1 : 0]        w_hp03_rd_cmd_byte                    ; 
wire                                    w_hp03_rd_data_rdy                    ; 
wire                                    w_hp03_rd_data_en                     ; 
wire                                    w_hp03_rd_data_vld                    ; 
wire    [P_HP03_RD_FIFO_DW-1 : 0]       w_hp03_rd_data                        ; 
// 
wire                                    w_hp03_wr_rst                         ; 
wire                                    w_hp03_wr_cmd_rdy                     ; 
wire                                    w_hp03_wr_cmd_vld                     ; 
wire    [P_HP03_WR_CMD_AW-1 : 0]        w_hp03_wr_cmd_addr                    ; 
wire    [P_HP03_WR_CMD_BW-1 : 0]        w_hp03_wr_cmd_byte                    ; 
wire                                    w_hp03_wr_data_rdy                    ; 
wire                                    w_hp03_wr_data_vld                    ; 
wire    [P_HP03_WR_FIFO_DW-1 : 0]       w_hp03_wr_data                        ; 
//
wire                                    w_hp04_rd_rst                         ; 
wire                                    w_hp04_rd_cmd_rdy                     ; 
wire                                    w_hp04_rd_cmd_vld                     ; 
wire    [P_HP04_RD_CMD_AW-1 : 0]        w_hp04_rd_cmd_addr                    ; 
wire    [P_HP04_RD_CMD_BW-1 : 0]        w_hp04_rd_cmd_byte                    ; 
wire                                    w_hp04_rd_data_rdy                    ; 
wire                                    w_hp04_rd_data_en                     ; 
wire                                    w_hp04_rd_data_vld                    ; 
wire    [P_HP04_RD_FIFO_DW-1 : 0]       w_hp04_rd_data                        ; 
// 
wire                                    w_hp04_wr_rst                         ; 
wire                                    w_hp04_wr_cmd_rdy                     ; 
wire                                    w_hp04_wr_cmd_vld                     ; 
wire    [P_HP04_WR_CMD_AW-1 : 0]        w_hp04_wr_cmd_addr                    ; 
wire    [P_HP04_WR_CMD_BW-1 : 0]        w_hp04_wr_cmd_byte                    ; 
wire                                    w_hp04_wr_data_rdy                    ; 
wire                                    w_hp04_wr_data_vld                    ; 
wire    [P_HP04_WR_FIFO_DW-1 : 0]       w_hp04_wr_data                        ; 
//
wire                                    w_hp05_rd_rst                         ; 
wire                                    w_hp05_rd_cmd_rdy                     ; 
wire                                    w_hp05_rd_cmd_vld                     ; 
wire    [P_HP05_RD_CMD_AW-1 : 0]        w_hp05_rd_cmd_addr                    ; 
wire    [P_HP05_RD_CMD_BW-1 : 0]        w_hp05_rd_cmd_byte                    ; 
wire                                    w_hp05_rd_data_rdy                    ; 
wire                                    w_hp05_rd_data_en                     ; 
wire                                    w_hp05_rd_data_vld                    ; 
wire    [P_HP05_RD_FIFO_DW-1 : 0]       w_hp05_rd_data                        ; 
// 
wire                                    w_hp05_wr_rst                         ; 
wire                                    w_hp05_wr_cmd_rdy                     ; 
wire                                    w_hp05_wr_cmd_vld                     ; 
wire    [P_HP05_WR_CMD_AW-1 : 0]        w_hp05_wr_cmd_addr                    ; 
wire    [P_HP05_WR_CMD_BW-1 : 0]        w_hp05_wr_cmd_byte                    ; 
wire                                    w_hp05_wr_data_rdy                    ; 
wire                                    w_hp05_wr_data_vld                    ; 
wire    [P_HP05_WR_FIFO_DW-1 : 0]       w_hp05_wr_data                        ; 
//
wire                                    w_hp06_rd_rst                         ; 
wire                                    w_hp06_rd_cmd_rdy                     ; 
wire                                    w_hp06_rd_cmd_vld                     ; 
wire    [P_HP06_RD_CMD_AW-1 : 0]        w_hp06_rd_cmd_addr                    ; 
wire    [P_HP06_RD_CMD_BW-1 : 0]        w_hp06_rd_cmd_byte                    ; 
wire                                    w_hp06_rd_data_rdy                    ; 
wire                                    w_hp06_rd_data_en                     ; 
wire                                    w_hp06_rd_data_vld                    ; 
wire    [P_HP06_RD_FIFO_DW-1 : 0]       w_hp06_rd_data                        ; 
// 
wire                                    w_hp06_wr_rst                         ; 
wire                                    w_hp06_wr_cmd_rdy                     ; 
wire                                    w_hp06_wr_cmd_vld                     ; 
wire    [P_HP06_WR_CMD_AW-1 : 0]        w_hp06_wr_cmd_addr                    ; 
wire    [P_HP06_WR_CMD_BW-1 : 0]        w_hp06_wr_cmd_byte                    ; 
wire                                    w_hp06_wr_data_rdy                    ; 
wire                                    w_hp06_wr_data_vld                    ; 
wire    [P_HP06_WR_FIFO_DW-1 : 0]       w_hp06_wr_data                        ; 
//
wire                                    w_hp07_rd_rst                         ; 
wire                                    w_hp07_rd_cmd_rdy                     ; 
wire                                    w_hp07_rd_cmd_vld                     ; 
wire    [P_HP07_RD_CMD_AW-1 : 0]        w_hp07_rd_cmd_addr                    ; 
wire    [P_HP07_RD_CMD_BW-1 : 0]        w_hp07_rd_cmd_byte                    ; 
wire                                    w_hp07_rd_data_rdy                    ; 
wire                                    w_hp07_rd_data_en                     ; 
wire                                    w_hp07_rd_data_vld                    ; 
wire    [P_HP07_RD_FIFO_DW-1 : 0]       w_hp07_rd_data                        ; 
// 
wire                                    w_hp07_wr_rst                         ; 
wire                                    w_hp07_wr_cmd_rdy                     ; 
wire                                    w_hp07_wr_cmd_vld                     ; 
wire    [P_HP07_WR_CMD_AW-1 : 0]        w_hp07_wr_cmd_addr                    ; 
wire    [P_HP07_WR_CMD_BW-1 : 0]        w_hp07_wr_cmd_byte                    ; 
wire                                    w_hp07_wr_data_rdy                    ; 
wire                                    w_hp07_wr_data_vld                    ; 
wire    [P_HP07_WR_FIFO_DW-1 : 0]       w_hp07_wr_data                        ; 
//
wire                                    w_hp08_rd_rst                         ; 
wire                                    w_hp08_rd_cmd_rdy                     ; 
wire                                    w_hp08_rd_cmd_vld                     ; 
wire    [P_HP08_RD_CMD_AW-1 : 0]        w_hp08_rd_cmd_addr                    ; 
wire    [P_HP08_RD_CMD_BW-1 : 0]        w_hp08_rd_cmd_byte                    ; 
wire                                    w_hp08_rd_data_rdy                    ; 
wire                                    w_hp08_rd_data_en                     ; 
wire                                    w_hp08_rd_data_vld                    ; 
wire    [P_HP08_RD_FIFO_DW-1 : 0]       w_hp08_rd_data                        ; 
// 
wire                                    w_hp08_wr_rst                         ; 
wire                                    w_hp08_wr_cmd_rdy                     ; 
wire                                    w_hp08_wr_cmd_vld                     ; 
wire    [P_HP08_WR_CMD_AW-1 : 0]        w_hp08_wr_cmd_addr                    ; 
wire    [P_HP08_WR_CMD_BW-1 : 0]        w_hp08_wr_cmd_byte                    ; 
wire                                    w_hp08_wr_data_rdy                    ; 
wire                                    w_hp08_wr_data_vld                    ; 
wire    [P_HP08_WR_FIFO_DW-1 : 0]       w_hp08_wr_data                        ; 
//
wire                                    w_hp09_rd_rst                         ; 
wire                                    w_hp09_rd_cmd_rdy                     ; 
wire                                    w_hp09_rd_cmd_vld                     ; 
wire    [P_HP09_RD_CMD_AW-1 : 0]        w_hp09_rd_cmd_addr                    ; 
wire    [P_HP09_RD_CMD_BW-1 : 0]        w_hp09_rd_cmd_byte                    ; 
wire                                    w_hp09_rd_data_rdy                    ; 
wire                                    w_hp09_rd_data_en                     ; 
wire                                    w_hp09_rd_data_vld                    ; 
wire    [P_HP09_RD_FIFO_DW-1 : 0]       w_hp09_rd_data                        ; 
// 
wire                                    w_hp09_wr_rst                         ; 
wire                                    w_hp09_wr_cmd_rdy                     ; 
wire                                    w_hp09_wr_cmd_vld                     ; 
wire    [P_HP09_WR_CMD_AW-1 : 0]        w_hp09_wr_cmd_addr                    ; 
wire    [P_HP09_WR_CMD_BW-1 : 0]        w_hp09_wr_cmd_byte                    ; 
wire                                    w_hp09_wr_data_rdy                    ; 
wire                                    w_hp09_wr_data_vld                    ; 
wire    [P_HP09_WR_FIFO_DW-1 : 0]       w_hp09_wr_data                        ; 
//
wire                                    w_hp10_rd_rst                         ; 
wire                                    w_hp10_rd_cmd_rdy                     ; 
wire                                    w_hp10_rd_cmd_vld                     ; 
wire    [P_HP10_RD_CMD_AW-1 : 0]        w_hp10_rd_cmd_addr                    ; 
wire    [P_HP10_RD_CMD_BW-1 : 0]        w_hp10_rd_cmd_byte                    ; 
wire                                    w_hp10_rd_data_rdy                    ; 
wire                                    w_hp10_rd_data_en                     ; 
wire                                    w_hp10_rd_data_vld                    ; 
wire    [P_HP10_RD_FIFO_DW-1 : 0]       w_hp10_rd_data                        ; 
// 
wire                                    w_hp10_wr_rst                         ; 
wire                                    w_hp10_wr_cmd_rdy                     ; 
wire                                    w_hp10_wr_cmd_vld                     ; 
wire    [P_HP10_WR_CMD_AW-1 : 0]        w_hp10_wr_cmd_addr                    ; 
wire    [P_HP10_WR_CMD_BW-1 : 0]        w_hp10_wr_cmd_byte                    ; 
wire                                    w_hp10_wr_data_rdy                    ; 
wire                                    w_hp10_wr_data_vld                    ; 
wire    [P_HP10_WR_FIFO_DW-1 : 0]       w_hp10_wr_data                        ; 
//
wire                                    w_hp11_rd_rst                         ; 
wire                                    w_hp11_rd_cmd_rdy                     ; 
wire                                    w_hp11_rd_cmd_vld                     ; 
wire    [P_HP11_RD_CMD_AW-1 : 0]        w_hp11_rd_cmd_addr                    ; 
wire    [P_HP11_RD_CMD_BW-1 : 0]        w_hp11_rd_cmd_byte                    ; 
wire                                    w_hp11_rd_data_rdy                    ; 
wire                                    w_hp11_rd_data_en                     ; 
wire                                    w_hp11_rd_data_vld                    ; 
wire    [P_HP11_RD_FIFO_DW-1 : 0]       w_hp11_rd_data                        ; 
// 
wire                                    w_hp11_wr_rst                         ; 
wire                                    w_hp11_wr_cmd_rdy                     ; 
wire                                    w_hp11_wr_cmd_vld                     ; 
wire    [P_HP11_WR_CMD_AW-1 : 0]        w_hp11_wr_cmd_addr                    ; 
wire    [P_HP11_WR_CMD_BW-1 : 0]        w_hp11_wr_cmd_byte                    ; 
wire                                    w_hp11_wr_data_rdy                    ; 
wire                                    w_hp11_wr_data_vld                    ; 
wire    [P_HP11_WR_FIFO_DW-1 : 0]       w_hp11_wr_data                        ; 
//
wire                                    w_hp12_rd_rst                         ; 
wire                                    w_hp12_rd_cmd_rdy                     ; 
wire                                    w_hp12_rd_cmd_vld                     ; 
wire    [P_HP12_RD_CMD_AW-1 : 0]        w_hp12_rd_cmd_addr                    ; 
wire    [P_HP12_RD_CMD_BW-1 : 0]        w_hp12_rd_cmd_byte                    ; 
wire                                    w_hp12_rd_data_rdy                    ; 
wire                                    w_hp12_rd_data_en                     ; 
wire                                    w_hp12_rd_data_vld                    ; 
wire    [P_HP12_RD_FIFO_DW-1 : 0]       w_hp12_rd_data                        ; 
// 
wire                                    w_hp12_wr_rst                         ; 
wire                                    w_hp12_wr_cmd_rdy                     ; 
wire                                    w_hp12_wr_cmd_vld                     ; 
wire    [P_HP12_WR_CMD_AW-1 : 0]        w_hp12_wr_cmd_addr                    ; 
wire    [P_HP12_WR_CMD_BW-1 : 0]        w_hp12_wr_cmd_byte                    ; 
wire                                    w_hp12_wr_data_rdy                    ; 
wire                                    w_hp12_wr_data_vld                    ; 
wire    [P_HP12_WR_FIFO_DW-1 : 0]       w_hp12_wr_data                        ; 
//
wire                                    w_hp13_rd_rst                         ; 
wire                                    w_hp13_rd_cmd_rdy                     ; 
wire                                    w_hp13_rd_cmd_vld                     ; 
wire    [P_HP13_RD_CMD_AW-1 : 0]        w_hp13_rd_cmd_addr                    ; 
wire    [P_HP13_RD_CMD_BW-1 : 0]        w_hp13_rd_cmd_byte                    ; 
wire                                    w_hp13_rd_data_rdy                    ; 
wire                                    w_hp13_rd_data_en                     ; 
wire                                    w_hp13_rd_data_vld                    ; 
wire    [P_HP13_RD_FIFO_DW-1 : 0]       w_hp13_rd_data                        ; 
// 
wire                                    w_hp13_wr_rst                         ; 
wire                                    w_hp13_wr_cmd_rdy                     ; 
wire                                    w_hp13_wr_cmd_vld                     ; 
wire    [P_HP13_WR_CMD_AW-1 : 0]        w_hp13_wr_cmd_addr                    ; 
wire    [P_HP13_WR_CMD_BW-1 : 0]        w_hp13_wr_cmd_byte                    ; 
wire                                    w_hp13_wr_data_rdy                    ; 
wire                                    w_hp13_wr_data_vld                    ; 
wire    [P_HP13_WR_FIFO_DW-1 : 0]       w_hp13_wr_data                        ; 
//
wire                                    w_hp14_rd_rst                         ; 
wire                                    w_hp14_rd_cmd_rdy                     ; 
wire                                    w_hp14_rd_cmd_vld                     ; 
wire    [P_HP14_RD_CMD_AW-1 : 0]        w_hp14_rd_cmd_addr                    ; 
wire    [P_HP14_RD_CMD_BW-1 : 0]        w_hp14_rd_cmd_byte                    ; 
wire                                    w_hp14_rd_data_rdy                    ; 
wire                                    w_hp14_rd_data_en                     ; 
wire                                    w_hp14_rd_data_vld                    ; 
wire    [P_HP14_RD_FIFO_DW-1 : 0]       w_hp14_rd_data                        ; 
// 
wire                                    w_hp14_wr_rst                         ; 
wire                                    w_hp14_wr_cmd_rdy                     ; 
wire                                    w_hp14_wr_cmd_vld                     ; 
wire    [P_HP14_WR_CMD_AW-1 : 0]        w_hp14_wr_cmd_addr                    ; 
wire    [P_HP14_WR_CMD_BW-1 : 0]        w_hp14_wr_cmd_byte                    ; 
wire                                    w_hp14_wr_data_rdy                    ; 
wire                                    w_hp14_wr_data_vld                    ; 
wire    [P_HP14_WR_FIFO_DW-1 : 0]       w_hp14_wr_data                        ; 
//
wire                                    w_hp15_rd_rst                         ; 
wire                                    w_hp15_rd_cmd_rdy                     ; 
wire                                    w_hp15_rd_cmd_vld                     ; 
wire    [P_HP15_RD_CMD_AW-1 : 0]        w_hp15_rd_cmd_addr                    ; 
wire    [P_HP15_RD_CMD_BW-1 : 0]        w_hp15_rd_cmd_byte                    ; 
wire                                    w_hp15_rd_data_rdy                    ; 
wire                                    w_hp15_rd_data_en                     ; 
wire                                    w_hp15_rd_data_vld                    ; 
wire    [P_HP15_RD_FIFO_DW-1 : 0]       w_hp15_rd_data                        ; 
// 
wire                                    w_hp15_wr_rst                         ; 
wire                                    w_hp15_wr_cmd_rdy                     ; 
wire                                    w_hp15_wr_cmd_vld                     ; 
wire    [P_HP15_WR_CMD_AW-1 : 0]        w_hp15_wr_cmd_addr                    ; 
wire    [P_HP15_WR_CMD_BW-1 : 0]        w_hp15_wr_cmd_byte                    ; 
wire                                    w_hp15_wr_data_rdy                    ; 
wire                                    w_hp15_wr_data_vld                    ; 
wire    [P_HP15_WR_FIFO_DW-1 : 0]       w_hp15_wr_data                        ;

wire    [P_DFX_DW-1:0]                  w_dfx_empty_rd                        ;
wire    [P_DFX_DW-1:0]                  w_dfx_full_wr                         ;
//------------------------------------------------------------------------------
//  APB bus part
//------------------------------------------------------------------------------
wire  [APB_ADDR_WIDTH-1:0]      m_apb_paddr                      ;
wire                            m_apb_penable                    ;
wire  [APB_NUM_SLAVES-1:0]      m_apb_pready                     ; 
wire  [APB_NUM_SLAVES-1:0]      m_apb_psel                       ; 
wire  [APB_NUM_SLAVES-1:0]      m_apb_pslverr                    ; 
wire  [APB_ADDR_WIDTH-1:0]      m_apb_pwdata                     ; 
wire  [APB_ADDR_WIDTH-1:0]      m_apb_prdata [APB_NUM_SLAVES-1:0];
wire                            m_apb_pwrite                     ;
//------------------------------------------------------------------------------
//  uplc_core
//------------------------------------------------------------------------------
wire  w_cfg_spi_sel ;
wire  w_bufg_clk    ;
wire  w_usr_rst ;

wire [63:0]w_GPIO_I_0 ;
wire [63:0]w_GPIO_O_0 ;
wire [63:0]w_GPIO_T_0 ;
wire  w_I2C0_SCL_I_0 ;
wire  w_I2C0_SCL_O_0 ;
wire  w_I2C0_SCL_T_0 ;
wire  w_I2C0_SDA_I_0 ;
wire  w_I2C0_SDA_O_0 ;
wire  w_I2C0_SDA_T_0 ;
wire  w_SPI0_MISO_I_0 ;
wire  w_SPI0_MOSI_O_0 ;
wire  w_SPI0_SCLK_O_0 ;
wire  w_SPI0_SS_O_0 ;
wire  w_SPI1_SS_O_0 ;

////////////////////////////////////////////////////////////////////////////////
//  PLATFORM SYSTEM COMMON PART
////////////////////////////////////////////////////////////////////////////////
//------------------------------------------------------------------------------
//  SIGNAL MAPPING
//------------------------------------------------------------------------------
//  Mapping of PS EMIO SPI

//  Mapping of PS EMIO IIC

//  Mapping of PS EMIO GPIO-O

//  Mapping of PS EMIO GPIO-I
//------------------------------------------------------------------------------
//  IOBUF
//------------------------------------------------------------------------------

//IOBUF u1_iobuf
//     (.I(ps_emio_iic1_sda_o),
//      .IO(pl_io_eeprom_iic_sda),
//      .O(ps_emio_iic1_sda_i),
//      .T(ps_emio_iic1_sda_t));

//genvar i;
//generate
//  for(i = 0; i < LP_GPIO_MAP_NUM; i = i + 1)
//  begin
//    IOBUF u3_iobuf
//     (.I(ps_emio_io_o[i]),
//      .IO(pl_io_gpio_emio[i]),
//      .O(ps_emio_io_i[i]),
//      .T(ps_emio_io_t[i])); 
//  end
//endgenerate

//------------------------------------------------------------------------------
//  SYSTEM SIGNAL GENERATION
//------------------------------------------------------------------------------
//   BUFG BUFG_inst (
//     .O ( w_bufg_clk ),// 1-bit output: Clock output
//     .I ( pl_clk     ) // 1-bit input: Clock input
//   );

sys_signal_gen u0_sys_signal_gen
(
     .pl_clk     ( pl_clk     ),//  [I] pl clock, here use 25MHz
     .test_clk ( test_clk ),//[ O] , 1-bit: [O] 250MHz 
     .test_rst ( test_rst ),//[ O] , 1-bit: [O] 
     .usr_clk    ( usr_clk    ),//  [O] 200MHz 
     .usr_rst    ( usr_rst    ) //  [O] 
);

 IOBUF u_scl_iobuf (
     .O  ( w_I2C0_SCL_I_0 ),// Buffer output
     .IO ( i2c_sck        ),// Buffer inout port (connect directly to top-level port ) 
     .I  ( w_I2C0_SCL_O_0 ),// Buffer input
     .T  ( w_I2C0_SCL_T_0 ) // 3-state enable input, high=input, low=output
);

 IOBUF u_sda_iobuf (
     .O  ( w_I2C0_SDA_I_0 ),// Buffer output
     .IO ( i2c_sda        ),// Buffer inout port (connect directly to top-level port ) 
     .I  ( w_I2C0_SDA_O_0 ),// Buffer input
     .T  ( w_I2C0_SDA_T_0 ) // 3-state enable input, high=input, low=output
);

//assign sa2364_clk = pl_clk;
assign sa2364_clk = usr_clk;//now use
assign axi_hp_clk = usr_clk;
assign axi_hp_rst = usr_rst;

assign spi_m_sck = w_SPI0_SCLK_O_0;
assign spi_m_mosi  = w_SPI0_MOSI_O_0;
assign w_SPI0_MISO_I_0  = spi_m_miso;
//assign spi_ncs     = w_SPI0_SS_O_0;
//assign spi_dac_cs  = w_SPI1_SS_O_0;
//assign spi_ncs     = w_cfg_spi_sel ? 'd1 : w_SPI0_SS_O_0;
//assign spi_dac_cs  = w_cfg_spi_sel ? w_SPI1_SS_O_0 : 'd1;
assign spi_ncs     = w_cfg_spi_sel | w_SPI0_SS_O_0;
assign spi_dac_cs  = (~w_cfg_spi_sel) | w_SPI0_SS_O_0;

assign w_GPIO_I_0[0] = gpio_err_int;
assign gpio_vbk_en  = w_GPIO_O_0[1];

reg scl_d1 = 'd0;
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg scl_d2 = 'd0;

reg sda_d1 = 'd0;
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg sda_d2 = 'd0;

always@(posedge usr_clk) begin
  scl_d1 <= w_I2C0_SCL_O_0;
  scl_d2 <= scl_d1;

  sda_d1 <= w_I2C0_SDA_O_0;
  sda_d2 <= sda_d1;
end

//------------------------------------------------------------------------------
//  ZYNO INSTANCE
//------------------------------------------------------------------------------
ps_zynq_wrapper u1_sys_ps_part
(
     .GPIO_I_0      ( w_GPIO_I_0      ),//[ I] , 64-bit
     .GPIO_O_0      ( w_GPIO_O_0      ),//[ O] , 64-bit
     .GPIO_T_0      ( w_GPIO_T_0      ),//[ O] , 64-bit

     .I2C0_SCL_I_0  ( w_I2C0_SCL_I_0  ),//[ I] ,  1-bit
     .I2C0_SCL_O_0  ( w_I2C0_SCL_O_0  ),//[ O] ,  1-bit
     .I2C0_SCL_T_0  ( w_I2C0_SCL_T_0  ),//[ O] ,  1-bit

     .I2C0_SDA_I_0  ( w_I2C0_SDA_I_0  ),//[ I] ,  1-bit
     .I2C0_SDA_O_0  ( w_I2C0_SDA_O_0  ),//[ O] ,  1-bit
     .I2C0_SDA_T_0  ( w_I2C0_SDA_T_0  ),//[ O] ,  1-bit

     .SPI0_MISO_I_0 ( w_SPI0_MISO_I_0 ),//[ I] ,  1-bit
     .SPI0_MOSI_O_0 ( w_SPI0_MOSI_O_0 ),//[ O] ,  1-bit
     .SPI0_SCLK_O_0 ( w_SPI0_SCLK_O_0 ),//[ O] ,  1-bit
     .SPI0_SS_O_0   ( w_SPI0_SS_O_0   ),//[ O] ,  1-bit

     .SPI1_SS_O_0   ( w_SPI1_SS_O_0 ),//[ O] , 1-bit

  .axi_gp_clk                        ( usr_clk                        ),
//  .axi_gp_rstn                       ( ~axi_gp_rst                       ),
  .axi_hp_clk                        ( axi_hp_clk                        ),
  .intr_pl_ps_0                      ( pl_ps_intr[0]                     ),
  .intr_pl_ps_1                      ( pl_ps_intr[1]                     ),
  .intr_pl_ps_2                      ( pl_ps_intr[2]                     ),
  .intr_pl_ps_3                      ( pl_ps_intr[3]                     ),
  .intr_pl_ps_4                      ( pl_ps_intr[4]                     ),
  .intr_pl_ps_5                      ( pl_ps_intr[5]                     ),
  .intr_pl_ps_6                      ( pl_ps_intr[6]                     ),
  .intr_pl_ps_7                      ( pl_ps_intr[7]                     ),
  .intr_pl_ps_8                      ( pl_ps_intr[8]                     ),
  .intr_pl_ps_9                      ( pl_ps_intr[9]                     ),
  .intr_pl_ps_10                     ( pl_ps_intr[10]                    ),
  .intr_pl_ps_11                     ( pl_ps_intr[11]                    ),
  .intr_pl_ps_12                     ( pl_ps_intr[12]                    ),
  .intr_pl_ps_13                     ( pl_ps_intr[13]                    ),
  .intr_pl_ps_14                     ( pl_ps_intr[14]                    ),
  .intr_pl_ps_15                     ( pl_ps_intr[15]                    ),
  .m_axi_gp_0_araddr                 ( m_axi_gp_0_araddr                 ),
  .m_axi_gp_0_arburst                ( m_axi_gp_0_arburst                ),
  .m_axi_gp_0_arcache                ( m_axi_gp_0_arcache                ),
  .m_axi_gp_0_arid                   ( m_axi_gp_0_arid                   ),
  .m_axi_gp_0_arlen                  ( m_axi_gp_0_arlen                  ),
  .m_axi_gp_0_arlock                 ( m_axi_gp_0_arlock                 ),
  .m_axi_gp_0_arprot                 ( m_axi_gp_0_arprot                 ),
  .m_axi_gp_0_arqos                  ( m_axi_gp_0_arqos                  ),
  .m_axi_gp_0_arready                ( m_axi_gp_0_arready                ),
  .m_axi_gp_0_arsize                 ( m_axi_gp_0_arsize                 ),
  .m_axi_gp_0_arvalid                ( m_axi_gp_0_arvalid                ),
  .m_axi_gp_0_awaddr                 ( m_axi_gp_0_awaddr                 ),
  .m_axi_gp_0_awburst                ( m_axi_gp_0_awburst                ),
  .m_axi_gp_0_awcache                ( m_axi_gp_0_awcache                ),
  .m_axi_gp_0_awid                   ( m_axi_gp_0_awid                   ),
  .m_axi_gp_0_awlen                  ( m_axi_gp_0_awlen                  ),
  .m_axi_gp_0_awlock                 ( m_axi_gp_0_awlock                 ),
  .m_axi_gp_0_awprot                 ( m_axi_gp_0_awprot                 ),
  .m_axi_gp_0_awqos                  ( m_axi_gp_0_awqos                  ),
  .m_axi_gp_0_awready                ( m_axi_gp_0_awready                ),
  .m_axi_gp_0_awsize                 ( m_axi_gp_0_awsize                 ),
  .m_axi_gp_0_awvalid                ( m_axi_gp_0_awvalid                ),
  .m_axi_gp_0_bid                    ( m_axi_gp_0_bid                    ),
  .m_axi_gp_0_bready                 ( m_axi_gp_0_bready                 ),
  .m_axi_gp_0_bresp                  ( m_axi_gp_0_bresp                  ),
  .m_axi_gp_0_bvalid                 ( m_axi_gp_0_bvalid                 ),
  .m_axi_gp_0_rdata                  ( m_axi_gp_0_rdata                  ),
  .m_axi_gp_0_rid                    ( m_axi_gp_0_rid                    ),
  .m_axi_gp_0_rlast                  ( m_axi_gp_0_rlast                  ),
  .m_axi_gp_0_rready                 ( m_axi_gp_0_rready                 ),
  .m_axi_gp_0_rresp                  ( m_axi_gp_0_rresp                  ),
  .m_axi_gp_0_rvalid                 ( m_axi_gp_0_rvalid                 ),
  .m_axi_gp_0_wdata                  ( m_axi_gp_0_wdata                  ),
  .m_axi_gp_0_wid                    ( m_axi_gp_0_wid                    ),
  .m_axi_gp_0_wlast                  ( m_axi_gp_0_wlast                  ),
  .m_axi_gp_0_wready                 ( m_axi_gp_0_wready                 ),
  .m_axi_gp_0_wstrb                  ( m_axi_gp_0_wstrb                  ),
  .m_axi_gp_0_wvalid                 ( m_axi_gp_0_wvalid                 ),

//  .ps_can_clk                        ( ps_can_clk                        ),
//  .ps_can_intr_0                     ( pl_ps_intr[3]                     ),
//  .ps_can_intr_1                     (                                   ),
//  .ps_can_intr_2                     (                                   ),
//  .ps_can_rx_0                       ( pl_i_can_rx_1                     ),
//  .ps_can_rx_1                       ( 1'b1                              ),
//  .ps_can_rx_2                       ( 1'b1                              ),
//  .ps_can_tx_0                       ( pl_o_can_tx_1                     ),
//  .ps_can_tx_1                       (                                   ),
//  .ps_can_tx_2                       (                                   ),
//  .axi_can_clk                       ( axi_can_clk                       ),
//  .axi_can_rstn                      ( ~axi_can_rst                      ),

//  .ps_emio_iic1_scl_o                ( ps_emio_iic1_scl_o                ),
//  .ps_emio_iic1_scl_i                ( ps_emio_iic1_scl_i                ),
//  .ps_emio_iic1_scl_t                ( ps_emio_iic1_scl_t                ),
//  .ps_emio_iic1_sda_i                ( ps_emio_iic1_sda_i                ),
//  .ps_emio_iic1_sda_o                ( ps_emio_iic1_sda_o                ),
//  .ps_emio_iic1_sda_t                ( ps_emio_iic1_sda_t                ),

//  .ps_emio_io_i                      ( ps_emio_io_i                      ),
//  .ps_emio_io_o                      ( ps_emio_io_o                      ),
//  .ps_emio_io_t                      ( ps_emio_io_t                      ),

//  .ps_emio_sdio_buspow               ( ps_emio_sdio_buspow               ),
//  .ps_emio_sdio_busvolt              (                                   ),
//  .ps_emio_sdio_cdn                  (                                   ),
//  .ps_emio_sdio_clk                  ( ps_emio_sdio_clk                  ),
//  .ps_emio_sdio_clk_fb               ( ps_emio_sdio_clk                  ),
//  .ps_emio_sdio_cmd_io               ( ps_emio_sdio_cmd_io               ),
//  .ps_emio_sdio_data_io              ( ps_emio_sdio_data_io              ),
//  .ps_emio_sdio_led                  (                                   ),
//  .ps_emio_sdio_wp                   (                                   ),

//  .ps_emio_spi_0_cs0                 (                                   ),
//  .ps_emio_spi_0_cs1                 (                                   ),
//  .ps_emio_spi_0_cs2                 (                                   ),
//  .ps_emio_spi_0_miso                ( 1'b0                              ),
//  .ps_emio_spi_0_mosi                (                                   ),
//  .ps_emio_spi_0_sclk                (                                   ),

  .ps_mio_ddr_addr                   ( ps_mio_ddr_addr                   ),
  .ps_mio_ddr_ba                     ( ps_mio_ddr_ba                     ),
  .ps_mio_ddr_cas_n                  ( ps_mio_ddr_cas_n                  ),
  .ps_mio_ddr_ck_n                   ( ps_mio_ddr_ck_n                   ),
  .ps_mio_ddr_ck_p                   ( ps_mio_ddr_ck_p                   ),
  .ps_mio_ddr_cke                    ( ps_mio_ddr_cke                    ),
  .ps_mio_ddr_cs_n                   ( ps_mio_ddr_cs_n                   ),
  .ps_mio_ddr_dm                     ( ps_mio_ddr_dm                     ),
  .ps_mio_ddr_dq                     ( ps_mio_ddr_dq                     ),
  .ps_mio_ddr_dqs_n                  ( ps_mio_ddr_dqs_n                  ),
  .ps_mio_ddr_dqs_p                  ( ps_mio_ddr_dqs_p                  ),
  .ps_mio_ddr_odt                    ( ps_mio_ddr_odt                    ),
  .ps_mio_ddr_ras_n                  ( ps_mio_ddr_ras_n                  ),
  .ps_mio_ddr_reset_n                ( ps_mio_ddr_reset_n                ),
  .ps_mio_ddr_we_n                   ( ps_mio_ddr_we_n                   ),
  .ps_mio_fixed_io_ddr_vrn           ( ps_mio_fixed_io_ddr_vrn           ),
  .ps_mio_fixed_io_ddr_vrp           ( ps_mio_fixed_io_ddr_vrp           ),
  .ps_mio_fixed_io_mio               ( ps_mio_fixed_io_mio               ),
  .ps_mio_fixed_io_ps_clk            ( ps_mio_fixed_io_ps_clk            ),
  .ps_mio_fixed_io_ps_porb           ( ps_mio_fixed_io_ps_porb           ),
  .ps_mio_fixed_io_ps_srstb          ( ps_mio_fixed_io_ps_srstb          ),
//  .ps_rtc_iic_scl_io                 ( pl_rtc_iic_scl                    ),
//  .ps_rtc_iic_sda_io                 ( pl_rtc_iic_sda                    ),

//  .ps_uart_intr_0                    ( pl_ps_intr[4]                     ),
//  .ps_uart_intr_1                    ( pl_ps_intr[5]                     ),
//  .ps_uart_intr_2                    ( pl_ps_intr[6]                     ),
//  .ps_uart_intr_3                    ( pl_ps_intr[7]                     ),
//  .ps_uart_intr_4                    (                                   ),
//  .ps_uart_intr_5                    (                                   ),
//  .ps_uart_rx_0                      ( pl_i_tec_uart_rx_1                ),
//  .ps_uart_rx_1                      ( pl_i_tec_uart_rx_2                ),
//  .ps_uart_rx_2                      ( pl_i_tec_uart_rx_3                ),
//  .ps_uart_rx_3                      ( 1'b1                              ),
//  .ps_uart_rx_4                      ( 1'b1                              ),
//  .ps_uart_rx_5                      ( 1'b1                              ),
//  .ps_uart_tx_0                      ( pl_o_tec_uart_tx_1                ),
//  .ps_uart_tx_1                      ( pl_o_tec_uart_tx_2                ),
//  .ps_uart_tx_2                      ( pl_o_tec_uart_tx_3                ),
//  .ps_uart_tx_3                      (                                   ),
//  .ps_uart_tx_4                      (                                   ),
//  .ps_uart_tx_5                      (                                   ),

  .s_axi_hp_0_araddr                 ( s_axi_hp_0_araddr                 ),
  .s_axi_hp_0_arburst                ( s_axi_hp_0_arburst                ),
  .s_axi_hp_0_arcache                ( s_axi_hp_0_arcache                ),
  .s_axi_hp_0_arid                   ( s_axi_hp_0_arid                   ),
  .s_axi_hp_0_arlen                  ( s_axi_hp_0_arlen                  ),
  .s_axi_hp_0_arlock                 ( s_axi_hp_0_arlock                 ),
  .s_axi_hp_0_arprot                 ( s_axi_hp_0_arprot                 ),
  .s_axi_hp_0_arqos                  ( s_axi_hp_0_arqos                  ),
  .s_axi_hp_0_arready                ( s_axi_hp_0_arready                ),
  .s_axi_hp_0_arsize                 ( s_axi_hp_0_arsize                 ),
  .s_axi_hp_0_arvalid                ( s_axi_hp_0_arvalid                ),
  .s_axi_hp_0_awaddr                 ( s_axi_hp_0_awaddr                 ),
  .s_axi_hp_0_awburst                ( s_axi_hp_0_awburst                ),
  .s_axi_hp_0_awcache                ( s_axi_hp_0_awcache                ),
  .s_axi_hp_0_awid                   ( s_axi_hp_0_awid                   ),
  .s_axi_hp_0_awlen                  ( s_axi_hp_0_awlen                  ),
  .s_axi_hp_0_awlock                 ( s_axi_hp_0_awlock                 ),
  .s_axi_hp_0_awprot                 ( s_axi_hp_0_awprot                 ),
  .s_axi_hp_0_awqos                  ( s_axi_hp_0_awqos                  ),
  .s_axi_hp_0_awready                ( s_axi_hp_0_awready                ),
  .s_axi_hp_0_awsize                 ( s_axi_hp_0_awsize                 ),
  .s_axi_hp_0_awvalid                ( s_axi_hp_0_awvalid                ),
  .s_axi_hp_0_bid                    ( s_axi_hp_0_bid                    ),
  .s_axi_hp_0_bready                 ( s_axi_hp_0_bready                 ),
  .s_axi_hp_0_bresp                  ( s_axi_hp_0_bresp                  ),
  .s_axi_hp_0_bvalid                 ( s_axi_hp_0_bvalid                 ),
  .s_axi_hp_0_fifo_ctrl_racount      ( s_axi_hp_0_fifo_ctrl_racount      ),
  .s_axi_hp_0_fifo_ctrl_rcount       ( s_axi_hp_0_fifo_ctrl_rcount       ),
  .s_axi_hp_0_fifo_ctrl_rdissuecapen ( s_axi_hp_0_fifo_ctrl_rdissuecapen ),
  .s_axi_hp_0_fifo_ctrl_wacount      ( s_axi_hp_0_fifo_ctrl_wacount      ),
  .s_axi_hp_0_fifo_ctrl_wcount       ( s_axi_hp_0_fifo_ctrl_wcount       ),
  .s_axi_hp_0_fifo_ctrl_wrissuecapen ( s_axi_hp_0_fifo_ctrl_wrissuecapen ),
  .s_axi_hp_0_rdata                  ( s_axi_hp_0_rdata                  ),
  .s_axi_hp_0_rid                    ( s_axi_hp_0_rid                    ),
  .s_axi_hp_0_rlast                  ( s_axi_hp_0_rlast                  ),
  .s_axi_hp_0_rready                 ( s_axi_hp_0_rready                 ),
  .s_axi_hp_0_rresp                  ( s_axi_hp_0_rresp                  ),
  .s_axi_hp_0_rvalid                 ( s_axi_hp_0_rvalid                 ),
  .s_axi_hp_0_wdata                  ( s_axi_hp_0_wdata                  ),
  .s_axi_hp_0_wid                    ( s_axi_hp_0_wid                    ),
  .s_axi_hp_0_wlast                  ( s_axi_hp_0_wlast                  ),
  .s_axi_hp_0_wready                 ( s_axi_hp_0_wready                 ),
  .s_axi_hp_0_wstrb                  ( s_axi_hp_0_wstrb                  ),
  .s_axi_hp_0_wvalid                 ( s_axi_hp_0_wvalid                 ),

  .s_axi_hp_1_araddr                 ( s_axi_hp_1_araddr                 ),
  .s_axi_hp_1_arburst                ( s_axi_hp_1_arburst                ),
  .s_axi_hp_1_arcache                ( s_axi_hp_1_arcache                ),
  .s_axi_hp_1_arid                   ( s_axi_hp_1_arid                   ),
  .s_axi_hp_1_arlen                  ( s_axi_hp_1_arlen                  ),
  .s_axi_hp_1_arlock                 ( s_axi_hp_1_arlock                 ),
  .s_axi_hp_1_arprot                 ( s_axi_hp_1_arprot                 ),
  .s_axi_hp_1_arqos                  ( s_axi_hp_1_arqos                  ),
  .s_axi_hp_1_arready                ( s_axi_hp_1_arready                ),
  .s_axi_hp_1_arsize                 ( s_axi_hp_1_arsize                 ),
  .s_axi_hp_1_arvalid                ( s_axi_hp_1_arvalid                ),
  .s_axi_hp_1_awaddr                 ( s_axi_hp_1_awaddr                 ),
  .s_axi_hp_1_awburst                ( s_axi_hp_1_awburst                ),
  .s_axi_hp_1_awcache                ( s_axi_hp_1_awcache                ),
  .s_axi_hp_1_awid                   ( s_axi_hp_1_awid                   ),
  .s_axi_hp_1_awlen                  ( s_axi_hp_1_awlen                  ),
  .s_axi_hp_1_awlock                 ( s_axi_hp_1_awlock                 ),
  .s_axi_hp_1_awprot                 ( s_axi_hp_1_awprot                 ),
  .s_axi_hp_1_awqos                  ( s_axi_hp_1_awqos                  ),
  .s_axi_hp_1_awready                ( s_axi_hp_1_awready                ),
  .s_axi_hp_1_awsize                 ( s_axi_hp_1_awsize                 ),
  .s_axi_hp_1_awvalid                ( s_axi_hp_1_awvalid                ),
  .s_axi_hp_1_bid                    ( s_axi_hp_1_bid                    ),
  .s_axi_hp_1_bready                 ( s_axi_hp_1_bready                 ),
  .s_axi_hp_1_bresp                  ( s_axi_hp_1_bresp                  ),
  .s_axi_hp_1_bvalid                 ( s_axi_hp_1_bvalid                 ),
  .s_axi_hp_1_fifo_ctrl_racount      ( s_axi_hp_1_fifo_ctrl_racount      ),
  .s_axi_hp_1_fifo_ctrl_rcount       ( s_axi_hp_1_fifo_ctrl_rcount       ),
  .s_axi_hp_1_fifo_ctrl_rdissuecapen ( s_axi_hp_1_fifo_ctrl_rdissuecapen ),
  .s_axi_hp_1_fifo_ctrl_wacount      ( s_axi_hp_1_fifo_ctrl_wacount      ),
  .s_axi_hp_1_fifo_ctrl_wcount       ( s_axi_hp_1_fifo_ctrl_wcount       ),
  .s_axi_hp_1_fifo_ctrl_wrissuecapen ( s_axi_hp_1_fifo_ctrl_wrissuecapen ),
  .s_axi_hp_1_rdata                  ( s_axi_hp_1_rdata                  ),
  .s_axi_hp_1_rid                    ( s_axi_hp_1_rid                    ),
  .s_axi_hp_1_rlast                  ( s_axi_hp_1_rlast                  ),
  .s_axi_hp_1_rready                 ( s_axi_hp_1_rready                 ),
  .s_axi_hp_1_rresp                  ( s_axi_hp_1_rresp                  ),
  .s_axi_hp_1_rvalid                 ( s_axi_hp_1_rvalid                 ),
  .s_axi_hp_1_wdata                  ( s_axi_hp_1_wdata                  ),
  .s_axi_hp_1_wid                    ( s_axi_hp_1_wid                    ),
  .s_axi_hp_1_wlast                  ( s_axi_hp_1_wlast                  ),
  .s_axi_hp_1_wready                 ( s_axi_hp_1_wready                 ),
  .s_axi_hp_1_wstrb                  ( s_axi_hp_1_wstrb                  ),
  .s_axi_hp_1_wvalid                 ( s_axi_hp_1_wvalid                 ),

  .s_axi_hp_2_araddr                 ( s_axi_hp_2_araddr                 ),
  .s_axi_hp_2_arburst                ( s_axi_hp_2_arburst                ),
  .s_axi_hp_2_arcache                ( s_axi_hp_2_arcache                ),
  .s_axi_hp_2_arid                   ( s_axi_hp_2_arid                   ),
  .s_axi_hp_2_arlen                  ( s_axi_hp_2_arlen                  ),
  .s_axi_hp_2_arlock                 ( s_axi_hp_2_arlock                 ),
  .s_axi_hp_2_arprot                 ( s_axi_hp_2_arprot                 ),
  .s_axi_hp_2_arqos                  ( s_axi_hp_2_arqos                  ),
  .s_axi_hp_2_arready                ( s_axi_hp_2_arready                ),
  .s_axi_hp_2_arsize                 ( s_axi_hp_2_arsize                 ),
  .s_axi_hp_2_arvalid                ( s_axi_hp_2_arvalid                ),
  .s_axi_hp_2_awaddr                 ( s_axi_hp_2_awaddr                 ),
  .s_axi_hp_2_awburst                ( s_axi_hp_2_awburst                ),
  .s_axi_hp_2_awcache                ( s_axi_hp_2_awcache                ),
  .s_axi_hp_2_awid                   ( s_axi_hp_2_awid                   ),
  .s_axi_hp_2_awlen                  ( s_axi_hp_2_awlen                  ),
  .s_axi_hp_2_awlock                 ( s_axi_hp_2_awlock                 ),
  .s_axi_hp_2_awprot                 ( s_axi_hp_2_awprot                 ),
  .s_axi_hp_2_awqos                  ( s_axi_hp_2_awqos                  ),
  .s_axi_hp_2_awready                ( s_axi_hp_2_awready                ),
  .s_axi_hp_2_awsize                 ( s_axi_hp_2_awsize                 ),
  .s_axi_hp_2_awvalid                ( s_axi_hp_2_awvalid                ),
  .s_axi_hp_2_bid                    ( s_axi_hp_2_bid                    ),
  .s_axi_hp_2_bready                 ( s_axi_hp_2_bready                 ),
  .s_axi_hp_2_bresp                  ( s_axi_hp_2_bresp                  ),
  .s_axi_hp_2_bvalid                 ( s_axi_hp_2_bvalid                 ),
  .s_axi_hp_2_fifo_ctrl_racount      ( s_axi_hp_2_fifo_ctrl_racount      ),
  .s_axi_hp_2_fifo_ctrl_rcount       ( s_axi_hp_2_fifo_ctrl_rcount       ),
  .s_axi_hp_2_fifo_ctrl_rdissuecapen ( s_axi_hp_2_fifo_ctrl_rdissuecapen ),
  .s_axi_hp_2_fifo_ctrl_wacount      ( s_axi_hp_2_fifo_ctrl_wacount      ),
  .s_axi_hp_2_fifo_ctrl_wcount       ( s_axi_hp_2_fifo_ctrl_wcount       ),
  .s_axi_hp_2_fifo_ctrl_wrissuecapen ( s_axi_hp_2_fifo_ctrl_wrissuecapen ),
  .s_axi_hp_2_rdata                  ( s_axi_hp_2_rdata                  ),
  .s_axi_hp_2_rid                    ( s_axi_hp_2_rid                    ),
  .s_axi_hp_2_rlast                  ( s_axi_hp_2_rlast                  ),
  .s_axi_hp_2_rready                 ( s_axi_hp_2_rready                 ),
  .s_axi_hp_2_rresp                  ( s_axi_hp_2_rresp                  ),
  .s_axi_hp_2_rvalid                 ( s_axi_hp_2_rvalid                 ),
  .s_axi_hp_2_wdata                  ( s_axi_hp_2_wdata                  ),
  .s_axi_hp_2_wid                    ( s_axi_hp_2_wid                    ),
  .s_axi_hp_2_wlast                  ( s_axi_hp_2_wlast                  ),
  .s_axi_hp_2_wready                 ( s_axi_hp_2_wready                 ),
  .s_axi_hp_2_wstrb                  ( s_axi_hp_2_wstrb                  ),
  .s_axi_hp_2_wvalid                 ( s_axi_hp_2_wvalid                 ),

  .s_axi_hp_3_araddr                 ( s_axi_hp_3_araddr                 ),
  .s_axi_hp_3_arburst                ( s_axi_hp_3_arburst                ),
  .s_axi_hp_3_arcache                ( s_axi_hp_3_arcache                ),
  .s_axi_hp_3_arid                   ( s_axi_hp_3_arid                   ),
  .s_axi_hp_3_arlen                  ( s_axi_hp_3_arlen                  ),
  .s_axi_hp_3_arlock                 ( s_axi_hp_3_arlock                 ),
  .s_axi_hp_3_arprot                 ( s_axi_hp_3_arprot                 ),
  .s_axi_hp_3_arqos                  ( s_axi_hp_3_arqos                  ),
  .s_axi_hp_3_arready                ( s_axi_hp_3_arready                ),
  .s_axi_hp_3_arsize                 ( s_axi_hp_3_arsize                 ),
  .s_axi_hp_3_arvalid                ( s_axi_hp_3_arvalid                ),
  .s_axi_hp_3_awaddr                 ( s_axi_hp_3_awaddr                 ),
  .s_axi_hp_3_awburst                ( s_axi_hp_3_awburst                ),
  .s_axi_hp_3_awcache                ( s_axi_hp_3_awcache                ),
  .s_axi_hp_3_awid                   ( s_axi_hp_3_awid                   ),
  .s_axi_hp_3_awlen                  ( s_axi_hp_3_awlen                  ),
  .s_axi_hp_3_awlock                 ( s_axi_hp_3_awlock                 ),
  .s_axi_hp_3_awprot                 ( s_axi_hp_3_awprot                 ),
  .s_axi_hp_3_awqos                  ( s_axi_hp_3_awqos                  ),
  .s_axi_hp_3_awready                ( s_axi_hp_3_awready                ),
  .s_axi_hp_3_awsize                 ( s_axi_hp_3_awsize                 ),
  .s_axi_hp_3_awvalid                ( s_axi_hp_3_awvalid                ),
  .s_axi_hp_3_bid                    ( s_axi_hp_3_bid                    ),
  .s_axi_hp_3_bready                 ( s_axi_hp_3_bready                 ),
  .s_axi_hp_3_bresp                  ( s_axi_hp_3_bresp                  ),
  .s_axi_hp_3_bvalid                 ( s_axi_hp_3_bvalid                 ),
  .s_axi_hp_3_fifo_ctrl_racount      ( s_axi_hp_3_fifo_ctrl_racount      ),
  .s_axi_hp_3_fifo_ctrl_rcount       ( s_axi_hp_3_fifo_ctrl_rcount       ),
  .s_axi_hp_3_fifo_ctrl_rdissuecapen ( s_axi_hp_3_fifo_ctrl_rdissuecapen ),
  .s_axi_hp_3_fifo_ctrl_wacount      ( s_axi_hp_3_fifo_ctrl_wacount      ),
  .s_axi_hp_3_fifo_ctrl_wcount       ( s_axi_hp_3_fifo_ctrl_wcount       ),
  .s_axi_hp_3_fifo_ctrl_wrissuecapen ( s_axi_hp_3_fifo_ctrl_wrissuecapen ),
  .s_axi_hp_3_rdata                  ( s_axi_hp_3_rdata                  ),
  .s_axi_hp_3_rid                    ( s_axi_hp_3_rid                    ),
  .s_axi_hp_3_rlast                  ( s_axi_hp_3_rlast                  ),
  .s_axi_hp_3_rready                 ( s_axi_hp_3_rready                 ),
  .s_axi_hp_3_rresp                  ( s_axi_hp_3_rresp                  ),
  .s_axi_hp_3_rvalid                 ( s_axi_hp_3_rvalid                 ),
  .s_axi_hp_3_wdata                  ( s_axi_hp_3_wdata                  ),
  .s_axi_hp_3_wid                    ( s_axi_hp_3_wid                    ),
  .s_axi_hp_3_wlast                  ( s_axi_hp_3_wlast                  ),
  .s_axi_hp_3_wready                 ( s_axi_hp_3_wready                 ),
  .s_axi_hp_3_wstrb                  ( s_axi_hp_3_wstrb                  ),
  .s_axi_hp_3_wvalid                 ( s_axi_hp_3_wvalid                 )
);

//------------------------------------------------------------------------------
//  HP-INTERFACE INSTANCE
//------------------------------------------------------------------------------
cbb_qhp #( 
  // axi4 protocol parameter 
  .P_AXI_ADDR_WIDTH            ( AXI_HP_ADDR_WIDTH           ), // Decimal , the address width of axi4 
  .P_AXI_DATA_WIDTH            ( AXI_HP_DATA_WIDTH           ), // Decimal , the data width of axi4 
  .P_AXI_STRB_WIDTH            ( AXI_HP_STRB_WIDTH           ), // Decimal 
  .P_AXI_ID_WIDTH              ( AXI_HP_ID_WIDTH             ), // Decimal 
  .P_AXI_RESP_WIDTH            ( AXI_HP_RESP_WIDTH           ), // Decimal 
  .P_AXI_LEN_WIDTH             ( AXI_HP_BL_WIDTH             ), // Decimal 
  .P_AXI_SIZE_WIDTH            ( AXI_HP_BS_WIDTH             ), // Decimal 
  .P_AXI_BURST_WIDTH           ( AXI_HP_BT_WIDTH             ), // Decimal 
  .P_AXI_CACHE_WIDTH           ( AXI_HP_CT_WIDTH             ), // Decimal 
  .P_AXI_PROT_WIDTH            ( AXI_HP_PT_WIDTH             ), // Decimal 
  .P_AXI_LOCK_WIDTH            ( AXI_HP_LT_WIDTH             ), // Decimal 
  .P_AXI_USER_WIDTH            ( AXI_HP_USER_WIDTH           ), // Decimal 
  .P_AXI_QOS_WIDTH             ( AXI_HP_QOS_WIDTH            ), // Decimal 
  // User paramter 
  .P_HP00_RD_EN                ( P_HP00_RD_EN                ), // Decimal 
  .P_HP00_RD_CMD_AW            ( P_HP00_RD_CMD_AW            ), // Decimal 
  .P_HP00_RD_CMD_BW            ( P_HP00_RD_CMD_BW            ), // Decimal 
  .P_HP00_RD_FIFO_DW           ( P_HP00_RD_FIFO_DW           ), // Decimal 
  .P_HP00_RD_FIFO_DEPTH        ( P_HP00_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP00_RD_FIFO_THR          ( P_HP00_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP00_WR_EN                ( P_HP00_WR_EN                ), // Decimal 
  .P_HP00_WR_CMD_AW            ( P_HP00_WR_CMD_AW            ), // Decimal 
  .P_HP00_WR_CMD_BW            ( P_HP00_WR_CMD_BW            ), // Decimal 
  .P_HP00_WR_FIFO_DW           ( P_HP00_WR_FIFO_DW           ), // Decimal 
  .P_HP00_WR_FIFO_DEPTH        ( P_HP00_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP00_WR_FIFO_THR          ( P_HP00_WR_FIFO_THR          ), // Decimal 
  //
  .P_HP01_RD_EN                ( P_HP01_RD_EN                ), // Decimal 
  .P_HP01_RD_CMD_AW            ( P_HP01_RD_CMD_AW            ), // Decimal 
  .P_HP01_RD_CMD_BW            ( P_HP01_RD_CMD_BW            ), // Decimal 
  .P_HP01_RD_FIFO_DW           ( P_HP01_RD_FIFO_DW           ), // Decimal 
  .P_HP01_RD_FIFO_DEPTH        ( P_HP01_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP01_RD_FIFO_THR          ( P_HP01_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP01_WR_EN                ( P_HP01_WR_EN                ), // Decimal 
  .P_HP01_WR_CMD_AW            ( P_HP01_WR_CMD_AW            ), // Decimal 
  .P_HP01_WR_CMD_BW            ( P_HP01_WR_CMD_BW            ), // Decimal 
  .P_HP01_WR_FIFO_DW           ( P_HP01_WR_FIFO_DW           ), // Decimal 
  .P_HP01_WR_FIFO_DEPTH        ( P_HP01_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP01_WR_FIFO_THR          ( P_HP01_WR_FIFO_THR          ), // Decimal 
    //
  .P_HP02_RD_EN                ( P_HP02_RD_EN                ), // Decimal 
  .P_HP02_RD_CMD_AW            ( P_HP02_RD_CMD_AW            ), // Decimal 
  .P_HP02_RD_CMD_BW            ( P_HP02_RD_CMD_BW            ), // Decimal 
  .P_HP02_RD_FIFO_DW           ( P_HP02_RD_FIFO_DW           ), // Decimal 
  .P_HP02_RD_FIFO_DEPTH        ( P_HP02_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP02_RD_FIFO_THR          ( P_HP02_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP02_WR_EN                ( P_HP02_WR_EN                ), // Decimal 
  .P_HP02_WR_CMD_AW            ( P_HP02_WR_CMD_AW            ), // Decimal 
  .P_HP02_WR_CMD_BW            ( P_HP02_WR_CMD_BW            ), // Decimal 
  .P_HP02_WR_FIFO_DW           ( P_HP02_WR_FIFO_DW           ), // Decimal 
  .P_HP02_WR_FIFO_DEPTH        ( P_HP02_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP02_WR_FIFO_THR          ( P_HP02_WR_FIFO_THR          ), // Decimal 
  //
  .P_HP03_RD_EN                ( P_HP03_RD_EN                ), // Decimal 
  .P_HP03_RD_CMD_AW            ( P_HP03_RD_CMD_AW            ), // Decimal 
  .P_HP03_RD_CMD_BW            ( P_HP03_RD_CMD_BW            ), // Decimal 
  .P_HP03_RD_FIFO_DW           ( P_HP03_RD_FIFO_DW           ), // Decimal 
  .P_HP03_RD_FIFO_DEPTH        ( P_HP03_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP03_RD_FIFO_THR          ( P_HP03_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP03_WR_EN                ( P_HP03_WR_EN                ), // Decimal 
  .P_HP03_WR_CMD_AW            ( P_HP03_WR_CMD_AW            ), // Decimal 
  .P_HP03_WR_CMD_BW            ( P_HP03_WR_CMD_BW            ), // Decimal 
  .P_HP03_WR_FIFO_DW           ( P_HP03_WR_FIFO_DW           ), // Decimal 
  .P_HP03_WR_FIFO_DEPTH        ( P_HP03_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP03_WR_FIFO_THR          ( P_HP03_WR_FIFO_THR          ), // Decimal 
  //
  .P_HP04_RD_EN                ( P_HP04_RD_EN                ), // Decimal 
  .P_HP04_RD_CMD_AW            ( P_HP04_RD_CMD_AW            ), // Decimal 
  .P_HP04_RD_CMD_BW            ( P_HP04_RD_CMD_BW            ), // Decimal 
  .P_HP04_RD_FIFO_DW           ( P_HP04_RD_FIFO_DW           ), // Decimal 
  .P_HP04_RD_FIFO_DEPTH        ( P_HP04_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP04_RD_FIFO_THR          ( P_HP04_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP04_WR_EN                ( P_HP04_WR_EN                ), // Decimal 
  .P_HP04_WR_CMD_AW            ( P_HP04_WR_CMD_AW            ), // Decimal 
  .P_HP04_WR_CMD_BW            ( P_HP04_WR_CMD_BW            ), // Decimal 
  .P_HP04_WR_FIFO_DW           ( P_HP04_WR_FIFO_DW           ), // Decimal 
  .P_HP04_WR_FIFO_DEPTH        ( P_HP04_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP04_WR_FIFO_THR          ( P_HP04_WR_FIFO_THR          ), // Decimal 
  //
  .P_HP05_RD_EN                ( P_HP05_RD_EN                ), // Decimal 
  .P_HP05_RD_CMD_AW            ( P_HP05_RD_CMD_AW            ), // Decimal 
  .P_HP05_RD_CMD_BW            ( P_HP05_RD_CMD_BW            ), // Decimal 
  .P_HP05_RD_FIFO_DW           ( P_HP05_RD_FIFO_DW           ), // Decimal 
  .P_HP05_RD_FIFO_DEPTH        ( P_HP05_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP05_RD_FIFO_THR          ( P_HP05_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP05_WR_EN                ( P_HP05_WR_EN                ), // Decimal 
  .P_HP05_WR_CMD_AW            ( P_HP05_WR_CMD_AW            ), // Decimal 
  .P_HP05_WR_CMD_BW            ( P_HP05_WR_CMD_BW            ), // Decimal 
  .P_HP05_WR_FIFO_DW           ( P_HP05_WR_FIFO_DW           ), // Decimal 
  .P_HP05_WR_FIFO_DEPTH        ( P_HP05_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP05_WR_FIFO_THR          ( P_HP05_WR_FIFO_THR          ), // Decimal 
    //
  .P_HP06_RD_EN                ( P_HP06_RD_EN                ), // Decimal 
  .P_HP06_RD_CMD_AW            ( P_HP06_RD_CMD_AW            ), // Decimal 
  .P_HP06_RD_CMD_BW            ( P_HP06_RD_CMD_BW            ), // Decimal 
  .P_HP06_RD_FIFO_DW           ( P_HP06_RD_FIFO_DW           ), // Decimal 
  .P_HP06_RD_FIFO_DEPTH        ( P_HP06_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP06_RD_FIFO_THR          ( P_HP06_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP06_WR_EN                ( P_HP06_WR_EN                ), // Decimal 
  .P_HP06_WR_CMD_AW            ( P_HP06_WR_CMD_AW            ), // Decimal 
  .P_HP06_WR_CMD_BW            ( P_HP06_WR_CMD_BW            ), // Decimal 
  .P_HP06_WR_FIFO_DW           ( P_HP06_WR_FIFO_DW           ), // Decimal 
  .P_HP06_WR_FIFO_DEPTH        ( P_HP06_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP06_WR_FIFO_THR          ( P_HP06_WR_FIFO_THR          ), // Decimal 
  //
  .P_HP07_RD_EN                ( P_HP07_RD_EN                ), // Decimal 
  .P_HP07_RD_CMD_AW            ( P_HP07_RD_CMD_AW            ), // Decimal 
  .P_HP07_RD_CMD_BW            ( P_HP07_RD_CMD_BW            ), // Decimal 
  .P_HP07_RD_FIFO_DW           ( P_HP07_RD_FIFO_DW           ), // Decimal 
  .P_HP07_RD_FIFO_DEPTH        ( P_HP07_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP07_RD_FIFO_THR          ( P_HP07_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP07_WR_EN                ( P_HP07_WR_EN                ), // Decimal 
  .P_HP07_WR_CMD_AW            ( P_HP07_WR_CMD_AW            ), // Decimal 
  .P_HP07_WR_CMD_BW            ( P_HP07_WR_CMD_BW            ), // Decimal 
  .P_HP07_WR_FIFO_DW           ( P_HP07_WR_FIFO_DW           ), // Decimal 
  .P_HP07_WR_FIFO_DEPTH        ( P_HP07_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP07_WR_FIFO_THR          ( P_HP07_WR_FIFO_THR          ), // Decimal 
  //
  .P_HP08_RD_EN                ( P_HP08_RD_EN                ), // Decimal 
  .P_HP08_RD_CMD_AW            ( P_HP08_RD_CMD_AW            ), // Decimal 
  .P_HP08_RD_CMD_BW            ( P_HP08_RD_CMD_BW            ), // Decimal 
  .P_HP08_RD_FIFO_DW           ( P_HP08_RD_FIFO_DW           ), // Decimal 
  .P_HP08_RD_FIFO_DEPTH        ( P_HP08_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP08_RD_FIFO_THR          ( P_HP08_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP08_WR_EN                ( P_HP08_WR_EN                ), // Decimal 
  .P_HP08_WR_CMD_AW            ( P_HP08_WR_CMD_AW            ), // Decimal 
  .P_HP08_WR_CMD_BW            ( P_HP08_WR_CMD_BW            ), // Decimal 
  .P_HP08_WR_FIFO_DW           ( P_HP08_WR_FIFO_DW           ), // Decimal 
  .P_HP08_WR_FIFO_DEPTH        ( P_HP08_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP08_WR_FIFO_THR          ( P_HP08_WR_FIFO_THR          ), // Decimal 
  //
  .P_HP09_RD_EN                ( P_HP09_RD_EN                ), // Decimal 
  .P_HP09_RD_CMD_AW            ( P_HP09_RD_CMD_AW            ), // Decimal 
  .P_HP09_RD_CMD_BW            ( P_HP09_RD_CMD_BW            ), // Decimal 
  .P_HP09_RD_FIFO_DW           ( P_HP09_RD_FIFO_DW           ), // Decimal 
  .P_HP09_RD_FIFO_DEPTH        ( P_HP09_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP09_RD_FIFO_THR          ( P_HP09_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP09_WR_EN                ( P_HP09_WR_EN                ), // Decimal 
  .P_HP09_WR_CMD_AW            ( P_HP09_WR_CMD_AW            ), // Decimal 
  .P_HP09_WR_CMD_BW            ( P_HP09_WR_CMD_BW            ), // Decimal 
  .P_HP09_WR_FIFO_DW           ( P_HP09_WR_FIFO_DW           ), // Decimal 
  .P_HP09_WR_FIFO_DEPTH        ( P_HP09_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP09_WR_FIFO_THR          ( P_HP09_WR_FIFO_THR          ), // Decimal 
    //
  .P_HP10_RD_EN                ( P_HP10_RD_EN                ), // Decimal 
  .P_HP10_RD_CMD_AW            ( P_HP10_RD_CMD_AW            ), // Decimal 
  .P_HP10_RD_CMD_BW            ( P_HP10_RD_CMD_BW            ), // Decimal 
  .P_HP10_RD_FIFO_DW           ( P_HP10_RD_FIFO_DW           ), // Decimal 
  .P_HP10_RD_FIFO_DEPTH        ( P_HP10_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP10_RD_FIFO_THR          ( P_HP10_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP10_WR_EN                ( P_HP10_WR_EN                ), // Decimal 
  .P_HP10_WR_CMD_AW            ( P_HP10_WR_CMD_AW            ), // Decimal 
  .P_HP10_WR_CMD_BW            ( P_HP10_WR_CMD_BW            ), // Decimal 
  .P_HP10_WR_FIFO_DW           ( P_HP10_WR_FIFO_DW           ), // Decimal 
  .P_HP10_WR_FIFO_DEPTH        ( P_HP10_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP10_WR_FIFO_THR          ( P_HP10_WR_FIFO_THR          ), // Decimal 
  //
  .P_HP11_RD_EN                ( P_HP11_RD_EN                ), // Decimal 
  .P_HP11_RD_CMD_AW            ( P_HP11_RD_CMD_AW            ), // Decimal 
  .P_HP11_RD_CMD_BW            ( P_HP11_RD_CMD_BW            ), // Decimal 
  .P_HP11_RD_FIFO_DW           ( P_HP11_RD_FIFO_DW           ), // Decimal 
  .P_HP11_RD_FIFO_DEPTH        ( P_HP11_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP11_RD_FIFO_THR          ( P_HP11_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP11_WR_EN                ( P_HP11_WR_EN                ), // Decimal 
  .P_HP11_WR_CMD_AW            ( P_HP11_WR_CMD_AW            ), // Decimal 
  .P_HP11_WR_CMD_BW            ( P_HP11_WR_CMD_BW            ), // Decimal 
  .P_HP11_WR_FIFO_DW           ( P_HP11_WR_FIFO_DW           ), // Decimal 
  .P_HP11_WR_FIFO_DEPTH        ( P_HP11_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP11_WR_FIFO_THR          ( P_HP11_WR_FIFO_THR          ), // Decimal 
  //
  .P_HP12_RD_EN                ( P_HP12_RD_EN                ), // Decimal 
  .P_HP12_RD_CMD_AW            ( P_HP12_RD_CMD_AW            ), // Decimal 
  .P_HP12_RD_CMD_BW            ( P_HP12_RD_CMD_BW            ), // Decimal 
  .P_HP12_RD_FIFO_DW           ( P_HP12_RD_FIFO_DW           ), // Decimal 
  .P_HP12_RD_FIFO_DEPTH        ( P_HP12_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP12_RD_FIFO_THR          ( P_HP12_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP12_WR_EN                ( P_HP12_WR_EN                ), // Decimal 
  .P_HP12_WR_CMD_AW            ( P_HP12_WR_CMD_AW            ), // Decimal 
  .P_HP12_WR_CMD_BW            ( P_HP12_WR_CMD_BW            ), // Decimal 
  .P_HP12_WR_FIFO_DW           ( P_HP12_WR_FIFO_DW           ), // Decimal 
  .P_HP12_WR_FIFO_DEPTH        ( P_HP12_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP12_WR_FIFO_THR          ( P_HP12_WR_FIFO_THR          ), // Decimal 
  //
  .P_HP13_RD_EN                ( P_HP13_RD_EN                ), // Decimal 
  .P_HP13_RD_CMD_AW            ( P_HP13_RD_CMD_AW            ), // Decimal 
  .P_HP13_RD_CMD_BW            ( P_HP13_RD_CMD_BW            ), // Decimal 
  .P_HP13_RD_FIFO_DW           ( P_HP13_RD_FIFO_DW           ), // Decimal 
  .P_HP13_RD_FIFO_DEPTH        ( P_HP13_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP13_RD_FIFO_THR          ( P_HP13_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP13_WR_EN                ( P_HP13_WR_EN                ), // Decimal 
  .P_HP13_WR_CMD_AW            ( P_HP13_WR_CMD_AW            ), // Decimal 
  .P_HP13_WR_CMD_BW            ( P_HP13_WR_CMD_BW            ), // Decimal 
  .P_HP13_WR_FIFO_DW           ( P_HP13_WR_FIFO_DW           ), // Decimal 
  .P_HP13_WR_FIFO_DEPTH        ( P_HP13_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP13_WR_FIFO_THR          ( P_HP13_WR_FIFO_THR          ), // Decimal 
    //
  .P_HP14_RD_EN                ( P_HP14_RD_EN                ), // Decimal 
  .P_HP14_RD_CMD_AW            ( P_HP14_RD_CMD_AW            ), // Decimal 
  .P_HP14_RD_CMD_BW            ( P_HP14_RD_CMD_BW            ), // Decimal 
  .P_HP14_RD_FIFO_DW           ( P_HP14_RD_FIFO_DW           ), // Decimal 
  .P_HP14_RD_FIFO_DEPTH        ( P_HP14_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP14_RD_FIFO_THR          ( P_HP14_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP14_WR_EN                ( P_HP14_WR_EN                ), // Decimal 
  .P_HP14_WR_CMD_AW            ( P_HP14_WR_CMD_AW            ), // Decimal 
  .P_HP14_WR_CMD_BW            ( P_HP14_WR_CMD_BW            ), // Decimal 
  .P_HP14_WR_FIFO_DW           ( P_HP14_WR_FIFO_DW           ), // Decimal 
  .P_HP14_WR_FIFO_DEPTH        ( P_HP14_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP14_WR_FIFO_THR          ( P_HP14_WR_FIFO_THR          ), // Decimal 
  //
  .P_HP15_RD_EN                ( P_HP15_RD_EN                ), // Decimal 
  .P_HP15_RD_CMD_AW            ( P_HP15_RD_CMD_AW            ), // Decimal 
  .P_HP15_RD_CMD_BW            ( P_HP15_RD_CMD_BW            ), // Decimal 
  .P_HP15_RD_FIFO_DW           ( P_HP15_RD_FIFO_DW           ), // Decimal 
  .P_HP15_RD_FIFO_DEPTH        ( P_HP15_RD_FIFO_DEPTH        ), // Decimal 
  .P_HP15_RD_FIFO_THR          ( P_HP15_RD_FIFO_THR          ), // Decimal 
  //
  .P_HP15_WR_EN                ( P_HP15_WR_EN                ), // Decimal 
  .P_HP15_WR_CMD_AW            ( P_HP15_WR_CMD_AW            ), // Decimal 
  .P_HP15_WR_CMD_BW            ( P_HP15_WR_CMD_BW            ), // Decimal 
  .P_HP15_WR_FIFO_DW           ( P_HP15_WR_FIFO_DW           ), // Decimal 
  .P_HP15_WR_FIFO_DEPTH        ( P_HP15_WR_FIFO_DEPTH        ), // Decimal 
  .P_HP15_WR_FIFO_THR          ( P_HP15_WR_FIFO_THR          ), // Decimal 
  //
  .P_DFX_DW                    ( P_DFX_DW                    )  // Decimal 
) u2_cbb_qhp (
  .axi_hp0_clk                 ( axi_hp_clk                  ), // 1-bit input 
  .axi_hp0_araddr              ( s_axi_hp_0_araddr           ), // AXI_HP_ADDR_WIDTH-bit output     
  .axi_hp0_arburst             ( s_axi_hp_0_arburst          ), // AXI_HP_BURST_WIDTH-bit output     
  .axi_hp0_arcache             ( s_axi_hp_0_arcache          ), // AXI_HP_CACHE_WIDTH-bit output     
  .axi_hp0_arid                ( s_axi_hp_0_arid             ), // AXI_HP_ID_WIDTH-bit output     
  .axi_hp0_arlen               ( s_axi_hp_0_arlen            ), // AXI_HP_LEN_WIDTH-bit output     
  .axi_hp0_arlock              ( s_axi_hp_0_arlock           ), // AXI_HP_LOCK_WIDTH-bit output     
  .axi_hp0_arprot              ( s_axi_hp_0_arprot           ), // AXI_HP_PROT_WIDTH-bit output     
  .axi_hp0_arqos               ( s_axi_hp_0_arqos            ), // AXI_HP_QOS_WIDTH-bit output     
  .axi_hp0_arready             ( s_axi_hp_0_arready          ), // 1-bit input      
  .axi_hp0_arsize              ( s_axi_hp_0_arsize           ), // AXI_HP_SIZE_WIDTH-bit output     
  .axi_hp0_aruser              (                             ), // AXI_HP_USER_WIDTH-bit output      
  .axi_hp0_arvalid             ( s_axi_hp_0_arvalid          ), // 1-bit output     
  .axi_hp0_awaddr              ( s_axi_hp_0_awaddr           ), // AXI_HP_ADDR_WIDTH-bit output     
  .axi_hp0_awburst             ( s_axi_hp_0_awburst          ), // AXI_HP_BURST_WIDTH-bit output     
  .axi_hp0_awcache             ( s_axi_hp_0_awcache          ), // AXI_HP_CACHE_WIDTH-bit output     
  .axi_hp0_awid                ( s_axi_hp_0_awid             ), // AXI_HP_ID_WIDTH-bit output     
  .axi_hp0_awlen               ( s_axi_hp_0_awlen            ), // AXI_HP_LEN_WIDTH-bit output     
  .axi_hp0_awlock              ( s_axi_hp_0_awlock           ), // AXI_HP_LOCK_WIDTH-bit output     
  .axi_hp0_awprot              ( s_axi_hp_0_awprot           ), // AXI_HP_PROT_WIDTH-bit output     
  .axi_hp0_awqos               ( s_axi_hp_0_awqos            ), // AXI_HP_QOS_WIDTH-bit output     
  .axi_hp0_awready             ( s_axi_hp_0_awready          ), // 1-bit input      
  .axi_hp0_awsize              ( s_axi_hp_0_awsize           ), // AXI_HP_SIZE_WIDTH-bit output     
  .axi_hp0_awuser              (                             ), // AXI_HP_USER_WIDTH-bit output      
  .axi_hp0_awvalid             ( s_axi_hp_0_awvalid          ), // 1-bit output     
  .axi_hp0_bid                 ( s_axi_hp_0_bid              ), // AXI_HP_ID_WIDTH-bit input      
  .axi_hp0_bready              ( s_axi_hp_0_bready           ), // 1-bit output     
  .axi_hp0_bresp               ( s_axi_hp_0_bresp            ), // AXI_HP_RESP_WIDTH-bit input      
  .axi_hp0_bvalid              ( s_axi_hp_0_bvalid           ), // 1-bit input      
  .axi_hp0_rdata               ( s_axi_hp_0_rdata            ), // AXI_HP_DATA_WIDTH-bit input      
  .axi_hp0_rid                 ( s_axi_hp_0_rid              ), // AXI_HP_ID_WIDTH-bit input      
  .axi_hp0_rlast               ( s_axi_hp_0_rlast            ), // 1-bit input      
  .axi_hp0_rready              ( s_axi_hp_0_rready           ), // 1-bit output     
  .axi_hp0_rresp               ( s_axi_hp_0_rresp            ), // AXI_HP_RESP_WIDTH-bit input      
  .axi_hp0_rvalid              ( s_axi_hp_0_rvalid           ), // 1-bit input      
  .axi_hp0_wdata               ( s_axi_hp_0_wdata            ), // AXI_HP_DATA_WIDTH-bit output     
  .axi_hp0_wlast               ( s_axi_hp_0_wlast            ), // 1-bit output     
  .axi_hp0_wready              ( s_axi_hp_0_wready           ), // 1-bit input      
  .axi_hp0_wstrb               ( s_axi_hp_0_wstrb            ), // AXI_HP_STRB_WIDTH-bit output     
  .axi_hp0_wvalid              ( s_axi_hp_0_wvalid           ), // 1-bit output     
  .axi_hp0_wid                 ( s_axi_hp_0_wid              ), // AXI_HP_ID_WIDTH-bit output     
  //
  .axi_hp1_clk                 ( axi_hp_clk                  ), // 1-bit input 
  .axi_hp1_araddr              ( s_axi_hp_1_araddr           ), // AXI_HP_ADDR_WIDTH-bit output    
  .axi_hp1_arburst             ( s_axi_hp_1_arburst          ), // AXI_HP_BURST_WIDTH-bit output   
  .axi_hp1_arcache             ( s_axi_hp_1_arcache          ), // AXI_HP_CACHE_WIDTH-bit output   
  .axi_hp1_arid                ( s_axi_hp_1_arid             ), // AXI_HP_ID_WIDTH-bit output     
  .axi_hp1_arlen               ( s_axi_hp_1_arlen            ), // AXI_HP_LEN_WIDTH-bit output     
  .axi_hp1_arlock              ( s_axi_hp_1_arlock           ), // AXI_HP_LOCK_WIDTH-bit output    
  .axi_hp1_arprot              ( s_axi_hp_1_arprot           ), // AXI_HP_PROT_WIDTH-bit output    
  .axi_hp1_arqos               ( s_axi_hp_1_arqos            ), // AXI_HP_QOS_WIDTH-bit output     
  .axi_hp1_arready             ( s_axi_hp_1_arready          ), // 1-bit input      
  .axi_hp1_arsize              ( s_axi_hp_1_arsize           ), // AXI_HP_SIZE_WIDTH-bit output    
  .axi_hp1_aruser              (                             ), // AXI_HP_USER_WIDTH-bit output    
  .axi_hp1_arvalid             ( s_axi_hp_1_arvalid          ), // 1-bit output     
  .axi_hp1_awaddr              ( s_axi_hp_1_awaddr           ), // AXI_HP_ADDR_WIDTH-bit output    
  .axi_hp1_awburst             ( s_axi_hp_1_awburst          ), // AXI_HP_BURST_WIDTH-bit output   
  .axi_hp1_awcache             ( s_axi_hp_1_awcache          ), // AXI_HP_CACHE_WIDTH-bit output   
  .axi_hp1_awid                ( s_axi_hp_1_awid             ), // AXI_HP_ID_WIDTH-bit output     
  .axi_hp1_awlen               ( s_axi_hp_1_awlen            ), // AXI_HP_LEN_WIDTH-bit output     
  .axi_hp1_awlock              ( s_axi_hp_1_awlock           ), // AXI_HP_LOCK_WIDTH-bit output    
  .axi_hp1_awprot              ( s_axi_hp_1_awprot           ), // AXI_HP_PROT_WIDTH-bit output    
  .axi_hp1_awqos               ( s_axi_hp_1_awqos            ), // AXI_HP_QOS_WIDTH-bit output     
  .axi_hp1_awready             ( s_axi_hp_1_awready          ), // 1-bit input      
  .axi_hp1_awsize              ( s_axi_hp_1_awsize           ), // AXI_HP_SIZE_WIDTH-bit output    
  .axi_hp1_awuser              (                             ), // AXI_HP_USER_WIDTH-bit output    
  .axi_hp1_awvalid             ( s_axi_hp_1_awvalid          ), // 1-bit output     
  .axi_hp1_bid                 ( s_axi_hp_1_bid              ), // AXI_HP_ID_WIDTH-bit input      
  .axi_hp1_bready              ( s_axi_hp_1_bready           ), // 1-bit output     
  .axi_hp1_bresp               ( s_axi_hp_1_bresp            ), // AXI_HP_RESP_WIDTH-bit input     
  .axi_hp1_bvalid              ( s_axi_hp_1_bvalid           ), // 1-bit input      
  .axi_hp1_rdata               ( s_axi_hp_1_rdata            ), // AXI_HP_DATA_WIDTH-bit input     
  .axi_hp1_rid                 ( s_axi_hp_1_rid              ), // AXI_HP_ID_WIDTH-bit input      
  .axi_hp1_rlast               ( s_axi_hp_1_rlast            ), // 1-bit input      
  .axi_hp1_rready              ( s_axi_hp_1_rready           ), // 1-bit output     
  .axi_hp1_rresp               ( s_axi_hp_1_rresp            ), // AXI_HP_RESP_WIDTH-bit input     
  .axi_hp1_rvalid              ( s_axi_hp_1_rvalid           ), // 1-bit input      
  .axi_hp1_wdata               ( s_axi_hp_1_wdata            ), // AXI_HP_DATA_WIDTH-bit output    
  .axi_hp1_wlast               ( s_axi_hp_1_wlast            ), // 1-bit output     
  .axi_hp1_wready              ( s_axi_hp_1_wready           ), // 1-bit input      
  .axi_hp1_wstrb               ( s_axi_hp_1_wstrb            ), // AXI_HP_STRB_WIDTH-bit output    
  .axi_hp1_wvalid              ( s_axi_hp_1_wvalid           ), // 1-bit output     
  .axi_hp1_wid                 ( s_axi_hp_1_wid              ), // AXI_HP_ID_WIDTH-bit output     
  //
  .axi_hp2_clk                 ( axi_hp_clk                  ), // 1-bit input 
  .axi_hp2_araddr              ( s_axi_hp_2_araddr           ), // AXI_HP_ADDR_WIDTH-bit output   
  .axi_hp2_arburst             ( s_axi_hp_2_arburst          ), // AXI_HP_BURST_WIDTH-bit output  
  .axi_hp2_arcache             ( s_axi_hp_2_arcache          ), // AXI_HP_CACHE_WIDTH-bit output  
  .axi_hp2_arid                ( s_axi_hp_2_arid             ), // AXI_HP_ID_WIDTH-bit output     
  .axi_hp2_arlen               ( s_axi_hp_2_arlen            ), // AXI_HP_LEN_WIDTH-bit output    
  .axi_hp2_arlock              ( s_axi_hp_2_arlock           ), // AXI_HP_LOCK_WIDTH-bit output   
  .axi_hp2_arprot              ( s_axi_hp_2_arprot           ), // AXI_HP_PROT_WIDTH-bit output   
  .axi_hp2_arqos               ( s_axi_hp_2_arqos            ), // AXI_HP_QOS_WIDTH-bit output    
  .axi_hp2_arready             ( s_axi_hp_2_arready          ), // 1-bit input      
  .axi_hp2_arsize              ( s_axi_hp_2_arsize           ), // AXI_HP_SIZE_WIDTH-bit output   
  .axi_hp2_aruser              (                             ), // AXI_HP_USER_WIDTH-bit output   
  .axi_hp2_arvalid             ( s_axi_hp_2_arvalid          ), // 1-bit output     
  .axi_hp2_awaddr              ( s_axi_hp_2_awaddr           ), // AXI_HP_ADDR_WIDTH-bit output   
  .axi_hp2_awburst             ( s_axi_hp_2_awburst          ), // AXI_HP_BURST_WIDTH-bit output  
  .axi_hp2_awcache             ( s_axi_hp_2_awcache          ), // AXI_HP_CACHE_WIDTH-bit output  
  .axi_hp2_awid                ( s_axi_hp_2_awid             ), // AXI_HP_ID_WIDTH-bit output     
  .axi_hp2_awlen               ( s_axi_hp_2_awlen            ), // AXI_HP_LEN_WIDTH-bit output    
  .axi_hp2_awlock              ( s_axi_hp_2_awlock           ), // AXI_HP_LOCK_WIDTH-bit output   
  .axi_hp2_awprot              ( s_axi_hp_2_awprot           ), // AXI_HP_PROT_WIDTH-bit output   
  .axi_hp2_awqos               ( s_axi_hp_2_awqos            ), // AXI_HP_QOS_WIDTH-bit output    
  .axi_hp2_awready             ( s_axi_hp_2_awready          ), // 1-bit input      
  .axi_hp2_awsize              ( s_axi_hp_2_awsize           ), // AXI_HP_SIZE_WIDTH-bit output   
  .axi_hp2_awuser              (                             ), // AXI_HP_USER_WIDTH-bit output   
  .axi_hp2_awvalid             ( s_axi_hp_2_awvalid          ), // 1-bit output     
  .axi_hp2_bid                 ( s_axi_hp_2_bid              ), // AXI_HP_ID_WIDTH-bit input      
  .axi_hp2_bready              ( s_axi_hp_2_bready           ), // 1-bit output     
  .axi_hp2_bresp               ( s_axi_hp_2_bresp            ), // AXI_HP_RESP_WIDTH-bit input    
  .axi_hp2_bvalid              ( s_axi_hp_2_bvalid           ), // 1-bit input      
  .axi_hp2_rdata               ( s_axi_hp_2_rdata            ), // AXI_HP_DATA_WIDTH-bit input    
  .axi_hp2_rid                 ( s_axi_hp_2_rid              ), // AXI_HP_ID_WIDTH-bit input      
  .axi_hp2_rlast               ( s_axi_hp_2_rlast            ), // 1-bit input      
  .axi_hp2_rready              ( s_axi_hp_2_rready           ), // 1-bit output     
  .axi_hp2_rresp               ( s_axi_hp_2_rresp            ), // AXI_HP_RESP_WIDTH-bit input    
  .axi_hp2_rvalid              ( s_axi_hp_2_rvalid           ), // 1-bit input      
  .axi_hp2_wdata               ( s_axi_hp_2_wdata            ), // AXI_HP_DATA_WIDTH-bit output   
  .axi_hp2_wlast               ( s_axi_hp_2_wlast            ), // 1-bit output     
  .axi_hp2_wready              ( s_axi_hp_2_wready           ), // 1-bit input      
  .axi_hp2_wstrb               ( s_axi_hp_2_wstrb            ), // AXI_HP_STRB_WIDTH-bit output   
  .axi_hp2_wvalid              ( s_axi_hp_2_wvalid           ), // 1-bit output     
  .axi_hp2_wid                 ( s_axi_hp_2_wid              ), // AXI_HP_ID_WIDTH-bit output     
  //
  .axi_hp3_clk                 ( axi_hp_clk                  ), // 1-bit input 
  .axi_hp3_araddr              ( s_axi_hp_3_araddr           ), // AXI_HP_ADDR_WIDTH-bit output   
  .axi_hp3_arburst             ( s_axi_hp_3_arburst          ), // AXI_HP_BURST_WIDTH-bit output  
  .axi_hp3_arcache             ( s_axi_hp_3_arcache          ), // AXI_HP_CACHE_WIDTH-bit output  
  .axi_hp3_arid                ( s_axi_hp_3_arid             ), // AXI_HP_ID_WIDTH-bit output     
  .axi_hp3_arlen               ( s_axi_hp_3_arlen            ), // AXI_HP_LEN_WIDTH-bit output    
  .axi_hp3_arlock              ( s_axi_hp_3_arlock           ), // AXI_HP_LOCK_WIDTH-bit output   
  .axi_hp3_arprot              ( s_axi_hp_3_arprot           ), // AXI_HP_PROT_WIDTH-bit output   
  .axi_hp3_arqos               ( s_axi_hp_3_arqos            ), // AXI_HP_QOS_WIDTH-bit output    
  .axi_hp3_arready             ( s_axi_hp_3_arready          ), // 1-bit input      
  .axi_hp3_arsize              ( s_axi_hp_3_arsize           ), // AXI_HP_SIZE_WIDTH-bit output   
  .axi_hp3_aruser              (                             ), // AXI_HP_USER_WIDTH-bit output   
  .axi_hp3_arvalid             ( s_axi_hp_3_arvalid          ), // 1-bit output     
  .axi_hp3_awaddr              ( s_axi_hp_3_awaddr           ), // AXI_HP_ADDR_WIDTH-bit output   
  .axi_hp3_awburst             ( s_axi_hp_3_awburst          ), // AXI_HP_BURST_WIDTH-bit output  
  .axi_hp3_awcache             ( s_axi_hp_3_awcache          ), // AXI_HP_CACHE_WIDTH-bit output  
  .axi_hp3_awid                ( s_axi_hp_3_awid             ), // AXI_HP_ID_WIDTH-bit output     
  .axi_hp3_awlen               ( s_axi_hp_3_awlen            ), // AXI_HP_LEN_WIDTH-bit output    
  .axi_hp3_awlock              ( s_axi_hp_3_awlock           ), // AXI_HP_LOCK_WIDTH-bit output   
  .axi_hp3_awprot              ( s_axi_hp_3_awprot           ), // AXI_HP_PROT_WIDTH-bit output   
  .axi_hp3_awqos               ( s_axi_hp_3_awqos            ), // AXI_HP_QOS_WIDTH-bit output    
  .axi_hp3_awready             ( s_axi_hp_3_awready          ), // 1-bit input      
  .axi_hp3_awsize              ( s_axi_hp_3_awsize           ), // AXI_HP_SIZE_WIDTH-bit output   
  .axi_hp3_awuser              (                             ), // AXI_HP_USER_WIDTH-bit output   
  .axi_hp3_awvalid             ( s_axi_hp_3_awvalid          ), // 1-bit output     
  .axi_hp3_bid                 ( s_axi_hp_3_bid              ), // AXI_HP_ID_WIDTH-bit input      
  .axi_hp3_bready              ( s_axi_hp_3_bready           ), // 1-bit output     
  .axi_hp3_bresp               ( s_axi_hp_3_bresp            ), // AXI_HP_RESP_WIDTH-bit input    
  .axi_hp3_bvalid              ( s_axi_hp_3_bvalid           ), // 1-bit input      
  .axi_hp3_rdata               ( s_axi_hp_3_rdata            ), // AXI_HP_DATA_WIDTH-bit input    
  .axi_hp3_rid                 ( s_axi_hp_3_rid              ), // AXI_HP_ID_WIDTH-bit input      
  .axi_hp3_rlast               ( s_axi_hp_3_rlast            ), // 1-bit input      
  .axi_hp3_rready              ( s_axi_hp_3_rready           ), // 1-bit output     
  .axi_hp3_rresp               ( s_axi_hp_3_rresp            ), // AXI_HP_RESP_WIDTH-bit input    
  .axi_hp3_rvalid              ( s_axi_hp_3_rvalid           ), // 1-bit input      
  .axi_hp3_wdata               ( s_axi_hp_3_wdata            ), // AXI_HP_DATA_WIDTH-bit output   
  .axi_hp3_wlast               ( s_axi_hp_3_wlast            ), // 1-bit output     
  .axi_hp3_wready              ( s_axi_hp_3_wready           ), // 1-bit input      
  .axi_hp3_wstrb               ( s_axi_hp_3_wstrb            ), // AXI_HP_STRB_WIDTH-bit output   
  .axi_hp3_wvalid              ( s_axi_hp_3_wvalid           ), // 1-bit output     
  .axi_hp3_wid                 ( s_axi_hp_3_wid              ), // AXI_HP_ID_WIDTH-bit output     
  // 
  .i_hp00_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp00_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp00_rd_cmd_rdy           ( w_hp00_rd_cmd_rdy           ), // 1-bit output 
  .i_hp00_rd_cmd_vld           ( w_hp00_rd_cmd_vld           ), // 1-bit input 
  .i_hp00_rd_cmd_addr          ( w_hp00_rd_cmd_addr          ), // P_HP00_RD_CMD_AW-bit input 
  .i_hp00_rd_cmd_byte          ( w_hp00_rd_cmd_byte          ), // P_HP00_RD_CMD_BW-bit input 
  .o_hp00_rd_data_rdy          ( w_hp00_rd_data_rdy          ), // 1-bit output 
  .i_hp00_rd_data_en           ( w_hp00_rd_data_en           ), // 1-bit input  
  .o_hp00_rd_data_vld          ( w_hp00_rd_data_vld          ), // 1-bit output 
  .o_hp00_rd_data              ( w_hp00_rd_data              ), // P_HP00_RD_FIFO_DW-bit output  
  //
  .i_hp00_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp00_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp00_wr_cmd_rdy           ( w_hp00_wr_cmd_rdy           ), // 1-bit output 
  .i_hp00_wr_cmd_vld           ( w_hp00_wr_cmd_vld           ), // 1-bit input 
  .i_hp00_wr_cmd_addr          ( w_hp00_wr_cmd_addr          ), // P_HP00_WR_CMD_AW-bit input 
  .i_hp00_wr_cmd_byte          ( w_hp00_wr_cmd_byte          ), // P_HP00_WR_CMD_BW-bit input 
  .o_hp00_wr_data_rdy          ( w_hp00_wr_data_rdy          ), // 1-bit output 
  .i_hp00_wr_data_vld          ( w_hp00_wr_data_vld          ), // 1-bit input 
  .i_hp00_wr_data              ( w_hp00_wr_data              ), // P_HP00_WR_FIFO_DW-bit input 
  // 
  .i_hp01_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp01_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp01_rd_cmd_rdy           ( w_hp01_rd_cmd_rdy           ), // 1-bit output 
  .i_hp01_rd_cmd_vld           ( w_hp01_rd_cmd_vld           ), // 1-bit input 
  .i_hp01_rd_cmd_addr          ( w_hp01_rd_cmd_addr          ), // P_HP01_RD_CMD_AW-bit input 
  .i_hp01_rd_cmd_byte          ( w_hp01_rd_cmd_byte          ), // P_HP01_RD_CMD_BW-bit input 
  .o_hp01_rd_data_rdy          ( w_hp01_rd_data_rdy          ), // 1-bit output 
  .i_hp01_rd_data_en           ( w_hp01_rd_data_en           ), // 1-bit input  
  .o_hp01_rd_data_vld          ( w_hp01_rd_data_vld          ), // 1-bit output 
  .o_hp01_rd_data              ( w_hp01_rd_data              ), // P_HP01_RD_FIFO_DW-bit output  
  //
  .i_hp01_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp01_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp01_wr_cmd_rdy           ( w_hp01_wr_cmd_rdy           ), // 1-bit output 
  .i_hp01_wr_cmd_vld           ( w_hp01_wr_cmd_vld           ), // 1-bit input 
  .i_hp01_wr_cmd_addr          ( w_hp01_wr_cmd_addr          ), // P_HP01_WR_CMD_AW-bit input 
  .i_hp01_wr_cmd_byte          ( w_hp01_wr_cmd_byte          ), // P_HP01_WR_CMD_BW-bit input 
  .o_hp01_wr_data_rdy          ( w_hp01_wr_data_rdy          ), // 1-bit output 
  .i_hp01_wr_data_vld          ( w_hp01_wr_data_vld          ), // 1-bit input 
  .i_hp01_wr_data              ( w_hp01_wr_data              ), // P_HP01_WR_FIFO_DW-bit input 
  // 
  .i_hp02_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp02_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp02_rd_cmd_rdy           ( w_hp02_rd_cmd_rdy           ), // 1-bit output 
  .i_hp02_rd_cmd_vld           ( w_hp02_rd_cmd_vld           ), // 1-bit input 
  .i_hp02_rd_cmd_addr          ( w_hp02_rd_cmd_addr          ), // P_HP02_RD_CMD_AW-bit input 
  .i_hp02_rd_cmd_byte          ( w_hp02_rd_cmd_byte          ), // P_HP02_RD_CMD_BW-bit input 
  .o_hp02_rd_data_rdy          ( w_hp02_rd_data_rdy          ), // 1-bit output 
  .i_hp02_rd_data_en           ( w_hp02_rd_data_en           ), // 1-bit input  
  .o_hp02_rd_data_vld          ( w_hp02_rd_data_vld          ), // 1-bit output 
  .o_hp02_rd_data              ( w_hp02_rd_data              ), // P_HP02_RD_FIFO_DW-bit output  
  //
  .i_hp02_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp02_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp02_wr_cmd_rdy           ( w_hp02_wr_cmd_rdy           ), // 1-bit output 
  .i_hp02_wr_cmd_vld           ( w_hp02_wr_cmd_vld           ), // 1-bit input 
  .i_hp02_wr_cmd_addr          ( w_hp02_wr_cmd_addr          ), // P_HP02_WR_CMD_AW-bit input 
  .i_hp02_wr_cmd_byte          ( w_hp02_wr_cmd_byte          ), // P_HP02_WR_CMD_BW-bit input 
  .o_hp02_wr_data_rdy          ( w_hp02_wr_data_rdy          ), // 1-bit output 
  .i_hp02_wr_data_vld          ( w_hp02_wr_data_vld          ), // 1-bit input 
  .i_hp02_wr_data              ( w_hp02_wr_data              ), // P_HP02_WR_FIFO_DW-bit input 
  // 
  .i_hp03_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp03_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp03_rd_cmd_rdy           ( w_hp03_rd_cmd_rdy           ), // 1-bit output 
  .i_hp03_rd_cmd_vld           ( w_hp03_rd_cmd_vld           ), // 1-bit input 
  .i_hp03_rd_cmd_addr          ( w_hp03_rd_cmd_addr          ), // P_HP03_RD_CMD_AW-bit input 
  .i_hp03_rd_cmd_byte          ( w_hp03_rd_cmd_byte          ), // P_HP03_RD_CMD_BW-bit input 
  .o_hp03_rd_data_rdy          ( w_hp03_rd_data_rdy          ), // 1-bit output 
  .i_hp03_rd_data_en           ( w_hp03_rd_data_en           ), // 1-bit input  
  .o_hp03_rd_data_vld          ( w_hp03_rd_data_vld          ), // 1-bit output 
  .o_hp03_rd_data              ( w_hp03_rd_data              ), // P_HP03_RD_FIFO_DW-bit output  
  //
  .i_hp03_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp03_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp03_wr_cmd_rdy           ( w_hp03_wr_cmd_rdy           ), // 1-bit output 
  .i_hp03_wr_cmd_vld           ( w_hp03_wr_cmd_vld           ), // 1-bit input 
  .i_hp03_wr_cmd_addr          ( w_hp03_wr_cmd_addr          ), // P_HP03_WR_CMD_AW-bit input 
  .i_hp03_wr_cmd_byte          ( w_hp03_wr_cmd_byte          ), // P_HP03_WR_CMD_BW-bit input 
  .o_hp03_wr_data_rdy          ( w_hp03_wr_data_rdy          ), // 1-bit output 
  .i_hp03_wr_data_vld          ( w_hp03_wr_data_vld          ), // 1-bit input 
  .i_hp03_wr_data              ( w_hp03_wr_data              ), // P_HP03_WR_FIFO_DW-bit input 
  // 
  .i_hp04_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp04_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp04_rd_cmd_rdy           ( w_hp04_rd_cmd_rdy           ), // 1-bit output 
  .i_hp04_rd_cmd_vld           ( w_hp04_rd_cmd_vld           ), // 1-bit input 
  .i_hp04_rd_cmd_addr          ( w_hp04_rd_cmd_addr          ), // P_HP04_RD_CMD_AW-bit input 
  .i_hp04_rd_cmd_byte          ( w_hp04_rd_cmd_byte          ), // P_HP04_RD_CMD_BW-bit input 
  .o_hp04_rd_data_rdy          ( w_hp04_rd_data_rdy          ), // 1-bit output 
  .i_hp04_rd_data_en           ( w_hp04_rd_data_en           ), // 1-bit input  
  .o_hp04_rd_data_vld          ( w_hp04_rd_data_vld          ), // 1-bit output 
  .o_hp04_rd_data              ( w_hp04_rd_data              ), // P_HP04_RD_FIFO_DW-bit output  
  //
  .i_hp04_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp04_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp04_wr_cmd_rdy           ( w_hp04_wr_cmd_rdy           ), // 1-bit output 
  .i_hp04_wr_cmd_vld           ( w_hp04_wr_cmd_vld           ), // 1-bit input 
  .i_hp04_wr_cmd_addr          ( w_hp04_wr_cmd_addr          ), // P_HP04_WR_CMD_AW-bit input 
  .i_hp04_wr_cmd_byte          ( w_hp04_wr_cmd_byte          ), // P_HP04_WR_CMD_BW-bit input 
  .o_hp04_wr_data_rdy          ( w_hp04_wr_data_rdy          ), // 1-bit output 
  .i_hp04_wr_data_vld          ( w_hp04_wr_data_vld          ), // 1-bit input 
  .i_hp04_wr_data              ( w_hp04_wr_data              ), // P_HP04_WR_FIFO_DW-bit input 
  // 
  .i_hp05_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp05_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp05_rd_cmd_rdy           ( w_hp05_rd_cmd_rdy           ), // 1-bit output 
  .i_hp05_rd_cmd_vld           ( w_hp05_rd_cmd_vld           ), // 1-bit input 
  .i_hp05_rd_cmd_addr          ( w_hp05_rd_cmd_addr          ), // P_HP05_RD_CMD_AW-bit input 
  .i_hp05_rd_cmd_byte          ( w_hp05_rd_cmd_byte          ), // P_HP05_RD_CMD_BW-bit input 
  .o_hp05_rd_data_rdy          ( w_hp05_rd_data_rdy          ), // 1-bit output 
  .i_hp05_rd_data_en           ( w_hp05_rd_data_en           ), // 1-bit input  
  .o_hp05_rd_data_vld          ( w_hp05_rd_data_vld          ), // 1-bit output 
  .o_hp05_rd_data              ( w_hp05_rd_data              ), // P_HP05_RD_FIFO_DW-bit output  
  //
  .i_hp05_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp05_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp05_wr_cmd_rdy           ( w_hp05_wr_cmd_rdy           ), // 1-bit output 
  .i_hp05_wr_cmd_vld           ( w_hp05_wr_cmd_vld           ), // 1-bit input 
  .i_hp05_wr_cmd_addr          ( w_hp05_wr_cmd_addr          ), // P_HP05_WR_CMD_AW-bit input 
  .i_hp05_wr_cmd_byte          ( w_hp05_wr_cmd_byte          ), // P_HP05_WR_CMD_BW-bit input 
  .o_hp05_wr_data_rdy          ( w_hp05_wr_data_rdy          ), // 1-bit output 
  .i_hp05_wr_data_vld          ( w_hp05_wr_data_vld          ), // 1-bit input 
  .i_hp05_wr_data              ( w_hp05_wr_data              ), // P_HP05_WR_FIFO_DW-bit input 
  // 
  .i_hp06_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp06_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp06_rd_cmd_rdy           ( w_hp06_rd_cmd_rdy           ), // 1-bit output 
  .i_hp06_rd_cmd_vld           ( w_hp06_rd_cmd_vld           ), // 1-bit input 
  .i_hp06_rd_cmd_addr          ( w_hp06_rd_cmd_addr          ), // P_HP06_RD_CMD_AW-bit input 
  .i_hp06_rd_cmd_byte          ( w_hp06_rd_cmd_byte          ), // P_HP06_RD_CMD_BW-bit input 
  .o_hp06_rd_data_rdy          ( w_hp06_rd_data_rdy          ), // 1-bit output 
  .i_hp06_rd_data_en           ( w_hp06_rd_data_en           ), // 1-bit input  
  .o_hp06_rd_data_vld          ( w_hp06_rd_data_vld          ), // 1-bit output 
  .o_hp06_rd_data              ( w_hp06_rd_data              ), // P_HP06_RD_FIFO_DW-bit output  
  //
  .i_hp06_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp06_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp06_wr_cmd_rdy           ( w_hp06_wr_cmd_rdy           ), // 1-bit output 
  .i_hp06_wr_cmd_vld           ( w_hp06_wr_cmd_vld           ), // 1-bit input 
  .i_hp06_wr_cmd_addr          ( w_hp06_wr_cmd_addr          ), // P_HP06_WR_CMD_AW-bit input 
  .i_hp06_wr_cmd_byte          ( w_hp06_wr_cmd_byte          ), // P_HP06_WR_CMD_BW-bit input 
  .o_hp06_wr_data_rdy          ( w_hp06_wr_data_rdy          ), // 1-bit output 
  .i_hp06_wr_data_vld          ( w_hp06_wr_data_vld          ), // 1-bit input 
  .i_hp06_wr_data              ( w_hp06_wr_data              ), // P_HP06_WR_FIFO_DW-bit input 
  // 
  .i_hp07_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp07_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp07_rd_cmd_rdy           ( w_hp07_rd_cmd_rdy           ), // 1-bit output 
  .i_hp07_rd_cmd_vld           ( w_hp07_rd_cmd_vld           ), // 1-bit input 
  .i_hp07_rd_cmd_addr          ( w_hp07_rd_cmd_addr          ), // P_HP07_RD_CMD_AW-bit input 
  .i_hp07_rd_cmd_byte          ( w_hp07_rd_cmd_byte          ), // P_HP07_RD_CMD_BW-bit input 
  .o_hp07_rd_data_rdy          ( w_hp07_rd_data_rdy          ), // 1-bit output 
  .i_hp07_rd_data_en           ( w_hp07_rd_data_en           ), // 1-bit input  
  .o_hp07_rd_data_vld          ( w_hp07_rd_data_vld          ), // 1-bit output 
  .o_hp07_rd_data              ( w_hp07_rd_data              ), // P_HP07_RD_FIFO_DW-bit output  
  //
  .i_hp07_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp07_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp07_wr_cmd_rdy           ( w_hp07_wr_cmd_rdy           ), // 1-bit output 
  .i_hp07_wr_cmd_vld           ( w_hp07_wr_cmd_vld           ), // 1-bit input 
  .i_hp07_wr_cmd_addr          ( w_hp07_wr_cmd_addr          ), // P_HP07_WR_CMD_AW-bit input 
  .i_hp07_wr_cmd_byte          ( w_hp07_wr_cmd_byte          ), // P_HP07_WR_CMD_BW-bit input 
  .o_hp07_wr_data_rdy          ( w_hp07_wr_data_rdy          ), // 1-bit output 
  .i_hp07_wr_data_vld          ( w_hp07_wr_data_vld          ), // 1-bit input 
  .i_hp07_wr_data              ( w_hp07_wr_data              ), // P_HP07_WR_FIFO_DW-bit input 
  // 
  .i_hp08_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp08_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp08_rd_cmd_rdy           ( w_hp08_rd_cmd_rdy           ), // 1-bit output 
  .i_hp08_rd_cmd_vld           ( w_hp08_rd_cmd_vld           ), // 1-bit input 
  .i_hp08_rd_cmd_addr          ( w_hp08_rd_cmd_addr          ), // P_HP08_RD_CMD_AW-bit input 
  .i_hp08_rd_cmd_byte          ( w_hp08_rd_cmd_byte          ), // P_HP08_RD_CMD_BW-bit input 
  .o_hp08_rd_data_rdy          ( w_hp08_rd_data_rdy          ), // 1-bit output 
  .i_hp08_rd_data_en           ( w_hp08_rd_data_en           ), // 1-bit input  
  .o_hp08_rd_data_vld          ( w_hp08_rd_data_vld          ), // 1-bit output 
  .o_hp08_rd_data              ( w_hp08_rd_data              ), // P_HP08_RD_FIFO_DW-bit output  
  //
  .i_hp08_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp08_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp08_wr_cmd_rdy           ( w_hp08_wr_cmd_rdy           ), // 1-bit output 
  .i_hp08_wr_cmd_vld           ( w_hp08_wr_cmd_vld           ), // 1-bit input 
  .i_hp08_wr_cmd_addr          ( w_hp08_wr_cmd_addr          ), // P_HP08_WR_CMD_AW-bit input 
  .i_hp08_wr_cmd_byte          ( w_hp08_wr_cmd_byte          ), // P_HP08_WR_CMD_BW-bit input 
  .o_hp08_wr_data_rdy          ( w_hp08_wr_data_rdy          ), // 1-bit output 
  .i_hp08_wr_data_vld          ( w_hp08_wr_data_vld          ), // 1-bit input 
  .i_hp08_wr_data              ( w_hp08_wr_data              ), // P_HP08_WR_FIFO_DW-bit input 
  // 
  .i_hp09_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp09_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp09_rd_cmd_rdy           ( w_hp09_rd_cmd_rdy           ), // 1-bit output 
  .i_hp09_rd_cmd_vld           ( w_hp09_rd_cmd_vld           ), // 1-bit input 
  .i_hp09_rd_cmd_addr          ( w_hp09_rd_cmd_addr          ), // P_HP09_RD_CMD_AW-bit input 
  .i_hp09_rd_cmd_byte          ( w_hp09_rd_cmd_byte          ), // P_HP09_RD_CMD_BW-bit input 
  .o_hp09_rd_data_rdy          ( w_hp09_rd_data_rdy          ), // 1-bit output 
  .i_hp09_rd_data_en           ( w_hp09_rd_data_en           ), // 1-bit input  
  .o_hp09_rd_data_vld          ( w_hp09_rd_data_vld          ), // 1-bit output 
  .o_hp09_rd_data              ( w_hp09_rd_data              ), // P_HP09_RD_FIFO_DW-bit output  
  //
  .i_hp09_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp09_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp09_wr_cmd_rdy           ( w_hp09_wr_cmd_rdy           ), // 1-bit output 
  .i_hp09_wr_cmd_vld           ( w_hp09_wr_cmd_vld           ), // 1-bit input 
  .i_hp09_wr_cmd_addr          ( w_hp09_wr_cmd_addr          ), // P_HP09_WR_CMD_AW-bit input 
  .i_hp09_wr_cmd_byte          ( w_hp09_wr_cmd_byte          ), // P_HP09_WR_CMD_BW-bit input 
  .o_hp09_wr_data_rdy          ( w_hp09_wr_data_rdy          ), // 1-bit output 
  .i_hp09_wr_data_vld          ( w_hp09_wr_data_vld          ), // 1-bit input 
  .i_hp09_wr_data              ( w_hp09_wr_data              ), // P_HP09_WR_FIFO_DW-bit input 
  // 
  .i_hp10_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp10_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp10_rd_cmd_rdy           ( w_hp10_rd_cmd_rdy           ), // 1-bit output 
  .i_hp10_rd_cmd_vld           ( w_hp10_rd_cmd_vld           ), // 1-bit input 
  .i_hp10_rd_cmd_addr          ( w_hp10_rd_cmd_addr          ), // P_HP10_RD_CMD_AW-bit input 
  .i_hp10_rd_cmd_byte          ( w_hp10_rd_cmd_byte          ), // P_HP10_RD_CMD_BW-bit input 
  .o_hp10_rd_data_rdy          ( w_hp10_rd_data_rdy          ), // 1-bit output 
  .i_hp10_rd_data_en           ( w_hp10_rd_data_en           ), // 1-bit input  
  .o_hp10_rd_data_vld          ( w_hp10_rd_data_vld          ), // 1-bit output 
  .o_hp10_rd_data              ( w_hp10_rd_data              ), // P_HP10_RD_FIFO_DW-bit output  
  //
  .i_hp10_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp10_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp10_wr_cmd_rdy           ( w_hp10_wr_cmd_rdy           ), // 1-bit output 
  .i_hp10_wr_cmd_vld           ( w_hp10_wr_cmd_vld           ), // 1-bit input 
  .i_hp10_wr_cmd_addr          ( w_hp10_wr_cmd_addr          ), // P_HP10_WR_CMD_AW-bit input 
  .i_hp10_wr_cmd_byte          ( w_hp10_wr_cmd_byte          ), // P_HP10_WR_CMD_BW-bit input 
  .o_hp10_wr_data_rdy          ( w_hp10_wr_data_rdy          ), // 1-bit output 
  .i_hp10_wr_data_vld          ( w_hp10_wr_data_vld          ), // 1-bit input 
  .i_hp10_wr_data              ( w_hp10_wr_data              ), // P_HP10_WR_FIFO_DW-bit input 
  // 
  .i_hp11_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp11_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp11_rd_cmd_rdy           ( w_hp11_rd_cmd_rdy           ), // 1-bit output 
  .i_hp11_rd_cmd_vld           ( w_hp11_rd_cmd_vld           ), // 1-bit input 
  .i_hp11_rd_cmd_addr          ( w_hp11_rd_cmd_addr          ), // P_HP11_RD_CMD_AW-bit input 
  .i_hp11_rd_cmd_byte          ( w_hp11_rd_cmd_byte          ), // P_HP11_RD_CMD_BW-bit input 
  .o_hp11_rd_data_rdy          ( w_hp11_rd_data_rdy          ), // 1-bit output 
  .i_hp11_rd_data_en           ( w_hp11_rd_data_en           ), // 1-bit input  
  .o_hp11_rd_data_vld          ( w_hp11_rd_data_vld          ), // 1-bit output 
  .o_hp11_rd_data              ( w_hp11_rd_data              ), // P_HP11_RD_FIFO_DW-bit output  
  //
  .i_hp11_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp11_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp11_wr_cmd_rdy           ( w_hp11_wr_cmd_rdy           ), // 1-bit output 
  .i_hp11_wr_cmd_vld           ( w_hp11_wr_cmd_vld           ), // 1-bit input 
  .i_hp11_wr_cmd_addr          ( w_hp11_wr_cmd_addr          ), // P_HP11_WR_CMD_AW-bit input 
  .i_hp11_wr_cmd_byte          ( w_hp11_wr_cmd_byte          ), // P_HP11_WR_CMD_BW-bit input 
  .o_hp11_wr_data_rdy          ( w_hp11_wr_data_rdy          ), // 1-bit output 
  .i_hp11_wr_data_vld          ( w_hp11_wr_data_vld          ), // 1-bit input 
  .i_hp11_wr_data              ( w_hp11_wr_data              ), // P_HP11_WR_FIFO_DW-bit input 
  // 
  .i_hp12_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp12_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp12_rd_cmd_rdy           ( w_hp12_rd_cmd_rdy           ), // 1-bit output 
  .i_hp12_rd_cmd_vld           ( w_hp12_rd_cmd_vld           ), // 1-bit input 
  .i_hp12_rd_cmd_addr          ( w_hp12_rd_cmd_addr          ), // P_HP12_RD_CMD_AW-bit input 
  .i_hp12_rd_cmd_byte          ( w_hp12_rd_cmd_byte          ), // P_HP12_RD_CMD_BW-bit input 
  .o_hp12_rd_data_rdy          ( w_hp12_rd_data_rdy          ), // 1-bit output 
  .i_hp12_rd_data_en           ( w_hp12_rd_data_en           ), // 1-bit input  
  .o_hp12_rd_data_vld          ( w_hp12_rd_data_vld          ), // 1-bit output 
  .o_hp12_rd_data              ( w_hp12_rd_data              ), // P_HP12_RD_FIFO_DW-bit output  
  //
  .i_hp12_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp12_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp12_wr_cmd_rdy           ( w_hp12_wr_cmd_rdy           ), // 1-bit output 
  .i_hp12_wr_cmd_vld           ( w_hp12_wr_cmd_vld           ), // 1-bit input 
  .i_hp12_wr_cmd_addr          ( w_hp12_wr_cmd_addr          ), // P_HP12_WR_CMD_AW-bit input 
  .i_hp12_wr_cmd_byte          ( w_hp12_wr_cmd_byte          ), // P_HP12_WR_CMD_BW-bit input 
  .o_hp12_wr_data_rdy          ( w_hp12_wr_data_rdy          ), // 1-bit output 
  .i_hp12_wr_data_vld          ( w_hp12_wr_data_vld          ), // 1-bit input 
  .i_hp12_wr_data              ( w_hp12_wr_data              ), // P_HP12_WR_FIFO_DW-bit input 
  // 
  .i_hp13_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp13_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp13_rd_cmd_rdy           ( w_hp13_rd_cmd_rdy           ), // 1-bit output 
  .i_hp13_rd_cmd_vld           ( w_hp13_rd_cmd_vld           ), // 1-bit input 
  .i_hp13_rd_cmd_addr          ( w_hp13_rd_cmd_addr          ), // P_HP13_RD_CMD_AW-bit input 
  .i_hp13_rd_cmd_byte          ( w_hp13_rd_cmd_byte          ), // P_HP13_RD_CMD_BW-bit input 
  .o_hp13_rd_data_rdy          ( w_hp13_rd_data_rdy          ), // 1-bit output 
  .i_hp13_rd_data_en           ( w_hp13_rd_data_en           ), // 1-bit input  
  .o_hp13_rd_data_vld          ( w_hp13_rd_data_vld          ), // 1-bit output 
  .o_hp13_rd_data              ( w_hp13_rd_data              ), // P_HP13_RD_FIFO_DW-bit output  
  //
  .i_hp13_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp13_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp13_wr_cmd_rdy           ( w_hp13_wr_cmd_rdy           ), // 1-bit output 
  .i_hp13_wr_cmd_vld           ( w_hp13_wr_cmd_vld           ), // 1-bit input 
  .i_hp13_wr_cmd_addr          ( w_hp13_wr_cmd_addr          ), // P_HP13_WR_CMD_AW-bit input 
  .i_hp13_wr_cmd_byte          ( w_hp13_wr_cmd_byte          ), // P_HP13_WR_CMD_BW-bit input 
  .o_hp13_wr_data_rdy          ( w_hp13_wr_data_rdy          ), // 1-bit output 
  .i_hp13_wr_data_vld          ( w_hp13_wr_data_vld          ), // 1-bit input 
  .i_hp13_wr_data              ( w_hp13_wr_data              ), // P_HP13_WR_FIFO_DW-bit input 
  // 
  .i_hp14_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp14_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp14_rd_cmd_rdy           ( w_hp14_rd_cmd_rdy           ), // 1-bit output 
  .i_hp14_rd_cmd_vld           ( w_hp14_rd_cmd_vld           ), // 1-bit input 
  .i_hp14_rd_cmd_addr          ( w_hp14_rd_cmd_addr          ), // P_HP14_RD_CMD_AW-bit input 
  .i_hp14_rd_cmd_byte          ( w_hp14_rd_cmd_byte          ), // P_HP14_RD_CMD_BW-bit input 
  .o_hp14_rd_data_rdy          ( w_hp14_rd_data_rdy          ), // 1-bit output 
  .i_hp14_rd_data_en           ( w_hp14_rd_data_en           ), // 1-bit input  
  .o_hp14_rd_data_vld          ( w_hp14_rd_data_vld          ), // 1-bit output 
  .o_hp14_rd_data              ( w_hp14_rd_data              ), // P_HP14_RD_FIFO_DW-bit output  
  //
  .i_hp14_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp14_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp14_wr_cmd_rdy           ( w_hp14_wr_cmd_rdy           ), // 1-bit output 
  .i_hp14_wr_cmd_vld           ( w_hp14_wr_cmd_vld           ), // 1-bit input 
  .i_hp14_wr_cmd_addr          ( w_hp14_wr_cmd_addr          ), // P_HP14_WR_CMD_AW-bit input 
  .i_hp14_wr_cmd_byte          ( w_hp14_wr_cmd_byte          ), // P_HP14_WR_CMD_BW-bit input 
  .o_hp14_wr_data_rdy          ( w_hp14_wr_data_rdy          ), // 1-bit output 
  .i_hp14_wr_data_vld          ( w_hp14_wr_data_vld          ), // 1-bit input 
  .i_hp14_wr_data              ( w_hp14_wr_data              ), // P_HP14_WR_FIFO_DW-bit input 
  // 
  .i_hp15_rd_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp15_rd_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp15_rd_cmd_rdy           ( w_hp15_rd_cmd_rdy           ), // 1-bit output 
  .i_hp15_rd_cmd_vld           ( w_hp15_rd_cmd_vld           ), // 1-bit input 
  .i_hp15_rd_cmd_addr          ( w_hp15_rd_cmd_addr          ), // P_HP15_RD_CMD_AW-bit input 
  .i_hp15_rd_cmd_byte          ( w_hp15_rd_cmd_byte          ), // P_HP15_RD_CMD_BW-bit input 
  .o_hp15_rd_data_rdy          ( w_hp15_rd_data_rdy          ), // 1-bit output 
  .i_hp15_rd_data_en           ( w_hp15_rd_data_en           ), // 1-bit input  
  .o_hp15_rd_data_vld          ( w_hp15_rd_data_vld          ), // 1-bit output 
  .o_hp15_rd_data              ( w_hp15_rd_data              ), // P_HP15_RD_FIFO_DW-bit output  
  //
  .i_hp15_wr_clk               ( axi_hp_clk                  ), // 1-bit input 
  .i_hp15_wr_rst               ( w_usr_rst                  ), // 1-bit input 
  .o_hp15_wr_cmd_rdy           ( w_hp15_wr_cmd_rdy           ), // 1-bit output 
  .i_hp15_wr_cmd_vld           ( w_hp15_wr_cmd_vld           ), // 1-bit input 
  .i_hp15_wr_cmd_addr          ( w_hp15_wr_cmd_addr          ), // P_HP15_WR_CMD_AW-bit input 
  .i_hp15_wr_cmd_byte          ( w_hp15_wr_cmd_byte          ), // P_HP15_WR_CMD_BW-bit input 
  .o_hp15_wr_data_rdy          ( w_hp15_wr_data_rdy          ), // 1-bit output 
  .i_hp15_wr_data_vld          ( w_hp15_wr_data_vld          ), // 1-bit input 
  .i_hp15_wr_data              ( w_hp15_wr_data              ), // P_HP15_WR_FIFO_DW-bit input 
  // 
  .o_dfx_empty_rd              ( w_dfx_empty_rd              ), // P_DFX_DW-bit output 
  .o_dfx_full_wr               ( w_dfx_full_wr               )  // P_DFX_DW-bit output 
);
//------------------------------------------------------------------------------
//  AXI-APB bridge part
//------------------------------------------------------------------------------
axi_apb_bridge_top  #(
  .AXI_ADDR_WIDTH            (AXI_GP_ADDR_WIDTH       ), 
  .AXI_DATA_WIDTH            (AXI_GP_DATA_WIDTH       ), 
  .AXI_ID_WIDTH              (AXI_GP_ID_WIDTH         ),
  .AXI_RESP_WIDTH            (AXI_GP_RESP_WIDTH       ),
  .AXI_BL_WIDTH              (AXI_GP_BL_WIDTH         ),
  .AXI_BS_WIDTH              (AXI_GP_BS_WIDTH         ),
  .AXI_BT_WIDTH              (AXI_GP_BT_WIDTH         ),
  .AXI_LT_WIDTH              (AXI_GP_LT_WIDTH         ),
  .AXI_CT_WIDTH              (AXI_GP_CT_WIDTH         ),
  .AXI_PT_WIDTH              (AXI_GP_PT_WIDTH         ),
  .AXI_QOS_WIDTH             (AXI_GP_QOS_WIDTH        ),

  .APB_ADDR_WIDTH            (APB_ADDR_WIDTH          ), 
  .APB_DATA_WIDTH            (APB_DATA_WIDTH          ), 
  .APB_PROTOCOL              ("apb3"                  ), 
  .APB_NUM_SLAVES            (APB_NUM_SLAVES          ),
  .APB_RNG0_BASEADDR         (APB_RNG0_BASEADDR       ),
  .APB_RNG0_HIGHADDR         (APB_RNG0_HIGHADDR       ),
  .APB_RNG1_BASEADDR         (APB_RNG1_BASEADDR       ),
  .APB_RNG1_HIGHADDR         (APB_RNG1_HIGHADDR       ),
  .APB_RNG2_BASEADDR         (APB_RNG2_BASEADDR       ),
  .APB_RNG2_HIGHADDR         (APB_RNG2_HIGHADDR       ),
  .APB_RNG3_BASEADDR         (APB_RNG3_BASEADDR       ),
  .APB_RNG3_HIGHADDR         (APB_RNG3_HIGHADDR       ),
  .APB_RNG4_BASEADDR         (APB_RNG4_BASEADDR       ),
  .APB_RNG4_HIGHADDR         (APB_RNG4_HIGHADDR       ),
  .APB_RNG5_BASEADDR         (APB_RNG5_BASEADDR       ),
  .APB_RNG5_HIGHADDR         (APB_RNG5_HIGHADDR       ),
  .APB_RNG6_BASEADDR         (APB_RNG6_BASEADDR       ),
  .APB_RNG6_HIGHADDR         (APB_RNG6_HIGHADDR       ),
  .APB_RNG7_BASEADDR         (APB_RNG7_BASEADDR       ),
  .APB_RNG7_HIGHADDR         (APB_RNG7_HIGHADDR       ),
  .APB_RNG8_BASEADDR         (APB_RNG8_BASEADDR       ),
  .APB_RNG8_HIGHADDR         (APB_RNG8_HIGHADDR       ),
  .APB_RNG9_BASEADDR         (APB_RNG9_BASEADDR       ),
  .APB_RNG9_HIGHADDR         (APB_RNG9_HIGHADDR       ),
  .APB_RNG10_BASEADDR        (APB_RNG10_BASEADDR      ),
  .APB_RNG10_HIGHADDR        (APB_RNG10_HIGHADDR      ),
  .APB_RNG11_BASEADDR        (APB_RNG11_BASEADDR      ),
  .APB_RNG11_HIGHADDR        (APB_RNG11_HIGHADDR      ),
  .APB_RNG12_BASEADDR        (APB_RNG12_BASEADDR      ),
  .APB_RNG12_HIGHADDR        (APB_RNG12_HIGHADDR      ),
  .APB_RNG13_BASEADDR        (APB_RNG13_BASEADDR      ),
  .APB_RNG13_HIGHADDR        (APB_RNG13_HIGHADDR      ),
  .APB_RNG14_BASEADDR        (APB_RNG14_BASEADDR      ),
  .APB_RNG14_HIGHADDR        (APB_RNG14_HIGHADDR      ),
  .APB_RNG15_BASEADDR        (APB_RNG15_BASEADDR      ),
  .APB_RNG15_HIGHADDR        (APB_RNG15_HIGHADDR      ),
  .DPHASE_TIMEOUT            (DPHASE_TIMEOUT          )
)
u3_axi_apb_bridge(
  .s_axi_aclk     ( usr_clk          ), // input               
  .s_axi_aresetn  ( ~usr_rst         ), // input                                      
  // Slave Interface Write Address Ports                   
  .s_axi_awaddr   ( m_axi_gp_0_awaddr   ), // input  [AXI_ADDR_WIDTH - 1:0]
  .s_axi_awburst  ( m_axi_gp_0_awburst  ), // input  [AXI_BT_WIDTH - 1:0]
  .s_axi_awcache  ( m_axi_gp_0_awcache  ), // input  [AXI_CT_WIDTH - 1:0]
  .s_axi_awid     ( m_axi_gp_0_awid     ), // input  [AXI_ID_WIDTH - 1:0]
  .s_axi_awlen    ( m_axi_gp_0_awlen    ), // input  [AXI_BL_WIDTH - 1:0]
  .s_axi_awlock   ( m_axi_gp_0_awlock   ), // input  [AXI_LT_WIDTH - 1:0]
  .s_axi_awprot   ( m_axi_gp_0_awprot   ), // input  [AXI_PT_WIDTH - 1:0]
  .s_axi_awqos    ( m_axi_gp_0_awqos    ), // input  [AXI_QOS_WIDTH - 1:0]
  .s_axi_awready  ( m_axi_gp_0_awready  ), // output              
  .s_axi_awsize   ( m_axi_gp_0_awsize   ), // input  [AXI_BS_WIDTH - 1:0]
  .s_axi_awvalid  ( m_axi_gp_0_awvalid  ), // input     
                                             
  // Slave Interface Write Data Ports            
  .s_axi_wdata    ( m_axi_gp_0_wdata    ), // input  [AXI_DATA_WIDTH - 1:0]
  //.s_axi_wid    (                    ), // input  [AXI_ID_WIDTH - 1:0]
  .s_axi_wlast    ( m_axi_gp_0_wlast    ), // input               
  .s_axi_wready   ( m_axi_gp_0_wready   ), // output              
  .s_axi_wstrb    ( m_axi_gp_0_wstrb    ), // input  [AXI_DATA_WIDTH / 8 - 1:0]
  .s_axi_wvalid   ( m_axi_gp_0_wvalid   ), // input   
                                             
 // Slave Interface Write Response Ports     
  .s_axi_bid      ( m_axi_gp_0_bid      ), // output [AXI_ID_WIDTH - 1:0]
  .s_axi_bready   ( m_axi_gp_0_bready   ), // input               
  .s_axi_bresp    ( m_axi_gp_0_bresp    ), // output [AXI_RESP_WIDTH - 1:0]
  .s_axi_bvalid   ( m_axi_gp_0_bvalid   ), // output   
                                             
  // Slave Interface Read Address Ports      
  .s_axi_araddr   ( m_axi_gp_0_araddr   ), // input  [AXI_ADDR_WIDTH - 1:0]
  .s_axi_arburst  ( m_axi_gp_0_arburst  ), // input  [AXI_BT_WIDTH - 1:0]
  .s_axi_arcache  ( m_axi_gp_0_arcache  ), // input  [AXI_CT_WIDTH - 1:0]
  .s_axi_arid     ( m_axi_gp_0_arid     ), // input  [AXI_ID_WIDTH - 1:0]
  .s_axi_arlen    ( m_axi_gp_0_arlen    ), // input  [AXI_BL_WIDTH - 1:0]
  .s_axi_arlock   ( m_axi_gp_0_arlock   ), // input  [AXI_LT_WIDTH - 1:0]
  .s_axi_arprot   ( m_axi_gp_0_arprot   ), // input  [AXI_PT_WIDTH - 1:0]
  .s_axi_arqos    ( m_axi_gp_0_arqos    ), // input  [AXI_QOS_WIDTH - 1:0]
  .s_axi_arready  ( m_axi_gp_0_arready  ), // output              
  .s_axi_arsize   ( m_axi_gp_0_arsize   ), // input  [AXI_BS_WIDTH - 1:0]
  .s_axi_arvalid  ( m_axi_gp_0_arvalid  ), // input  
                                             
  // Slave Interface Read Data Ports         
  .s_axi_rdata    ( m_axi_gp_0_rdata    ), // output [AXI_DATA_WIDTH - 1:0]
  .s_axi_rid      ( m_axi_gp_0_rid      ), // output [AXI_ID_WIDTH - 1:0]
  .s_axi_rlast    ( m_axi_gp_0_rlast    ), // output              
  .s_axi_rready   ( m_axi_gp_0_rready   ), // input               
  .s_axi_rresp    ( m_axi_gp_0_rresp    ), // output [AXI_RESP_WIDTH - 1:0]
  .s_axi_rvalid   ( m_axi_gp_0_rvalid   ), // output
                                             
  //Master APB signals                       
  .m_apb_paddr    ( m_apb_paddr        ), // output [APB_ADDR_WIDTH - 1:0] 
  .m_apb_psel     ( m_apb_psel         ), // output [APB_NUM_SLAVES - 1:0] 
  .m_apb_penable  ( m_apb_penable      ), // output              
  .m_apb_pwrite   ( m_apb_pwrite       ), // output              
  .m_apb_pwdata   ( m_apb_pwdata       ), // output [APB_DATA_WIDTH - 1:0]
  .m_apb_pready   ( m_apb_pready       ), // input  [APB_NUM_SLAVES - 1:0]
  .m_apb_prdata0  ( m_apb_prdata[0]    ), // input  [APB_DATA_WIDTH - 1:0]
  .m_apb_prdata1  (                    ), // input  [APB_DATA_WIDTH - 1:0] m_apb_prdata[1]
  .m_apb_prdata2  (                    ), // input  [APB_DATA_WIDTH - 1:0] m_apb_prdata[2]
  .m_apb_prdata3  (                    ), // input  [APB_DATA_WIDTH - 1:0] m_apb_prdata[3]
  .m_apb_prdata4  (                    ), // input  [APB_DATA_WIDTH - 1:0] m_apb_prdata[4]
  .m_apb_prdata5  (                    ), // input  [APB_DATA_WIDTH - 1:0]
  .m_apb_prdata6  (                    ), // input  [APB_DATA_WIDTH - 1:0]
  .m_apb_prdata7  (                    ), // input  [APB_DATA_WIDTH - 1:0]
  .m_apb_prdata8  (                    ), // input  [APB_DATA_WIDTH - 1:0]
  .m_apb_prdata9  (                    ), // input  [APB_DATA_WIDTH - 1:0]
  .m_apb_prdata10 (                    ), // input  [APB_DATA_WIDTH - 1:0]
  .m_apb_prdata11 (                    ), // input  [APB_DATA_WIDTH - 1:0]
  .m_apb_prdata12 (                    ), // input  [APB_DATA_WIDTH - 1:0]
  .m_apb_prdata13 (                    ), // input  [APB_DATA_WIDTH - 1:0]
  .m_apb_prdata14 (                    ), // input  [APB_DATA_WIDTH - 1:0]
  .m_apb_prdata15 (                    ), // input  [APB_DATA_WIDTH - 1:0]
  .m_apb_pslverr  ( m_apb_pslverr      ), // input  [APB_NUM_SLAVES - 1:0]
  .m_apb_pprot    (                    ), // output [AXI_PT_WIDTH - 1:0]
  .m_apb_pstrb    (                    )  // output [APB_DATA_WIDTH/8 - 1:0]
);
////////////////////////////////////////////////////////////////////////////////
//  USER LOGIC PART
////////////////////////////////////////////////////////////////////////////////
//wire w_dvp_clk_glb;
wire w_dvp_clk_neg;

assign  w_dvp_clk_neg = ~dvp_clk;

//BUFG 
//u000_bufg
//(
//     .O ( w_dvp_clk_glb       ),// 1-bit output: Clock output
//     .I ( dvp_clk ) // 1-bit input: Clock input
//);

sa2364_drv_port top_sa2364_drv();

lvds_port 
#(
     .P_LVDS_LANE     ( LP_LVDS_LANE     ),
     .P_DFX_LVDS_LANE ( LP_DFX_LVDS_LANE ) 
)
top_lvds();

dvp_port 
#(
     .P_DVP_DW ( LP_DVP_DW ) 
)
top_dvp();

apb_port
#(
     .P_APB_ADDR_WIDTH ( APB_ADDR_WIDTH ),
     .P_APB_DATA_WIDTH ( APB_DATA_WIDTH ) 
)
top_apb();

qhp_port 
#(
     .P_HP_WR_CMD_AW ( P_HP00_WR_CMD_AW ),
     .P_HP_WR_CMD_BW ( P_HP00_WR_CMD_BW ),
     .P_DATA_WIDTH   ( P_DATA_WIDTH   ) 
)
top_qhp();

//spad_core_fake
spad_core
#(
     .P_DATA_WIDTH     ( P_DATA_WIDTH     ),
     .P_DVP_DW         ( LP_DVP_DW        ),
     .P_LVDS_LANE      ( LP_LVDS_LANE     ),
     .P_DFX_LVDS_LANE  ( LP_DFX_LVDS_LANE ),

     .P_HP_WR_CMD_AW   ( P_HP00_WR_CMD_AW ),
     .P_HP_WR_CMD_BW   ( P_HP00_WR_CMD_BW ),
     .P_USR_CLK_FRQ    ( P_USR_CLK_FRQ    ),
     .P_TIMEOUT_SET    ( P_TIMEOUT_SET    ),//unit:1ms
     .P_APB_ADDR_WIDTH ( APB_ADDR_WIDTH   ),
     .P_APB_DATA_WIDTH ( APB_DATA_WIDTH   ),
     .P_DFX_DW         ( P_DFX_DW         ) 
)
u_dut_top
(
     .test_clk              ( test_clk            ),//[ I] ,                1-bit: 250MHz
     .test_rst              ( test_rst            ),//[ I] ,                1-bit
     .clk              ( usr_clk            ),//[ I] ,                1-bit: 25MHz
     .rst              ( usr_rst            ),//[ I] ,                1-bit
  
//     .trigger_ext      ( pl_trigger_ext     ),//[ O] ,                1-bit
//     .start_tdc_ext    ( pl_start_tdc_ext   ),//[ O] ,                1-bit
//     .stop_tdc_ext     ( pl_stop_tdc_ext    ),//[ O] ,                1-bit
     .sa2364_drv     ( top_sa2364_drv    ),

//     .lvds_clk_p       ( lvds_clk_p         ),//[ I] ,                1-bit
//     .lvds_clk_n       ( lvds_clk_n         ),//[ I] ,                1-bit
//     .lvds_data_p      ( lvds_data_p        ),//[ I] ,      P_LVDS_LANE-bit
//     .lvds_data_n      ( lvds_data_n        ),//[ I] ,      P_LVDS_LANE-bit
//     .lvds_dfx_p       ( lvds_dfx_p         ),//[ I] ,  P_DFX_LVDS_LANE-bit
//     .lvds_dfx_n       ( lvds_dfx_n         ),//[ I] ,  P_DFX_LVDS_LANE-bit
//     .o_dfx_lvds       ( dfx_lvds           ),//[ O] , P_DFX_LVDS_LANE-bit
     .lvds_drv     ( top_lvds    ),

//     .dvp_clk          ( dvp_clk            ),//[ I] ,                1-bit: = ~active dvp vlk 
//     .dvp_vsync        ( dvp_vsync          ),//[ I] ,                1-bit
//     .dvp_hsync        ( dvp_hsync          ),//[ I] ,                1-bit
//     .dvp_data         ( dvp_data           ),//[ I] ,         P_DVP_DW-bit
     .dvp_drv     ( top_dvp    ),

//     .apb_clk          ( usr_clk            ),//[ I] , 1-bit
//     .apb_rst          ( usr_rst            ),//[ I] , 1-bit
//     .apb_paddr        ( m_apb_paddr        ),//[ I] , P_APB_ADDR_WIDTH-bit
//     .apb_psel         ( m_apb_psel[0]      ),//[ I] ,                1-bit
//     .apb_penable      ( m_apb_penable      ),//[ I] ,                1-bit
//     .apb_pwrite       ( m_apb_pwrite       ),//[ I] ,                1-bit
//     .apb_pwdata       ( m_apb_pwdata       ),//[ I] , P_APB_DATA_WIDTH-bit
//     .apb_pready       ( m_apb_pready[0]    ),//[ O] ,                1-bit
//     .apb_prdata       ( m_apb_prdata[0]    ),//[ O] , P_APB_DATA_WIDTH-bit
//     .apb_pslverr      ( m_apb_pslverr[0]   ),//[ O] ,                1-bit
     .apb_slv_ctrl     ( top_apb.apb_slv    ),

//     .i_hp_wr_cmd_rdy  ( w_hp00_wr_cmd_rdy  ),//[ I] ,                1-bit: [I] 1 bit
//     .o_hp_wr_cmd_vld  ( w_hp00_wr_cmd_vld  ),//[ O] ,                1-bit: [O] 1 bit
//     .o_hp_wr_cmd_addr ( w_hp00_wr_cmd_addr ),//[ O] ,   P_HP_WR_CMD_AW-bit: [O] P_HP_WR_CMD_AW-bit
//     .o_hp_wr_cmd_byte ( w_hp00_wr_cmd_byte ),//[ O] ,   P_HP_WR_CMD_BW-bit: [O] P_HP_WR_CMD_BW-bit
//     .i_hp_wr_data_rdy ( w_hp00_wr_data_rdy ),//[ I] ,                1-bit: [I] 1 bit
//     .o_hp_wr_data_vld ( w_hp00_wr_data_vld ),//[ O] ,                1-bit: [O] 1 bit
//     .o_hp_wr_data     ( w_hp00_wr_data     ),//[ O] ,     P_DATA_WIDTH-bit: [O] P_HP_WR_FIFO_DW-bit
//     .i_dfx_empty_rd   ( w_dfx_empty_rd[0]  ),//[ I] ,                1-bit: [I] 1 bit
//     .i_dfx_full_wr    ( w_dfx_full_wr[0]   ),//[ I] ,                1-bit: [I] 1 bit   
     .qhp_slv_ctrl     ( top_qhp    ),

     .o_usr_rst     ( w_usr_rst     ),//[ O] , 1-bit
     .o_cfg_spi_sel ( w_cfg_spi_sel ),//[ O] ,                1-bit
     .o_ddr_irq     ( pl_ps_intr[0] ),//[ O] ,                1-bit
     .o_stop_irq    ( pl_ps_intr[1] ) //[ O] ,                1-bit
);

assign pl_trigger_ext   = top_sa2364_drv.trigger_ext  ;
assign pl_start_tdc_ext = top_sa2364_drv.start_tdc_ext;
assign pl_stop_tdc_ext  = top_sa2364_drv.stop_tdc_ext ;

assign top_lvds.lvds_clk_p  = lvds_clk_p  ;
assign top_lvds.lvds_clk_n  = lvds_clk_n  ;
assign top_lvds.lvds_data_p = lvds_data_p ;
assign top_lvds.lvds_data_n = lvds_data_n ;
assign top_lvds.lvds_dfx_p  = lvds_dfx_p  ;
assign top_lvds.lvds_dfx_n  = lvds_dfx_n  ;
assign dfx_lvds  = top_lvds.dfx_lvds ;

assign top_dvp.dvp_clk   = dvp_clk  ;
assign top_dvp.dvp_vsync = dvp_vsync;
assign top_dvp.dvp_hsync = dvp_hsync;
assign top_dvp.dvp_data  = dvp_data ;

assign top_apb.apb_clk      = usr_clk;
assign top_apb.apb_rst      = usr_rst     ;
assign top_apb.apb_paddr    = m_apb_paddr   ;
assign top_apb.apb_psel     = m_apb_psel[0] ;
assign top_apb.apb_penable  = m_apb_penable ;
assign top_apb.apb_pwrite   = m_apb_pwrite  ;
assign top_apb.apb_pwdata   = m_apb_pwdata  ;
assign m_apb_pready[0]  = top_apb.apb_pready ;
assign m_apb_prdata[0]  = top_apb.apb_prdata ;
assign m_apb_pslverr[0] = top_apb.apb_pslverr;

assign top_qhp.hp_wr_cmd_rdy = w_hp00_wr_cmd_rdy;
assign top_qhp.hp_wr_data_rdy = w_hp00_wr_data_rdy;
assign top_qhp.dfx_empty_rd = w_dfx_empty_rd[0];
assign top_qhp.dfx_full_wr = w_dfx_full_wr[0];
assign w_hp00_wr_cmd_vld   = top_qhp.hp_wr_cmd_vld ;
assign w_hp00_wr_cmd_addr  = top_qhp.hp_wr_cmd_addr ;
assign w_hp00_wr_cmd_byte  = top_qhp.hp_wr_cmd_byte ;
assign w_hp00_wr_data_vld  = top_qhp.hp_wr_data_vld ;
assign w_hp00_wr_data      = top_qhp.hp_wr_data ;

endmodule

