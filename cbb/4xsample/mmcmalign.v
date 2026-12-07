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
module mmcmalign
#(
  parameter          P_CLK_PATTERN = 4'b1010
)
(
  input                               i_refclk          , 
  input                               i_target_clk      , //frequence equal i_refclk
  input                               i_target_divclk   , //half of i_target_clk
  input                               i_target_rst      , 
  input                               i_mmcm_locked     , 
  input                               i_psdone          , 
  output                              o_ps_inc          , 
  output                              o_ps_ine          , 
  output                              o_align_done       
);
//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire          [3 :0]          s_clk_pattern ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

mmcmalign_intf
#(
     .P_CLK_PATTERN ( P_CLK_PATTERN ) 

)
u_mmcmalign_intf
(
     .i_refclk        ( i_refclk        ),//[ I] , 1-bit
     .i_target_clk    ( i_target_clk    ),//[ I] , 1-bit: frequence equal i_refclk
     .i_target_divclk ( i_target_divclk ),//[ I] , 1-bit: half of i_target_clk
     .i_target_rst    ( i_target_rst    ),//[ I] , 1-bit
     .o_clk_pattern   ( s_clk_pattern   ) //[ O] , 4-bit
);

mmcmalign_proc
#(
     .P_CLK_PATTERN ( P_CLK_PATTERN ) 
)
u_mmcmalign_proc
(
//     .i_refclk        ( i_refclk        ),//[ I] , 1-bit
//     .i_target_clk    ( i_target_clk    ),//[ I] , 1-bit: frequence equal i_refclk
     .i_target_divclk ( i_target_divclk ),//[ I] , 1-bit: half of i_target_clk
     .i_target_rst    ( i_target_rst    ),//[ I] , 1-bit
     .i_clk_pattern   ( s_clk_pattern   ),//[ I] , 4-bit
     .i_mmcm_locked   ( i_mmcm_locked   ),//[ I] , 1-bit
     .i_psdone        ( i_psdone        ),//[ I] , 1-bit
     .o_ps_inc        ( o_ps_inc        ),//[ O] , 1-bit
     .o_ps_ine        ( o_ps_ine        ),//[ O] , 1-bit
     .o_align_done    ( o_align_done    ) //[ O] , 1-bit
);

endmodule 

