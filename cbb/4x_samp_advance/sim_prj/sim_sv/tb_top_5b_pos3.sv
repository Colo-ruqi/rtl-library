`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2025/11/27 16:00:10
// Design Name: 
// Module Name: tb_top
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
//`define SIMULATION 

module tb_top_5b_pos3;
localparam          LP_POS_CASE       = 3               ; 

logic  clk ;
logic  rst_n ;

localparam LP_CLK_PRD = 10;

initial 
begin
    clk = 1;
    forever
        #(LP_CLK_PRD/2) clk = ~clk;
end

initial 
begin
    rst_n = 0;
    #1000ns;
    rst_n = 1;
end

  parameter          P_SYNC_DW = 5      ; 
  parameter          P_DATAWIDTH = 5    ; 

localparam  real    LP_SYNC_EXPAND_NUM   = P_SYNC_DW+4                       ; 
localparam  real    LP_SYNC_SLICE_NUM_RE = $ceil(LP_SYNC_EXPAND_NUM/5)       ; 
localparam  integer LP_SYNC_SLICE_NUM    = LP_SYNC_SLICE_NUM_RE              ; 
localparam          LP_SYNC_REG_DW       = LP_SYNC_SLICE_NUM*5               ; 


logic s_unlock;
logic [P_SYNC_DW-1:0] s_sync_code;
logic s_rx_dat_vld;
logic [4:0] s_rx_dat;
logic o_align_lock;
logic o_deserialz_out_vld;
logic [P_DATAWIDTH-1:0] o_deserialz_out;
logic [4:0] num1;
logic [4:0] num2;
logic [9:0] num;
assign  num = {num1, num2};

initial begin
  s_sync_code = 'h1a;
  s_unlock    = 'd0;
end

initial begin
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 0;
  num1     <= 1;
  num2     <= 2;
  s_unlock     <= 0;
  #1000;

  empty_run;

  s_rx_dat_vld <= 1;
  s_rx_dat     <= 'h3;
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= {3'b010, num[9 -: (5-LP_POS_CASE)]};
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);

  repeat(300) begin
    s_rx_dat_vld <= 1;
    s_rx_dat     <= num[LP_POS_CASE+4 -: 5];
    #LP_CLK_PRD;
    s_rx_dat_vld <= 0;
    num1     <= num1 + 1;
    num2     <= num2 + 1;
    #(2*LP_CLK_PRD);
  end

  s_unlock <= 1;
  #LP_CLK_PRD;
  s_unlock <= 0;

  empty_run;

  num1 <= 5;
  num2 <= 6;
  #(2*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= 'h3;
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= {3'b010, num[9 -: (5-LP_POS_CASE)]};
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);

  repeat(300) begin
    s_rx_dat_vld <= 1;
    s_rx_dat     <= num[LP_POS_CASE+4 -: 5];
    #LP_CLK_PRD;
    s_rx_dat_vld <= 0;
    num1     <= num1 + 1;
    num2     <= num2 + 1;
    #(2*LP_CLK_PRD);
  end

end


oversamp4x_dru_align
#(
     .P_SYNC_DW   ( P_SYNC_DW   ),
     .P_DATAWIDTH ( P_DATAWIDTH ) 
)
u_dut_top
(
     .clkdiv              ( clk              ),//[ I] ,           1-bit
     .i_unlock            ( s_unlock            ),//[ I] ,           1-bit
     .i_sync_code         ( s_sync_code         ),//[ I] ,   P_SYNC_DW-bit
     .i_rx_dat_vld        ( s_rx_dat_vld        ),//[ I] ,           1-bit
     .i_rx_dat            ( s_rx_dat            ),//[ I] ,           5-bit
     .o_align_lock        ( o_align_lock        ),//[ O] ,           1-bit
     .o_deserialz_out_vld ( o_deserialz_out_vld ),//[ O] ,           1-bit
     .o_deserialz_out     ( o_deserialz_out     ) //[ O] , P_DATAWIDTH-bit
);

task empty_run;

  //----------------------------------------
  s_rx_dat_vld <= 1;
  s_rx_dat     <= 'd0;
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= 'd7;
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= 'd3;
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= 'd7;
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= 'd3;
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= 'd7;
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= 'd3;
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= 'd7;
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= 'd3;
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  #(2*LP_CLK_PRD);
  //----------------------------------------

endtask


endmodule
