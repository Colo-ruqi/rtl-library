module mmcme2_drp_drv
#(
  // Possible values are: "LOW", "LOW_SS", "HIGH" and "OPTIMIZED"
  parameter          P_BANDWIDTH   = "LOW", 
  parameter          P_DRP_ADDR_DW = 7    , 
  parameter          P_DRP_DAT_DW  = 16   , 
  parameter          P_CFG_DW      = 9     
)
(
  input  wire                                        clk                  , 
  input  wire                                        rst                  , 

  /**************************************** usr cfg ****************************************/
  output reg                                         o_dr_rdy        = 'd0, //ready to reconfiguration
  input  wire                                        i_dr_sof             , 
  input  wire          [P_CFG_DW      -1:0]          i_cfg_mult           , //only support 2 to 64
  input  wire          [P_CFG_DW      -1:0]          i_cfg_clkin_div      , //only support 1 to 106
//  input  wire          [P_CFG_DW -1:0]          i_cfg_mult_frac         , //only support 0 to 875 ,step 125
//  input  wire          [P_CFG_DW -1:0]          i_cfg_mult_frac_en      , 

  input  wire          [P_CFG_DW      -1:0]          i_cfg_clk0_div       , //only support 1 to 128
  input  wire          [P_CFG_DW      -1:0]          i_cfg_clk1_div       , //only support 1 to 128
  input  wire          [P_CFG_DW      -1:0]          i_cfg_clk2_div       , //only support 1 to 128
  input  wire          [P_CFG_DW      -1:0]          i_cfg_clk3_div       , //only support 1 to 128
  input  wire          [P_CFG_DW      -1:0]          i_cfg_clk4_div       , //only support 1 to 128
  input  wire          [P_CFG_DW      -1:0]          i_cfg_clk5_div       , //only support 1 to 128
  input  wire          [P_CFG_DW      -1:0]          i_cfg_clk6_div       , //only support 1 to 128

/**************************************** mmcm port ****************************************/ 
  input  wire                                        i_mmcm_drdy          , 
  input  wire          [P_DRP_DAT_DW  -1:0]          i_mmcm_dout          , 
  input  wire                                        i_mmcm_locked        , 
  output reg                                         o_mmcm_den      = 'd0, 
  output reg                                         o_mmcm_dwe      = 'd0, 
  output reg           [P_DRP_ADDR_DW -1:0]          o_mmcm_daddr    = 'd0, 
  output reg           [P_DRP_DAT_DW  -1:0]          o_mmcm_di       = 'd0, 
  output reg                                         o_rst_mmcm      = 'd0, 

/**************************************** dfx ****************************************/ 
  output wire                                        o_dfx_mult_err        
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_REG_NUM       = 23                  ; 
localparam          LP_REG_NUM_DW    = $clog2(LP_REG_NUM+1); 

localparam          FSM_IDLE         = 0                   ; 
localparam          FSM_WAIT_LOCK    = 1                   ; 
localparam          FSM_WAIT_CFG     = 2                   ; 
localparam          FSM_RD_REG       = 3                   ; 
localparam          FSM_RD_WAIT_DRDY = 4                   ; 
localparam          FSM_MASK_SET     = 5                   ; 
localparam          FSM_WR_REG       = 6                   ; 
localparam          FSM_WR_WAIT_DRDY = 7                   ; 
localparam          LP_FSM_NUM       = 8                   ; 
localparam          LP_STATE_DW      = $clog2(LP_FSM_NUM)  ; 

localparam          LP_ADDR_DW       = 6                   ; 
localparam          LP_LOCK_DW       = 40                  ; 
localparam          LP_FILTER_DW     = 10                  ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [5               :0]          r_high_time0    = 'd0 ; 
reg           [5               :0]          r_high_time1    = 'd0 ; 
reg           [5               :0]          r_high_time2    = 'd0 ; 
reg           [5               :0]          r_high_time3    = 'd0 ; 
reg           [5               :0]          r_high_time4    = 'd0 ; 
reg           [5               :0]          r_high_time5    = 'd0 ; 
reg           [5               :0]          r_high_time6    = 'd0 ; 
reg           [5               :0]          r_high_timefb   = 'd0 ; 
reg           [5               :0]          r_high_time_div = 'd0 ; 
reg           [5               :0]          r_low_time0     = 'd0 ; 
reg           [5               :0]          r_low_time1     = 'd0 ; 
reg           [5               :0]          r_low_time2     = 'd0 ; 
reg           [5               :0]          r_low_time3     = 'd0 ; 
reg           [5               :0]          r_low_time4     = 'd0 ; 
reg           [5               :0]          r_low_time5     = 'd0 ; 
reg           [5               :0]          r_low_time6     = 'd0 ; 
reg           [5               :0]          r_low_timefb    = 'd0 ; 
reg           [5               :0]          r_low_timef_div = 'd0 ; 
reg                                         r_no_count0     = 'd0 ; 
reg                                         r_no_count1     = 'd0 ; 
reg                                         r_no_count2     = 'd0 ; 
reg                                         r_no_count3     = 'd0 ; 
reg                                         r_no_count4     = 'd0 ; 
reg                                         r_no_count5     = 'd0 ; 
reg                                         r_no_count6     = 'd0 ; 
reg                                         r_no_countfb    = 'd0 ; 
reg                                         r_no_count_div  = 'd0 ; 
reg           [LP_ADDR_DW    -1:0]          r_rom_addr      = 'd0 ; 
reg           [LP_STATE_DW   -1:0]          state_c         = 'd0 ; 
reg           [LP_STATE_DW   -1:0]          state_n         = 'd0 ; 
reg           [LP_REG_NUM_DW -1:0]          r_reg_count     = 'd0 ; 
reg           [P_DRP_DAT_DW  -1:0]          r_cur_mask      = 'd0 ; 
reg           [P_DRP_DAT_DW  -1:0]          r_cur_dat       = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//************************************ inst port ************************************//
wire          [LP_LOCK_DW   -1:0]          w_lock_reg         ; 
wire          [LP_FILTER_DW -1:0]          w_filter_reg       ; 

//************************************ inst port ************************************//
wire          [2              :0]          w_phase_mux0       ; 
wire          [2              :0]          w_phase_mux1       ; 
wire          [2              :0]          w_phase_mux2       ; 
wire          [2              :0]          w_phase_mux3       ; 
wire          [2              :0]          w_phase_mux4       ; 
wire          [2              :0]          w_phase_mux5       ; 
wire          [2              :0]          w_phase_mux6       ; 
wire          [2              :0]          w_phase_mux_fb     ; 
wire                                       w_edge0            ; 
wire                                       w_edge1            ; 
wire                                       w_edge2            ; 
wire                                       w_edge3            ; 
wire                                       w_edge4            ; 
wire                                       w_edge5            ; 
wire                                       w_edge6            ; 
wire                                       w_edgefb           ; 
wire                                       w_edge_div         ; 
wire          [2              :0]          w_frac             ; 
wire          [2              :0]          w_fracfb           ; 
wire                                       w_frac_en          ; 
wire                                       w_frac_enfb        ; 
wire                                       w_frac_wf_r        ; 
wire                                       w_frac_wf_r_fb     ; 
wire          [1              :0]          w_mx               ; 
wire          [5              :0]          w_delay_time0      ; 
wire          [5              :0]          w_delay_time1      ; 
wire          [5              :0]          w_delay_time2      ; 
wire          [5              :0]          w_delay_time3      ; 
wire          [5              :0]          w_delay_time4      ; 
wire          [5              :0]          w_delay_time5      ; 
wire          [5              :0]          w_delay_time6      ; 
wire          [5              :0]          w_delay_timefb     ; 
wire          [2              :0]          w_phase_mux_f_clk0 ; 
wire          [2              :0]          w_phase_mux_f_fb   ; 
wire                                       w_frac_wf_f_clk0   ; 
wire                                       w_frac_wf_f_fb     ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk0_reg1        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk1_reg1        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk2_reg1        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk3_reg1        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk4_reg1        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk5_reg1        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk6_reg1        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clkfb_reg1       ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk0_reg2        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk1_reg2        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk2_reg2        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk3_reg2        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk4_reg2        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk5_reg2        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk6_reg2        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clkfb_reg2       ; 
wire          [P_DRP_DAT_DW -1:0]          w_div_reg          ; 
wire          [P_DRP_DAT_DW -1:0]          w_lock_reg1        ; 
wire          [P_DRP_DAT_DW -1:0]          w_lock_reg2        ; 
wire          [P_DRP_DAT_DW -1:0]          w_lock_reg3        ; 
wire          [P_DRP_DAT_DW -1:0]          w_filter_reg1      ; 
wire          [P_DRP_DAT_DW -1:0]          w_filter_reg2      ; 
wire          [P_DRP_DAT_DW -1:0]          w_power_reg        ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk0_reg1_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk1_reg1_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk2_reg1_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk3_reg1_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk4_reg1_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk5_reg1_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk6_reg1_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clkfb_reg1_mask  ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk0_reg2_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk1_reg2_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk2_reg2_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk3_reg2_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk4_reg2_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk5_reg2_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clk6_reg2_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_clkfb_reg2_mask  ; 
wire          [P_DRP_DAT_DW -1:0]          w_div_reg_mask     ; 
wire          [P_DRP_DAT_DW -1:0]          w_lock_reg1_mask   ; 
wire          [P_DRP_DAT_DW -1:0]          w_lock_reg23_mask  ; 
wire          [P_DRP_DAT_DW -1:0]          w_filter_reg1_mask ; 
wire          [P_DRP_DAT_DW -1:0]          w_filter_reg2_mask ; 
wire          [P_DRP_DAT_DW -1:0]          w_power_reg_mask   ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//************************************************************************************
//**     clkreg1 bitmap for clk0~clk6 and clkfb                                     **
//************************************************************************************

//##[3]
assign w_phase_mux0 = 3'd0;
assign w_phase_mux1 = 3'd0;
assign w_phase_mux2 = 3'd0;
assign w_phase_mux3 = 3'd0;
assign w_phase_mux4 = 3'd0;
assign w_phase_mux5 = 3'd0;
assign w_phase_mux6 = 3'd0;
assign w_phase_mux_fb = 3'd0;

//default 50% duty cycle ,if need duty cycle can reconfigure ,this logic code need change
//0 actuall num is 64
//##[6]
always@(posedge clk) begin
  r_high_time0 <= i_cfg_clk0_div[7] ? 'd0 : i_cfg_clk0_div[6:1];//if =128 ,then equals 64
  r_high_time1 <= i_cfg_clk1_div[7] ? 'd0 : i_cfg_clk1_div[6:1];
  r_high_time2 <= i_cfg_clk2_div[7] ? 'd0 : i_cfg_clk2_div[6:1];
  r_high_time3 <= i_cfg_clk3_div[7] ? 'd0 : i_cfg_clk3_div[6:1];
  r_high_time4 <= i_cfg_clk4_div[7] ? 'd0 : i_cfg_clk4_div[6:1];
  r_high_time5 <= i_cfg_clk5_div[7] ? 'd0 : i_cfg_clk5_div[6:1];
  r_high_time6 <= i_cfg_clk6_div[7] ? 'd0 : i_cfg_clk6_div[6:1];
  r_high_timefb <= i_cfg_mult[7] ? 'd0 : i_cfg_mult[6:1];
  r_high_time_div <= i_cfg_clkin_div[7] ? 'd0 : i_cfg_clkin_div[6:1];

  r_low_time0 <= i_cfg_clk0_div[7] ? 'd0 : (i_cfg_clk0_div[6:1] + i_cfg_clk0_div[0]);
  r_low_time1 <= i_cfg_clk1_div[7] ? 'd0 : (i_cfg_clk1_div[6:1] + i_cfg_clk1_div[0]);
  r_low_time2 <= i_cfg_clk2_div[7] ? 'd0 : (i_cfg_clk2_div[6:1] + i_cfg_clk2_div[0]);
  r_low_time3 <= i_cfg_clk3_div[7] ? 'd0 : (i_cfg_clk3_div[6:1] + i_cfg_clk3_div[0]);
  r_low_time4 <= i_cfg_clk4_div[7] ? 'd0 : (i_cfg_clk4_div[6:1] + i_cfg_clk4_div[0]);
  r_low_time5 <= i_cfg_clk5_div[7] ? 'd0 : (i_cfg_clk5_div[6:1] + i_cfg_clk5_div[0]);
  r_low_time6 <= i_cfg_clk6_div[7] ? 'd0 : (i_cfg_clk6_div[6:1] + i_cfg_clk6_div[0]);
  r_low_timefb <= i_cfg_mult[7] ? 'd0 : (i_cfg_mult[6:1] + i_cfg_mult[0]);
  r_low_timef_div <= i_cfg_clkin_div[7] ? 'd0 : (i_cfg_clkin_div[6:1] + i_cfg_clkin_div[0]);
end

//************************************************************************************
//**     clkreg2 bitmap for clk0~clk6 and clkfb                                     **
//************************************************************************************

//##[1]
assign  w_edge0 = i_cfg_clk0_div[0];
assign  w_edge1 = i_cfg_clk1_div[0];
assign  w_edge2 = i_cfg_clk2_div[0];
assign  w_edge3 = i_cfg_clk3_div[0];
assign  w_edge4 = i_cfg_clk4_div[0];
assign  w_edge5 = i_cfg_clk5_div[0];
assign  w_edge6 = i_cfg_clk6_div[0];
assign  w_edgefb = i_cfg_mult[0];
assign  w_edge_div = i_cfg_clkin_div[0];

always@(posedge clk) begin
  r_no_count0 <= (i_cfg_clk0_div[7:0] == 'd1) ? 'd1 : 'd0;
  r_no_count1 <= (i_cfg_clk1_div[7:0] == 'd1) ? 'd1 : 'd0;
  r_no_count2 <= (i_cfg_clk2_div[7:0] == 'd1) ? 'd1 : 'd0;
  r_no_count3 <= (i_cfg_clk3_div[7:0] == 'd1) ? 'd1 : 'd0;
  r_no_count4 <= (i_cfg_clk4_div[7:0] == 'd1) ? 'd1 : 'd0;
  r_no_count5 <= (i_cfg_clk5_div[7:0] == 'd1) ? 'd1 : 'd0;
  r_no_count6 <= (i_cfg_clk6_div[7:0] == 'd1) ? 'd1 : 'd0;
  r_no_countfb <= (i_cfg_mult[7:0] == 'd1) ? 'd1 : 'd0;
  r_no_count_div <= (i_cfg_clkin_div[7:0] == 'd1) ? 'd1 : 'd0;
end

//##[3]
assign w_frac  = 3'd0;
assign w_fracfb = 3'd0;

//##[1]
assign w_frac_en  = 1'b0;
assign w_frac_enfb = 1'b0;

assign w_frac_wf_r  = 1'b0;
assign w_frac_wf_r_fb  = 1'b0;

//##[2]
assign w_mx = 2'b00;

//##[6]
assign w_delay_time0 = 6'd0;
assign w_delay_time1 = 6'd0;
assign w_delay_time2 = 6'd0;
assign w_delay_time3 = 6'd0;
assign w_delay_time4 = 6'd0;
assign w_delay_time5 = 6'd0;
assign w_delay_time6 = 6'd0;
assign w_delay_timefb = 6'd0;

//************************************************************************************
//**                clk0 and clkfb frac portion                                     **
//************************************************************************************

//##[3]
assign w_phase_mux_f_clk0 = 3'd0;
assign w_phase_mux_f_fb   = 3'd0;

//##[1]
assign w_frac_wf_f_clk0 = 1'b0;
assign w_frac_wf_f_fb   = 1'b0;

//************************************************************************************
//**           clk0~6 and clkfb Reg                                                 **
//************************************************************************************
//##[P_DRP_DAT_DW]
assign w_clk0_reg1 = {w_phase_mux0, 1'b0 ,r_high_time0 ,r_low_time0};
assign w_clk1_reg1 = {w_phase_mux1, 1'b0 ,r_high_time1 ,r_low_time1};
assign w_clk2_reg1 = {w_phase_mux2, 1'b0 ,r_high_time2 ,r_low_time2};
assign w_clk3_reg1 = {w_phase_mux3, 1'b0 ,r_high_time3 ,r_low_time3};
assign w_clk4_reg1 = {w_phase_mux4, 1'b0 ,r_high_time4 ,r_low_time4};
assign w_clk5_reg1 = {w_phase_mux5, 1'b0 ,r_high_time5 ,r_low_time5};
assign w_clk6_reg1 = {w_phase_mux6, 1'b0 ,r_high_time6 ,r_low_time6};
assign w_clkfb_reg1 = {w_phase_mux_fb, 1'b0 ,r_high_timefb ,r_low_timefb};

assign w_clk0_reg2 = {1'b0 ,w_frac ,w_frac_en ,w_frac_wf_r ,w_mx , w_edge0, r_no_count0, w_delay_time0};
assign w_clk1_reg2 = {6'd0 ,w_mx , w_edge1, r_no_count1, w_delay_time1};
assign w_clk2_reg2 = {6'd0 ,w_mx , w_edge2, r_no_count2, w_delay_time2};
assign w_clk3_reg2 = {6'd0 ,w_mx , w_edge3, r_no_count3, w_delay_time3};
assign w_clk4_reg2 = {6'd0 ,w_mx , w_edge4, r_no_count4, w_delay_time4};
assign w_clk5_reg2 = {2'd0 ,w_phase_mux_f_clk0 ,w_frac_wf_f_clk0 ,w_mx , w_edge5, r_no_count5, w_delay_time5};
assign w_clk6_reg2 = {2'd0 ,w_phase_mux_f_fb ,w_frac_wf_f_fb ,w_mx , w_edge6, r_no_count6, w_delay_time6};
assign w_clkfb_reg2 = {1'b0 ,w_fracfb ,w_frac_enfb ,w_frac_wf_r_fb ,w_mx , w_edgefb, r_no_countfb, w_delay_timefb};

assign w_div_reg = {2'd0 ,w_edge_div ,r_no_count_div ,r_high_time_div ,r_low_timef_div};

//************************************************************************************
//**           PowerReg, lockReg and FilterReg ,do not modify                       **
//************************************************************************************
//##[P_DRP_DAT_DW]
assign w_lock_reg1 = {6'd0 ,w_lock_reg[29:20]};
assign w_lock_reg2 = {1'b0 ,w_lock_reg[34:30] ,w_lock_reg[9:0]};
assign w_lock_reg3 = {1'b0 ,w_lock_reg[39:35] ,w_lock_reg[19:10]};

assign w_filter_reg1 = {w_filter_reg[9], 2'h0, w_filter_reg[8:7], 2'h0, w_filter_reg[6], 8'h00 };
assign w_filter_reg2 = {w_filter_reg[5], 2'h0, w_filter_reg[4:3], 2'h0, w_filter_reg[2:1], 2'h0, w_filter_reg[0], 4'h0 };

assign w_power_reg = 16'hFFFF;

//************************************************************************************
//**                    look up table                                               **
//************************************************************************************

//##[LP_ADDR_DW]
always@(posedge clk) begin
  r_rom_addr <= i_cfg_mult - 'd1;
end

mmcme2_lookup
#(
     .P_BANDWIDTH ( P_BANDWIDTH  ),
     .P_ADDR_DW   ( LP_ADDR_DW   ),//only 6
     .P_LOCK_DW   ( LP_LOCK_DW   ),
     .P_FILTER_DW ( LP_FILTER_DW ) 
)
u000_mmcme2_lookup
(
     .clk           ( clk          ),//[ I] ,           1-bit
     .rst           ( rst          ),//[ I] ,           1-bit
     .i_lock_addr   ( r_rom_addr   ),//[ I] ,   P_ADDR_DW-bit
     .i_filter_addr ( r_rom_addr   ),//[ I] ,   P_ADDR_DW-bit
     .o_lock_reg    ( w_lock_reg   ),//[ O] ,   P_LOCK_DW-bit
     .o_filter_reg  ( w_filter_reg ) //[ O] , P_FILTER_DW-bit
);

//************************************************************************************
//**                    MASK set                                                    **
//************************************************************************************
//1:retain the previous value ;0:need update
//##[P_DRP_DAT_DW]
assign w_clk0_reg1_mask = {3'h7 ,1'b1 ,{12{i_cfg_clk0_div[P_CFG_DW-1]}}};
assign w_clk1_reg1_mask = {3'h7 ,1'b1 ,{12{i_cfg_clk1_div[P_CFG_DW-1]}}};
assign w_clk2_reg1_mask = {3'h7 ,1'b1 ,{12{i_cfg_clk2_div[P_CFG_DW-1]}}};
assign w_clk3_reg1_mask = {3'h7 ,1'b1 ,{12{i_cfg_clk3_div[P_CFG_DW-1]}}};
assign w_clk4_reg1_mask = {3'h7 ,1'b1 ,{12{i_cfg_clk4_div[P_CFG_DW-1]}}};
assign w_clk5_reg1_mask = {3'h7 ,1'b1 ,{12{i_cfg_clk5_div[P_CFG_DW-1]}}};
assign w_clk6_reg1_mask = {3'h7 ,1'b1 ,{12{i_cfg_clk6_div[P_CFG_DW-1]}}};
assign w_clkfb_reg1_mask = {3'h7 ,1'b1 ,{12{i_cfg_mult[P_CFG_DW-1]}}};

assign w_clk0_reg2_mask = {1'b1 ,3'h7 ,1'b1 ,1'b1 ,2'h0 ,{2{i_cfg_clk0_div[P_CFG_DW-1]}} ,6'h3F};
assign w_clk1_reg2_mask = {6'h3F ,2'h0 ,{2{i_cfg_clk1_div[P_CFG_DW-1]}} ,6'h3F};
assign w_clk2_reg2_mask = {6'h3F ,2'h0 ,{2{i_cfg_clk2_div[P_CFG_DW-1]}} ,6'h3F};
assign w_clk3_reg2_mask = {6'h3F ,2'h0 ,{2{i_cfg_clk3_div[P_CFG_DW-1]}} ,6'h3F};
assign w_clk4_reg2_mask = {6'h3F ,2'h0 ,{2{i_cfg_clk4_div[P_CFG_DW-1]}} ,6'h3F};
assign w_clk5_reg2_mask = {2'h3 ,3'h7 , 1'b1 ,2'h0 ,{2{i_cfg_clk5_div[P_CFG_DW-1]}} ,6'h3F};
assign w_clk6_reg2_mask = {2'h3 ,3'h7 , 1'b1 ,2'h0 ,{2{i_cfg_clk6_div[P_CFG_DW-1]}} ,6'h3F};
assign w_clkfb_reg2_mask = {1'b1 ,3'h7 ,1'b1 ,1'b1 ,2'h0 ,{2{i_cfg_mult[P_CFG_DW-1]}} ,6'h3F};

assign w_div_reg_mask = {2'h3 ,{14{i_cfg_clkin_div[P_CFG_DW-1]}}};

assign w_lock_reg1_mask  = {6'h3F ,{10{i_cfg_mult[P_CFG_DW-1]}}};
assign w_lock_reg23_mask = {1'b1 ,{15{i_cfg_mult[P_CFG_DW-1]}}};

assign w_filter_reg1_mask = {i_cfg_mult[P_CFG_DW-1] ,2'h3 ,{2{i_cfg_mult[P_CFG_DW-1]}} ,2'h3 ,i_cfg_mult[P_CFG_DW-1] ,8'hFF};
assign w_filter_reg2_mask = {i_cfg_mult[P_CFG_DW-1] ,2'h3 ,{2{i_cfg_mult[P_CFG_DW-1]}} ,2'h3 , {2{i_cfg_mult[P_CFG_DW-1]}} ,2'h3 ,i_cfg_mult[P_CFG_DW-1] ,4'hF};

assign w_power_reg_mask = 16'h0;

//************************************************************************************
//**                        Logic Design                                            **
//************************************************************************************

//##[LP_STATE_DW]
always@(posedge clk) begin
  state_c <= rst ? FSM_IDLE : state_n;
end

always@(*) begin
  case(state_c)

    FSM_IDLE : begin
      state_n = FSM_WAIT_LOCK;
    end

    FSM_WAIT_LOCK : begin
      if(i_mmcm_locked) begin
        state_n = FSM_WAIT_CFG;
      end
      else begin
        state_n = FSM_WAIT_LOCK;
      end
    end

    FSM_WAIT_CFG : begin
      if(i_dr_sof) begin
        state_n = FSM_RD_REG;
      end
      else begin
        state_n = FSM_WAIT_CFG;
      end
    end

    FSM_RD_REG : begin
      state_n = FSM_RD_WAIT_DRDY;
    end

    FSM_RD_WAIT_DRDY : begin
      if(i_mmcm_drdy) begin
        state_n = FSM_MASK_SET;
      end
      else begin
        state_n = FSM_RD_WAIT_DRDY;
      end
    end

    FSM_MASK_SET : begin
      state_n = FSM_WR_REG;
    end

    FSM_WR_REG : begin
      state_n = FSM_WR_WAIT_DRDY;
    end

    FSM_WR_WAIT_DRDY : begin
      if(i_mmcm_drdy && (r_reg_count == LP_REG_NUM)) begin
        state_n = FSM_WAIT_LOCK;
      end
      else if(i_mmcm_drdy) begin
        state_n = FSM_RD_REG;
      end
      else begin
        state_n = FSM_WR_WAIT_DRDY;
      end
    end

    default : begin
      state_n = FSM_IDLE;
    end
  endcase
end

always@(posedge clk) begin
  case(state_c)
    FSM_IDLE : begin
      o_rst_mmcm <= 'd1;
    end
    FSM_WAIT_LOCK : begin
      o_rst_mmcm <= 'd0;
    end
    FSM_RD_REG : begin
      o_rst_mmcm <= 'd1;
    end
    default : begin
      o_rst_mmcm <= o_rst_mmcm;
    end
  endcase
end

//##[LP_REG_NUM_DW]
always@(posedge clk) begin
  case(state_c)
    FSM_WAIT_LOCK : begin
      r_reg_count <= 'd0;
    end
    FSM_WR_REG : begin
      r_reg_count <= r_reg_count + 'd1;
    end
    default : begin
      r_reg_count <= r_reg_count;
    end
  endcase
end

always@(posedge clk) begin
  case(state_c)
    FSM_RD_REG : begin
      o_mmcm_den <= 'd1;
    end
    FSM_MASK_SET : begin
      o_mmcm_den <= 'd1;
    end
    default : begin
      o_mmcm_den <= 'd0;
    end
  endcase
end

always@(posedge clk) begin
  case(r_reg_count)
    'd0 : begin
      o_mmcm_daddr <= 'h28;//power
    end
    'd1 : begin
      o_mmcm_daddr <= 'h8;//clk0 reg1
    end
    'd2 : begin
      o_mmcm_daddr <= 'h9;//clk0 reg2
    end
    'd3 : begin
      o_mmcm_daddr <= 'hA;//clk1 reg1
    end
    'd4 : begin
      o_mmcm_daddr <= 'hB;//clk1 reg2
    end
    'd5 : begin
      o_mmcm_daddr <= 'hC;//clk2 reg1
    end
    'd6 : begin
      o_mmcm_daddr <= 'hD;//clk2 reg2
    end
    'd7 : begin
      o_mmcm_daddr <= 'hE;//clk3 reg1
    end
    'd8 : begin
      o_mmcm_daddr <= 'hF;//clk3 reg2
    end
    'd9 : begin
      o_mmcm_daddr <= 'h10;//clk4 reg1
    end
    'd10 : begin
      o_mmcm_daddr <= 'h11;//clk4 reg2
    end
    'd11 : begin
      o_mmcm_daddr <= 'h6;//clk5 reg1
    end
    'd12 : begin
      o_mmcm_daddr <= 'h7;//clk5 reg2
    end
    'd13 : begin
      o_mmcm_daddr <= 'h12;//clk6 reg1
    end
    'd14 : begin
      o_mmcm_daddr <= 'h13;//clk6 reg2
    end
    'd15 : begin
      o_mmcm_daddr <= 'h14;//clkfb reg1
    end
    'd16 : begin
      o_mmcm_daddr <= 'h15;//clkfb reg2
    end
    'd17 : begin
      o_mmcm_daddr <= 'h16;//div reg
    end
    'd18 : begin
      o_mmcm_daddr <= 'h18;//lock reg1
    end
    'd19 : begin
      o_mmcm_daddr <= 'h19;//lock reg2
    end
    'd20 : begin
      o_mmcm_daddr <= 'h1A;//lock reg3
    end
    'd21 : begin
      o_mmcm_daddr <= 'h4E;//filter reg1
    end
    'd22 : begin
      o_mmcm_daddr <= 'h4F;//filter reg2
    end
    default : begin
      o_mmcm_daddr <= o_mmcm_daddr;
    end
  endcase
end

//##[P_DRP_DAT_DW]
always@(posedge clk) begin
  case(r_reg_count)
    'd0 : begin
      r_cur_mask <= w_power_reg_mask;//power
      r_cur_dat  <= w_power_reg;
    end
    'd1 : begin
      r_cur_mask <= w_clk0_reg1_mask;//clk0 reg1
      r_cur_dat  <= w_clk0_reg1;
    end
    'd2 : begin
      r_cur_mask <= w_clk0_reg2_mask;//clk0 reg2
      r_cur_dat  <= w_clk0_reg2;
    end
    'd3 : begin
      r_cur_mask <= w_clk1_reg1_mask;//clk1 reg1
      r_cur_dat  <= w_clk1_reg1;
    end
    'd4 : begin
      r_cur_mask <= w_clk1_reg2_mask;//clk1 reg2
      r_cur_dat  <= w_clk1_reg2;
    end
    'd5 : begin
      r_cur_mask <= w_clk2_reg1_mask;//clk2 reg1
      r_cur_dat  <= w_clk2_reg1;
    end
    'd6 : begin
      r_cur_mask <= w_clk2_reg2_mask;//clk2 reg2
      r_cur_dat  <= w_clk2_reg2;
    end
    'd7 : begin
      r_cur_mask <= w_clk3_reg1_mask;//clk3 reg1
      r_cur_dat  <= w_clk3_reg1;
    end
    'd8 : begin
      r_cur_mask <= w_clk3_reg2_mask;//clk3 reg2
      r_cur_dat  <= w_clk3_reg2;
    end
    'd9 : begin
      r_cur_mask <= w_clk4_reg1_mask;//clk4 reg1
      r_cur_dat  <= w_clk4_reg1;
    end
    'd10 : begin
      r_cur_mask <= w_clk4_reg2_mask;//clk4 reg2
      r_cur_dat  <= w_clk4_reg2;
    end
    'd11 : begin
      r_cur_mask <= w_clk5_reg1_mask;//clk5 reg1
      r_cur_dat  <= w_clk5_reg1;
    end
    'd12 : begin
      r_cur_mask <= w_clk5_reg2_mask;//clk5 reg2
      r_cur_dat  <= w_clk5_reg2;
    end
    'd13 : begin
      r_cur_mask <= w_clk6_reg1_mask;//clk6 reg1
      r_cur_dat  <= w_clk6_reg1;
    end
    'd14 : begin
      r_cur_mask <= w_clk6_reg2_mask;//clk6 reg2
      r_cur_dat  <= w_clk6_reg2;
    end
    'd15 : begin
      r_cur_mask <= w_clkfb_reg1_mask;//clkfb reg1
      r_cur_dat  <= w_clkfb_reg1;
    end
    'd16 : begin
      r_cur_mask <= w_clkfb_reg2_mask;//clkfb reg2
      r_cur_dat  <= w_clkfb_reg2;
    end
    'd17 : begin
      r_cur_mask <= w_div_reg_mask;//div reg
      r_cur_dat  <= w_div_reg;
    end
    'd18 : begin
      r_cur_mask <= w_lock_reg1_mask;//lock reg1
      r_cur_dat  <= w_lock_reg1;
    end
    'd19 : begin
      r_cur_mask <= w_lock_reg23_mask;//lock reg2
      r_cur_dat  <= w_lock_reg2;
    end
    'd20 : begin
      r_cur_mask <= w_lock_reg23_mask;//lock reg3
      r_cur_dat  <= w_lock_reg3;
    end
    'd21 : begin
      r_cur_mask <= w_filter_reg1_mask;//filter reg1
      r_cur_dat  <= w_filter_reg1;
    end
    'd22 : begin
      r_cur_mask <= w_filter_reg2_mask;//filter reg2
      r_cur_dat  <= w_filter_reg2;
    end
    default : begin
      r_cur_mask <= r_cur_mask;
      r_cur_dat  <= r_cur_dat;
    end
  endcase
end

always@(posedge clk) begin
  o_mmcm_di <= (r_cur_mask & i_mmcm_dout) | ((~r_cur_mask) & r_cur_dat);
end

always@(posedge clk) begin
  case(state_c)
    FSM_MASK_SET : begin
      o_mmcm_dwe <= 'd1;
    end
    default : begin
      o_mmcm_dwe <= 'd0;
    end
  endcase
end

always@(posedge clk) begin
  o_dr_rdy <= (state_c == FSM_WAIT_LOCK) && i_mmcm_locked;
end

endmodule 

