//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2025/12/05 17:03
//File Name:    mmcmalign.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module mmcmalign_intf
#(
  parameter          P_CLK_PATTERN = 4'b1010 

)
(
  input                                i_refclk          , 
  input                                i_target_clk      , //frequence equal i_refclk
  input                                i_target_divclk   , //half of i_target_clk
  input                                i_target_rst      , 
  output reg           [3 :0]          o_clk_pattern      
);

wire                          s_ofb     ; 
wire          [3 :0]          s_dat_tmp ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

OSERDESE2 #(
     .DATA_RATE_OQ   ( "DDR"    ),// DDR, SDR
     .DATA_RATE_TQ   ( "DDR"    ),// DDR, BUF, SDR
     .DATA_WIDTH     ( 4        ),// Parallel data width (2-8,10,14)
     .INIT_OQ        ( 1'b0     ),// Initial value of OQ output (1'b0,1'b1)
     .INIT_TQ        ( 1'b0     ),// Initial value of TQ output (1'b0,1'b1)
     .SERDES_MODE    ( "MASTER" ),// MASTER, SLAVE
     .SRVAL_OQ       ( 1'b0     ),// OQ output value when SR is used (1'b0,1'b1)
     .SRVAL_TQ       ( 1'b0     ),// TQ output value when SR is used (1'b0,1'b1)
     .TBYTE_CTL      ( "FALSE"  ),// Enable tristate byte operation (FALSE, TRUE)
     .TBYTE_SRC      ( "FALSE"  ),// Tristate byte source (FALSE, TRUE)
     .TRISTATE_WIDTH ( 4        ) // 3-state converter width (1,4)
) OSERDESE2_inst (
     .OFB       ( s_ofb            ),// 1-bit output: Feedback path for data
     .OQ        (                  ),// 1-bit output: Data path output , at CLK domain
    // SHIFTOUT1 / SHIFTOUT2: 1-bit (each) output: Data output expansion (1-bit each)
     .SHIFTOUT1 (                  ),
     .SHIFTOUT2 (                  ),
     .TBYTEOUT  (                  ),// 1-bit output: Byte group tristate
     .TFB       (                  ),// 1-bit output: 3-state control
     .TQ        (                  ),// 1-bit output: 3-state control
     .CLK       ( i_target_clk     ),// 1-bit input: High speed clock
     .CLKDIV    ( i_target_divclk  ),// 1-bit input: Divided clock
    // D1 - D8: 1-bit (each) input: Parallel data inputs (1-bit each)
     .D1        ( P_CLK_PATTERN[0] ),// at CLKDIV domain
     .D2        ( P_CLK_PATTERN[1] ),
     .D3        ( P_CLK_PATTERN[2] ),
     .D4        ( P_CLK_PATTERN[3] ),
     .D5        ( 1'b0             ),
     .D6        ( 1'b0             ),
     .D7        ( 1'b0             ),
     .D8        ( 1'b0             ),
     .OCE       ( 1'b1             ),// 1-bit input: Output data clock enable
     .RST       ( i_target_rst     ),// 1-bit input: Reset
    // SHIFTIN1 / SHIFTIN2: 1-bit (each) input: Data input expansion (1-bit each)
     .SHIFTIN1  ( 1'b0             ),
     .SHIFTIN2  ( 1'b0             ),
    // T1 - T4: 1-bit (each) input: Parallel 3-state inputs
     .T1        ( 1'b0             ),
     .T2        ( 1'b0             ),
     .T3        ( 1'b0             ),
     .T4        ( 1'b0             ),
     .TBYTEIN   ( 1'b0             ),// 1-bit input: By
     .TCE       (1'b0              )  // 1-bit input: 3-state clock enable
);

ISERDESE2 #(
    .DATA_RATE        ("DDR"       ), // DDR, SDR
    .DATA_WIDTH       (4           ), // Parallel data width (2-8,10,14)
    .DYN_CLKDIV_INV_EN("FALSE"     ), // Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
    .DYN_CLK_INV_EN   ("FALSE"     ), // Enable DYNCLKINVSEL inversion (FALSE, TRUE)
    // INIT_Q1 - INIT_Q4: Initial value on the Q outputs (0/1)
    .INIT_Q1          (1'b0        ),
    .INIT_Q2          (1'b0        ),
    .INIT_Q3          (1'b0        ),
    .INIT_Q4          (1'b0        ),
    .INTERFACE_TYPE   ("NETWORKING"), // MEMORY, MEMORY_DDR3, MEMORY_QDR, NETWORKING, OVERSAMPLE
    .IOBDELAY         ("NONE"      ), // NONE, BOTH, IBUF, IFD
    .NUM_CE           (1           ), // Number of clock enables (1,2)
    .OFB_USED         ("TRUE"      ), // Select OFB path (FALSE, TRUE)
    .SERDES_MODE      ("MASTER"    ), // MASTER, SLAVE
    // SRVAL_Q1 - SRVAL_Q4: Q output values when SR is used (0/1)
    .SRVAL_Q1         (1'b0        ),
    .SRVAL_Q2         (1'b0        ),
    .SRVAL_Q3         (1'b0        ),
    .SRVAL_Q4         (1'b0        )
) ISERDESE2_inst (
     .O            (                 ),// 1-bit output: Combinatorial output
    // Q1 - Q8: 1-bit (each) output: Registered data outputs
     .Q1           ( s_dat_tmp[0]    ),
     .Q2           ( s_dat_tmp[1]    ),
     .Q3           ( s_dat_tmp[2]    ),
     .Q4           ( s_dat_tmp[3]    ),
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
     .CLK          ( i_refclk        ),// 1-bit input: High-speed clock
     .CLKB         ( ~i_refclk       ),// 1-bit input: High-speed secondary clock
     .CLKDIV       ( i_target_divclk ),// 1-bit input: Divided clock
     .OCLK         ( 1'b0            ),// 1-bit input: High speed output clock used when INTERFACE_TYPE="MEMORY"
    // Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inversion pins to switch clock polarity
     .DYNCLKDIVSEL ( 1'b0            ),// 1-bit input: Dynamic CLKDIV inversion
     .DYNCLKSEL    ( 1'b0            ),// 1-bit input: Dynamic CLK/CLKB inversion
    // Input Data: 1-bit (each) input: ISERDESE2 data input ports
     .D            ( 1'b0            ),// 1-bit input: Data input
     .DDLY         ( 1'b0            ),// 1-bit input: Serial data from IDELAYE2
     .OFB          ( s_ofb           ),// 1-bit input: Data feedback from OSERDESE2
     .OCLKB        ( 1'b0            ),// 1-bit input: High speed negative edge output clock
     .RST          ( i_target_rst    ),// 1-bit input: Active high asynchronous reset
    // SHIFTIN1, SHIFTIN2: 1-bit (each) input: Data width expansion input ports
     .SHIFTIN1     ( 1'b0            ),
     .SHIFTIN2     ( 1'b0            ) 
);

always@(posedge i_target_divclk or posedge i_target_rst)
begin
  if(i_target_rst)
  begin
    o_clk_pattern <= 'd0;
  end
  else begin
    o_clk_pattern <= s_dat_tmp;
  end
end

endmodule 

