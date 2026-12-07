//////////////////////////////////////////////////////////////
//Company:      hikvision
//Engineer:     yanruqi
// 
//Created Time: 2024/06/17 14:40
//File Name:    himc_compare_all.v
//Project Name:
//Target Devices:zu5eg
//Tool Versions:vivado2018.2 vcs2014.3
//Descriprition:compare all mode
//Dependencies:
//Revision:      V1.0 , Initial Version
//Additional Comments
////////////////////////////////////////////////////////////
module case_mux_test
#(
  parameter     P_CARRY_SEL_DW      = 4                  ,
  parameter     P_DATA_DW        =   8                 ,
  parameter     P_COMPARE_MEM_WIDTH  = 8 
)
(
  input  wire                                                          clk            ,
  input  wire                                                          rst            ,
  input  wire                                                          i_sof          ,
  input  wire           [P_CARRY_SEL_DW         -1:0]     i_sel_cnt      ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel  ,

  input  wire           [P_DATA_DW   -1:0]     i_data_channel1 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel2 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel3 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel4 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel5 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel6 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel7 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel8 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel9 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel10 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel11 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel12 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel13 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel14 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel15 ,
  input  wire           [P_DATA_DW   -1:0]     i_data_channel16 ,

  input  wire                i_data_channel1_vld ,
  input  wire                i_data_channel2_vld ,
  input  wire                i_data_channel3_vld ,
  input  wire                i_data_channel4_vld ,
  input  wire                i_data_channel5_vld ,
  input  wire                i_data_channel6_vld ,
  input  wire                i_data_channel7_vld ,
  input  wire                i_data_channel8_vld ,
  input  wire                i_data_channel9_vld ,
  input  wire                i_data_channel10_vld ,
  input  wire                i_data_channel11_vld ,
  input  wire                i_data_channel12_vld ,
  input  wire                i_data_channel13_vld ,
  input  wire                i_data_channel14_vld ,
  input  wire                i_data_channel15_vld ,
  input  wire                i_data_channel16_vld ,

//  output wire           [P_DATA_DW                 -1:0]     o_rslt 
  output wire           [4:0]     o_rslt 

);
//-----------------------------------------------------------------------------------//
//Parameter definitions
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//


//-----------------------------------------------------------------------------------//
//Logic Function
//-----------------------------------------------------------------------------------//
reg     [P_DATA_DW  -1:0]     r_quant_shift  = 'd0 ;


/**************************************** dymanic shift ****************************************/ 

////right move o_quant r_shift bit
//always@(posedge clk) begin
//  case(i_sel_cnt)
//    'd0 : begin
//      r_quant_shift <= i_data_channel;
//    end
//    'd1 : begin
//      r_quant_shift <= (i_data_channel >>> 1);
//    end
//    'd2 : begin
//      r_quant_shift <= (i_data_channel >>> 2);
//    end
//    'd3 : begin
//      r_quant_shift <= (i_data_channel >>> 3);
//    end
//    'd4 : begin
//      r_quant_shift <= (i_data_channel >>> 4);
//    end
//    'd5 : begin
//      r_quant_shift <= (i_data_channel >>> 5);
//    end
//    'd6 : begin
//      r_quant_shift <= (i_data_channel >>> 6);
//    end
//    'd7 : begin
//      r_quant_shift <= (i_data_channel >>> 7);
//    end
//    'd8 : begin
//      r_quant_shift <= (i_data_channel >>> 8);
//    end
//    'd9 : begin
//      r_quant_shift <= (i_data_channel >>> 9);
//    end
//    'd10 : begin
//      r_quant_shift <= (i_data_channel >>> 10);
//    end
//    'd11 : begin
//      r_quant_shift <= (i_data_channel >>> 11);
//    end
//    'd12 : begin
//      r_quant_shift <= (i_data_channel >>> 12);
//    end
//    'd13 : begin
//      r_quant_shift <= (i_data_channel >>> 13);
//    end
//    'd14 : begin
//      r_quant_shift <= (i_data_channel >>> 14);
//    end
//    'd15 : begin
//      r_quant_shift <= (i_data_channel >>> 15);
//    end
//    default : begin
//      r_quant_shift <= 'd0;
//    end
//  endcase
//end

/**************************************** dymanic shift ****************************************/ 


/**************************************** mux choice ****************************************/ 

//reg [P_CARRY_SEL_DW   -1:0] sel = 'd0;
//wire  [15:0] w_vld  ;

//assign w_vld = {i_data_channel1_vld,i_data_channel2_vld,i_data_channel3_vld,i_data_channel4_vld,i_data_channel5_vld,i_data_channel6_vld,i_data_channel7_vld,i_data_channel8_vld,
//i_data_channel9_vld,i_data_channel10_vld,i_data_channel11_vld,i_data_channel12_vld,i_data_channel13_vld,i_data_channel14_vld,i_data_channel15_vld,i_data_channel16_vld};


////right move o_quant r_shift bit
//always@(posedge clk) begin
//  case(w_vld)
//    'b1000_0000_0000_0000 : begin
//      sel <= 'd0;
//    end
//    'b0100_0000_0000_0000 : begin
//      sel <= 'd1;
//    end
//    'b0010_0000_0000_0000 : begin
//      sel <= 'd2;
//    end
//    'b0001_0000_0000_0000 : begin
//      sel <= 'd3;
//    end
//    'b0000_1000_0000_0000 : begin
//      sel <= 'd4;
//    end
//    'b0000_0100_0000_0000 : begin
//      sel <= 'd5;
//    end
//    'b0000_0010_0000_0000 : begin
//      sel <= 'd6;
//    end
//    'b0000_0001_0000_0000 : begin
//      sel <= 'd7;
//    end
//    'b0000_0000_1000_0000 : begin
//      sel <= 'd8;
//    end
//    'b0000_0000_0100_0000 : begin
//      sel <= 'd9;
//    end
//    'b0000_0000_0010_0000 : begin
//      sel <= 'd10;
//    end
//    'b0000_0000_0001_0000 : begin
//      sel <= 'd11;
//    end
//    'b0000_0000_0000_1000 : begin
//      sel <= 'd12;
//    end
//    'b0000_0000_0000_0100 : begin
//      sel <= 'd13;
//    end
//    'b0000_0000_0000_0010 : begin
//      sel <= 'd14;
//    end
//    'b0000_0000_0000_0001 : begin
//      sel <= 'd15;
//    end
//    default : begin
//      sel <= 'd0;
//    end
//  endcase
//end


////right move o_quant r_shift bit
//always@(posedge clk) begin
//  case(i_sel_cnt)
//    'd0 : begin
//      r_quant_shift <= i_data_channel1;
//    end
//    'd1 : begin
//      r_quant_shift <= i_data_channel2;
//    end
//    'd2 : begin
//      r_quant_shift <= i_data_channel3;
//    end
//    'd3 : begin
//      r_quant_shift <= i_data_channel4;
//    end
//    'd4 : begin
//      r_quant_shift <= i_data_channel5;
//    end
//    'd5 : begin
//      r_quant_shift <= i_data_channel6;
//    end
//    'd6 : begin
//      r_quant_shift <= i_data_channel7;
//    end
//    'd7 : begin
//      r_quant_shift <= i_data_channel8;
//    end
//    'd8 : begin
//      r_quant_shift <= i_data_channel9;
//    end
//    'd9 : begin
//      r_quant_shift <= i_data_channel10;
//    end
//    'd10 : begin
//      r_quant_shift <= i_data_channel11;
//    end
//    'd11 : begin
//      r_quant_shift <= i_data_channel12;
//    end
//    'd12 : begin
//      r_quant_shift <= i_data_channel13;
//    end
//    'd13 : begin
//      r_quant_shift <= i_data_channel14;
//    end
//    'd14 : begin
//      r_quant_shift <= i_data_channel15;
//    end
//    'd15 : begin
//      r_quant_shift <= i_data_channel16;
//    end
//    default : begin
//      r_quant_shift <= 'd0;
//    end
//  endcase
//end

/**************************************** mux choice ****************************************/ 


/**************************************** usual do ****************************************/ 
//wire  [15:0] w_vld  ;

//assign w_vld = {i_data_channel1_vld,i_data_channel2_vld,i_data_channel3_vld,i_data_channel4_vld,i_data_channel5_vld,i_data_channel6_vld,i_data_channel7_vld,i_data_channel8_vld,
//i_data_channel9_vld,i_data_channel10_vld,i_data_channel11_vld,i_data_channel12_vld,i_data_channel13_vld,i_data_channel14_vld,i_data_channel15_vld,i_data_channel16_vld};

//always@(posedge clk) begin
//  r_quant_shift <= i_data_channel1_vld ? i_data_channel1 :
//                   i_data_channel2_vld ? i_data_channel2 :
//                   i_data_channel3_vld ? i_data_channel3 :
//                   i_data_channel4_vld ? i_data_channel4 :
//                   i_data_channel5_vld ? i_data_channel5 :
//                   i_data_channel6_vld ? i_data_channel6 :
//                   i_data_channel7_vld ? i_data_channel7 :
//                   i_data_channel8_vld ? i_data_channel8 :
//                   i_data_channel9_vld ? i_data_channel9 :
//                   i_data_channel10_vld ? i_data_channel10 :
//                   i_data_channel11_vld ? i_data_channel11 :
//                   i_data_channel12_vld ? i_data_channel12 :
//                   i_data_channel13_vld ? i_data_channel13 :
//                   i_data_channel14_vld ? i_data_channel14 :
//                   i_data_channel15_vld ? i_data_channel15 :
//                   i_data_channel16_vld ? i_data_channel16 :
//                   i_data_channel;
//                   'd0;
//end

/**************************************** best choice ****************************************/ 

//always@(posedge clk) begin
//  r_quant_shift <=  i_data_channel1 |
//                    i_data_channel2 |
//                    i_data_channel3 |
//                    i_data_channel4 |
//                    i_data_channel5 |
//                    i_data_channel6 |
//                    i_data_channel7 |
//                    i_data_channel8 |
//                    i_data_channel9 |
//                   i_data_channel10 |
//                   i_data_channel11 |
//                   i_data_channel12 |
//                   i_data_channel13 |
//                   i_data_channel14 |
//                   i_data_channel15 |
//                   i_data_channel16 ;
//end

/**************************************** best choice ****************************************/ 


////right move o_quant r_shift bit
//always@(posedge clk) begin
//  case(w_vld)
//    'b1000_0000_0000_0000 : begin
//      r_quant_shift <= i_data_channel1;
//    end
//    'b0100_0000_0000_0000 : begin
//      r_quant_shift <= i_data_channel2;
//    end
//    'b0010_0000_0000_0000 : begin
//      r_quant_shift <= i_data_channel3;
//    end
//    'b0001_0000_0000_0000 : begin
//      r_quant_shift <= i_data_channel4;
//    end
//    'b0000_1000_0000_0000 : begin
//      r_quant_shift <= i_data_channel5;
//    end
//    'b0000_0100_0000_0000 : begin
//      r_quant_shift <= i_data_channel6;
//    end
//    'b0000_0010_0000_0000 : begin
//      r_quant_shift <= i_data_channel7;
//    end
//    'b0000_0001_0000_0000 : begin
//      r_quant_shift <= i_data_channel8;
//    end
//    'b0000_0000_1000_0000 : begin
//      r_quant_shift <= i_data_channel9;
//    end
//    'b0000_0000_0100_0000 : begin
//      r_quant_shift <= i_data_channel10;
//    end
//    'b0000_0000_0010_0000 : begin
//      r_quant_shift <= i_data_channel11;
//    end
//    'b0000_0000_0001_0000 : begin
//      r_quant_shift <= i_data_channel12;
//    end
//    'b0000_0000_0000_1000 : begin
//      r_quant_shift <= i_data_channel13;
//    end
//    'b0000_0000_0000_0100 : begin
//      r_quant_shift <= i_data_channel14;
//    end
//    'b0000_0000_0000_0010 : begin
//      r_quant_shift <= i_data_channel15;
//    end
//    'b0000_0000_0000_0001 : begin
//      r_quant_shift <= i_data_channel16;
//    end
//    default : begin
//      r_quant_shift <= 'd0;
//    end
//  endcase
//end

/**************************************** usual do ****************************************/ 

//assign o_rslt = r_quant_shift;

/**************************************** case & lut test ****************************************/ 
reg [4:0] cnt='d0;
reg [4:0] cnt_reg='d0;

always@(posedge clk) begin
//  if(i_sof) begin
//    case(cnt)
    case(cnt_reg)
    'd0 : begin
      cnt = 'd8;
    end
    'd8 : begin
      cnt = 'd1;
    end
    'd1 : begin
      cnt = 'd9;
    end
    'd9 : begin
      cnt = 'd16;
    end
    'd16 : begin
      cnt = 'd24;
    end
    'd24 : begin
      cnt = 'd2;
    end
    'd2 : begin
      cnt = 'd10;
    end
    'd10 : begin
      cnt = 'd17;
    end
    'd17 : begin
      cnt = 'd25;
    end
    'd25 : begin
      cnt = 'd3;
    end
    'd3 : begin
      cnt = 'd11;
    end
    'd11 : begin
      cnt = 'd18;
    end
    'd18 : begin
      cnt = 'd26;
    end
    'd26 : begin
      cnt = 'd4;
    end
    'd4 : begin
      cnt = 'd12;
    end
    'd12 : begin
      cnt = 'd19;
    end
    'd19 : begin
      cnt = 'd27;
    end
    'd27 : begin
      cnt = 'd5;
    end
    'd5 : begin
      cnt = 'd13;
    end
    'd13 : begin
      cnt = 'd20;
    end
    'd20 : begin
      cnt = 'd28;
    end
    'd28 : begin
      cnt = 'd6;
    end
    'd6 : begin
      cnt = 'd14;
    end
    'd14 : begin
      cnt = 'd21;
    end
    'd21 : begin
      cnt = 'd29;
    end
    'd29 : begin
      cnt = 'd7;
    end
    'd7 : begin
      cnt = 'd15;
    end
    'd15 : begin
      cnt = 'd22;
    end
    'd22 : begin
      cnt = 'd30;
    end
    'd30 : begin
      cnt = 'd23;
    end
    'd23 : begin
      cnt = 'd31;
    end
    default : begin
      cnt = 'd0;
    end
    endcase
//  end
//  else begin
//    cnt = cnt;
//  end
end

always@(posedge clk) begin
  cnt_reg <= i_sof ? cnt : cnt_reg;
end

assign o_rslt = cnt_reg;

/**************************************** case & lut test ****************************************/ 

endmodule 

