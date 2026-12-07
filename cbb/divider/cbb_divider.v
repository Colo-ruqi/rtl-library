//////////////////////////////////////////////////////////////
//Engineer:     yanruqi
// 
//Created Time: 2025/04/08 02:13
//File Name:    cbb_divider.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition: cal i_src_dividend/i_src_divisor = o_dst_quotient...o_dst_remainder
//                   C/B = A..D
//               when P_PRECI_NUM != 0,o_dst_quotient transform to fixed-point number
//               P_PRECI_NUM become fraction part.
//Dependencies:
//Revision:      V0.5 , Initial Version
//Additional Comments
////////////////////////////////////////////////////////////
module cbb_divider
#(
//  parameter          P_TYPE         = "unsigned"                 , 
  parameter          P_DIVIDEND_DW  = 26                         , //C
  parameter          P_DIVISOR_DW   = 16                         , //B
  parameter          P_PRECI_NUM    = 0                          , //fraction width
  parameter          P_QUOTIENT_DW  = P_DIVIDEND_DW + P_PRECI_NUM, //A
  parameter          P_REMAINDER_DW = P_DIVISOR_DW                 //D
)
(
  input  wire                                         clk               , 
  input  wire                                         i_src_vld         , 
  input  wire          [P_DIVIDEND_DW  -1:0]          i_src_dividend    , 
  input  wire          [P_DIVISOR_DW   -1:0]          i_src_divisor     , 

  output wire                                         o_dst_vld         , 
  output wire          [P_QUOTIENT_DW  -1:0]          o_dst_quotient    , 
  output wire          [P_REMAINDER_DW -1:0]          o_dst_remainder    
);

//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam   LP_SRL_TYPE = "srl_reg" ;

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

cal_divider_bit
#(
//     .P_TYPE         ( P_TYPE         ),
     .P_POS          ( 0              ),
     .P_DIVIDEND_DW  ( P_DIVIDEND_DW  ),//C
     .P_DIVISOR_DW   ( P_DIVISOR_DW   ),//B
     .P_PRECI_NUM    ( P_PRECI_NUM    ),
     .P_QUOTIENT_DW  ( P_QUOTIENT_DW  ),//A
     .P_REMAINDER_DW ( P_REMAINDER_DW ) //D
)
u000_cal_divi
(
     .clk             ( clk             ),//[ I] ,              1-bit
//     .rst             ( rst             ),//[ I] ,              1-bit

     .i_src_dividend  ( i_src_dividend  ),//[ I] ,  P_DIVIDEND_DW-bit
     .i_src_divisor   ( i_src_divisor   ),//[ I] ,   P_DIVISOR_DW-bit
     .i_up_quotient   ( 'd0             ),//[ I] , P_UP+1-bit

     .o_down_quotient (                 ),//[ O] , P_POS+1-bit
     .o_dst_quotient  ( o_dst_quotient  ),//[ O] ,  P_QUOTIENT_DW-bit
     .o_dst_remainder ( o_dst_remainder ) //[ O] , P_REMAINDER_DW-bit
);

cbb_srl #(
//     .P_SRL_TYPE ( LP_SRL_TYPE               ),
//     .P_SRC_DW   ( 1                         ),
//     .P_DST_DW   ( 1                         ) 
     .P_SRL_NUM  ( P_DIVIDEND_DW+P_PRECI_NUM ),
     .P_SRL_DW   ( 1                         ) 
)
u001_cbb_srl
(
     .clk   ( clk       ),//[ I] ,        1-bit
     .i_src ( i_src_vld ),//[ I] , P_SRC_DW-bit
     .o_dst ( o_dst_vld ) //[ O] , P_DST_DW-bit
);

//div_gen_0 
//your_instance_name
//(
//     .aclk                   ( clk                ),// input wire aclk
//     .s_axis_divisor_tvalid  ( i_src_vld          ),// input wire s_axis_divisor_tvalid
//     .s_axis_divisor_tdata   ( i_src_divisor      ),// input wire [15 : 0] s_axis_divisor_tdata
//     .s_axis_dividend_tvalid ( i_src_vld          ),// input wire s_axis_dividend_tvalid
//     .s_axis_dividend_tdata  ( i_src_dividend     ),// input wire [31 : 0] s_axis_dividend_tdata
//     .m_axis_dout_tvalid     ( o_dst_vld          ),// output wire m_axis_dout_tvalid
//     .m_axis_dout_tdata      ( o_dst_quotient     ) // output wire [47 : 0] m_axis_dout_tdata
//);

endmodule 
