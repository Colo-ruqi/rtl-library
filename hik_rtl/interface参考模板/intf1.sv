//////////////////////////////////////////////////////////////
//Copyright(C)[2025][HIKVISION]
//Company:      hikvision
//Engineer:     yanruqi
//Created Time: 2025/07/18 16:42
//Design Name: spad_interface.v
//Module Name: 
//Target Devices: Ultrascale
//Tool Versions: Vivado 2021.2
//Descriprition:
//  
//Additional Comments :
//      V0.5.0  2025/07/18 16:42 yanruqi
//              1. create file
////////////////////////////////////////////////////////////

interface clk_set;
  logic clk;
  logic rst;
  logic test_clk;
  logic test_rst;

  modport clk_set_slv
  (
    input clk,
    input rst,
    input test_clk,
    input test_rst
  );
endinterface

interface sa2364_drv_port;
  logic trigger_ext;
  logic start_tdc_ext;
  logic stop_tdc_ext;

  modport sa2364_drv_master
  (
    output trigger_ext,
    output start_tdc_ext,
    output stop_tdc_ext
  );
endinterface

interface lvds_port
#(
  parameter          P_LVDS_LANE     = 4, 
  parameter          P_DFX_LVDS_LANE = 3 
);
  logic lvds_clk_p;
  logic lvds_clk_n;
  logic [P_LVDS_LANE-1:0] lvds_data_p;
  logic [P_LVDS_LANE-1:0] lvds_data_n;
  logic [P_DFX_LVDS_LANE-1:0] lvds_dfx_p;
  logic [P_DFX_LVDS_LANE-1:0] lvds_dfx_n;
  logic [P_DFX_LVDS_LANE-1:0] dfx_lvds;

  modport lvds_slv
  (
    input lvds_clk_p,
    input lvds_clk_n,
    input lvds_data_p,
    input lvds_data_n,
    input lvds_dfx_p,
    input lvds_dfx_n,
    output dfx_lvds
  );
endinterface

interface dvp_port
#(
  parameter          P_DVP_DW = 12 
);
  logic dvp_clk;
  logic dvp_vsync;
  logic dvp_hsync;
  logic [P_DVP_DW-1:0] dvp_data;

  modport dvp_slv
  (
    input dvp_clk,
    input dvp_vsync,
    input dvp_hsync,
    input dvp_data
  );
endinterface

interface apb_port
#(
  parameter          P_APB_ADDR_WIDTH = 32, 
  parameter          P_APB_DATA_WIDTH = 32 
);
  logic                                            apb_clk               ; 
  logic                                            apb_rst               ; 
  logic           [P_APB_ADDR_WIDTH -1:0]          apb_paddr             ; 
  logic                                            apb_psel              ; 
  logic                                            apb_penable           ; 
  logic                                            apb_pwrite            ; 
  logic           [P_APB_DATA_WIDTH -1:0]          apb_pwdata            ; 
  logic                                            apb_pready            ; 
  logic           [P_APB_DATA_WIDTH -1:0]          apb_prdata            ; 
  logic                                            apb_pslverr           ; 

  modport apb_slv
  (
    input                               apb_clk       , 
    input                               apb_rst       , 
    input                               apb_paddr     , 
    input                               apb_psel      , 
    input                               apb_penable   , 
    input                               apb_pwrite    , 
    input                               apb_pwdata    , 
    output                              apb_pready    , 
    output                              apb_prdata    , 
    output                              apb_pslverr 
  );
endinterface

interface qhp_port
#(
  parameter          P_HP_WR_CMD_AW   = 32 , 
  parameter          P_HP_WR_CMD_BW   = 32 , 
  parameter          P_DATA_WIDTH     = 16 
);
  logic                                              hp_wr_cmd_rdy    ; 
  logic                                              hp_wr_cmd_vld    ; 
  logic               [P_HP_WR_CMD_AW -1:0]          hp_wr_cmd_addr   ; 
  logic               [P_HP_WR_CMD_BW -1:0]          hp_wr_cmd_byte   ; 
  logic                                              hp_wr_data_rdy   ; 
  logic                                              hp_wr_data_vld   ; 
  logic               [P_DATA_WIDTH   -1:0]          hp_wr_data       ; 
  logic                                              dfx_empty_rd     ; 
  logic                                              dfx_full_wr      ;

  modport qhp_slv
  (
  input                               hp_wr_cmd_rdy    , 
  output                              hp_wr_cmd_vld    , 
  output                              hp_wr_cmd_addr   , 
  output                              hp_wr_cmd_byte   , 
  input                               hp_wr_data_rdy   , 
  output                              hp_wr_data_vld   , 
  output                              hp_wr_data       , 
  input                               dfx_empty_rd     , 
  input                               dfx_full_wr       
  );
endinterface
