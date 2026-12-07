`timescale 1ns / 1ps
module tb_top;

  parameter          P_DIVIDEND_DW  = 24                         ; //C
  parameter          P_DIVISOR_DW   = 16                         ; //B
  parameter          P_PRECI_NUM    = 8                          ; 
  parameter          P_QUOTIENT_DW  = P_DIVIDEND_DW + P_PRECI_NUM; //A
  parameter          P_REMAINDER_DW = P_DIVISOR_DW               ; //D


reg  clk = 'd0;;
reg  w_src_vld ;
reg [P_DIVIDEND_DW-1:0]w_src_dividend ;
reg [P_DIVISOR_DW-1:0]w_src_divisor ;

wire  w_dst_vld ;
wire [P_QUOTIENT_DW-1:0]w_dst_quotient ;
wire [P_REMAINDER_DW-1:0]w_dst_remainder ;

always #5 clk = ~clk;

initial begin
  w_src_vld <= 0;
  w_src_dividend <= 'd32;
  w_src_divisor <= 'd5;

  #1000;
  w_src_vld <= 1;
  #10;
  w_src_dividend <= 'd175;
  w_src_divisor <= 'd11;
  #10;
  w_src_vld <= 0;

  #1000;
  w_src_dividend <= 'd981;
  w_src_divisor <= 'd325;
  #10;
  w_src_vld <= 1;
  #10;
  w_src_vld <= 0;

  #1000;
  w_src_dividend <= 'd33;
  w_src_divisor <= 'd11;
  #10;
  w_src_vld <= 1;
  #10;
  w_src_vld <= 0;

  #1000;
  w_src_dividend <= 'd95;
  w_src_divisor <= 'd7;
  #10;
  w_src_vld <= 1;
  #10;
  w_src_vld <= 0;


end

cbb_divider
#(
     .P_DIVIDEND_DW  ( P_DIVIDEND_DW  ),//C
     .P_DIVISOR_DW   ( P_DIVISOR_DW   ),//B
     .P_PRECI_NUM    ( P_PRECI_NUM    ),
     .P_QUOTIENT_DW  ( P_QUOTIENT_DW  ),//A
     .P_REMAINDER_DW ( P_REMAINDER_DW ) //D
)
u_cbb_divider
(
     .clk             ( clk           ),//[ I] ,              1-bit
     .i_src_vld       ( w_src_vld       ),//[ I] ,              1-bit
     .i_src_dividend  ( w_src_dividend  ),//[ I] ,  P_DIVIDEND_DW-bit
     .i_src_divisor   ( w_src_divisor   ),//[ I] ,   P_DIVISOR_DW-bit

     .o_dst_vld       ( w_dst_vld       ),//[ O] ,              1-bit
     .o_dst_quotient  ( w_dst_quotient  ),//[ O] ,  P_QUOTIENT_DW-bit
     .o_dst_remainder ( w_dst_remainder ) //[ O] , P_REMAINDER_DW-bit
);


/* GTKWave */
initial
begin            
    $dumpfile("wave.vcd"); //生成的vcd文件名称
    $dumpvars(0, tb_top);    //tb模块名称
end
/* GTKWave */

endmodule
