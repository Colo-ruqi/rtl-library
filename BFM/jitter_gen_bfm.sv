`timescale 1ns / 1ps

module jitter_gen_bfm
#(
  parameter          P_DLY_EN      = "ON" , 
  parameter          P_CLK_PRD     = 5    , 
  parameter          P_DATA_DLY    = 0.000, //string
  parameter          P_JITTER_PROB = 0.500, //string
  parameter          P_RATE_MODE   = "DDR" //SDR or DDR
)
(
  input            clk          , 
  input            trig         , 
  input            din          , 
  output logic     dout          
);

localparam  LP_JITTER_RATE = 0.100;
localparam  LP_32BIT = {32{1'b1}};
localparam  LP_DATA_PRD = (P_RATE_MODE == "DDR") ? P_CLK_PRD/2 : P_CLK_PRD;

reg din_reg1 ='d0;
reg din_reg2 ='d0;
reg trig_d1 ='d0;

logic dout_tmp;

if(P_RATE_MODE == "DDR")
begin
  always@(posedge clk or negedge clk)
  begin
    din_reg1 <= din;
    din_reg2 <= din_reg1;
  end

  always@(posedge clk or negedge clk)
  begin
    trig_d1 <= trig;
  end

end
else
begin
  always@(posedge clk)
  begin
    din_reg1 <= din;
    din_reg2 <= din_reg1;
  end

  always@(posedge clk)
  begin
    trig_d1 <= trig;
  end
end

bit [31:0] num;
int seed = 1;
if(P_RATE_MODE == "DDR")
begin
  always@(posedge clk or negedge clk)
  begin
    num = $urandom;
  end 
end
else
begin
  always@(posedge clk)
  begin
    num = $urandom;
  end 
end

initial begin
  dout_tmp = 0;
  #1ns;//必须有，clk从0时刻开始赋值瞬间会检测到1次沿，使后续流程出错

  if(P_RATE_MODE == "DDR") begin
    @(posedge clk or negedge clk);
  end
  else begin
    @(posedge clk);
  end

  #((1-LP_JITTER_RATE)*LP_DATA_PRD);
  forever begin
    if((num >= (LP_32BIT*P_JITTER_PROB)) && (!trig_d1)) begin
      dout_tmp = din_reg1;
      #LP_DATA_PRD;
    end
    else begin
      #(2*LP_JITTER_RATE*LP_DATA_PRD);
      dout_tmp = din_reg2;
      #(LP_DATA_PRD-2*LP_JITTER_RATE*LP_DATA_PRD);
    end
  end
    
end

if(P_DLY_EN == "ON")
begin
  always @(*) begin
      dout <= #P_DATA_DLY dout_tmp;
  end
end
else 
begin
//  assign dout = din;
  always @(*) begin
      dout <= #P_DATA_DLY din;
  end
end

//initial begin
////  $display(" Num is %h",(LP_32BIT*P_JITTER_PROB));
//  $display(" delay1 is %f",((1-LP_JITTER_RATE)*LP_DATA_PRD));
//  $display(" delay2 is %f",(2*LP_JITTER_RATE*LP_DATA_PRD));
//  $display(" delay3 is %f",(LP_DATA_PRD-2*LP_JITTER_RATE*LP_DATA_PRD));
////  $display(" delay4 is %f",(P_DATA_DLY+LP_JITTER_RATE*LP_DATA_PRD));
//  $display(" Num is %f",(LP_32BIT*P_JITTER_PROB));
//  $display(" Num2 is %f",((1-LP_JITTER_RATE)*LP_DATA_PRD));
//end

//bit [31:0] addr1;
//addr1 = $urandom_range(20); //0~20 random
//addr1 = $urandom_range(20,30); //20~30 random
//addr1 = $urandom_range(seed=1);

//reg [31:0] state = 32'h12345678;
//function logic [31:0] my_random;
//  logic [63:0] s64;
//  s64 = state* state;
//  state = (s64>>16)+state;
//  my_random = state;
//endfunction

endmodule
