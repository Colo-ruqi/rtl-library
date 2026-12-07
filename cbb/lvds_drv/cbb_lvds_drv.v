//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/04/10 14:06
//File Name:    cbb_lvds_drv.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:1.Recommend MAX P_DAT_FREQ = 1/(2*LP_SETUP_TAP_RE*LP_IDLY_PRECI+2*LP_HOLD_TAP_RE*LP_IDLY_PRECI)
//              2.Only supports when P_SYNC_DW is an integer multiple of P_DATAWIDTH, and P_SYNC_DW >= P_DATAWIDTH
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
//`define LVDS_DRV_DBG
module cbb_lvds_drv
#(
  parameter          P_IDELAY_CTRL_INST = 1    , 
  parameter          P_USE_BUFG         = 1    , //1:o_dat_clk use bufg
  parameter          P_REF_FREQ         = 200  , 
  parameter          P_DAT_FREQ         = 300  , 
  parameter          P_DATA_TYPE        = "DDR", //suport"DDR","SDR"
  parameter          P_SYNC_DW          = 40   , 
  parameter          P_LANE_NUM         = 8    , 
  parameter          P_DATAWIDTH        = 10    
)
(
  input                                                       i_ref_clk         , 
  input                                                       i_ref_clk_rst     , 
  output                                                      o_idly_ctrl_rdy   , 
  input                                                       i_lvds_clk_p      , 
  input                                                       i_lvds_clk_n      , 
  input                                                       i_rst             , 
  input                [P_SYNC_DW              -1:0]          i_sync_code       , 
//  input                [P_LANE_NUM*P_SYNC_DW   -1:0]          i_sync_code       , 
  input                [P_LANE_NUM             -1:0]          i_rxd_p           , 
  input                [P_LANE_NUM             -1:0]          i_rxd_n           , 
  input                                                       i_usr_clk         , 
  input                                                       i_usr_unlock      , 

  output                                                      o_dat_clk         , 
  output               [P_LANE_NUM             -1:0]          o_dat_vld         , 
  output               [P_DATAWIDTH*P_LANE_NUM -1:0]          o_dat             , 
  output               [P_LANE_NUM             -1:0]          o_ch_lock          
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam LP_CH_SYNC_EN = 1 ;
localparam LP_REG_DEPTH  = 2 ;//recommend larger 1
localparam LP_SERDES_DW  = 4 ;
localparam LP_BUFR_DIV   = ((LP_SERDES_DW == 4) && (P_DATA_TYPE == "DDR")) ? "2" :
                           ((LP_SERDES_DW == 4) && (P_DATA_TYPE == "SDR")) ? "4" :
                           ((LP_SERDES_DW == 8) && (P_DATA_TYPE == "DDR")) ? "4" :
                           ((LP_SERDES_DW == 8) && (P_DATA_TYPE == "SDR")) ? "8" : 0;

//MAX P_DAT_FREQ = 1/(2*LP_SETUP_TAP_RE*LP_IDLY_PRECI+2*LP_HOLD_TAP_RE*LP_IDLY_PRECI)
//(LP_SETUP=300)@(P_REF_FREQ=200) -> MAX P_DAT_FREQ =800M
localparam  real    LP_SETUP           = 300     ;//unit:ps
localparam  real    LP_HOLD            = LP_SETUP;//unit:ps
localparam  real    LP_FREQ_RE         = P_DAT_FREQ;
localparam  real    LP_CYCLE           = 10**6/LP_FREQ_RE;//ps 
localparam  real    LP_REF_FREQ_RE     = P_REF_FREQ                     ; 
localparam  real    LP_IDLY_PRECI      = 10**6/64/LP_REF_FREQ_RE        ;

localparam  real    LP_SETUP_TAP_RE    = $ceil(LP_SETUP/LP_IDLY_PRECI);
localparam  real    LP_HOLD_TAP_RE     = $ceil(LP_HOLD/LP_IDLY_PRECI);
localparam  integer LP_SETUP_TAP_INT   = LP_SETUP_TAP_RE;
localparam  integer LP_HOLD_TAP_INT    = LP_HOLD_TAP_RE;

localparam  real    LP_TIME_REGION1    = 1*LP_CYCLE/4;
localparam  real    LP_TIME_REGION2    = 2*LP_CYCLE/4;
localparam  real    LP_TIME_REGION3    = 3*LP_CYCLE/4;
localparam  real    LP_REGION1_TAP_RE  = $ceil(LP_TIME_REGION1/LP_IDLY_PRECI);
localparam  real    LP_REGION2_TAP_RE  = $ceil(LP_TIME_REGION2/LP_IDLY_PRECI);
localparam  real    LP_REGION3_TAP_RE  = $floor(LP_TIME_REGION3/LP_IDLY_PRECI);
localparam  integer LP_REGION1_TAP_INT = LP_REGION1_TAP_RE;
localparam  integer LP_REGION2_TAP_INT = LP_REGION2_TAP_RE;
localparam  integer LP_REGION3_TAP_INT = LP_REGION3_TAP_RE;

//clamp delay tap:max=10,min=set/hold
localparam  LP_REGION1_TAP = (LP_REGION1_TAP_INT>10) ? 10 :
                             (LP_REGION1_TAP_INT<LP_HOLD_TAP_INT) ? LP_HOLD_TAP_INT :
                             LP_REGION1_TAP_INT;

localparam  LP_REGION2_TAP = (LP_REGION2_TAP_INT>20) ? 20 :
                             (LP_REGION2_TAP_INT<(LP_SETUP_TAP_INT+  LP_HOLD_TAP_INT)) ? (LP_SETUP_TAP_INT+  LP_HOLD_TAP_INT) :
                             LP_REGION2_TAP_INT;

localparam  LP_REGION3_TAP = (LP_REGION3_TAP_INT>31) ? 31 :
                             (LP_REGION3_TAP_INT<(LP_SETUP_TAP_INT+2*LP_HOLD_TAP_INT)) ? (LP_SETUP_TAP_INT+2*LP_HOLD_TAP_INT) :
                             LP_REGION3_TAP_INT;

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [LP_SERDES_DW             -1:0]          s_dat_md1           [0:P_LANE_NUM-1]       ; 
reg           [LP_SERDES_DW             -1:0]          s_dat_sd1           [0:P_LANE_NUM-1]       ; 
reg           [4                          :0]          s_tap_m             [0:P_LANE_NUM-1]       ; 
reg           [P_LANE_NUM               -1:0]          s_idly_loadm                         = 'd0 ; 
reg           [P_LANE_NUM               -1:0]          s_edge_find                          = 'd0 ; 
reg                                                    s_unlock_d1                          = 'd0 ; 
reg           [P_LANE_NUM               -1:0]          s_edge_find_d1                       = 'd0 ; 
reg           [P_LANE_NUM               -1:0]          s_edge_find_d2                       = 'd0 ; 
reg           [LP_REG_DEPTH*P_DATAWIDTH -1:0]          s_dat_reg           [0:P_LANE_NUM-1]       ; 
reg           [LP_REG_DEPTH             -1:0]          s_dat_vld_reg       [0:P_LANE_NUM-1]       ; 
reg           [P_DATAWIDTH*P_LANE_NUM   -1:0]          s_dat_out                            = 'd0 ; 
reg           [P_LANE_NUM               -1:0]          s_vld_reg_overflow                   = 'd0 ; 
reg                                                    s_rd_en                              = 'd0 ; 
reg                                                    s_dat_out_vld                        = 'd0 ; 
reg                                                    s_need_ch_sync                       = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                                                 s_lvds_clk_in                       ; 
wire                                                 s_div_clk                           ; 
wire                                                 s_div_clk_rst                       ; 
wire          [P_LANE_NUM             -1:0]          s_rxd_p                             ; 
wire          [P_LANE_NUM             -1:0]          s_rxd_n                             ; 
wire          [P_LANE_NUM             -1:0]          s_rxd_dly_m                         ; 
wire          [P_LANE_NUM             -1:0]          s_rxd_dly_s                         ; 
wire          [7                        :0]          s_dat_m            [0:P_LANE_NUM-1] ; 
wire                                                 s_div_clk_r                         ; 
wire                                                 s_unlock_pos                        ; 

wire                                                 s_unlock_cdc                        ; 
wire          [P_LANE_NUM             -1:0]          w_dat_vld                           ; 
wire          [P_DATAWIDTH*P_LANE_NUM -1:0]          w_dat                               ; 
wire          [7                        :0]          s_dat_sn           [0:P_LANE_NUM-1] ; 
wire          [7                        :0]          s_dat_s            [0:P_LANE_NUM-1] ; 
wire          [P_LANE_NUM             -1:0]          s_ch_rdy                            ; 
wire                                                 s_depth_too_small                   ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

IBUFDS #(
    .DIFF_TERM			("TRUE"		),   // Differential Termination
    .IBUF_LOW_PWR		("FALSE"	),     // Low power="TRUE", Highest performance="FALSE" 
    .IOSTANDARD			("DEFAULT"	) // Specify the input I/O standard
) u0_lvds_clk (
	.O					(s_lvds_clk_in		),  // Buffer output s_lvds_clk_in
	.I					(i_lvds_clk_p		),  // Diff_p buffer input (connect directly to top-level port)
	.IB					(i_lvds_clk_n		) // Diff_n buffer input (connect directly to top-level port)
);

BUFR #(.BUFR_DIVIDE(LP_BUFR_DIV),.SIM_DEVICE("7SERIES"))bufr (.I(s_lvds_clk_in),.CE(1'b1),.O(s_div_clk_r),.CLR(1'b0)) ;

generate
  if(P_USE_BUFG)
  begin
    BUFG u_div_bufg (.O (s_div_clk),   .I (s_div_clk_r));
  end
  else
  begin
    assign  s_div_clk = s_div_clk_r;
  end
endgenerate

reset_gen
#(
     .P_SRC_ACTIVE ( "HIGH" ),//support "LOW","HIGH"
     .P_DST_ACTIVE ( "HIGH" ) //support "LOW","HIGH"
)
u_reset_gen
(
     .i_dest_clk ( s_div_clk     ),//[ I] , 1-bit
     .i_src_rst  ( i_rst         ),//[ I] , 1-bit
     .o_dest_rst ( s_div_clk_rst ) //[ O] , 1-bit
); 

generate
  if(P_IDELAY_CTRL_INST)
  begin : inst_idly_ctrl
  //(* IODELAY_GROUP = <iodelay_group_name> *) // Specifies group name for associated IDELAYs/ODELAYs and IDELAYCTRL
  IDELAYCTRL u_idly_ctrl (
       .RDY    ( o_idly_ctrl_rdy ),// 1-bit output: Ready output
       .REFCLK ( i_ref_clk       ),// 1-bit input: Reference clock input
       .RST    ( i_ref_clk_rst   ) // 1-bit input: Active high reset input
  );
  end
  else
  begin : dont_use_ildy_ctrl
    assign  o_idly_ctrl_rdy = 'd0;
  end
endgenerate

genvar  i;
integer j;

generate
  for(i=0;i<P_LANE_NUM;i=i+1) begin

    IBUFDS_DIFF_OUT #(
     .DIFF_TERM    ( "FALSE"   ),// Differential Termination, "TRUE"/"FALSE" 
     .IBUF_LOW_PWR ( "TRUE"    ),// Low power="TRUE", Highest performance="FALSE" 
     .IOSTANDARD   ( "DEFAULT" ) // Specify the input I/O standard
    ) u_rxd_ibufds (
     .O  ( s_rxd_p[i] ),// Buffer diff_p output
     .OB ( s_rxd_n[i] ),// Buffer diff_n output
     .I  ( i_rxd_p[i] ),// Diff_p buffer input (connect directly to top-level port)
     .IB ( i_rxd_n[i] ) // Diff_n buffer input (connect directly to top-level port)
    );

    IDELAYE2 #(
      .CINVCTRL_SEL          ( "FALSE"      ),// Enable dynamic clock inversion (FALSE, TRUE)
      .DELAY_SRC             ( "IDATAIN"    ),// Delay input (IDATAIN, DATAIN)
      .HIGH_PERFORMANCE_MODE ( "TRUE"       ),// Reduced jitter ("TRUE"), Reduced power ("FALSE")
      .IDELAY_TYPE           ( "VAR_LOAD"   ),// FIXED, VARIABLE, VAR_LOAD, VAR_LOAD_PIPE
      .IDELAY_VALUE          ( 0            ),// Input delay tap setting (0-31)
      .PIPE_SEL              ( "FALSE"      ),// Select pipelined mode, FALSE, TRUE
      .REFCLK_FREQUENCY      ( P_REF_FREQ   ),// IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0).
      .SIGNAL_PATTERN        ( "DATA"       ) // DATA, CLOCK input signal
    )
    u_idly_m 
    (
      .CNTVALUEOUT (                ),// 5-bit output: Counter value output
      .DATAOUT     ( s_rxd_dly_m[i] ),// 1-bit output: Delayed data output
      .C           ( s_div_clk      ),// 1-bit input: Clock input
      .CE          ( 'd0            ),// 1-bit input: Active high enable increment/decrement input
      .CINVCTRL    ( 'd0            ),// 1-bit input: Dynamic clock inversion input
      .CNTVALUEIN  ( s_tap_m[i]     ),// 5-bit input: Counter value input
      .DATAIN      ( 'd0            ),// 1-bit input: Internal delay data input
      .IDATAIN     ( s_rxd_p[i]     ),// 1-bit input: Data input from the I/O
      .INC         ( 'd0            ),// 1-bit input: Increment / Decrement tap delay input
      .LD          ( s_idly_loadm[i]),// 1-bit input: Load IDELAY_VALUE input
      .LDPIPEEN    ( 'd0            ),// 1-bit input: Enable PIPELINE register to load data input
      .REGRST      ( s_div_clk_rst  ) // 1-bit input: Active-high reset tap-delay input
    );

    IDELAYE2 #(
      .CINVCTRL_SEL          ( "FALSE"        ),// Enable dynamic clock inversion (FALSE, TRUE)
      .DELAY_SRC             ( "IDATAIN"      ),// Delay input (IDATAIN, DATAIN)
      .HIGH_PERFORMANCE_MODE ( "TRUE"         ),// Reduced jitter ("TRUE"), Reduced power ("FALSE")
      .IDELAY_TYPE           ( "FIXED"        ),// FIXED, VARIABLE, VAR_LOAD, VAR_LOAD_PIPE
      .IDELAY_VALUE          ( LP_REGION2_TAP ),// Input delay tap setting (0-31)
      .PIPE_SEL              ( "FALSE"        ),// Select pipelined mode, FALSE, TRUE
      .REFCLK_FREQUENCY      ( P_REF_FREQ     ),// IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0).
      .SIGNAL_PATTERN        ( "DATA"         ) // DATA, CLOCK input signal
    )
    u_idly_s
    (
      .CNTVALUEOUT (                ),// 5-bit output: Counter value output
      .DATAOUT     ( s_rxd_dly_s[i] ),// 1-bit output: Delayed data output
      .C           ( 'd0            ),// 1-bit input: Clock input
      .CE          ( 'd0            ),// 1-bit input: Active high enable increment/decrement input
      .CINVCTRL    ( 'd0            ),// 1-bit input: Dynamic clock inversion input
      .CNTVALUEIN  ( 'd0            ),// 5-bit input: Counter value input
      .DATAIN      ( 'd0            ),// 1-bit input: Internal delay data input
      .IDATAIN     ( s_rxd_n[i]     ),// 1-bit input: Data input from the I/O
      .INC         ( 'd0            ),// 1-bit input: Increment / Decrement tap delay input
      .LD          ( 'd0            ),// 1-bit input: Load IDELAY_VALUE input
      .LDPIPEEN    ( 'd0            ),// 1-bit input: Enable PIPELINE register to load data input
      .REGRST      ( 'd0            ) // 1-bit input: Active-high reset tap-delay input
    );

    ISERDESE2 #(
        .DATA_RATE        (P_DATA_TYPE ), // DDR, SDR
        .DATA_WIDTH       (LP_SERDES_DW), // Parallel data width (2-8,10,14)
        .DYN_CLKDIV_INV_EN("FALSE"     ), // Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
        .DYN_CLK_INV_EN   ("FALSE"     ), // Enable DYNCLKINVSEL inversion (FALSE, TRUE)
        // INIT_Q1 - INIT_Q4: Initial value on the Q outputs (0/1)
        .INIT_Q1          (1'b0        ),
        .INIT_Q2          (1'b0        ),
        .INIT_Q3          (1'b0        ),
        .INIT_Q4          (1'b0        ),
        .INTERFACE_TYPE   ("NETWORKING"), // MEMORY, MEMORY_DDR3, MEMORY_QDR, NETWORKING, OVERSAMPLE
        .IOBDELAY         ("BOTH"      ), // NONE, BOTH, IBUF, IFD
        .NUM_CE           (1           ), // Number of clock enables (1,2)
        .OFB_USED         ("FALSE"      ), // Select OFB path (FALSE, TRUE)
        .SERDES_MODE      ("MASTER"    ), // MASTER, SLAVE
        // SRVAL_Q1 - SRVAL_Q4: Q output values when SR is used (0/1)
        .SRVAL_Q1         (1'b0        ),
        .SRVAL_Q2         (1'b0        ),
        .SRVAL_Q3         (1'b0        ),
        .SRVAL_Q4         (1'b0        )
    ) ISERDESE2_M (
        .O           (                   ), // 1-bit output: Combinatorial output
        // Q1 - Q8: 1-bit (each) output: Registered data outputs
        .Q1          (s_dat_m[i][0]       ),
        .Q2          (s_dat_m[i][1]       ),
        .Q3          (s_dat_m[i][2]       ),
        .Q4          (s_dat_m[i][3]       ),
        .Q5          (s_dat_m[i][4]      ),
        .Q6          (s_dat_m[i][5]      ),
        .Q7          (s_dat_m[i][6]      ),
        .Q8          (s_dat_m[i][7]      ),
        // SHIFTOUT1, SHIFTOUT2: 1-bit (each) output: Data width expansion output ports
        .SHIFTOUT1   (                   ),
        .SHIFTOUT2   (                   ),
        .BITSLIP     (1'b0               ), // 1-bit input: The BITSLIP pin performs a Bitslip operation synchronous to
        // CLKDIV when asserted (active High). Subsequently, the data seen on the Q1
        // to Q8 output ports will shift, as in a barrel-shifter operation, one
        // position every time Bitslip is invoked (DDR operation is different from
        // SDR).
        
        // CE1, CE2: 1-bit (each) input: Data register clock enable inputs
        .CE1         (1'b1               ),
        .CE2         (1'b0               ),
        .CLKDIVP     (1'b0               ), // 1-bit input: TBD
        // Clocks: 1-bit (each) input: ISERDESE2 clock input ports
        .CLK         (s_lvds_clk_in      ), // 1-bit input: High-speed clock
        .CLKB        (~s_lvds_clk_in     ), // 1-bit input: High-speed secondary clock
        .CLKDIV      (s_div_clk), // 1-bit input: Divided clock
        .OCLK        (1'b0               ), // 1-bit input: High speed output clock used when INTERFACE_TYPE="MEMORY"
        // Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inversion pins to switch clock polarity
        .DYNCLKDIVSEL(1'b0               ), // 1-bit input: Dynamic CLKDIV inversion
        .DYNCLKSEL   (1'b0               ), // 1-bit input: Dynamic CLK/CLKB inversion
        // Input Data: 1-bit (each) input: ISERDESE2 data input ports
        .D           (1'b0               ), // 1-bit input: Data input
        .DDLY        (s_rxd_dly_m[i]     ), // 1-bit input: Serial data from IDELAYE2
        .OFB         (1'b0               ), // 1-bit input: Data feedback from OSERDESE2
        .OCLKB       (1'b0               ), // 1-bit input: High speed negative edge output clock
        .RST         (s_div_clk_rst      ), // 1-bit input: Active high asynchronous reset
        // SHIFTIN1, SHIFTIN2: 1-bit (each) input: Data width expansion input ports
        .SHIFTIN1    (1'b0               ),
        .SHIFTIN2    (1'b0               )
    );

    ISERDESE2 #(
        .DATA_RATE        (P_DATA_TYPE ), // DDR, SDR
        .DATA_WIDTH       (LP_SERDES_DW), // Parallel data width (2-8,10,14)
        .DYN_CLKDIV_INV_EN("FALSE"     ), // Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
        .DYN_CLK_INV_EN   ("FALSE"     ), // Enable DYNCLKINVSEL inversion (FALSE, TRUE)
        // INIT_Q1 - INIT_Q4: Initial value on the Q outputs (0/1)
        .INIT_Q1          (1'b0        ),
        .INIT_Q2          (1'b0        ),
        .INIT_Q3          (1'b0        ),
        .INIT_Q4          (1'b0        ),
        .INTERFACE_TYPE   ("NETWORKING"), // MEMORY, MEMORY_DDR3, MEMORY_QDR, NETWORKING, OVERSAMPLE
        .IOBDELAY         ("BOTH"      ), // NONE, BOTH, IBUF, IFD
        .NUM_CE           (1           ), // Number of clock enables (1,2)
        .OFB_USED         ("FALSE"      ), // Select OFB path (FALSE, TRUE)
        .SERDES_MODE      ("MASTER"    ), // MASTER, SLAVE
        // SRVAL_Q1 - SRVAL_Q4: Q output values when SR is used (0/1)
        .SRVAL_Q1         (1'b0        ),
        .SRVAL_Q2         (1'b0        ),
        .SRVAL_Q3         (1'b0        ),
        .SRVAL_Q4         (1'b0        )
    ) ISERDESE2_S (
        .O           (                   ), // 1-bit output: Combinatorial output
        // Q1 - Q8: 1-bit (each) output: Registered data outputs
        .Q1          (s_dat_sn[i][0]     ),
        .Q2          (s_dat_sn[i][1]     ),
        .Q3          (s_dat_sn[i][2]     ),
        .Q4          (s_dat_sn[i][3]     ),
        .Q5          (s_dat_sn[i][4]     ),
        .Q6          (s_dat_sn[i][5]     ),
        .Q7          (s_dat_sn[i][6]     ),
        .Q8          (s_dat_sn[i][7]     ),
        // SHIFTOUT1, SHIFTOUT2: 1-bit (each) output: Data width expansion output ports
        .SHIFTOUT1   (                   ),
        .SHIFTOUT2   (                   ),
        .BITSLIP     (1'b0               ), // 1-bit input: The BITSLIP pin performs a Bitslip operation synchronous to
        // CLKDIV when asserted (active High). Subsequently, the data seen on the Q1
        // to Q8 output ports will shift, as in a barrel-shifter operation, one
        // position every time Bitslip is invoked (DDR operation is different from
        // SDR).
        
        // CE1, CE2: 1-bit (each) input: Data register clock enable inputs
        .CE1         (1'b1               ),
        .CE2         (1'b0               ),
        .CLKDIVP     (1'b0               ), // 1-bit input: TBD
        // Clocks: 1-bit (each) input: ISERDESE2 clock input ports
        .CLK         (s_lvds_clk_in      ), // 1-bit input: High-speed clock
        .CLKB        (~s_lvds_clk_in     ), // 1-bit input: High-speed secondary clock
        .CLKDIV      (s_div_clk), // 1-bit input: Divided clock
        .OCLK        (1'b0               ), // 1-bit input: High speed output clock used when INTERFACE_TYPE="MEMORY"
        // Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inversion pins to switch clock polarity
        .DYNCLKDIVSEL(1'b0               ), // 1-bit input: Dynamic CLKDIV inversion
        .DYNCLKSEL   (1'b0               ), // 1-bit input: Dynamic CLK/CLKB inversion
        // Input Data: 1-bit (each) input: ISERDESE2 data input ports
        .D           (1'b0               ), // 1-bit input: Data input
        .DDLY        (s_rxd_dly_s[i]     ), // 1-bit input: Serial data from IDELAYE2
        .OFB         (1'b0               ), // 1-bit input: Data feedback from OSERDESE2
        .OCLKB       (1'b0               ), // 1-bit input: High speed negative edge output clock
        .RST         (s_div_clk_rst      ), // 1-bit input: Active high asynchronous reset
        // SHIFTIN1, SHIFTIN2: 1-bit (each) input: Data width expansion input ports
        .SHIFTIN1    (1'b0               ),
        .SHIFTIN2    (1'b0               )
    );

    //[8,0,P_LANE_NUM]
    assign  s_dat_s[i] = ~s_dat_sn[i];

    //[LP_SERDES_DW,0,P_LANE_NUM]
    always@(posedge s_div_clk)
    begin
      if(s_div_clk_rst)
      begin
        s_dat_md1[i] <= 'd0;
        s_dat_sd1[i] <= 'd0;
      end
      else 
      begin
        s_dat_md1[i] <= s_dat_m[i][LP_SERDES_DW-1:0];
        s_dat_sd1[i] <= s_dat_s[i][LP_SERDES_DW-1:0];
      end
    end

    //[5,0,P_LANE_NUM]
    always@(posedge s_div_clk)
    begin
      if(s_div_clk_rst)
      begin
        s_tap_m[i] <= 'd0;
      end
      else if((!s_edge_find[i]) && (s_dat_m[i][LP_SERDES_DW-1:0] == s_dat_s[i][LP_SERDES_DW-1:0]))
      begin
        s_tap_m[i] <= LP_REGION1_TAP;
      end
      else if((!s_edge_find[i]) && (s_dat_m[i][LP_SERDES_DW-1:0] != s_dat_s[i][LP_SERDES_DW-1:0]))
      begin
        s_tap_m[i] <= LP_REGION3_TAP;
      end
      else
      begin
        s_tap_m[i] <= s_tap_m[i];
      end
    end

    //[P_LANE_NUM]
    always@(posedge s_div_clk)
    begin
      if(s_div_clk_rst)
      begin
        s_idly_loadm[i] <= 'd0;
      end
      else 
      begin
        s_idly_loadm[i] <= ((!s_edge_find[i]) && (s_dat_m[i][LP_SERDES_DW-1:0] != s_dat_md1[i]));
      end
    end

    always@(posedge s_div_clk)
    begin
      if(s_div_clk_rst)
      begin
        s_edge_find[i] <= 'd0;
      end
      else 
      begin
        s_edge_find[i] <= s_unlock_pos ? 'd0 : (s_dat_m[i][LP_SERDES_DW-1:0] != s_dat_md1[i]) ? 'd1 : s_edge_find[i];
      end
    end

  end
endgenerate

xpm_cdc_pulse #(
     .DEST_SYNC_FF   ( 2 ),// DECIMAL; range: 2-10
     .INIT_SYNC_FF   ( 1 ),// DECIMAL; 0=disable simulation init values, 1=enable simulation init values
     .REG_OUTPUT     ( 1 ),// DECIMAL; 0=disable registered output, 1=enable registered output
     .RST_USED       ( 0 ),// DECIMAL; 0=no reset, 1=implement reset
     .SIM_ASSERT_CHK ( 1 ) // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
)
xpm_cdc_pulse_inst (
     .dest_pulse ( s_unlock_cdc ),// 1-bit output: Outputs a pulse the size of one dest_clk period when a pulse
                                  // transfer is correctly initiated on src_pulse input. This output is
                                  // combinatorial unless REG_OUTPUT is set to 1.

     .dest_clk   ( s_div_clk    ),// 1-bit input: Destination clock.
     .dest_rst   ( 'd0          ),// 1-bit input: optional; required when RST_USED = 1
     .src_clk    ( i_usr_clk    ),// 1-bit input: Source clock.
     .src_pulse  ( i_usr_unlock ),// 1-bit input: Rising edge of this signal initiates a pulse transfer to the
                                  // destination clock domain. The minimum gap between each pulse transfer must be
                                  // at the minimum 2*(larger(src_clk period, dest_clk period)). This is measured
                                  // between the falling edge of a src_pulse to the rising edge of the next
                                  // src_pulse. This minimum gap will guarantee that each rising edge of src_pulse
                                  // will generate a pulse the size of one dest_clk period in the destination
                                  // clock domain. When RST_USED = 1, pulse transfers will not be guaranteed while
                                  // src_rst and/or dest_rst are asserted.
     .src_rst    ( 'd0          ) // 1-bit input: optional; required when RST_USED = 1
);

//[1]
always@(posedge s_div_clk)
begin
  s_unlock_d1 <= s_unlock_cdc;
end

assign  s_unlock_pos = s_unlock_cdc & (~s_unlock_d1);

//============================================================
//=================DATA ALIGN=================================
//============================================================
//[P_LANE_NUM]
//idelay抽头改变后,2拍是否足够?
always@(posedge s_div_clk)
begin
  if(s_div_clk_rst)
  begin
    s_edge_find_d1 <= 'd0;
    s_edge_find_d2 <= 'd0;
  end
  else 
  begin
    s_edge_find_d1 <= s_edge_find;
    s_edge_find_d2 <= s_edge_find_d1;
  end
end

generate
  for(i=0;i<P_LANE_NUM;i=i+1) begin

    if(LP_SERDES_DW == 4)
    begin
      cbb_lvds_drv_4b_align
      #(
        .P_SYNC_DW   ( P_SYNC_DW   ),
        .P_DATAWIDTH ( P_DATAWIDTH ) 
      )
      u_cbb_lvds_drv_4b_align
      (
        .clkdiv         ( s_div_clk         ),//[ I] ,           1-bit
        .clkdiv_rst     ( s_div_clk_rst     ),//[ I] ,           1-bit
        .i_unlock       ( s_unlock_pos      ),//[ I] ,           1-bit
        .i_sync_code    ( i_sync_code       ),//[ I] ,   P_SYNC_DW-bit
//        .i_sync_code    ( i_sync_code[i*P_SYNC_DW +: P_SYNC_DW] ),//[ I] ,   P_SYNC_DW*P_LANE_NUM-bit
        .i_rx_dat_vld   ( s_edge_find_d2[i] ),//[ I] ,           1-bit
        .i_rx_dat       ( s_dat_m[i][3:0]   ),//[ I] ,           4-bit
        .o_align_lock   ( o_ch_lock[i]      ),//[ O] ,           1-bit
        .o_deserial_vld ( w_dat_vld[i]      ),//[ O] ,           1-bit
        .o_deserial     ( w_dat[i*P_DATAWIDTH +: P_DATAWIDTH] ) //[ O] , P_DATAWIDTH-bit
      );
    end
    else if(LP_SERDES_DW == 8)
    begin
      cbb_lvds_drv_8b_align
      #(
        .P_SYNC_DW   ( P_SYNC_DW   ),
        .P_DATAWIDTH ( P_DATAWIDTH ) 
      )
      u_cbb_lvds_drv_8b_align
      (
        .clkdiv         ( s_div_clk         ),//[ I] ,           1-bit
        .clkdiv_rst     ( s_div_clk_rst     ),//[ I] ,           1-bit
        .i_unlock       ( s_unlock_pos      ),//[ I] ,           1-bit
        .i_sync_code    ( i_sync_code       ),//[ I] ,   P_SYNC_DW-bit
//        .i_sync_code    ( i_sync_code[i*P_SYNC_DW +: P_SYNC_DW] ),//[ I] ,   P_SYNC_DW*P_LANE_NUM-bit
        .i_rx_dat_vld   ( s_edge_find_d2[i] ),//[ I] ,           1-bit
        .i_rx_dat       ( s_dat_m[i]        ),//[ I] ,           8-bit
        .o_align_lock   ( o_ch_lock[i]      ),//[ O] ,           1-bit
        .o_deserial_vld ( w_dat_vld[i]      ),//[ O] ,           1-bit
        .o_deserial     ( w_dat[i*P_DATAWIDTH +: P_DATAWIDTH] ) //[ O] , P_DATAWIDTH-bit
      );
    end

  end
endgenerate

generate
  if(LP_CH_SYNC_EN)
  begin

    for(i=0;i<P_LANE_NUM;i=i+1) begin
      //[LP_REG_DEPTH*P_DATAWIDTH,0,P_LANE_NUM]
      always@(posedge s_div_clk)
      begin
        if(w_dat_vld[i])
        begin
          s_dat_reg[i] <= {s_dat_reg[i][0+:(LP_REG_DEPTH-1)*P_DATAWIDTH],w_dat[i*P_DATAWIDTH +: P_DATAWIDTH]};
        end
        else
        begin
          s_dat_reg[i] <= s_dat_reg[i];
        end
      end

      //[LP_REG_DEPTH,0,P_LANE_NUM]
      always@(posedge s_div_clk)
      begin
        if(s_div_clk_rst)
        begin
          s_dat_vld_reg[i] <= 'd0;
        end
        else if(s_unlock_pos)
        begin
          s_dat_vld_reg[i] <= 'd0;
        end
        else if(s_rd_en && (&s_ch_rdy) && w_dat_vld[i])
        begin
          s_dat_vld_reg[i] <= s_dat_vld_reg[i];
        end
        else if(w_dat_vld[i])
        begin
          s_dat_vld_reg[i] <= {s_dat_vld_reg[i][0+:(LP_REG_DEPTH-1)],1'b1};
        end
        else if(s_rd_en && (&s_ch_rdy))
        begin
          s_dat_vld_reg[i] <= {1'b0,s_dat_vld_reg[i][1+:(LP_REG_DEPTH-1)]};
        end
        else
        begin
          s_dat_vld_reg[i] <= s_dat_vld_reg[i];
        end
      end

      //[P_LANE_NUM]
      assign  s_ch_rdy[i] = |s_dat_vld_reg[i];

      //[P_DATAWIDTH*P_LANE_NUM]
//      for(j=0;j<LP_REG_DEPTH;j=j+1) begin
//        always@(posedge s_div_clk)
//        begin
//          if(s_dat_vld_reg[i][j])
//          begin
//            s_dat_out[i*P_DATAWIDTH +: P_DATAWIDTH] <= s_dat_reg[i][j*P_DATAWIDTH+:P_DATAWIDTH];
//          end
//        end
//      end
      always@(posedge s_div_clk)
      begin
        s_dat_out <= s_dat_out;
        for(j=0;j<LP_REG_DEPTH;j=j+1) begin
          if(s_dat_vld_reg[i][j])
          begin
            s_dat_out[i*P_DATAWIDTH +: P_DATAWIDTH] <= s_dat_reg[i][j*P_DATAWIDTH+:P_DATAWIDTH];
          end
        end
      end

      //[P_LANE_NUM]
      always@(posedge s_div_clk)
      begin
        if(s_div_clk_rst)
        begin
          s_vld_reg_overflow[i] <= 'd0;
        end
        else if((s_dat_vld_reg[i] == {LP_REG_DEPTH{1'b1}}) && (w_dat_vld[i]) && (!s_rd_en))
        begin
          s_vld_reg_overflow[i] <= 'd1;
        end
        else
        begin
          s_vld_reg_overflow[i] <= s_vld_reg_overflow[i];
        end
      end

      //[1]
      assign  s_depth_too_small = (|s_vld_reg_overflow);
    end

    //[1]
    always@(posedge s_div_clk)
    begin
      if(s_div_clk_rst)
      begin
        s_rd_en <= 'd0;
      end
      else if(&s_ch_rdy)
      begin
        s_rd_en <= 'd1;
      end
      else
      begin
        s_rd_en <= 'd0;
      end
    end

    always@(posedge s_div_clk)
    begin
      s_dat_out_vld <= s_div_clk_rst ? 'd0 : (s_rd_en & (&s_ch_rdy));
    end

    assign  o_dat_vld = {P_LANE_NUM{s_dat_out_vld}};
    assign  o_dat     = s_dat_out;
  
  end
  else
  begin
    assign  o_dat_vld = w_dat_vld;
    assign  o_dat     = w_dat;
  end
endgenerate

assign  o_dat_clk = s_div_clk;

//[1]
always@(posedge s_div_clk)
begin
  if(s_div_clk_rst)
  begin
    s_need_ch_sync <= 'd0;
  end
  else if((!(&o_dat_vld)) && (|o_dat_vld))
  begin
    s_need_ch_sync <= 'd1;
  end
  else
  begin
    s_need_ch_sync <= s_need_ch_sync;
  end
end



endmodule 
