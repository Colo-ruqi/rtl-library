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

interface cfg_port
#(
  parameter          P_DATA_WIDTH8  = 8 , 
  parameter          P_DATA_WIDTH16 = 16, 
  parameter          P_DATA_WIDTH32 = 32, 
  parameter          P_LVDS_DLY_DW  = 3 , 
  parameter          P_MODE_DW      = 1 , 
  parameter          P_FINE_DLY_DW  = 5 , 
  parameter          P_LVDS_SYNC_DW = 7 
);
//   wire                                         work_busy                     ; 
//   reg                                          work_start               = 'd0; 
//   reg                                          work_stop                = 'd0; 
//   reg                                          usr_rst                  = 'd0; 
//   reg           [P_MODE_DW      -1:0]          work_mode                = 'd0; //0:master ,1:slv ,2:tdc
//   reg           [P_DATA_WIDTH8  -1:0]          work_frame               = 'd0; 

//   reg           [P_DATA_WIDTH8  -1:0]          cfg_tdc_coarse_dly       = 'd0; 
//   reg           [P_FINE_DLY_DW  -1:0]          cfg_tdc_fine_dly         = 'd0; //only support 0~93
//   reg           [P_FINE_DLY_DW  -1:0]          cfg_tdc_start_compensate = 'd0; //only support 0~93
//   reg           [P_DATA_WIDTH8  -1:0]          cfg_pic_num              = 'd0; 
//   reg           [P_DATA_WIDTH16 -1:0]          cfg_slv_trg_width        = 'd0; //need lager than 4
//   reg           [P_DATA_WIDTH32 -1:0]          cfg_slv_trg_prd          = 'd0; //lager than 2500ns
//   wire                                         cfg_spi_sel                   ; //spi slave mux,0:SA2364 chip ,1:DAC chip

//  //------------------ data rcv ------------------------------//
//   reg                                          cfg_fake_en              = 'd0; 
//   reg                                          cfg_data_type            = 'd0; //0:lvds rcv , 1:dvp rcv
//   reg           [P_DATA_WIDTH32 -1:0]          cfg_data_byte            = 'd0; 
//   reg           [P_DATA_WIDTH32 -1:0]          cfg_wr_byte              = 'd0; 
//   reg           [P_DATA_WIDTH16 -1:0]          cfg_slot_num             = 'd0; 
//   reg           [P_LVDS_DLY_DW  -1:0]          cfg_lvds_tap             = 'd0; 
//   reg           [P_LVDS_SYNC_DW -1:0]          cfg_vld_sav              = 'd0; 
//   reg           [P_LVDS_SYNC_DW -1:0]          cfg_vld_eav              = 'd0; 
//   reg           [P_LVDS_SYNC_DW -1:0]          cfg_invld_sav            = 'd0; 
//   reg           [P_LVDS_SYNC_DW -1:0]          cfg_invld_eav            = 'd0; 
//   reg                                          cfg_lvds_type            = 'd0; //0:1C2D ,1:1C4D
//   reg                                          cfg_lvds_clk_sel         = 'd0; //0:rise edge first ,0:fall edge first
//   reg           [P_DATA_WIDTH16 -1:0]          cfg_lvds_tdc_pix_num     = 'd0; //use for dfx
//   reg                                          cfg_dvp_sync_pol         = 'd0; //0:low active ,1:high active
//   reg           [P_DATA_WIDTH32 -1:0]          cfg_wr_baseaddr          = 'd0; 

//  //------------------ IRQ ------------------------------//
//   wire          [P_DATA_WIDTH32 -1:0]          irq_pack_baseaddr             ;

   logic                                         work_busy                ; 
   logic                                         work_start               ; 
   logic                                         work_stop                ; 
   logic                                         usr_rst                  ; 
   logic          [P_MODE_DW      -1:0]          work_mode                ; //0:master ,1:slv ,2:tdc
   logic          [P_DATA_WIDTH8  -1:0]          work_frame               ; 

   logic          [P_DATA_WIDTH8  -1:0]          cfg_tdc_coarse_dly       ; 
   logic          [P_FINE_DLY_DW  -1:0]          cfg_tdc_fine_dly         ; //only support 0~93
   logic          [P_FINE_DLY_DW  -1:0]          cfg_tdc_start_compensate ; //only support 0~93
   logic          [P_DATA_WIDTH8  -1:0]          cfg_pic_num              ; 
   logic          [P_DATA_WIDTH16 -1:0]          cfg_slv_trg_width        ; //need lager than 4
   logic          [P_DATA_WIDTH32 -1:0]          cfg_slv_trg_prd          ; //lager than 2500ns
   logic                                         cfg_spi_sel              ; //spi slave mux,0:SA2364 chip ,1:DAC chip

  //logic--------------- data rcv ------------------------------//
   logic                                         cfg_fake_en              ; 
   logic                                         cfg_data_type            ; //0:lvds rcv , 1:dvp rcv
   logic          [P_DATA_WIDTH32 -1:0]          cfg_data_byte            ; 
   logic          [P_DATA_WIDTH32 -1:0]          cfg_wr_byte              ; 
   logic          [P_DATA_WIDTH16 -1:0]          cfg_slot_num             ; 
   logic          [P_LVDS_DLY_DW  -1:0]          cfg_lvds_tap             ; 
   logic          [P_LVDS_SYNC_DW -1:0]          cfg_vld_sav              ; 
   logic          [P_LVDS_SYNC_DW -1:0]          cfg_vld_eav              ; 
   logic          [P_LVDS_SYNC_DW -1:0]          cfg_invld_sav            ; 
   logic          [P_LVDS_SYNC_DW -1:0]          cfg_invld_eav            ; 
   logic                                         cfg_lvds_type            ; //0:1C2D ,1:1C4D
   logic                                         cfg_lvds_clk_sel         ; //0:rise edge first ,0:fall edge first
   logic          [P_DATA_WIDTH16 -1:0]          cfg_lvds_tdc_pix_num     ; //use for dfx
   logic                                         cfg_dvp_sync_pol         ; //0:low active ,1:high active
   logic          [P_DATA_WIDTH32 -1:0]          cfg_wr_baseaddr          ; 

  //logic--------------- IRQ ------------------------------//
   logic          [P_DATA_WIDTH32 -1:0]          irq_pack_baseaddr        ;

  modport cfg_master
  (
  input            work_busy                , 
  output           work_start               , 
  output           work_stop                , 
  output           usr_rst                  , 
  output           work_mode                , //0:master ,1:slv ,2:tdc
  output           work_frame               , 

  output           cfg_tdc_coarse_dly       , 
  output           cfg_tdc_fine_dly         , //only support 0~93
  output           cfg_tdc_start_compensate , //only support 0~93
  output           cfg_pic_num              , 
  output           cfg_slv_trg_width        , //need lager than 4
  output           cfg_slv_trg_prd          , //lager than 2500ns
  output           cfg_spi_sel              , //spi slave mux,0:SA2364 chip ,1:DAC chip

  //-------------------- data rcv --------------------------------//
  output           cfg_fake_en              , 
  output           cfg_data_type            , //0:lvds rcv , 1:dvp rcv
  output           cfg_data_byte            , 
  output           cfg_wr_byte              , 
  output           cfg_slot_num             , 
  output           cfg_lvds_tap             , 
  output           cfg_vld_sav              , 
  output           cfg_vld_eav              , 
  output           cfg_invld_sav            , 
  output           cfg_invld_eav            , 
  output           cfg_lvds_type            , //0:1C2D ,1:1C4D
  output           cfg_lvds_clk_sel         , //0:rise edge first ,0:fall edge first
  output           cfg_lvds_tdc_pix_num     , //use for dfx
  output           cfg_dvp_sync_pol         , //0:low active ,1:high active
  output           cfg_wr_baseaddr          , 

  //-------------------- IRQ --------------------------------//
  input            irq_pack_baseaddr         
  );

  modport cfg_slv
  (
  output          work_busy                , 
  input           work_start               , 
  input           work_stop                , 
  input           usr_rst                  , 
  input           work_mode                , //0:master ,1:slv ,2:tdc
  input           work_frame               , 

  input           cfg_tdc_coarse_dly       , 
  input           cfg_tdc_fine_dly         , //only support 0~93
  input           cfg_tdc_start_compensate , //only support 0~93
  input           cfg_pic_num              , 
  input           cfg_slv_trg_width        , //need lager than 4
  input           cfg_slv_trg_prd          , //lager than 2500ns
  input           cfg_spi_sel              , //spi slave mux,0:SA2364 chip ,1:DAC chip

  //-------------------- data rcv --------------------------------//
  input           cfg_fake_en              , 
  input           cfg_data_type            , //0:lvds rcv , 1:dvp rcv
  input           cfg_data_byte            , 
  input           cfg_wr_byte              , 
  input           cfg_slot_num             , 
  input           cfg_lvds_tap             , 
  input           cfg_vld_sav              , 
  input           cfg_vld_eav              , 
  input           cfg_invld_sav            , 
  input           cfg_invld_eav            , 
  input           cfg_lvds_type            , //0:1C2D ,1:1C4D
  input           cfg_lvds_clk_sel         , //0:rise edge first ,0:fall edge first
  input           cfg_lvds_tdc_pix_num     , //use for dfx
  input           cfg_dvp_sync_pol         , //0:low active ,1:high active
  input           cfg_wr_baseaddr          , 

  //-------------------- IRQ --------------------------------//
  input            irq_pack_baseaddr         
  );

  modport cfg_device
  (
  input           work_busy                , 
  input           work_start               , 
  input           work_stop                , 
  input           usr_rst                  , 
  input           work_mode                , //0:master ,1:slv ,2:tdc
  input           work_frame               , 

  input           cfg_tdc_coarse_dly       , 
  input           cfg_tdc_fine_dly         , //only support 0~93
  input           cfg_tdc_start_compensate , //only support 0~93
  input           cfg_pic_num              , 
  input           cfg_slv_trg_width        , //need lager than 4
  input           cfg_slv_trg_prd          , //lager than 2500ns
  input           cfg_spi_sel              , //spi slave mux,0:SA2364 chip ,1:DAC chip

  //-------------------- data rcv --------------------------------//
  input           cfg_fake_en              , 
  input           cfg_data_type            , //0:lvds rcv , 1:dvp rcv
  input           cfg_data_byte            , 
  input           cfg_wr_byte              , 
  input           cfg_slot_num             , 
  input           cfg_lvds_tap             , 
  input           cfg_vld_sav              , 
  input           cfg_vld_eav              , 
  input           cfg_invld_sav            , 
  input           cfg_invld_eav            , 
  input           cfg_lvds_type            , //0:1C2D ,1:1C4D
  input           cfg_lvds_clk_sel         , //0:rise edge first ,0:fall edge first
  input           cfg_lvds_tdc_pix_num     , //use for dfx
  input           cfg_dvp_sync_pol         , //0:low active ,1:high active
  input           cfg_wr_baseaddr          , 

  //-------------------- IRQ --------------------------------//
  output          irq_pack_baseaddr         
  );
endinterface
