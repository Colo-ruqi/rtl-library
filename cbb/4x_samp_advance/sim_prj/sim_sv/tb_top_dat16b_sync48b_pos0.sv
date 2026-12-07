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

module tb_top_dat16b_sync48b_pos0;
localparam          LP_POS_CASE       = 0               ; 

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

  parameter          P_SYNC_DW = 48      ; 
  parameter          P_DATAWIDTH = 16    ; 

localparam  real    LP_SYNC_RE        = P_SYNC_DW                       ; 
localparam  real    LP_SYNC_SLICE_RE  = $floor(LP_SYNC_RE/5)           ; 
localparam  integer LP_SYNC_SLICE_NUM = LP_SYNC_SLICE_RE               ; 
localparam          LP_SYNC_MOD5      = P_SYNC_DW-LP_SYNC_SLICE_NUM*5; 

localparam  real    LP_DATAWID_RE        = P_DATAWIDTH                       ; 
localparam  real    LP_DATAWID_SLICE_RE  = $floor(LP_DATAWID_RE/5)           ; 
localparam  integer LP_DATAWID_SLICE_NUM = LP_DATAWID_SLICE_RE               ; 
localparam          LP_DATAWID_MOD5      = P_DATAWIDTH-LP_DATAWID_SLICE_NUM*5; 

localparam          DATA_FIFO_DEPTH = 4096                                          ; 
localparam          LP_DAT_FIFO_RD_DATA_WIDTH = 5                                          ; 
localparam          LP_DAT_FIFO_READ_DEPTH    = DATA_FIFO_DEPTH*P_DATAWIDTH/LP_DAT_FIFO_RD_DATA_WIDTH; 
localparam          LP_DAT_FIFO_RD_COUNT      = $clog2(LP_DAT_FIFO_READ_DEPTH)+1                      ; 
localparam          LP_DAT_FIFO_WR_COUNT      = $clog2(DATA_FIFO_DEPTH)+1                             ; 

logic s_unlock;
logic [P_SYNC_DW-1:0] s_sync_code;
reg [P_SYNC_DW+8:0] s_sync_code_exp='d0;
logic o_align_lock;
logic o_deserialz_out_vld;
logic [P_DATAWIDTH-1:0] o_deserialz_out;
logic [P_DATAWIDTH-1:0] num1;
logic [P_DATAWIDTH-1:0] num2;
logic [2*P_DATAWIDTH-1:0] num;
integer index;
integer shift_num;
wire [31:0] num_pos;
logic s_test1;

logic rd_en;
logic sel;
logic data_valid;
logic [4:0] data_out;
logic test_valid;
logic [4:0] test_data;
logic s_dut_dat_vld;
logic [4:0] s_dut_dat;
logic empty;
logic full;
logic overflow;
logic s_rx_dat_vld;
logic [LP_POS_CASE+2*P_DATAWIDTH-1:0] s_rx_dat;
logic [P_DATAWIDTH-1:0] wr_dat;

//logic [P_DATAWIDTH-1:0] test_num1;
//logic [P_DATAWIDTH-1:0] test_num2;
//logic [P_DATAWIDTH-1:0] test_num3;
//logic [P_DATAWIDTH-1:0] test_num4;

//assign  test_num1 = s_sync_code[P_SYNC_DW-P_DATAWIDTH*0-1 -: P_DATAWIDTH];
//assign  test_num2 = s_sync_code[P_SYNC_DW-P_DATAWIDTH*1-1 -: P_DATAWIDTH];
//assign  test_num3 = s_sync_code[P_SYNC_DW-P_DATAWIDTH*2-1 -: P_DATAWIDTH];
//assign  test_num4 = s_rx_dat[LP_POS_CASE+2*P_DATAWIDTH-1:P_DATAWIDTH];


assign  wr_dat = s_rx_dat[LP_POS_CASE+2*P_DATAWIDTH-1 -: P_DATAWIDTH];


//assign  num = {num1, num2};
assign  num_pos = 2*P_DATAWIDTH-index-1;

initial begin
  s_sync_code = 'h8aeb_1aeb_5aeb;
end

initial begin
  rd_en <= 'd0;

  forever begin
    #(1*LP_CLK_PRD);
    if(empty)
    begin
      rd_en <= 'd1;
      #(1*LP_CLK_PRD);
      rd_en <= 'd0;
      #(1*LP_CLK_PRD);
    end
  end
end

initial begin
  #1;
  s_test1 = 0;
  sel = 0;
  test_valid = 0;
  test_data = 0;
  index = 0;
  shift_num = 0;
  num1 = 1;
  rd_en = 0;
  s_rx_dat_vld <= 0;
  s_rx_dat     <= 'd0;
  s_unlock     <= 0;
  #1000;

  #(5*LP_CLK_PRD);
  empty_run;
  #(5*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= {{LP_POS_CASE{1'b0}}, s_sync_code[P_SYNC_DW-P_DATAWIDTH*0-1 -: P_DATAWIDTH], s_sync_code[P_SYNC_DW-P_DATAWIDTH*1-1 -: P_DATAWIDTH]};
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  #(5*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= {s_rx_dat[0 +: LP_POS_CASE+P_DATAWIDTH], s_sync_code[P_SYNC_DW-P_DATAWIDTH*2-1 -: P_DATAWIDTH]};
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  #(5*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= {s_rx_dat[0 +: LP_POS_CASE+P_DATAWIDTH], num1};
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  num1 = num1 + 1;
  #(5*LP_CLK_PRD);

  repeat(300) begin
    s_rx_dat_vld <= 1;
    s_rx_dat     <= {s_rx_dat[0 +: LP_POS_CASE+P_DATAWIDTH], num1};
    #LP_CLK_PRD;
    s_rx_dat_vld <= 0;
    num1 = num1 + 1;
    #(5*LP_CLK_PRD);
  end
 
  #(10*LP_CLK_PRD);
  s_unlock <= 1;
  #LP_CLK_PRD;
  s_unlock <= 0;
  index = 0;

  #(5*LP_CLK_PRD);
  empty_run;
  #(5*LP_CLK_PRD);

  num1 = 5;
  #(2*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= {{LP_POS_CASE{1'b0}}, s_sync_code[P_SYNC_DW-P_DATAWIDTH*0-1 -: P_DATAWIDTH], s_sync_code[P_SYNC_DW-P_DATAWIDTH*1-1 -: P_DATAWIDTH]};
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  #(5*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= {s_rx_dat[0 +: LP_POS_CASE+P_DATAWIDTH], s_sync_code[P_SYNC_DW-P_DATAWIDTH*2-1 -: P_DATAWIDTH]};
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  #(5*LP_CLK_PRD);

  s_rx_dat_vld <= 1;
  s_rx_dat     <= {s_rx_dat[0 +: LP_POS_CASE+P_DATAWIDTH], num1};
  #LP_CLK_PRD;
  s_rx_dat_vld <= 0;
  num1 = num1 + 1;
  #(5*LP_CLK_PRD);

  forever begin
    s_rx_dat_vld <= 1;
    s_rx_dat     <= {s_rx_dat[0 +: LP_POS_CASE+P_DATAWIDTH], num1};
    #LP_CLK_PRD;
    s_rx_dat_vld <= 0;
    num1 = num1 + 1;
    #(5*LP_CLK_PRD);
  end

end

oversamp4x_dru_align
#(
     .P_SYNC_DW   ( P_SYNC_DW   ),
     .P_DATAWIDTH ( P_DATAWIDTH ) 
)
u_dut_top
(
     .clkdiv              ( clk                 ),//[ I] ,           1-bit
     .i_unlock            ( s_unlock            ),//[ I] ,           1-bit
     .i_sync_code         ( s_sync_code         ),//[ I] ,   P_SYNC_DW-bit
     .i_rx_dat_vld        ( s_dut_dat_vld       ),//[ I] ,           1-bit
     .i_rx_dat            ( s_dut_dat           ),//[ I] ,           5-bit
     .o_align_lock        ( o_align_lock        ),//[ O] ,           1-bit
     .o_deserialz_out_vld ( o_deserialz_out_vld ),//[ O] ,           1-bit
     .o_deserialz_out     ( o_deserialz_out     ) //[ O] , P_DATAWIDTH-bit
);

task empty_run;

  //----------------------------------------
  sel = 1;
  #LP_CLK_PRD;
  test_valid <= 1;
  test_data     <= 'd0;
  #LP_CLK_PRD;
  test_valid <= 0;
  test_data     <= 'd0;
  #(2*LP_CLK_PRD);

  test_valid <= 1;
  test_data     <= 'd7;
  #LP_CLK_PRD;
  test_valid <= 0;
  test_data     <= 'd0;
  #(2*LP_CLK_PRD);

  test_valid <= 1;
  test_data     <= 'd3;
  #LP_CLK_PRD;
  test_valid <= 0;
  test_data     <= 'd0;
  #(2*LP_CLK_PRD);

  test_valid <= 1;
  test_data     <= 'd7;
  #LP_CLK_PRD;
  test_valid <= 0;
  test_data     <= 'd0;
  #(2*LP_CLK_PRD);

  test_valid <= 1;
  test_data     <= 'd3;
  #LP_CLK_PRD;
  test_valid <= 0;
  test_data     <= 'd0;
  #(2*LP_CLK_PRD);

  test_valid <= 1;
  test_data     <= 'd7;
  #LP_CLK_PRD;
  test_valid <= 0;
  test_data     <= 'd0;
  #(2*LP_CLK_PRD);

  test_valid <= 1;
  test_data     <= 'd3;
  #LP_CLK_PRD;
  test_valid <= 0;
  test_data     <= 'd0;
  #(2*LP_CLK_PRD);

  test_valid <= 1;
  test_data     <= 'd7;
  #LP_CLK_PRD;
  test_valid <= 0;
  test_data     <= 'd0;
  #(2*LP_CLK_PRD);

  test_valid <= 1;
  test_data     <= 'd3;
  #LP_CLK_PRD;
  test_valid <= 0;
  test_data     <= 'd0;
  #(2*LP_CLK_PRD);
  sel = 0;
  #LP_CLK_PRD;
  //----------------------------------------

endtask

    function automatic logic [2*P_DATAWIDTH-1:0] bit_left_shift(input logic [2*P_DATAWIDTH-1:0] din,input integer num);
        for (int i = 0; i < 2*P_DATAWIDTH; i++) begin
          if(i<num)
          begin
            bit_left_shift[i] = din[2*P_DATAWIDTH-num + i];
          end
          else
          begin
            bit_left_shift[i] = din[i - num];
          end
        end
    endfunction

buf_wide_cvt_0 #(
//    parameter simTdly      = 1,                           // 仿真延时参数
//    parameter lcmDeepth    = 2**1,                        // 2^N并且N>0
//    parameter mstdWidth    = 8,                           // 输入数据位宽
//    parameter slvdWidth    = 16                           // 输出数据位宽
     .simTdly     ( 1                         ),
     .lcmDeepth     ( 2**16                     ),
     .mstdWidth     ( P_DATAWIDTH                     ),
     .slvdWidth     ( 5                     )
) ddr_wdata_fifo(
     .clk     ( clk   ),//[ I] ,         1-bit: 时钟
     .reset   ( ~rst_n        ),//[ I] ,         1-bit: 复位，高有效
     .m_tdata ( wr_dat ),//[ I] , mstdWidth-bit: 数据输入，高位数据放在高位
     .m_valid ( s_rx_dat_vld ),//[ I] ,         1-bit: 数据输入valid信号
     .m_ready ( empty ),//[ O] ,         1-bit: 数据输入ready信号
     .s_tdata ( data_out ),//[ O] , slvdWidth-bit: 数据输出，高位数据放在高位
     .s_valid ( data_valid ),//[ O] ,         1-bit: 数据输出valid信号
     .s_ready ( rd_en ) //[ I] ,         1-bit: 数据输出ready信号
);


assign  s_dut_dat     = sel ? test_data  : data_out;
assign  s_dut_dat_vld = sel ? test_valid : (data_valid & rd_en);

endmodule
