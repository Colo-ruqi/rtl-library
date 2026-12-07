//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2025/12/05 14:29
//File Name:    oversamp4x_template_top.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module oversamp4x_template_top
#(
  parameter          P_CLKIN_PRD   = 8.000  , 
  parameter          P_SYNC_DW     = 32     , 
  parameter          P_RXWIDTH     = 2      , 
  parameter          P_DATA_RATE   = 800    , //unit:ps
  parameter          P_CLK_PATTERN = 4'b1010, 
  parameter          P_DATAWIDTH   = 10      
)
(
  input                                                      i_unlock          , //in i_usr_clkdiv domain
  input                [P_SYNC_DW             -1:0]          i_sync_code       , 
  output               [P_RXWIDTH             -1:0]          o_align_lock      , 

  input                                                      i_clk_p           , 
  input                                                      i_clk_n           , 
  input                                                      i_rst             , 
  input                [P_RXWIDTH             -1:0]          i_rxd_p           , 
  input                [P_RXWIDTH             -1:0]          i_rxd_n           , 

  output               [P_RXWIDTH             -1:0]          o_rxdata_vld      , 
  output               [P_RXWIDTH*P_DATAWIDTH -1:0]          o_rxdata
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_MMCM_CLKOUT_BUFG = 7'b0001111; //~~
//localparam          LP_MMCM_CLKOUT_BUFG = 7'b0011001; 
//localparam          LP_MMCM_CLKOUT_BUFG = 7'b0000000; 
//localparam          LP_MMCM_CLKOUT_FINE = 7'b0011000; 
localparam          LP_MMCM_CLKOUT_FINE = 7'b0000000; 
localparam          LP_MMCM_DIV_NUM     = 1         ; 
localparam          LP_MMCM_MULT_NUM    = 10.000    ; //Fvco=1250MHz
localparam          LP_MMCM_CLK0_DIV    = 4.125     ; //303.03MHz
localparam          LP_MMCM_CLK1_DIV    = 2         ; //625MHz
localparam          LP_MMCM_CLK2_DIV    = 2         ; //625MHz,90phase
localparam          LP_MMCM_CLK3_DIV    = 4         ; //312.5MHz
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

localparam          LP_REF_FREQ  = 1000/P_CLKIN_PRD/LP_MMCM_DIV_NUM/LP_MMCM_CLK0_DIV*LP_MMCM_MULT_NUM; //303.03MHz

localparam          LP_CH_SYNC_EN  = 1 ;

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

async_oversamp4x_top
#(
     .P_REF_FREQ   ( LP_REF_FREQ   ),
     .P_CH_SYNC_EN ( LP_CH_SYNC_EN ),
     .P_SYNC_DW    ( P_SYNC_DW     ),
     .P_RXWIDTH    ( P_RXWIDTH     ),
     .P_DATA_RATE  ( P_DATA_RATE   ),//unit:ps
     .P_DATAWIDTH  ( P_DATAWIDTH   ) 
)
u_async_oversamp4x_top
(
     .i_serdes_clk0    ( s_clk0            ),//[ I] ,                     1-bit
     .i_serdes_clk90   ( s_clk90           ),//[ I] ,                     1-bit
     .i_ref_clk        ( s_ref_clk         ),//[ I] ,                     1-bit
     .i_ref_clk_rst    ( s_ref_clk_rst     ),//[ I] ,                     1-bit
     .i_rxd_p          ( i_rxd_p           ),//[ I] ,             P_RXWIDTH-bit
     .i_rxd_n          ( i_rxd_n           ),//[ I] ,             P_RXWIDTH-bit

     .i_usr_clk        ( s_bufg_clk        ),//[ I] ,                     1-bit
     .i_usr_clkdiv     ( s_bufg_clkdiv     ),//[ I] ,                     1-bit
     .i_usr_clkdiv_rst ( s_bufg_clkdiv_rst ),//[ I] ,                     1-bit
     .i_unlock         ( i_unlock          ),//[ I] ,                     1-bit ,in i_usr_clkdiv domain
     .i_sync_code      ( i_sync_code       ),//[ I] ,             P_SYNC_DW-bit
     .o_align_lock     ( o_align_lock      ),//[ O] ,             P_RXWIDTH-bit
     .o_rxdata_vld     ( o_rxdata_vld      ),//[ O] ,             P_RXWIDTH-bit
     .o_rxdata         ( o_rxdata          ),//[ O] , P_RXWIDTH*P_DATAWIDTH-bit
     .o_dfx_status     (                   ) //[ O] ,                     2-bit
);

mmcme2_drp_top
#(
     .P_BUF_IN       ( "NONE"              ),// BUFG: Use bufg ; NONE:connect directly
     .P_DRP_EN       ( 0                   ),// 0:only configure clk , 1:use drp
     .P_USE_BUFG     ( LP_MMCM_CLKOUT_BUFG ),// 7bit ,0:clk use in logic , 1:clk output fpga
     .P_USE_ODDR     ( 'd0                 ),// 7bit ,0:clk use in logic , 1:clk output fpga
     .P_FALLB_BUFG   ( "BUFG"              ),// BUFG: Use bufg ; NONE:connect directly
     .P_DIV_NUM      ( LP_MMCM_DIV_NUM     ),// support 1 to 106
     .P_MULT_NUM     ( LP_MMCM_MULT_NUM    ),// support 2 to 64, or 2.000 to 64.000,incrememts of 0.125
     .P_CLKIN_PERIOD ( P_CLKIN_PRD         ),// Value from 0.968 to 100.000. Set the period (ns) of input clocks
     .P_CLK0_DIV_F   ( LP_MMCM_CLK0_DIV    ),// support 1 to 128, or 2.000 to 128.000 incrememts of 0.125
     .P_CLK1_DIV     ( LP_MMCM_CLK1_DIV    ),// support 1 to 128
     .P_CLK2_DIV     ( LP_MMCM_CLK2_DIV    ),// support 1 to 128
     .P_CLK3_DIV     ( LP_MMCM_CLK3_DIV    ),// support 1 to 128
     .P_CLK4_DIV     ( LP_MMCM_CLK4_DIV    ),// support 1 to 128
     .P_CLK5_DIV     ( LP_MMCM_CLK5_DIV    ),// support 1 to 128
     .P_CLK6_DIV     ( LP_MMCM_CLK6_DIV    ),// support 1 to 128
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
//assign  s_ref_clk   = s_clk_out0;
//assign  s_bufg_clkdiv = s_clk_out3;
//assign  s_bufg_clk    = s_clk_out4;
////assign  s_ps_clk      = s_bufg_clkdiv;

assign  s_ref_clk   = s_clk_out0;
assign  s_clk0      = s_clk_out1;
assign  s_clk90     = s_clk_out2;
assign  s_bufg_clkdiv = s_clk_out3;
assign  s_bufg_clk    = s_clk0;

assign  s_ref_clk_rst  = w_clk_rst[0];
assign  s_clk0_rst     = w_clk_rst[1];
assign  s_clk90_rst    = w_clk_rst[2];
assign  s_bufg_clkdiv_rst = w_clk_rst[3];
assign  s_bufg_clk_rst = w_clk_rst[4];

//mmcmalign
//#(
//     .P_CLK_PATTERN ( P_CLK_PATTERN ) 
//)
//u_mmcmalign
//(
//     .i_refclk        ( s_clk0            ),//[ I] , 1-bit
//     .i_target_clk    ( s_bufg_clk        ),//[ I] , 1-bit: frequence equal i_refclk
//     .i_target_divclk ( s_bufg_clkdiv     ),//[ I] , 1-bit: half of i_target_clk
//     .i_target_rst    ( s_bufg_clkdiv_rst ),//[ I] , 1-bit
//     .i_mmcm_locked   ( s_locked          ),//[ I] , 1-bit
//     .i_psdone        ( s_psdone          ),//[ I] , 1-bit
//     .o_ps_inc        ( s_ps_inc          ),//[ O] , 1-bit
//     .o_ps_ine        ( s_psen            ),//[ O] , 1-bit
//     .o_align_done    (                   ) //[ O] , 1-bit
//);

endmodule 
