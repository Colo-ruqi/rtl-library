module test_if
#(
parameter  P_DW = 1,
parameter  P_BRANCH_NUM= 16
)
(
input  wire        clk ,
input  wire        rst,

input  wire [P_DW-1:0] i_number1 ,
input  wire [P_DW-1:0] i_number2 ,

input  wire  [P_BRANCH_NUM-1:0]      i_branch ,
input  wire  [P_BRANCH_NUM*P_DW-1:0]      i_channel ,

output reg  [P_DW-1:0]       r_rslt = 'd0

);

//always@(posedge clk) begin
////  if((i_number1 >= i_number2)) begin
//  if(i_branch[0]) begin
//    r_rslt <= i_channel[0];
//  end
//  else if(i_branch[1]) begin
//    r_rslt <= i_channel[1];
//  end
//  else if(i_branch[2]) begin
//    r_rslt <= i_channel[2];
//  end
//  else if(i_branch[3]) begin
//    r_rslt <= i_channel[3];
//  end
//  else if(i_branch[4]) begin
//    r_rslt <= i_channel[4];
//  end
//  else if(i_branch[5]) begin
//    r_rslt <= i_channel[5];
//  end
//  else if(i_branch[6]) begin
//    r_rslt <= i_channel[6];
//  end
//  else if(i_branch[7]) begin
//    r_rslt <= i_channel[7];
//  end
//  else begin
//    r_rslt <= 'd0;
//  end
//end

always@(posedge clk) begin
//  if((i_number1 >= i_number2)) begin
  if(i_branch[0]) begin
    r_rslt <= i_channel[0 +: P_DW];
  end
  else if(i_branch[1]) begin
    r_rslt <= i_channel[P_DW +: P_DW];
  end
  else if(i_branch[2]) begin
    r_rslt <= i_channel[2*P_DW +: P_DW];
  end
  else if(i_branch[3]) begin
    r_rslt <= i_channel[3*P_DW +: P_DW];
  end
  else if(i_branch[4]) begin
    r_rslt <= i_channel[4*P_DW +: P_DW];
  end
  else if(i_branch[5]) begin
    r_rslt <= i_channel[5*P_DW +: P_DW];
  end
  else if(i_branch[6]) begin
    r_rslt <= i_channel[6*P_DW +: P_DW];
  end
  else if(i_branch[7]) begin
    r_rslt <= i_channel[7*P_DW +: P_DW];
  end
  else if(i_branch[8]) begin
    r_rslt <= i_channel[8*P_DW +: P_DW];
  end
  else if(i_branch[9]) begin
    r_rslt <= i_channel[9*P_DW +: P_DW];
  end
  else if(i_branch[10]) begin
    r_rslt <= i_channel[10*P_DW +: P_DW];
  end
  else if(i_branch[11]) begin
    r_rslt <= i_channel[11*P_DW +: P_DW];
  end
  else if(i_branch[12]) begin
    r_rslt <= i_channel[12*P_DW +: P_DW];
  end
  else if(i_branch[13]) begin
    r_rslt <= i_channel[13*P_DW +: P_DW];
  end
  else if(i_branch[14]) begin
    r_rslt <= i_channel[14*P_DW +: P_DW];
  end
  else if(i_branch[15]) begin
    r_rslt <= i_channel[15*P_DW +: P_DW];
  end
  else begin
    r_rslt <= 'd0;
  end
end

endmodule 
