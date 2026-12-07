module test_case
#(
parameter  P_DW = 1,
parameter  P_CASE_DW = 8,
parameter  P_BRANCH_NUM= 16 ,
parameter  P_BRANCH_BIT = $clog2(P_BRANCH_NUM)
)
(
input  wire        clk ,
input  wire        rst,

input  wire [P_DW-1:0] i_number1 ,
input  wire [P_DW-1:0] i_number2 ,

input  wire  [P_BRANCH_NUM-1:0]      i_branch ,
input  wire  [P_BRANCH_NUM*P_DW-1:0]      i_channel ,
input  wire  [P_CASE_DW-1:0]      i_case_sel ,

output reg   [P_DW-1:0]      r_rslt = 'd0
//output reg [P_BRANCH_BIT-1:0]        r_rslt = 'd0

);

//always@(*) begin
//  case(i_branch[P_BRANCH_NUM-1:0])
//    'd1 : begin
//      r_sel_tmp = 'd0;
//    end
//    'd2 : begin
//      r_sel_tmp = 'd1;
//    end
//    'd4 : begin
//      r_sel_tmp = 'd2;
//    end
//    'd8 : begin
//      r_sel_tmp = 'd3;
//    end
//    'd16 : begin
//      r_sel_tmp = 'd4;
//    end
//    'd32 : begin
//      r_sel_tmp = 'd5;
//    end
//    'd64 : begin
//      r_sel_tmp = 'd6;
//    end
//    'd128 : begin
//      r_sel_tmp = 'd7;
//    end
////    'd256 : begin
////      r_sel_tmp = 'd8;
////    end
////    'd512 : begin
////      r_sel_tmp = 'd9;
////    end
////    'd1024 : begin
////      r_sel_tmp = 'd10;
////    end
////    'd2048 : begin
////      r_sel_tmp = 'd11;
////    end
////    'd4096 : begin
////      r_sel_tmp = 'd12;
////    end
////    'd8192 : begin
////      r_sel_tmp = 'd13;
////    end
////    'd16384 : begin
////      r_sel_tmp = 'd14;
////    end
////    'd32768 : begin
////      r_sel_tmp = 'd15;
////    end
//    default : begin
//      r_sel_tmp = 'd0;
//    end
//  endcase
//end

//always@(posedge clk) begin
//  case(i_branch[P_BRANCH_NUM-1:0])
//    'd1 : begin
//      r_sel_tmp <= 'd0;
//    end
//    'd2 : begin
//      r_sel_tmp <= 'd1;
//    end
//    'd4 : begin
//      r_sel_tmp <= 'd2;
//    end
//    'd8 : begin
//      r_sel_tmp <= 'd3;
//    end
//    'd16 : begin
//      r_sel_tmp <= 'd4;
//    end
//    'd32 : begin
//      r_sel_tmp <= 'd5;
//    end
//    'd64 : begin
//      r_sel_tmp <= 'd6;
//    end
//    'd128 : begin
//      r_sel_tmp <= 'd7;
//    end
//    'd256 : begin
//      r_sel_tmp <= 'd8;
//    end
//    'd512 : begin
//      r_sel_tmp <= 'd9;
//    end
//    'd1024 : begin
//      r_sel_tmp <= 'd10;
//    end
//    'd2048 : begin
//      r_sel_tmp <= 'd11;
//    end
//    'd4096 : begin
//      r_sel_tmp <= 'd12;
//    end
//    'd8192 : begin
//      r_sel_tmp <= 'd13;
//    end
//    'd16384 : begin
//      r_sel_tmp <= 'd14;
//    end
//    'd32768 : begin
//      r_sel_tmp <= 'd15;
//    end
//    default : begin
//      r_sel_tmp <= 'd0;
//    end
//  endcase
//end


////always@(posedge clk) begin
//  r_rslt <= r_sel_tmp;
//end

//always@(posedge clk) begin
//  case(r_sel_tmp)
////  case(i_branch[P_BRANCH_NUM-1:0])
//    'd0 : begin
//      r_rslt <= i_channel[0];
//    end
//    'd1 : begin
//      r_rslt <= i_channel[1];
//    end
//    'd2 : begin
//      r_rslt <= i_channel[2];
//    end
//    'd3 : begin
//      r_rslt <= i_channel[3];
//    end
//    'd4 : begin
//      r_rslt <= i_channel[4];
//    end
//    'd5 : begin
//      r_rslt <= i_channel[5];
//    end
//    'd6 : begin
//      r_rslt <= i_channel[6];
//    end
//    'd7 : begin
//      r_rslt <= i_channel[7];
//    end
//    default : begin
//      r_rslt <= 'd0;
//    end
//  endcase
//end

//always@(posedge clk) begin
//  case(r_sel_tmp)
////  case(i_branch[P_BRANCH_NUM-1:0])
//    'd0 : begin
//      r_rslt <= i_channel[0 +: P_DW];
//    end
//    'd1 : begin
//      r_rslt <= i_channel[P_DW +: P_DW];
//    end
//    'd2 : begin
//      r_rslt <= i_channel[2*P_DW +: P_DW];
//    end
//    'd3 : begin
//      r_rslt <= i_channel[3*P_DW +: P_DW];
//    end
//    'd4 : begin
//      r_rslt <= i_channel[4*P_DW +: P_DW];
//    end
//    'd5 : begin
//      r_rslt <= i_channel[5*P_DW +: P_DW];
//    end
//    'd6 : begin
//      r_rslt <= i_channel[6*P_DW +: P_DW];
//    end
//    'd7 : begin
//      r_rslt <= i_channel[7*P_DW +: P_DW];
//    end
//    default : begin
//      r_rslt <= 'd0;
//    end
//  endcase
//end

always@(posedge clk) begin
  case(i_branch[P_BRANCH_NUM-1:0])
    'd1 : begin
      r_rslt <= i_channel[0 +: P_DW];
    end
    'd2 : begin
      r_rslt <= i_channel[P_DW +: P_DW];
    end
    'd4 : begin
      r_rslt <= i_channel[2*P_DW +: P_DW];
    end
    'd8 : begin
      r_rslt <= i_channel[3*P_DW +: P_DW];
    end
    'd16 : begin
      r_rslt <= i_channel[4*P_DW +: P_DW];
    end
    'd32 : begin
      r_rslt <= i_channel[5*P_DW +: P_DW];
    end
    'd64 : begin
      r_rslt <= i_channel[6*P_DW +: P_DW];
    end
    'd128 : begin
      r_rslt <= i_channel[7*P_DW +: P_DW];
    end
    'd256 : begin
      r_rslt <= i_channel[8*P_DW +: P_DW];
    end
    'd512 : begin
      r_rslt <= i_channel[9*P_DW +: P_DW];
    end
    'd1024 : begin
      r_rslt <= i_channel[10*P_DW +: P_DW];
    end
    'd2048 : begin
      r_rslt <= i_channel[11*P_DW +: P_DW];
    end
    'd4096 : begin
      r_rslt <= i_channel[12*P_DW +: P_DW];
    end
    'd8192 : begin
      r_rslt <= i_channel[13*P_DW +: P_DW];
    end
    'd16384 : begin
      r_rslt <= i_channel[14*P_DW +: P_DW];
    end
    'd32768 : begin
      r_rslt <= i_channel[15*P_DW +: P_DW];
    end
    default : begin
      r_rslt <= 'd0;
    end
  endcase
end


endmodule 
