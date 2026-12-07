//////////////////////////////////////////////////////////////
//Copyright(C)[2025][HIKVISION]
//Company:      hikvision
//Engineer:     yanruqi
//Created Time: 2025/05/30 21:39
//Design Name: drv_dly_fine.v
//Module Name: 
//Target Devices: Ultrascale
//Tool Versions: Vivado 2021.2
//Descriprition:
//  
//Additional Comments :
//      V0.5.0  2025/05/30 21:39 yanruqi
//              1. create file
////////////////////////////////////////////////////////////
module drv_dly_fine
#(
  parameter          P_CLK_FREQ = 200, // IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0).
  parameter          P_DLY_DW   = 7   
)
(
  input  wire                                   clk          , 
  input  wire                                   rst          , 

  input  wire                                   i_dly_load   , 
  input  wire          [P_DLY_DW -1:0]          i_dly_num    , //only support 7 bit:0~93 ,unit:78ps
  input  wire                                   i_dly_src    , 

  output wire                                   o_sync_src   , 
  output wire                                   o_dly_dst     
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_IDELAY_GROUP          = "idelay2_group1"; // Fixed value. Keep the same with delay_ctrl
localparam          LP_CINVCTRL_SEL_MODE     = "FALSE"         ; // Enable dynamic clock inversion (FALSE, TRUE)
localparam          LP_HIGH_PERFORMANCE_MODE = "FALSE"         ; // Reduced jitter ("TRUE"), Reduced power ("FALSE")
localparam          LP_IDELAY_TYPE           = "VAR_LOAD"      ; // FIXED, VARIABLE, VAR_LOAD, VAR_LOAD_PIPE
localparam          LP_PIPE_SEL_MODE         = "FALSE"         ; // Select pipelined mode, FALSE, TRUE
localparam          LP_DELAY_SRC_MODE        = "DATAIN"        ; // Delay input type (IDATAIN, DATAIN)
localparam          LP_SIGNAL_PATTERN_MODE   = "DATA"          ; // Choose DATA or CLOCK input signal

localparam          LP_DELAY_DW              = 5               ; 
localparam          LP_IDLY_NUM              = 3               ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [LP_DELAY_DW -1:0]          r_tap_1st   = 'd0 ; 
reg           [LP_DELAY_DW -1:0]          r_tap_2nd   = 'd0 ; 
reg           [LP_DELAY_DW -1:0]          r_tap_3thrd = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//************************************ inst port ************************************//
wire          [LP_IDLY_NUM*LP_DELAY_DW -1:0]          w_stop_tap      ; 
wire          [LP_IDLY_NUM               :0]          w_stop_fine_dly ; 

//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

(* IODELAY_GROUP =  LP_IDELAY_GROUP *) // Specifies group name for associated IDELAYs/ODELAYs and IDELAYCTRL
IDELAYCTRL 
u000_idelayctrl_inst
(
  .RDY    (     ),// 1-bit output: Ready output
  .REFCLK ( clk ),// 1-bit input: Reference clock input
  .RST    ( rst ) // 1-bit input: Active high reset input
);

//##[LP_DELAY_DW]
always@(posedge clk) begin
  if(i_dly_num >= 'd31) begin
    r_tap_1st <= 'd31;
  end
  else begin
    r_tap_1st <= i_dly_num;
  end
end

always@(posedge clk) begin
  if(i_dly_num >= 'd62) begin
    r_tap_2nd <= 'd31;
  end
  else if(i_dly_num <= 'd31) begin
    r_tap_2nd <= 'd0;
  end
  else begin
    r_tap_2nd <= i_dly_num - 'd31;
  end
end

always@(posedge clk) begin
  if(i_dly_num <= 'd62) begin
    r_tap_3thrd <= 'd0;
  end
  else begin
    r_tap_3thrd <= i_dly_num - 'd62;
  end
end

//##[LP_IDLY_NUM*LP_DELAY_DW]
assign w_stop_tap  = {r_tap_3thrd ,r_tap_2nd ,r_tap_1st};

//************************************************************************************
//**                            TDC STOP DELAY                                      **
//************************************************************************************
//##[LP_IDLY_NUM+1]
assign w_stop_fine_dly[0] = i_dly_src;

genvar i;
generate
  for(i = 0 ; i < LP_IDLY_NUM; i = i + 1) begin : stop_dly

    (* IODELAY_GROUP = LP_IDELAY_GROUP *) // Specifies group name for associated IDELAYs/ODELAYs and IDELAYCTRL
    IDELAYE2 
    #(
     .CINVCTRL_SEL          ( LP_CINVCTRL_SEL_MODE     ),// Enable dynamic clock inversion (FALSE, TRUE)
     .DELAY_SRC             ( LP_DELAY_SRC_MODE        ),// Delay input (IDATAIN, DATAIN)
     .HIGH_PERFORMANCE_MODE ( LP_HIGH_PERFORMANCE_MODE ),// Reduced jitter ("TRUE"), Reduced power ("FALSE")
     .IDELAY_TYPE           ( LP_IDELAY_TYPE           ),// FIXED, VARIABLE, VAR_LOAD, VAR_LOAD_PIPE
     .IDELAY_VALUE          ( 0                        ),// Input delay tap setting (0-31)       
     .PIPE_SEL              ( LP_PIPE_SEL_MODE         ),// Select pipelined mode, FALSE, TRUE
     .REFCLK_FREQUENCY      ( P_CLK_FREQ               ),// IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0).
     .SIGNAL_PATTERN        ( LP_SIGNAL_PATTERN_MODE   ) // DATA, CLOCK input signal
    )
    u002_stop_dly 
    (
         .CNTVALUEOUT (                                          ),// 5-bit output: Counter value output
         .DATAOUT     ( w_stop_fine_dly[i+1]                     ),// 1-bit output: Delayed data output
         .C           ( clk                                      ),// 1-bit input: Clock input
         .CE          ( 1'd0                                     ),// 1-bit input: Active high enable increment/decrement input
         .CINVCTRL    ( 1'd0                                     ),// 1-bit input: Dynamic clock inversion input
         .CNTVALUEIN  ( w_stop_tap[i*LP_DELAY_DW +: LP_DELAY_DW] ),// 5-bit input: Counter value input
         .DATAIN      ( w_stop_fine_dly[i]                       ),// 1-bit input: Internal delay data input
         .IDATAIN     ( 1'd0                                     ),// 1-bit input: Data input from the I/O  
         .INC         ( 1'd0                                     ),// 1-bit input: Increment / Decrement tap delay input
         .LD          ( i_dly_load                               ),// 1-bit input: Load IDELAY_VALUE input
         .LDPIPEEN    ( 1'd0                                     ),// 1-bit input: Enable PIPELINE register to load data input
         .REGRST      ( 1'd0                                     ) // 1-bit input: Active-high reset tap-delay input
    );

  end
endgenerate

assign o_dly_dst  = w_stop_fine_dly[LP_IDLY_NUM];
assign o_sync_src = i_dly_src;

endmodule
