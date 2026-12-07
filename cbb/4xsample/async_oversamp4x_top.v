//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2025/12/05 14:29
//File Name:    async_oversamp4x_top.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module async_oversamp4x_top
#(
  parameter          P_CLKIN_PRD   = 8.000  , 
  parameter          P_REF_FREQ    = 310    , 
  parameter          P_RXWIDTH     = 2      , 
  parameter          P_IDLY_TAP_M  = 0      , 
  parameter          P_IDLY_TAP_S  = 4      , 
  parameter          P_CLK_PATTERN = 4'b1010, 
  parameter          P_DATAWIDTH   = 10      
)
(
  input                                                      i_clk_p        , 
  input                                                      i_clk_n        , 
  input                                                      i_rst          , 
  input                [P_RXWIDTH             -1:0]          i_rxd_p        , 
  input                [P_RXWIDTH             -1:0]          i_rxd_n        , 

  output               [P_RXWIDTH             -1:0]          o_rxdata_vld   , 
  output               [P_RXWIDTH*P_DATAWIDTH -1:0]          o_rxdata        
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_MMCM_CLKOUT_BUFG = 7'b0011111; 
//localparam          LP_MMCM_CLKOUT_BUFG = 7'b0011000; 
localparam          LP_MMCM_CLKOUT_FINE = 7'b0011000; 
localparam          LP_MMCM_DIV_NUM     = 1         ; 
localparam          LP_MMCM_MULT_NUM    = 10.000    ; 
localparam          LP_MMCM_CLK0_DIV    = 4.032     ; 
localparam          LP_MMCM_CLK1_DIV    = 2         ; 
localparam          LP_MMCM_CLK2_DIV    = 2         ; 
localparam          LP_MMCM_CLK3_DIV    = 4         ; 
localparam          LP_MMCM_CLK4_DIV    = 2         ; 
localparam          LP_MMCM_CLK5_DIV    = 4         ; 
localparam          LP_MMCM_CLK6_DIV    = 4         ; 

localparam          LP_MMCM_CLK0_PHASE  = 0         ; 
localparam          LP_MMCM_CLK1_PHASE  = 0         ; 
localparam          LP_MMCM_CLK2_PHASE  = 90.000    ; 
localparam          LP_MMCM_CLK3_PHASE  = 0         ; 
localparam          LP_MMCM_CLK4_PHASE  = 0         ; 
localparam          LP_MMCM_CLK5_PHASE  = 0         ; 
localparam          LP_MMCM_CLK6_PHASE  = 0         ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//************************************ inst port ************************************//
wire                                      s_clk_in           ; 
wire          [P_RXWIDTH   -1:0]          s_rxd_p            ; 
wire          [P_RXWIDTH   -1:0]          s_rxd_n            ; 

wire                                      s_clk0             ; 
wire                                      s_clk90            ; 
wire                                      s_ref_clk          ; 
wire                                      s_clk0_rst         ; 
wire                                      s_clk90_rst        ; 
wire                                      s_ref_clk_rst      ; 
wire          [P_RXWIDTH*8 -1:0]          s_isrds_dout       ; 

wire                                      s_locked           ; 
wire                                      s_clk_out0         ; 
wire                                      s_clk_out1         ; 
wire                                      s_clk_out2         ; 
wire                                      s_clk_out3         ; 
wire                                      s_clk_out4         ; 
wire                                      s_ps_clk           ; 
wire                                      s_ps_inc           ; 
wire                                      s_psen             ; 
wire                                      s_psdone           ; 

wire                                      s_bufg_clk         ; 
wire                                      s_bufg_clkdiv      ; 
wire                                      s_bufg_clk_rst     ; 
wire                                      s_bufg_clkdiv_rst  ; 
wire          [6             :0]          w_clk_rst          ; 

//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

IBUFDS #(
     .DIFF_TERM    ( "FALSE"   ),// Differential Termination
     .IBUF_LOW_PWR ( "TRUE"    ),// Low power="TRUE", Highest performance="FALSE" 
     .IOSTANDARD   ( "DEFAULT" ) // Specify the input I/O standard
) u_clk_ibufds (
     .O  ( s_clk_in ),// Buffer output
     .I  ( i_clk_p  ),// Diff_p buffer input (connect directly to top-level port)
     .IB ( i_clk_n  ) // Diff_n buffer input (connect directly to top-level port)
);

genvar i;
generate
  for(i=0;i<P_RXWIDTH;i=i+1) begin : rxd_proc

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

    oversamp4x_interface
    #(
       .P_INST_ILDCTRL_N ( i                ),
       .P_REF_FREQ       ( P_REF_FREQ       ),
       .P_IDLY_TAP_M     ( P_IDLY_TAP_M     ),
       .P_IDLY_TAP_S     ( P_IDLY_TAP_S     ) 
    )
    u_oversamp4x_interface
    (
       .i_clk0          ( s_clk0                 ),//[ I] , 1-bit
       .i_clk90         ( s_clk90                ),//[ I] , 1-bit
       .i_ref_clk       ( s_ref_clk              ),//[ I] , 1-bit
       .i_ref_clk_rst   ( 'd0                    ),//[ I] , 1-bit
       .i_clkdiv_rst    ( s_bufg_clkdiv_rst      ),//[ I] , 1-bit
       .i_rxd_p         ( s_rxd_p[i]             ),//[ I] , 1-bit
       .i_rxd_n         ( s_rxd_n[i]             ),//[ I] , 1-bit
       .o_idly_ctrl_rdy (                        ),//[ O] , 1-bit
       .o_isrds_dout    ( s_isrds_dout[i*8 +: 8] ) //[ O] , 8-bit
    );

//    oversamp4x_dru
    oversamp4x_dru_4bit
    u_oversamp4x_dru
    (
     .clk                 ( s_bufg_clk             ),//[ I] , 1-bit
     .clkdiv              ( s_bufg_clkdiv          ),//[ I] , 1-bit
     .i_isrds_rx          ( s_isrds_dout[i*8 +: 8] ),//[ I] , 8-bit
     .o_deserialz_out_vld ( o_rxdata_vld[i]        ),//[ O] , 1-bit
//     .o_deserialz_out     ( o_rxdata[i*10 +: 10]   ) //[ O] , 10-bit
     .o_deserialz_out     ( o_rxdata[i*4 +: 4]   ) //[ O] , 10-bit
    );

  end
endgenerate

mmcme2_drp_top
#(
     .P_BUF_IN       ( "NONE"              ),// BUFG: Use bufg ; NONE:connect directly
     .P_DRP_EN       ( 0                   ),// 0:only configure clk , 1:use drp
     .P_USE_BUFG     ( LP_MMCM_CLKOUT_BUFG ),//  7bit ,0:clk use in logic , 1:clk output fpga
     .P_USE_ODDR     ( 'd0                 ),//  7bit ,0:clk use in logic , 1:clk output fpga
     .P_FALLB_BUFG   ( "NONE"              ),// BUFG: Use bufg ; NONE:connect directly
     .P_DIV_NUM      ( LP_MMCM_DIV_NUM     ),//support 1 to 106
     .P_MULT_NUM     ( LP_MMCM_MULT_NUM    ),//support 2 to 64, or 2.000 to 64.000,incrememts of 0.125
     .P_CLKIN_PERIOD ( P_CLKIN_PRD         ),//Value from 0.968 to 100.000. Set the period (ns) of input clocks
     .P_CLK0_DIV_F   ( LP_MMCM_CLK0_DIV    ),//support 1 to 128, or 2.000 to 128.000 incrememts of 0.125
     .P_CLK1_DIV     ( LP_MMCM_CLK1_DIV    ),//support 1 to 128
     .P_CLK2_DIV     ( LP_MMCM_CLK2_DIV    ),//support 1 to 128
     .P_CLK3_DIV     ( LP_MMCM_CLK3_DIV    ),//support 1 to 128
     .P_CLK4_DIV     ( LP_MMCM_CLK4_DIV    ),//support 1 to 128
     .P_CLK5_DIV     ( LP_MMCM_CLK5_DIV    ),//support 1 to 128
     .P_CLK6_DIV     ( LP_MMCM_CLK6_DIV    ),//support 1 to 128
     .P_FINE_PS      ( LP_MMCM_CLKOUT_FINE ),// 7bit ,1:use fine ps
     .P_CLK0_PHASE   ( LP_MMCM_CLK0_PHASE  ),
     .P_CLK1_PHASE   ( LP_MMCM_CLK1_PHASE  ),
     .P_CLK2_PHASE   ( LP_MMCM_CLK2_PHASE  ),
     .P_CLK3_PHASE   ( LP_MMCM_CLK3_PHASE  ),
     .P_CLK4_PHASE   ( LP_MMCM_CLK4_PHASE  ),
     .P_CLK5_PHASE   ( LP_MMCM_CLK5_PHASE  ),
     .P_CLK6_PHASE   ( LP_MMCM_CLK6_PHASE  ) 
)
u_mmcme2_drp_top
(
     .clk             ( s_clk_in   ),//[ I] ,        1-bit
     .rst             ( i_rst      ),//[ I] ,        1-bit

     .o_dr_rdy        (            ),//[ O] ,        1-bit: ready to reconfiguration
     .i_dr_sof        ( 'd0        ),//[ I] ,        1-bit
     .i_cfg_mult      ( 'd0        ),//[ I] , P_CFG_DW-bit: only support 2 to 64
     .i_cfg_clkin_div ( 'd0        ),//[ I] , P_CFG_DW-bit: only support 1 to 106

     .i_cfg_clk0_div  ( 'd0        ),//[ I] , P_CFG_DW-bit: only support 1 to 128
     .i_cfg_clk1_div  ( 'd0        ),//[ I] , P_CFG_DW-bit: only support 1 to 128
     .i_cfg_clk2_div  ( 'd0        ),//[ I] , P_CFG_DW-bit: only support 1 to 128
     .i_cfg_clk3_div  ( 'd0        ),//[ I] , P_CFG_DW-bit: only support 1 to 128
     .i_cfg_clk4_div  ( 'd0        ),//[ I] , P_CFG_DW-bit: only support 1 to 128
     .i_cfg_clk5_div  ( 'd0        ),//[ I] , P_CFG_DW-bit: only support 1 to 128
     .i_cfg_clk6_div  ( 'd0        ),//[ I] , P_CFG_DW-bit: only support 1 to 128

     .o_lock          ( s_locked   ),//[ O] ,        1-bit: in clk domain
     .o_clk_out0      ( s_clk_out0 ),//[ O] ,        1-bit
     .o_clk_out1      ( s_clk_out1 ),//[ O] ,        1-bit
     .o_clk_out2      ( s_clk_out2 ),//[ O] ,        1-bit
     .o_clk_out3      ( s_clk_out3 ),//[ O] ,        1-bit
     .o_clk_out4      ( s_clk_out4 ),//[ O] ,        1-bit
     .o_clk_out5      (            ),//[ O] ,        1-bit
     .o_clk_out6      (            ),//[ O] ,        1-bit
     .o_clk_rst       ( w_clk_rst  ),//[ O] ,        7-bit

     .i_ps_clk        ( s_ps_clk   ),//[ I] ,        1-bit
     .i_psincdec      ( s_ps_inc   ),//[ I] ,        1-bit
     .i_psen          ( s_psen     ),//[ I] ,        1-bit
     .o_psdone        ( s_psdone   ),//[ O] ,        1-bit

     .o_monitor_rst   (            ),//[ O] ,        1-bit
     .o_dfx_mult_err  (            ) //[ O] ,        1-bit
);

//BUFIO u_bufio_clk0  (.O(s_clk0 ), .I(s_clk_out1));
//BUFIO u_bufio_clk90 (.O(s_clk90), .I(s_clk_out2));
//assign  s_ref_clk     = s_clk_out0;
//assign  s_bufg_clkdiv = s_clk_out3;
//assign  s_bufg_clk    = s_clk_out4;
//assign  s_ps_clk      = s_bufg_clkdiv;

assign  s_clk0        = s_clk_out1;
assign  s_clk90       = s_clk_out2;
assign  s_ref_clk     = s_clk_out0;
assign  s_bufg_clkdiv = s_clk_out3;
assign  s_bufg_clk    = s_clk_out4;
assign  s_ps_clk      = s_bufg_clkdiv;

assign  s_ref_clk_rst  = w_clk_rst[0];
assign  s_clk0_rst     = w_clk_rst[1];
assign  s_clk90_rst    = w_clk_rst[2];
assign  s_bufg_clkdiv_rst = w_clk_rst[3];
assign  s_bufg_clk_rst = w_clk_rst[4];

mmcmalign
#(
     .P_CLK_PATTERN ( P_CLK_PATTERN ) 
)
u_mmcmalign
(
     .i_refclk        ( s_clk0            ),//[ I] , 1-bit
     .i_target_clk    ( s_bufg_clk        ),//[ I] , 1-bit: frequence equal i_refclk
     .i_target_divclk ( s_bufg_clkdiv     ),//[ I] , 1-bit: half of i_target_clk
     .i_target_rst    ( s_bufg_clkdiv_rst ),//[ I] , 1-bit
     .i_mmcm_locked   ( s_locked          ),//[ I] , 1-bit
     .i_psdone        ( s_psdone          ),//[ I] , 1-bit
     .o_ps_inc        ( s_ps_inc          ),//[ O] , 1-bit
     .o_ps_ine        ( s_psen            ),//[ O] , 1-bit
     .o_align_done    (                   ) //[ O] , 1-bit
);

endmodule 
