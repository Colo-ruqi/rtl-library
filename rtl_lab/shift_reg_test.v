module shift_reg_test
//#(
//  parameter DW=2 ,
//  parameter NUM=2
//)
//(
//input  wire        clk ,
//input  wire        rst ,
//input  wire        i_en ,
//input  wire        i_sof ,
//input  wire [DW-1:0] i_data1 ,
//input  wire [DW-1:0] i_data2 ,
//output wire [DW-1:0] o_dout ,

//);
#(
  parameter     P_CARRY_SEL_DW      = 4 , 
  parameter     P_DATA_DW           = 8 , 
  parameter     P_DATA_NUM          = 2 , 
  parameter     P_COMPARE_MEM_WIDTH = 8
)
(
  input  wire                                                          clk            ,
  input  wire                                                          rst            ,

//  input  wire                                           i_sof  , 
//  input  wire                                           i_en   , 
//  input  wire           [P_DATA_DW*P_DATA_NUM -1:0]     i_init , 
//  input  wire           [P_DATA_DW            -1:0]     i_data , 


//  input  wire           [P_CARRY_SEL_DW -1:0]     i_sel_cnt            , 
//  input  wire           [P_DATA_DW      -1:0]     i_data_channel       , 
  input  wire           [P_DATA_DW      -1:0]     i_data_channel1      , 
  input  wire           [P_DATA_DW      -1:0]     i_data_channel2      , 
  input  wire           [P_DATA_DW      -1:0]     i_data_channel3      , 
  input  wire           [P_DATA_DW      -1:0]     i_data_channel4      , 
  input  wire           [P_DATA_DW      -1:0]     i_data_channel5      , 
  input  wire           [P_DATA_DW      -1:0]     i_data_channel6      , 
  input  wire           [P_DATA_DW      -1:0]     i_data_channel7      , 
  input  wire           [P_DATA_DW      -1:0]     i_data_channel8      , 
//  input  wire           [P_DATA_DW      -1:0]     i_data_channel9      , 
//  input  wire           [P_DATA_DW      -1:0]     i_data_channel10     , 
//  input  wire           [P_DATA_DW      -1:0]     i_data_channel11     , 
//  input  wire           [P_DATA_DW      -1:0]     i_data_channel12     , 
//  input  wire           [P_DATA_DW      -1:0]     i_data_channel13     , 
//  input  wire           [P_DATA_DW      -1:0]     i_data_channel14     , 
//  input  wire           [P_DATA_DW      -1:0]     i_data_channel15     , 
//  input  wire           [P_DATA_DW      -1:0]     i_data_channel16     , 

  input  wire                                     i_data_channel1_vld  , 
  input  wire                                     i_data_channel2_vld  , 
  input  wire                                     i_data_channel3_vld  , 
  input  wire                                     i_data_channel4_vld  , 
  input  wire                                     i_data_channel5_vld  , 
  input  wire                                     i_data_channel6_vld  , 
  input  wire                                     i_data_channel7_vld  , 
  input  wire                                     i_data_channel8_vld  , 
//  input  wire                                     i_data_channel9_vld  , 
//  input  wire                                     i_data_channel10_vld , 
//  input  wire                                     i_data_channel11_vld , 
//  input  wire                                     i_data_channel12_vld , 
//  input  wire                                     i_data_channel13_vld , 
//  input  wire                                     i_data_channel14_vld , 
//  input  wire                                     i_data_channel15_vld , 
//  input  wire                                     i_data_channel16_vld , 

  output wire           [P_DATA_DW                 -1:0]     o_rslt 
//  output wire           [P_DATA_DW*P_DATA_NUM   -1:0]     o_rslt 
//  output wire           [4:0]     o_rslt 

);

//-----------------------------------------------------------------------------------//
//Parameter definitions
//-----------------------------------------------------------------------------------//
reg [P_DATA_DW*P_DATA_NUM   -1:0] r_shift_reg = 'd0;
reg [P_DATA_DW      -1:0] r_mux_dout = 'd0;


//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//



//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//



//-----------------------------------------------------------------------------------//
//Logic Function
//-----------------------------------------------------------------------------------//

//always@(posedge clk) begin
//  if(i_sof) begin
//    r_shift_reg <= i_init;
//  end
//  else if(i_en) begin
//    r_shift_reg <= {i_data , r_shift_reg[P_DATA_DW*P_DATA_NUM -1:P_DATA_DW]};
//  end
//  else begin
//    r_shift_reg <= r_shift_reg;
//  end
//end

//assign o_rslt = r_shift_reg;

always@(posedge clk) begin
  r_mux_dout <= i_data_channel1_vld ? i_data_channel1 :
                i_data_channel2_vld ? i_data_channel2 :
                i_data_channel3_vld ? i_data_channel3 :
                i_data_channel4_vld ? i_data_channel4 :
                i_data_channel5_vld ? i_data_channel5 :
                i_data_channel6_vld ? i_data_channel6 :
                i_data_channel7_vld ? i_data_channel7 :
                i_data_channel8_vld ? i_data_channel8 : 'd0;
end

assign o_rslt = r_mux_dout;


endmodule 





