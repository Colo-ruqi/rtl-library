//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2025/12/05 14:29
//File Name:    oversamp4x_template_top.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:settings in Synthesis Options: -bufg set 0
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
/////////////////////////////////////////////////////////////
module mmcme2_drp_top
#(
  parameter          P_BUF_IN       = "BUFG"    , // BUFG: Use bufg ; NONE:connect directly
  parameter          P_DRP_EN       = 1         , // 0:only configure clk , 1:use drp
  parameter          P_USE_BUFG     = 7'b0000000, //7bit ,0:clk use in logic , 1:clk output fpga
  parameter          P_USE_ODDR     = 7'b0000000, //7bit ,0:clk use in logic , 1:clk output fpga
  parameter          P_FALLB_BUFG   = "BUFG"    , // BUFG: Use bufg ; NONE:connect directly
  parameter          P_DIV_NUM      = 1         , //support 1 to 106
  parameter          P_MULT_NUM     = 10.000    , //support 2 to 64, or 2.000 to 64.000,incrememts of 0.125
  parameter          P_CLKIN_PERIOD = 10.000    , //Value from 0.968 to 100.000. Set the period (ns) of input clocks
  parameter          P_CLK0_DIV_F   = 1.000     , //support 1 to 128, or 2.000 to 128.000 incrememts of 0.125
  parameter          P_CLK1_DIV     = 1         , //support 1 to 128
  parameter          P_CLK2_DIV     = 1         , //support 1 to 128
  parameter          P_CLK3_DIV     = 1         , //support 1 to 128
  parameter          P_CLK4_DIV     = 1         , //support 1 to 128
  parameter          P_CLK5_DIV     = 1         , //support 1 to 128
  parameter          P_CLK6_DIV     = 1         , //support 1 to 128
  parameter          P_FINE_PS      = 7'b0000000, //7bit ,1:use fine ps
  parameter          P_CLK0_PHASE   = 90.000    , 
  parameter          P_CLK1_PHASE   = 90.000    , 
  parameter          P_CLK2_PHASE   = 90.000    , 
  parameter          P_CLK3_PHASE   = 90.000    , 
  parameter          P_CLK4_PHASE   = 90.000    , 
  parameter          P_CLK5_PHASE   = 90.000    , 
  parameter          P_CLK6_PHASE   = 90.000    , 
  parameter          P_CFG_DW       = 9          
)
(
(* clock_buffer_type = "none" *)  input  wire                                   clk               , 
  input  wire                                   rst               , 

  /**************************************** usr cfg ****************************************/
  output wire                                   o_dr_rdy          , //ready to reconfiguration
  input  wire                                   i_dr_sof          , 
  input  wire          [P_CFG_DW -1:0]          i_cfg_mult        , //only support 2 to 64
  input  wire          [P_CFG_DW -1:0]          i_cfg_clkin_div   , //only support 1 to 106

  input  wire          [P_CFG_DW -1:0]          i_cfg_clk0_div    , //only support 1 to 128
  input  wire          [P_CFG_DW -1:0]          i_cfg_clk1_div    , //only support 1 to 128
  input  wire          [P_CFG_DW -1:0]          i_cfg_clk2_div    , //only support 1 to 128
  input  wire          [P_CFG_DW -1:0]          i_cfg_clk3_div    , //only support 1 to 128
  input  wire          [P_CFG_DW -1:0]          i_cfg_clk4_div    , //only support 1 to 128
  input  wire          [P_CFG_DW -1:0]          i_cfg_clk5_div    , //only support 1 to 128
  input  wire          [P_CFG_DW -1:0]          i_cfg_clk6_div    , //only support 1 to 128

/**************************************** clk output ****************************************/ 
  output wire                                   o_lock            , //in clk domain
  output wire                                   o_clk_out0        , 
  output wire                                   o_clk_out1        , 
  output wire                                   o_clk_out2        , 
  output wire                                   o_clk_out3        , 
  output wire                                   o_clk_out4        , 
  output wire                                   o_clk_out5        , 
  output wire                                   o_clk_out6        , 
  output wire          [6          :0]          o_clk_rst         , 

/**************************************** phase fine shift ****************************************/ 
  input  wire                                   i_ps_clk          , 
  input  wire                                   i_psincdec        , 
  input  wire                                   i_psen            , 
  output wire                                   o_psdone          , 

/**************************************** dfx ****************************************/ 
  output wire                                   o_monitor_rst     , 
  output wire                                   o_dfx_mult_err     
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_DRP_ADDR_DW   = 7                              ; 
localparam          LP_DRP_DAT_DW    = 16                             ; 
localparam          LP_BANDWIDTH     = "OPTIMIZED"                    ; //"HIGH", "LOW" or "OPTIMIZED"
localparam          LP_COMPENSATION  = (P_BUF_IN == "BUFG") ? "BUF_IN" :
                                       (P_BUF_IN == "NONE") ? "ZHOLD"  :
                                       "INTERNAL"; //"ZHOLD", "EXTERNAL", "INTERNAL" or "BUF_IN"

localparam          LP_CLK0_USE_FINE = P_FINE_PS[0] ? "TRUE" : "FALSE"; 
localparam          LP_CLK1_USE_FINE = P_FINE_PS[1] ? "TRUE" : "FALSE"; 
localparam          LP_CLK2_USE_FINE = P_FINE_PS[2] ? "TRUE" : "FALSE"; 
localparam          LP_CLK3_USE_FINE = P_FINE_PS[3] ? "TRUE" : "FALSE"; 
localparam          LP_CLK4_USE_FINE = P_FINE_PS[4] ? "TRUE" : "FALSE"; 
localparam          LP_CLK5_USE_FINE = P_FINE_PS[5] ? "TRUE" : "FALSE"; 
localparam          LP_CLK6_USE_FINE = P_FINE_PS[6] ? "TRUE" : "FALSE"; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//************************************ inst port ************************************//
wire                                         w_mmcm_clkfb   ; 
//(* clock_buffer_type = "none" *) wire          [6                :0]          s_mmcm_clk     ; 
wire          [6                :0]          s_mmcm_clk     ; 
wire          [6                :0]          s_glb_clk      ; 
wire          [6                :0]          s_oddr_clk     ; 

wire                                         w_clkin        ; 
wire                                         w_glb_clkin    ; 
wire                                         w_glb_clkfb    ; 

wire                                         w_mmcm_locked  ; 
wire                                         w_mmcm_drdy    ; 
wire                                         rst_mmcm       ; 

wire          [LP_DRP_DAT_DW  -1:0]          w_mmcm_dout    ; 
wire          [LP_DRP_DAT_DW  -1:0]          w_mmcm_di      ; 
wire          [LP_DRP_ADDR_DW -1:0]          w_mmcm_daddr   ; 
wire                                         w_mmcm_den     ; 
wire                                         w_mmcm_dwe     ; 

//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
BUFG BUFG_IN    (.O (w_glb_clkin),   .I (clk));

genvar i;
generate 
  if(P_BUF_IN == "BUFG") begin : u_bufgin
    assign w_clkin = w_glb_clkin;
  end
  else if(P_BUF_IN == "NONE") begin : u_direct
    assign w_clkin = clk;
  end
endgenerate

generate 
  for(i = 0 ; i < 7; i = i + 1) begin : bufg_inst

    if(P_USE_BUFG[i])
    begin
      BUFG BUFG_CLK  (.O (s_glb_clk[i]),   .I (s_mmcm_clk[i]));

      reset_gen
      #(
     .P_SRC_ACTIVE ( "LOW"  ),//support "LOW","HIGH"
     .P_DST_ACTIVE ( "HIGH" ) //support "LOW","HIGH"
      )
      u_reset_gen
      (
        .i_dest_clk ( s_glb_clk[i]  ),//[ I] , 1-bit
        .i_src_rst  ( w_mmcm_locked ),//[ I] , 1-bit
        .o_dest_rst ( o_clk_rst[i]  ) //[ O] , 1-bit
      ); 

    end
    else
    begin
      assign s_glb_clk[i] = s_mmcm_clk[i];
      assign o_clk_rst[i] = 'd0;
    end

    if(P_USE_ODDR[i])
    begin : u_output_register
      // ODDR registers used to output clocks
      ODDR ODDR_CLK0 (.Q(s_oddr_clk[i]), .C(s_glb_clk[i]), .CE(1'b1), .D1(1'b1), .D2(1'b0), .R(rst), .S(1'b0));
    end
    else
    begin : u_logic_use
      assign s_oddr_clk[i] = s_glb_clk[i];
    end

  end
endgenerate
//assign s_oddr_clk = s_glb_clk;

assign o_clk_out0 = s_oddr_clk[0];
assign o_clk_out1 = s_oddr_clk[1];
assign o_clk_out2 = s_oddr_clk[2];
assign o_clk_out3 = s_oddr_clk[3];
assign o_clk_out4 = s_oddr_clk[4];
assign o_clk_out5 = s_oddr_clk[5];
assign o_clk_out6 = s_oddr_clk[6];

generate
  if(((LP_COMPENSATION == "BUF_IN") && P_USE_BUFG[0]) || ((LP_COMPENSATION == "ZHOLD") && P_USE_BUFG[0])) begin
    BUFG BUFG_IN    (.O (w_glb_clkfb),   .I (w_mmcm_clkfb));
  end
  else if(P_FALLB_BUFG == "BUFG")
  begin
    BUFG BUFG_IN    (.O (w_glb_clkfb),   .I (w_mmcm_clkfb));
  end
  else if(P_FALLB_BUFG == "NONE") begin
    assign w_glb_clkfb = w_mmcm_clkfb;
  end
endgenerate
//    assign w_glb_clkfb = w_mmcm_clkfb;

//  BANDWIDTH:              : "HIGH", "LOW" or "OPTIMIZED"
//  DIVCLK_DIVIDE           : Value from 1 to 106
//  CLKFBOUT_MULT_F         : Value from 2 to 64
//  CLKFBOUT_PHASE          :
//  CLKFBOUT_USE_FINE_PS    : "TRUE" or "FALSE",
//  CLKIN1_PERIOD           : Value from 0.968 to 100.000. Set the period (ns) of input clocks
//  REF_JITTER1             :
//  CLKIN2_PERIOD           :
//  REF_JITTER2             :
//  CLKOUT parameters:
//  DIVIDE                  : Value from 1 to 128
//  DUTY_CYCLE              : 0.01 to 0.99 - This is dependent on the divide value.
//  PHASE                   : 0.0 to 360.0 - This is dependent on the divide value.
//  USE_FINE_PS             : TRUE or FALSE
//  Misc parameters
//  COMPENSATION
//  STARTUP_WAIT

MMCME2_ADV #(
     .BANDWIDTH            ( LP_BANDWIDTH     ),
     .DIVCLK_DIVIDE        ( P_DIV_NUM        ),
     .CLKFBOUT_MULT_F      ( P_MULT_NUM       ),
     .CLKFBOUT_PHASE       ( 0.0              ),
     .CLKFBOUT_USE_FINE_PS ( "FALSE"          ),
     .CLKIN1_PERIOD        ( P_CLKIN_PERIOD   ),
     .REF_JITTER1          ( 0.010            ),
     .CLKIN2_PERIOD        ( 10.000           ),
     .REF_JITTER2          ( 0.010            ),
     .CLKOUT0_DIVIDE_F     ( P_CLK0_DIV_F     ),
     .CLKOUT0_DUTY_CYCLE   ( 0.5              ),
     .CLKOUT0_PHASE        ( P_CLK0_PHASE     ),
     .CLKOUT0_USE_FINE_PS  ( LP_CLK0_USE_FINE ),
     .CLKOUT1_DIVIDE       ( P_CLK1_DIV       ),
     .CLKOUT1_DUTY_CYCLE   ( 0.5              ),
     .CLKOUT1_PHASE        ( P_CLK1_PHASE     ),
     .CLKOUT1_USE_FINE_PS  ( LP_CLK1_USE_FINE ),
     .CLKOUT2_DIVIDE       ( P_CLK2_DIV       ),
     .CLKOUT2_DUTY_CYCLE   ( 0.5              ),
     .CLKOUT2_PHASE        ( P_CLK2_PHASE     ),
     .CLKOUT2_USE_FINE_PS  ( LP_CLK2_USE_FINE ),
     .CLKOUT3_DIVIDE       ( P_CLK3_DIV       ),
     .CLKOUT3_DUTY_CYCLE   ( 0.5              ),
     .CLKOUT3_PHASE        ( P_CLK3_PHASE     ),
     .CLKOUT3_USE_FINE_PS  ( LP_CLK3_USE_FINE ),
     .CLKOUT4_DIVIDE       ( P_CLK4_DIV       ),
     .CLKOUT4_DUTY_CYCLE   ( 0.5              ),
     .CLKOUT4_PHASE        ( P_CLK4_PHASE     ),
     .CLKOUT4_USE_FINE_PS  ( LP_CLK4_USE_FINE ),
     .CLKOUT4_CASCADE      ( "FALSE"          ),
     .CLKOUT5_DIVIDE       ( P_CLK5_DIV       ),
     .CLKOUT5_DUTY_CYCLE   ( 0.5              ),
     .CLKOUT5_PHASE        ( P_CLK5_PHASE     ),
     .CLKOUT5_USE_FINE_PS  ( LP_CLK5_USE_FINE ),
     .CLKOUT6_DIVIDE       ( P_CLK6_DIV       ),
     .CLKOUT6_DUTY_CYCLE   ( 0.5              ),
     .CLKOUT6_PHASE        ( P_CLK6_PHASE     ),
     .CLKOUT6_USE_FINE_PS  ( LP_CLK6_USE_FINE ),
     .COMPENSATION         ( LP_COMPENSATION  ),
     .STARTUP_WAIT         ( "FALSE"          ) 
) 
u000_CMT_ADV
(
     .CLKFBOUT     ( w_mmcm_clkfb  ),
     .CLKFBOUTB    (               ),
     .CLKFBSTOPPED (               ),
     .CLKINSTOPPED (               ),
     .CLKOUT0      ( s_mmcm_clk[0] ),
     .CLKOUT0B     (               ),
     .CLKOUT1      ( s_mmcm_clk[1] ),
     .CLKOUT1B     (               ),
     .CLKOUT2      ( s_mmcm_clk[2] ),
     .CLKOUT2B     (               ),
     .CLKOUT3      ( s_mmcm_clk[3] ),
     .CLKOUT3B     (               ),
     .CLKOUT4      ( s_mmcm_clk[4] ),
     .CLKOUT5      ( s_mmcm_clk[5] ),
     .CLKOUT6      ( s_mmcm_clk[6] ),
     .DO           ( w_mmcm_dout   ),
     .DRDY         ( w_mmcm_drdy   ),
     .DADDR        ( w_mmcm_daddr  ),
     .DCLK         ( w_clkin       ),
     .DEN          ( w_mmcm_den    ),
     .DI           ( w_mmcm_di     ),
     .DWE          ( w_mmcm_dwe    ),
     .LOCKED       ( w_mmcm_locked ),
     .CLKFBIN      ( w_glb_clkfb   ),
     .CLKIN1       ( w_clkin       ),
     .CLKIN2       ( 'd0           ),
     .CLKINSEL     ( 1'b1          ),
     .PSDONE       ( o_psdone      ),
     .PSCLK        ( i_ps_clk      ),
     .PSEN         ( i_psen        ),
     .PSINCDEC     ( i_psincdec    ),
     .PWRDWN       ( 1'b0          ),
     .RST          ( rst_mmcm      ) 
);

//   PLLE2_ADV #(
//      .BANDWIDTH( LP_BANDWIDTH     ),  // OPTIMIZED, HIGH, LOW
//      .CLKFBOUT_MULT( P_MULT_NUM       ),        // Multiply value for all CLKOUT, (2-64)
//      .CLKFBOUT_PHASE(0.0),     // Phase offset in degrees of CLKFB, (-360.000-360.000).
//      // CLKIN_PERIOD: Input clock period in nS to ps resolution (i.e. 33.333 is 30 MHz).
//      .CLKIN1_PERIOD( P_CLKIN_PERIOD   ),
//      .CLKIN2_PERIOD( 10.000           ),
//      // CLKOUT0_DIVIDE - CLKOUT5_DIVIDE: Divide amount for CLKOUT (1-128)
//      .CLKOUT0_DIVIDE( P_CLK0_DIV_F     ),
//      .CLKOUT1_DIVIDE( P_CLK1_DIV       ),
//      .CLKOUT2_DIVIDE( P_CLK2_DIV       ),
//      .CLKOUT3_DIVIDE( P_CLK3_DIV       ),
//      .CLKOUT4_DIVIDE( P_CLK4_DIV       ),
//      .CLKOUT5_DIVIDE( P_CLK5_DIV       ),
//      // CLKOUT0_DUTY_CYCLE - CLKOUT5_DUTY_CYCLE: Duty cycle for CLKOUT outputs (0.001-0.999).
//      .CLKOUT0_DUTY_CYCLE(0.5),
//      .CLKOUT1_DUTY_CYCLE(0.5),
//      .CLKOUT2_DUTY_CYCLE(0.5),
//      .CLKOUT3_DUTY_CYCLE(0.5),
//      .CLKOUT4_DUTY_CYCLE(0.5),
//      .CLKOUT5_DUTY_CYCLE(0.5),
//      // CLKOUT0_PHASE - CLKOUT5_PHASE: Phase offset for CLKOUT outputs (-360.000-360.000).
//      .CLKOUT0_PHASE( P_CLK0_PHASE     ),
//      .CLKOUT1_PHASE( P_CLK1_PHASE     ),
//      .CLKOUT2_PHASE( P_CLK2_PHASE     ),
//      .CLKOUT3_PHASE( P_CLK3_PHASE     ),
//      .CLKOUT4_PHASE( P_CLK4_PHASE     ),
//      .CLKOUT5_PHASE( P_CLK5_PHASE     ),
//      .COMPENSATION( LP_COMPENSATION  ),   // ZHOLD, BUF_IN, EXTERNAL, INTERNAL
//      .DIVCLK_DIVIDE( P_DIV_NUM        ),        // Master division value (1-56)
//      // REF_JITTER: Reference input jitter in UI (0.000-0.999).
//      .REF_JITTER1( 0.010            ),
//      .REF_JITTER2( 0.010            ),
//      .STARTUP_WAIT("FALSE")    // Delay DONE until PLL Locks, ("TRUE"/"FALSE")
//   )
//   u000_CMT_ADV (
//      // Clock Outputs: 1-bit (each) output: User configurable clock outputs
//      .CLKOUT0( s_mmcm_clk[0] ),   // 1-bit output: CLKOUT0
//      .CLKOUT1( s_mmcm_clk[1] ),   // 1-bit output: CLKOUT1
//      .CLKOUT2( s_mmcm_clk[2] ),   // 1-bit output: CLKOUT2
//      .CLKOUT3( s_mmcm_clk[3] ),   // 1-bit output: CLKOUT3
//      .CLKOUT4( s_mmcm_clk[4] ),   // 1-bit output: CLKOUT4
//      .CLKOUT5( s_mmcm_clk[5] ),   // 1-bit output: CLKOUT5
//      // DRP Ports: 16-bit (each) output: Dynamic reconfiguration ports
//      .DO( w_mmcm_dout   ),             // 16-bit output: DRP data
//      .DRDY( w_mmcm_drdy   ),         // 1-bit output: DRP ready
//      // Feedback Clocks: 1-bit (each) output: Clock feedback ports
//      .CLKFBOUT( w_mmcm_clkfb  ), // 1-bit output: Feedback clock
//      .LOCKED( w_mmcm_locked ),     // 1-bit output: LOCK
//      // Clock Inputs: 1-bit (each) input: Clock inputs
//      .CLKIN1( w_clkin       ),     // 1-bit input: Primary clock
//      .CLKIN2( 'd0              ),     // 1-bit input: Secondary clock
//      // Control Ports: 1-bit (each) input: PLL control ports
//      .CLKINSEL( 1'b1          ), // 1-bit input: Clock select, High=CLKIN1 Low=CLKIN2
//      .PWRDWN( 1'b0          ),     // 1-bit input: Power-down
//      .RST( rst_mmcm      ),           // 1-bit input: Reset
//      // DRP Ports: 7-bit (each) input: Dynamic reconfiguration ports
//      .DADDR( w_mmcm_daddr  ),       // 7-bit input: DRP address
//      .DCLK( w_clkin       ),         // 1-bit input: DRP clock
//      .DEN( w_mmcm_den    ),           // 1-bit input: DRP enable
//      .DI( w_mmcm_di     ),             // 16-bit input: DRP data
//      .DWE( w_mmcm_dwe    ),           // 1-bit input: DRP write enable
//      // Feedback Clocks: 1-bit (each) input: Clock feedback ports
//      .CLKFBIN( w_glb_clkfb   )    // 1-bit input: Feedback clock
//   );

generate 
if(P_DRP_EN)
begin : use_drp_drv
  mmcme2_drp_drv
  #(
    // Possible values are: "LOW", "LOW_SS", "HIGH" and "OPTIMIZED"
       .P_BANDWIDTH   ( LP_BANDWIDTH   ),
       .P_DRP_ADDR_DW ( LP_DRP_ADDR_DW ),
       .P_DRP_DAT_DW  ( LP_DRP_DAT_DW  ),
       .P_CFG_DW      ( P_CFG_DW       ) 
  )
  u001_mmcme2_drp_drv
  (
     .clk                ( w_glb_clkin        ),//[ I] ,             1-bit
     .rst                ( rst                ),//[ I] ,             1-bit
  
     .o_dr_rdy           ( o_dr_rdy           ),//[ O] ,             1-bit: ready to reconfiguration
     .i_dr_sof           ( i_dr_sof           ),//[ I] ,             1-bit
     .i_cfg_mult         ( i_cfg_mult         ),//[ I] ,      P_CFG_DW-bit: only support 2 to 64
     .i_cfg_clkin_div    ( i_cfg_clkin_div    ),//[ I] ,      P_CFG_DW-bit: only support 1 to 106
//     .i_cfg_mult_frac    ( i_cfg_mult_frac    ),//[ I] ,      P_CFG_DW-bit: only support 0 to 875 ,step 125
//     .i_cfg_mult_frac_en ( i_cfg_mult_frac_en ),//[ I] ,      P_CFG_DW-bit
  
     .i_cfg_clk0_div     ( i_cfg_clk0_div     ),//[ I] ,      P_CFG_DW-bit: only support 1 to 128
     .i_cfg_clk1_div     ( i_cfg_clk1_div     ),//[ I] ,      P_CFG_DW-bit: only support 1 to 128
     .i_cfg_clk2_div     ( i_cfg_clk2_div     ),//[ I] ,      P_CFG_DW-bit: only support 1 to 128
     .i_cfg_clk3_div     ( i_cfg_clk3_div     ),//[ I] ,      P_CFG_DW-bit: only support 1 to 128
     .i_cfg_clk4_div     ( i_cfg_clk4_div     ),//[ I] ,      P_CFG_DW-bit: only support 1 to 128
     .i_cfg_clk5_div     ( i_cfg_clk5_div     ),//[ I] ,      P_CFG_DW-bit: only support 1 to 128
     .i_cfg_clk6_div     ( i_cfg_clk6_div     ),//[ I] ,      P_CFG_DW-bit: only support 1 to 128
  
     .i_mmcm_drdy        ( w_mmcm_drdy        ),//[ I] ,             1-bit
     .i_mmcm_dout        ( w_mmcm_dout        ),//[ I] ,  P_DRP_DAT_DW-bit
     .i_mmcm_locked      ( w_mmcm_locked      ),//[ I] ,             1-bit
     .o_mmcm_den         ( w_mmcm_den         ),//[ O] ,             1-bit
     .o_mmcm_dwe         ( w_mmcm_dwe         ),//[ O] ,             1-bit
     .o_mmcm_daddr       ( w_mmcm_daddr       ),//[ O] , P_DRP_ADDR_DW-bit
     .o_mmcm_di          ( w_mmcm_di          ),//[ O] ,  P_DRP_DAT_DW-bit
     .o_rst_mmcm         ( rst_mmcm           ),//[ O] ,             1-bit
  
     .o_dfx_mult_err     ( o_dfx_mult_err     ) //[ O] ,             1-bit
  );
end
else
begin : none
  assign  o_dr_rdy     = 'd1;
  assign  w_mmcm_den   = 'd0;
  assign  w_mmcm_dwe   = 'd0;
  assign  w_mmcm_daddr = 'd0;
  assign  w_mmcm_di    = 'd0;
  assign  rst_mmcm     = rst;
  assign  o_dfx_mult_err = 'd0;
end
endgenerate

assign o_lock = w_mmcm_locked;
assign o_monitor_rst = rst_mmcm;

endmodule 

