`timescale 1ps/1ps

module ddr3_ctrl#(
  parameter          WR_MODE                = "break"                      , //support "block" ,"break" 
  parameter          RD_MODE                = "break"                      , //support "block" ,"break" 
  parameter          WR_TIME_MODE           = "cycle"                      , //break write process select
                                                                             //support "time" unit:ns ,or "cycle" 
  parameter          WR_WAIT_TIME           = 1000                         , //break write process time,unit:ns or cycle
  parameter          C0_WR_USER_NUM         = 2                            , 
  parameter          C0_RD_USER_NUM         = 2                            , 
  parameter          C0_USER_NUM            = C0_WR_USER_NUM+C0_RD_USER_NUM, 
  parameter          CMD_MODE               = "SINGLE"                     , //support "SINGLE","STORE"
  parameter          C0_WR_DATA_WIDTH       = 128                          , 
  parameter          C0_RD_DATA_WIDTH       = 128                          , 
  parameter          START_ADDR_W           = 16                           , 
  parameter          SKIP_ADDR_W            = 16                           , 
  parameter          BURST_LEN_W            = 16                           , 
  parameter          BURST_NUM_W            = 16                           , 
  parameter          CMD_FIFO_DEPTH         = 512                          , 
  parameter          CMD_FIFO_PROG_FULL     = 3                            , //cmd arbit level up num
  parameter          WR_DATA_FIFO_DEPTH     = 512                          , //usr write port depth
  parameter          WR_DATA_FIFO_PROG_FULL = WR_DATA_FIFO_DEPTH/2         , 
  parameter          RD_DATA_FIFO_DEPTH     = 512                          , //usr read port depth
  parameter          RD_DATA_FIFO_RDY_NUM   = RD_DATA_FIFO_DEPTH/2         , //c0_user_rd_rdy=1 when fifo save RD_DATA_FIFO_RDY_NUM num
  parameter          RD_DATA_FIFO_PROG_FULL = RD_DATA_FIFO_DEPTH*7/8
)
(
	// Single-ended iodelayctrl clk (reference clock)
  input                                                                clk_ref_i                , 
  input                                                                sys_clk_i                , 
  input                                                                sys_rst                  , 

    // ddr3_c0 memery interface
  inout                [15                                :0]          c0_ddr3_dq               , 
  inout                [1                                 :0]          c0_ddr3_dqs_n            , 
  inout                [1                                 :0]          c0_ddr3_dqs_p            , 

  output                                                               c0_ddr3_reset_n          , 
  output                                                               c0_ddr3_we_n             , 
  output                                                               c0_ddr3_ras_n            , 
  output                                                               c0_ddr3_cas_n            , 
  output               [0                                 :0]          c0_ddr3_cke              , 
  output               [0                                 :0]          c0_ddr3_ck_p             , 
  output               [0                                 :0]          c0_ddr3_ck_n             , 
  output               [0                                 :0]          c0_ddr3_cs_n             , 
  output               [0                                 :0]          c0_ddr3_odt              , 
  output               [2                                 :0]          c0_ddr3_ba               , 
  output               [1                                 :0]          c0_ddr3_dm               , 
  output               [14                                :0]          c0_ddr3_addr             , 

  output                                                               c0_ui_clk                , 
  output                                                               c0_ui_clk_sync_rst       , 
  output                                                               c0_init_calib_complete   , 
  output               [11                                :0]          c0_device_temp           , 

//--**********************************************************************    
	// user interface signals
// c0
  input                [C0_USER_NUM                     -1:0]          c0_user_clk_i            , 
  input                [C0_USER_NUM                     -1:0]          c0_user_rst_i            , 

  input                [C0_USER_NUM                     -1:0]          c0_user_cmd_en           , 
  input                [C0_USER_NUM*BURST_LEN_W         -1:0]          c0_user_busrt_length     , 
  input                [C0_USER_NUM*BURST_NUM_W         -1:0]          c0_user_busrt_num        , 
  input                [C0_USER_NUM*START_ADDR_W        -1:0]          c0_user_start_addr       , 
  input                [C0_USER_NUM*SKIP_ADDR_W         -1:0]          c0_user_skip_addr        , 
  output               [C0_USER_NUM                     -1:0]          c0_user_done             , 
  output               [C0_USER_NUM                     -1:0]          c0_user_cmd_tready       , 
  output               [C0_USER_NUM                     -1:0]          c0_user_dat_prog_full    , 

  input                [C0_WR_USER_NUM                  -1:0]          c0_user_wr_en            , 
  input                [C0_WR_USER_NUM*C0_WR_DATA_WIDTH -1:0]          c0_user_wr_data          , 

  input                [C0_RD_USER_NUM                  -1:0]          c0_user_rd_en            , 
  output               [C0_RD_USER_NUM                  -1:0]          c0_user_rd_empty         , 
  output               [C0_RD_USER_NUM                  -1:0]          c0_user_rd_rdy           , 
  output               [C0_RD_USER_NUM                  -1:0]          c0_user_rvld             , 
  output               [C0_RD_USER_NUM*C0_RD_DATA_WIDTH -1:0]          c0_user_rdata
);

//-----------------------------------------------------------------------------------//
//Parameter definitions
//-----------------------------------------------------------------------------------//
localparam          LP_DDR_UNIT_DW    = 16 ; 
localparam          LP_DDR_BURST_NUM  = 8  ; 

localparam          LP_UI_PRD         = 10 ; 
localparam          LP_DDR_DATA_WIDTH = 128; 
localparam          LP_ADDR_W         = 29 ; 

localparam          LP_ADDR_STEP      = LP_DDR_DATA_WIDTH/LP_DDR_UNIT_DW  ; 
localparam          LP_DATA_END_TYPE  = LP_DDR_DATA_WIDTH/LP_DDR_UNIT_DW/LP_DDR_BURST_NUM; 
//localparam          LP_ADDR_STEP      = 8  ; 
//localparam          LP_DATA_END_TYPE  = 1  ; 

localparam          LP_WAIT_END_CYCLE = 1  ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                                              w_ddr_en         ; 
wire          [2                     :0]          w_ddr_cmd        ; 
wire          [LP_ADDR_W           -1:0]          w_ddr_addr       ; 
wire                                              w_ddr_rdy        ; 
wire                                              w_ddr_wdf_rdy    ; 
wire                                              w_ddr_wdata_vld  ; 
wire                                              w_ddr_wdata_end  ; 
wire          [LP_DDR_DATA_WIDTH   -1:0]          w_ddr_wdata      ; 
wire          [LP_DDR_DATA_WIDTH/8 -1:0]          w_ddr_mask       ; 
wire                                              w_ddr_rdata_vld  ; 
wire          [LP_DDR_DATA_WIDTH   -1:0]          w_ddr_rdata      ; 
wire                                              w_ddr_rdata_end  ; 

//-----------------------------------------------------------------------------------//
//Logic Function
//-----------------------------------------------------------------------------------//

ddr_process#(
     .WR_MODE                ( WR_MODE                ),//support "block" ,"break" 
     .RD_MODE                ( RD_MODE                ),//support "block" ,"break" 
     .WR_TIME_MODE           ( WR_TIME_MODE           ),//break write process select
                                                        //support "time" unit:ns ,or "cycle" 
     .WR_WAIT_TIME           ( WR_WAIT_TIME           ),//break write process time,unit:ns or cycle
     .WR_USER_NUM            ( C0_WR_USER_NUM         ),
     .RD_USER_NUM            ( C0_RD_USER_NUM         ),
     .USER_NUM               ( C0_USER_NUM            ),
     .CMD_MODE               ( CMD_MODE               ),//support "SINGLE","STORE"
     .WR_DATA_WIDTH          ( C0_WR_DATA_WIDTH       ),
     .RD_DATA_WIDTH          ( C0_RD_DATA_WIDTH       ),
     .START_ADDR_W           ( START_ADDR_W           ),
     .SKIP_ADDR_W            ( SKIP_ADDR_W            ),
     .BURST_LEN_W            ( BURST_LEN_W            ),
     .BURST_NUM_W            ( BURST_NUM_W            ),
     .CMD_FIFO_DEPTH         ( CMD_FIFO_DEPTH         ),
     .CMD_FIFO_PROG_FULL     ( CMD_FIFO_PROG_FULL     ),//cmd arbit level up num
     .WR_DATA_FIFO_DEPTH     ( WR_DATA_FIFO_DEPTH     ),//usr write port depth
     .WR_DATA_FIFO_PROG_FULL ( WR_DATA_FIFO_PROG_FULL ),
     .RD_DATA_FIFO_DEPTH     ( RD_DATA_FIFO_DEPTH     ),//usr read port depth
     .RD_DATA_FIFO_RDY_NUM   ( RD_DATA_FIFO_RDY_NUM   ),//user_rd_data_rdy=1 when fifo save RD_DATA_FIFO_RDY_NUM num
     .RD_DATA_FIFO_PROG_FULL ( RD_DATA_FIFO_PROG_FULL ),

     .UI_PRD                 ( LP_UI_PRD              ),//ui_clk period,unit:ns
     .DDR_DATA_WIDTH         ( LP_DDR_DATA_WIDTH      ),
     .ADDR_STEP              ( LP_ADDR_STEP           ),
     .DATA_END_TYPE          ( LP_DATA_END_TYPE       ),
     .ADDR_W                 ( LP_ADDR_W              ),
     .WAIT_END_CYCLE         ( LP_WAIT_END_CYCLE      ) 
)
u_c0_ddr_process
(
  //----------------------------
  //-  user interface signals  -
  //----------------------------
     .user_clk_i         ( c0_user_clk_i         ),//[ I] ,               C0_USER_NUM-bit
     .user_rst_i         ( c0_user_rst_i         ),//[ I] ,               C0_USER_NUM-bit

     .user_cmd_en        ( c0_user_cmd_en        ),//[ I] ,               C0_USER_NUM-bit
     .user_burst_length  ( c0_user_busrt_length  ),//[ I] ,   BURST_LEN_W*C0_USER_NUM-bit
     .user_burst_num     ( c0_user_busrt_num     ),//[ I] ,   BURST_NUM_W*C0_USER_NUM-bit
     .user_start_addr    ( c0_user_start_addr    ),//[ I] ,  START_ADDR_W*C0_USER_NUM-bit
     .user_skip_addr     ( c0_user_skip_addr     ),//[ I] ,   SKIP_ADDR_W*C0_USER_NUM-bit
     .user_cmd_tready    ( c0_user_cmd_tready    ),//[ O] ,               C0_USER_NUM-bit
     .user_done          ( c0_user_done          ),//[ O] ,               C0_USER_NUM-bit
     .user_dat_prog_full ( c0_user_dat_prog_full ),//[ O] ,               C0_USER_NUM-bit

     .user_data_wr_en    ( c0_user_wr_en         ),//[ I] ,            C0_WR_USER_NUM-bit
     .user_wr_data       ( c0_user_wr_data       ),//[ I] , DATA_WIDTH*C0_WR_USER_NUM-bit

     .user_data_rd_en    ( c0_user_rd_en         ),//[ I] ,            C0_RD_USER_NUM-bit
     .user_data_rd_empty ( c0_user_rd_empty      ),//[ O] ,            C0_RD_USER_NUM-bit
     .user_rd_data_rdy   ( c0_user_rd_rdy        ),//[ O] ,            C0_RD_USER_NUM-bit
     .user_rd_data_vld   ( c0_user_rvld          ),//[ O] ,            C0_RD_USER_NUM-bit
     .user_rd_data       ( c0_user_rdata         ),//[ O] , DATA_WIDTH*C0_RD_USER_NUM-bit
  //----------------------------
  //-  ddr interface           -
  //----------------------------
     .ddr_clk_i          ( c0_ui_clk             ),//[ I] ,                      1-bit
     .ddr_rst_i          ( c0_ui_clk_sync_rst    ),//[ I] ,                      1-bit
     .ddr_en             ( w_ddr_en              ),//[ O] ,                      1-bit
     .ddr_cmd            ( w_ddr_cmd             ),//[ O] ,                      3-bit
     .ddr_addr           ( w_ddr_addr            ),//[ O] ,                 ADDR_W-bit
     .ddr_rdy            ( w_ddr_rdy             ),//[ I] ,                      1-bit
     .ddr_wdf_rdy        ( w_ddr_wdf_rdy         ),//[ I] ,                      1-bit

     .ddr_wdata_vld      ( w_ddr_wdata_vld       ),//[ O] ,                      1-bit
     .ddr_wdata_end      ( w_ddr_wdata_end       ),//[ O] ,                      1-bit
     .ddr_wdata          ( w_ddr_wdata           ),//[ O] ,         DDR_DATA_WIDTH-bit
     .ddr_mask           ( w_ddr_mask            ),//[ O] ,       DDR_DATA_WIDTH/8-bit

     .ddr_rdata_vld      ( w_ddr_rdata_vld       ),//[ I] ,                      1-bit
     .ddr_rdata          ( w_ddr_rdata           ),//[ I] ,         DDR_DATA_WIDTH-bit
     .ddr_rdata_end      ( w_ddr_rdata_end       ) //[ I] ,                      1-bit
);


mig_7series_0 u_mig_7series_0(
// Memory interface ports
     .ddr3_dq             ( c0_ddr3_dq             ),
     .ddr3_dqs_p          ( c0_ddr3_dqs_p          ),
     .ddr3_dqs_n          ( c0_ddr3_dqs_n          ),
   
     .ddr3_reset_n        ( c0_ddr3_reset_n        ),
     .ddr3_we_n           ( c0_ddr3_we_n           ),
     .ddr3_ras_n          ( c0_ddr3_ras_n          ),
     .ddr3_cas_n          ( c0_ddr3_cas_n          ),
     .ddr3_cke            ( c0_ddr3_cke            ),
     .ddr3_ck_p           ( c0_ddr3_ck_p           ),
     .ddr3_ck_n           ( c0_ddr3_ck_n           ),
//    .ddr3_cs_n               (c0_ddr3_cs_n               ),
     .ddr3_odt            ( c0_ddr3_odt            ),
     .ddr3_ba             ( c0_ddr3_ba             ),
     .ddr3_dm             ( c0_ddr3_dm             ),
     .ddr3_addr           ( c0_ddr3_addr           ),

// Apcation interface ports
     .app_cmd             ( w_ddr_cmd              ),
     .app_rdy             ( w_ddr_rdy              ),
     .app_wdf_rdy         ( w_ddr_wdf_rdy          ),
     .app_en              ( w_ddr_en               ),
   
     .app_addr            ( w_ddr_addr             ),
     .app_wdf_data        ( w_ddr_wdata            ),
     .app_wdf_mask        ( w_ddr_mask             ),
     .app_wdf_end         ( w_ddr_wdata_end        ),
     .app_wdf_wren        ( w_ddr_wdata_vld        ),
    
     .app_rd_data         ( w_ddr_rdata            ),
     .app_rd_data_end     ( w_ddr_rdata_end        ),
     .app_rd_data_valid   ( w_ddr_rdata_vld        ),

     .app_sr_req          ( 1'b0                   ),
     .app_ref_req         ( 1'b0                   ),
     .app_zq_req          ( 1'b0                   ),
    
     .app_sr_active       (                        ),
     .app_ref_ack         (                        ),
     .app_zq_ack          (                        ),
    
     .ui_clk              ( c0_ui_clk              ),
     .ui_clk_sync_rst     ( c0_ui_clk_sync_rst     ),
     .init_calib_complete ( c0_init_calib_complete ),
//  device tempreture
//    .device_temp             (c0_device_temp             ),

    // System Clock Ports
     .sys_clk_i           ( sys_clk_i              ),

    // Reference Clock Ports
     .clk_ref_i           ( clk_ref_i              ),
     .sys_rst             ( sys_rst                ) 
);

endmodule
