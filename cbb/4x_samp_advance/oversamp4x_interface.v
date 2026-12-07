//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2025/12/05 14:30
//File Name:    oversamp4x_interface.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module oversamp4x_interface
#(
  parameter          P_INST_ILDCTRL_N = 0  , 
  parameter          P_REF_FREQ       = 200, 
  parameter          P_IDLY_TAP_M     = 0  , 
  parameter          P_IDLY_TAP_S     = 4   

)
(
  input                                i_clk0            , 
  input                                i_clk90           , 
  input                                i_ref_clk         , 
  input                                i_ref_clk_rst     , 
  input                                i_clkdiv_rst      , 
  input                                i_rxd_p           , 
  input                                i_rxd_n           , 
  output                               o_idly_ctrl_rdy   , 
  output               [7 :0]          o_isrds_dout       
);

wire                          s_rxd_dly_m  ; 
wire                          s_rxd_dly_s  ; 
wire                          s_rxd_p  ; 
wire                          s_rxd_n  ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

IBUFDS_DIFF_OUT #(
 .DIFF_TERM    ( "FALSE"   ),// Differential Termination, "TRUE"/"FALSE" 
 .IBUF_LOW_PWR ( "TRUE"    ),// Low power="TRUE", Highest performance="FALSE" 
 .IOSTANDARD   ( "DEFAULT" ) // Specify the input I/O standard
) u_rxd_ibufds (
 .O  ( s_rxd_p ),// Buffer diff_p output
 .OB ( s_rxd_n ),// Buffer diff_n output
 .I  ( i_rxd_p ),// Diff_p buffer input (connect directly to top-level port)
 .IB ( i_rxd_n ) // Diff_n buffer input (connect directly to top-level port)
);

generate
  if(P_INST_ILDCTRL_N == 0)
  begin : use_idly_ctrl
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

//(* IODELAY_GROUP = <iodelay_group_name> *) // Specifies group name for associated IDELAYs/ODELAYs and IDELAYCTRL
IDELAYE2 #(
     .CINVCTRL_SEL          ( "FALSE"      ),// Enable dynamic clock inversion (FALSE, TRUE)
     .DELAY_SRC             ( "IDATAIN"    ),// Delay input (IDATAIN, DATAIN)
     .HIGH_PERFORMANCE_MODE ( "TRUE"       ),// Reduced jitter ("TRUE"), Reduced power ("FALSE")
     .IDELAY_TYPE           ( "FIXED"      ),// FIXED, VARIABLE, VAR_LOAD, VAR_LOAD_PIPE
     .IDELAY_VALUE          ( P_IDLY_TAP_M ),// Input delay tap setting (0-31)
     .PIPE_SEL              ( "FALSE"      ),// Select pipelined mode, FALSE, TRUE
     .REFCLK_FREQUENCY      ( P_REF_FREQ   ),// IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0).
     .SIGNAL_PATTERN        ( "DATA"       ) // DATA, CLOCK input signal
)
u_idly_m 
(
     .CNTVALUEOUT (             ),// 5-bit output: Counter value output
     .DATAOUT     ( s_rxd_dly_m ),// 1-bit output: Delayed data output
     .C           ( 'd0         ),// 1-bit input: Clock input
     .CE          ( 'd0         ),// 1-bit input: Active high enable increment/decrement input
     .CINVCTRL    ( 'd0         ),// 1-bit input: Dynamic clock inversion input
     .CNTVALUEIN  ( 'd0         ),// 5-bit input: Counter value input
     .DATAIN      ( 'd0         ),// 1-bit input: Internal delay data input
     .IDATAIN     ( s_rxd_p     ),// 1-bit input: Data input from the I/O
     .INC         ( 'd0         ),// 1-bit input: Increment / Decrement tap delay input
     .LD          ( 'd0         ),// 1-bit input: Load IDELAY_VALUE input
     .LDPIPEEN    ( 'd0         ),// 1-bit input: Enable PIPELINE register to load data input
     .REGRST      ( 'd0         ) // 1-bit input: Active-high reset tap-delay input
);

IDELAYE2 #(
     .CINVCTRL_SEL          ( "FALSE"      ),// Enable dynamic clock inversion (FALSE, TRUE)
     .DELAY_SRC             ( "IDATAIN"    ),// Delay input (IDATAIN, DATAIN)
     .HIGH_PERFORMANCE_MODE ( "TRUE"       ),// Reduced jitter ("TRUE"), Reduced power ("FALSE")
     .IDELAY_TYPE           ( "FIXED"      ),// FIXED, VARIABLE, VAR_LOAD, VAR_LOAD_PIPE
     .IDELAY_VALUE          ( P_IDLY_TAP_S ),// Input delay tap setting (0-31)
     .PIPE_SEL              ( "FALSE"      ),// Select pipelined mode, FALSE, TRUE
     .REFCLK_FREQUENCY      ( P_REF_FREQ   ),// IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0).
     .SIGNAL_PATTERN        ( "DATA"       ) // DATA, CLOCK input signal
)
u_idly_s 
(
     .CNTVALUEOUT (             ),// 5-bit output: Counter value output
     .DATAOUT     ( s_rxd_dly_s ),// 1-bit output: Delayed data output
     .C           ( 'd0         ),// 1-bit input: Clock input
     .CE          ( 'd0         ),// 1-bit input: Active high enable increment/decrement input
     .CINVCTRL    ( 'd0         ),// 1-bit input: Dynamic clock inversion input
     .CNTVALUEIN  ( 'd0         ),// 5-bit input: Counter value input
     .DATAIN      ( 'd0         ),// 1-bit input: Internal delay data input
     .IDATAIN     ( s_rxd_n     ),// 1-bit input: Data input from the I/O
     .INC         ( 'd0         ),// 1-bit input: Increment / Decrement tap delay input
     .LD          ( 'd0         ),// 1-bit input: Load IDELAY_VALUE input
     .LDPIPEEN    ( 'd0         ),// 1-bit input: Enable PIPELINE register to load data input
     .REGRST      ( 'd0         ) // 1-bit input: Active-high reset tap-delay input
);


ISERDESE2 #(
     .DATA_RATE         ( "DDR"        ),// DDR, SDR
     .DATA_WIDTH        ( 4            ),// Parallel data width (2-8,10,14)
     .DYN_CLKDIV_INV_EN ( "FALSE"      ),// Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
     .DYN_CLK_INV_EN    ( "FALSE"      ),// Enable DYNCLKINVSEL inversion (FALSE, TRUE)
    // INIT_Q1 - INIT_Q4: Initial value on the Q outputs (0/1)
     .INIT_Q1           ( 1'b0         ),
     .INIT_Q2           ( 1'b0         ),
     .INIT_Q3           ( 1'b0         ),
     .INIT_Q4           ( 1'b0         ),
     .INTERFACE_TYPE    ( "OVERSAMPLE" ),// MEMORY, MEMORY_DDR3, MEMORY_QDR, NETWORKING, OVERSAMPLE
     .IOBDELAY          ( "IFD"        ),// NONE, BOTH, IBUF, IFD
     .NUM_CE            ( 1            ),// Number of clock enables (1,2)
     .OFB_USED          ( "FALSE"      ),// Select OFB path (FALSE, TRUE)
     .SERDES_MODE       ( "MASTER"     ),// MASTER, SLAVE
    // SRVAL_Q1 - SRVAL_Q4: Q output values when SR is used (0/1)
     .SRVAL_Q1          ( 1'b0         ),
     .SRVAL_Q2          ( 1'b0         ),
     .SRVAL_Q3          ( 1'b0         ),
     .SRVAL_Q4          ( 1'b0         ) 
) u_isrds_m (
     .O            (                 ),// 1-bit output: Combinatorial output
    // Q1 - Q8: 1-bit (each) output: Registered data outputs
     .Q1           ( o_isrds_dout[1] ),
     .Q2           ( o_isrds_dout[5] ),
     .Q3           ( o_isrds_dout[3] ),
     .Q4           ( o_isrds_dout[7] ),
     .Q5           (                 ),
     .Q6           (                 ),
     .Q7           (                 ),
     .Q8           (                 ),
    // SHIFTOUT1, SHIFTOUT2: 1-bit (each) output: Data width expansion output ports
     .SHIFTOUT1    (                 ),
     .SHIFTOUT2    (                 ),
     .BITSLIP      ( 1'b0            ),// 1-bit input: The BITSLIP pin performs a Bitslip operation synchronous to
    // CLKDIV when asserted (active High). Subsequently, the data seen on the Q1
    // to Q8 output ports will shift, as in a barrel-shifter operation, one
    // position every time Bitslip is invoked (DDR operation is different from
    // SDR).
    
    // CE1, CE2: 1-bit (each) input: Data register clock enable inputs
     .CE1          ( 1'b1            ),
     .CE2          ( 1'b1            ),
     .CLKDIVP      ( 1'b0            ),// 1-bit input: TBD
    // Clocks: 1-bit (each) input: ISERDESE2 clock input ports
     .CLK          ( i_clk0          ),// 1-bit input: High-speed clock
     .CLKB         ( ~i_clk0         ),// 1-bit input: High-speed secondary clock
     .CLKDIV       ( 1'b0            ),// 1-bit input: Divided clock
     .OCLK         ( i_clk90         ),// 1-bit input: High speed output clock used when INTERFACE_TYPE="MEMORY"
    // Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inversion pins to switch clock polarity
     .DYNCLKDIVSEL ( 1'b0            ),// 1-bit input: Dynamic CLKDIV inversion
     .DYNCLKSEL    ( 1'b0            ),// 1-bit input: Dynamic CLK/CLKB inversion
    // Input Data: 1-bit (each) input: ISERDESE2 data input ports
     .D            ( 1'b0            ),// 1-bit input: Data input
     .DDLY         ( s_rxd_dly_m     ),// 1-bit input: Serial data from IDELAYE2
     .OFB          ( 1'b0            ),// 1-bit input: Data feedback from OSERDESE2
     .OCLKB        ( ~i_clk90        ),// 1-bit input: High speed negative edge output clock
     .RST          ( i_clkdiv_rst    ),// 1-bit input: Active high asynchronous reset
    // SHIFTIN1, SHIFTIN2: 1-bit (each) input: Data width expansion input ports
     .SHIFTIN1     ( 1'b0            ),
     .SHIFTIN2     ( 1'b0            ) 
);

ISERDESE2 #(
     .DATA_RATE         ( "DDR"        ),// DDR, SDR
     .DATA_WIDTH        ( 4            ),// Parallel data width (2-8,10,14)
     .DYN_CLKDIV_INV_EN ( "FALSE"      ),// Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
     .DYN_CLK_INV_EN    ( "FALSE"      ),// Enable DYNCLKINVSEL inversion (FALSE, TRUE)
    // INIT_Q1 - INIT_Q4: Initial value on the Q outputs (0/1)
     .INIT_Q1           ( 1'b0         ),
     .INIT_Q2           ( 1'b0         ),
     .INIT_Q3           ( 1'b0         ),
     .INIT_Q4           ( 1'b0         ),
     .INTERFACE_TYPE    ( "OVERSAMPLE" ),// MEMORY, MEMORY_DDR3, MEMORY_QDR, NETWORKING, OVERSAMPLE
     .IOBDELAY          ( "IFD"        ),// NONE, BOTH, IBUF, IFD
     .NUM_CE            ( 1            ),// Number of clock enables (1,2)
     .OFB_USED          ( "FALSE"      ),// Select OFB path (FALSE, TRUE)
     .SERDES_MODE       ( "MASTER"     ),// MASTER, SLAVE
    // SRVAL_Q1 - SRVAL_Q4: Q output values when SR is used (0/1)
     .SRVAL_Q1          ( 1'b0         ),
     .SRVAL_Q2          ( 1'b0         ),
     .SRVAL_Q3          ( 1'b0         ),
     .SRVAL_Q4          ( 1'b0         ) 
) u_isrds_s (
     .O            (                 ),// 1-bit output: Combinatorial output
    // Q1 - Q8: 1-bit (each) output: Registered data outputs
     .Q1           ( o_isrds_dout[0] ),
     .Q2           ( o_isrds_dout[4] ),
     .Q3           ( o_isrds_dout[2] ),
     .Q4           ( o_isrds_dout[6] ),
     .Q5           (                 ),
     .Q6           (                 ),
     .Q7           (                 ),
     .Q8           (                 ),
    // SHIFTOUT1, SHIFTOUT2: 1-bit (each) output: Data width expansion output ports
     .SHIFTOUT1    (                 ),
     .SHIFTOUT2    (                 ),
     .BITSLIP      ( 1'b0            ),// 1-bit input: The BITSLIP pin performs a Bitslip operation synchronous to
    // CLKDIV when asserted (active High). Subsequently, the data seen on the Q1
    // to Q8 output ports will shift, as in a barrel-shifter operation, one
    // position every time Bitslip is invoked (DDR operation is different from
    // SDR).
    
    // CE1, CE2: 1-bit (each) input: Data register clock enable inputs
     .CE1          ( 1'b1            ),
     .CE2          ( 1'b1            ),
     .CLKDIVP      ( 1'b0            ),// 1-bit input: TBD
    // Clocks: 1-bit (each) input: ISERDESE2 clock input ports
     .CLK          ( i_clk0          ),// 1-bit input: High-speed clock
     .CLKB         ( ~i_clk0         ),// 1-bit input: High-speed secondary clock
     .CLKDIV       ( 1'b0            ),// 1-bit input: Divided clock
     .OCLK         ( i_clk90         ),// 1-bit input: High speed output clock used when INTERFACE_TYPE="MEMORY"
    // Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inversion pins to switch clock polarity
     .DYNCLKDIVSEL ( 1'b0            ),// 1-bit input: Dynamic CLKDIV inversion
     .DYNCLKSEL    ( 1'b0            ),// 1-bit input: Dynamic CLK/CLKB inversion
    // Input Data: 1-bit (each) input: ISERDESE2 data input ports
     .D            ( 1'b0            ),// 1-bit input: Data input
     .DDLY         ( s_rxd_dly_s     ),// 1-bit input: Serial data from IDELAYE2
     .OFB          ( 1'b0            ),// 1-bit input: Data feedback from OSERDESE2
     .OCLKB        ( ~i_clk90        ),// 1-bit input: High speed negative edge output clock
     .RST          ( i_clkdiv_rst    ),// 1-bit input: Active high asynchronous reset
    // SHIFTIN1, SHIFTIN2: 1-bit (each) input: Data width expansion input ports
     .SHIFTIN1     ( 1'b0            ),
     .SHIFTIN2     ( 1'b0            ) 
);

endmodule 

