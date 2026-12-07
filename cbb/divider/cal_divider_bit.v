//////////////////////////////////////////////////////////////
//Company:      hikvision
//Engineer:     yanruqi
// 
//Created Time: 2025/04/08 03:33
//File Name:    cal_divider_bit.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.5 , Initial Version
//Additional Comments
////////////////////////////////////////////////////////////
module cal_divider_bit
#(
//  parameter          P_TYPE             = "unsigned"                     , 
  parameter          P_POS              = 0                              , 
  parameter          P_UP               = (P_POS == 0) ? 0 : (P_POS-1)   , 
  parameter          P_DIVIDEND_DW      = 26                             , //C
  parameter          P_DIVISOR_DW       = 16                             , //B
  parameter          P_PRECI_NUM        = 0                              , 
  parameter          P_REAL_DIVISOR_POS = P_DIVIDEND_DW - 1              , 
  parameter          P_MAX_POS          = P_DIVIDEND_DW + P_PRECI_NUM - 1, 
  parameter          P_QUOTIENT_DW      = P_DIVIDEND_DW + P_PRECI_NUM    , //A
  parameter          P_REMAINDER_DW     = P_DIVISOR_DW                     //D
)
(
  input  wire                                         clk               , 
//  input  wire                                         rst               , 
  input  wire          [P_DIVIDEND_DW  -1:0]          i_src_dividend    , 
  input  wire          [P_DIVISOR_DW   -1:0]          i_src_divisor     , 
  input  wire          [P_UP             :0]          i_up_quotient     , 

  output wire          [P_POS            :0]          o_down_quotient   , 
  output wire          [P_QUOTIENT_DW  -1:0]          o_dst_quotient    , 
  output wire          [P_REMAINDER_DW -1:0]          o_dst_remainder    
//  output wire                                         o_test1           , 
//  output wire          [P_DIVIDEND_DW  -1:0]          o_test2            
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_FILL_WIDTH      = ((P_REAL_DIVISOR_POS-P_POS)>0) ? (P_REAL_DIVISOR_POS-P_POS) : 0; 
localparam          LP_SHIFT_DW        = LP_FILL_WIDTH + P_DIVISOR_DW                                   ; 
localparam          LP_NXT_TMP_DW      = (P_POS>=P_DIVISOR_DW)       ? (P_DIVIDEND_DW-1) : P_DIVIDEND_DW; 
localparam          LP_FILL_TMP_DW     = (P_POS>=P_REAL_DIVISOR_POS) ? 1 : 0                            ; 
localparam          LP_NXT_DIVIDEND_DW = LP_NXT_TMP_DW + LP_FILL_TMP_DW                                 ; 
//localparam LP_NXT_DIVIDEND_DW = ((P_POS>=P_DIVISOR_DW ) && (P_POS<P_REAL_DIVISOR_POS)) ? (P_DIVIDEND_DW-1) :
//                                P_DIVIDEND_DW;
localparam          LP_DIVI_DW         = (P_DIVIDEND_DW>=LP_SHIFT_DW) ? P_DIVIDEND_DW : LP_SHIFT_DW     ; 
localparam          LP_NXT_POS         = P_POS + 1                                                      ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [LP_NXT_TMP_DW -1:0]          r_nxt_dividend_tmp = 'd0 ; 
reg                                         r_cur_bit          = 'd0 ; 
reg           [P_DIVISOR_DW  -1:0]          r_src_divisor_d1   = 'd0 ; 
reg           [P_UP            :0]          r_up_quotient_d1   = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//************************************ inst port ************************************//
wire          [LP_NXT_DIVIDEND_DW        -1:0]          w_nxt_dividend  ; 

//************************************ inst port ************************************//
wire          [LP_SHIFT_DW               -1:0]          w_divisor_shift ; 
//wire          [P_DIVIDEND_DW               :0]          w_divi_val      ; 
wire          [LP_DIVI_DW                  :0]          w_divi_val      ; 
wire          [LP_SHIFT_DW-P_DIVIDEND_DW -1:0]          w_divisor_cut   ; 
wire                                                    w_msb_small     ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//##[LP_SHIFT_DW]
assign  w_divisor_shift = {i_src_divisor ,{(LP_SHIFT_DW-P_DIVISOR_DW){1'b0}}};

//************************************************************************************
//**        function pass less lut(624) , more ff(996)                              **
//************************************************************************************

////##[P_DIVIDEND_DW+1]
//assign  w_divi_val  = i_src_dividend - w_divisor_shift;

//generate
//  if(P_POS < (P_DIVISOR_DW-1)) begin : cut_divisor_head

//    //##[LP_SHIFT_DW-P_DIVIDEND_DW]
//    assign w_divisor_cut = w_divisor_shift[LP_SHIFT_DW-1 :P_DIVIDEND_DW];

//    //##[1]
//    assign w_msb_small = |w_divisor_cut;

//    //##[LP_NXT_TMP_DW]
//    always@(posedge clk) begin
//      if(w_msb_small || ((!w_msb_small) && w_divi_val[P_DIVIDEND_DW])) begin
//        r_nxt_dividend_tmp <= i_src_dividend[LP_NXT_TMP_DW-1:0];
//      end
//      else begin
//        r_nxt_dividend_tmp <= w_divi_val    [LP_NXT_TMP_DW-1:0];
//      end
//    end

//    //##[1]
//    always@(posedge clk) begin
//      r_cur_bit <= ~(w_msb_small || ((!w_msb_small) && w_divi_val[P_DIVIDEND_DW]));
//    end
    
//  end
//  else begin : normal_divi

//    always@(posedge clk) begin
//      if(w_divi_val[P_DIVIDEND_DW]) begin
//        r_nxt_dividend_tmp <= i_src_dividend[LP_NXT_TMP_DW-1:0];
//      end
//      else begin
//        r_nxt_dividend_tmp <= w_divi_val    [LP_NXT_TMP_DW-1:0];
//      end
//    end

//    always@(posedge clk) begin
//      r_cur_bit <= ~(w_divi_val[P_DIVIDEND_DW]);
//    end

//  end
//endgenerate

////assign o_test1 = r_cur_bit;
////assign o_test2 = r_nxt_dividend_tmp;

//************************************************************************************
//**             function pass but more lut(645) , less ff(775)                     **
//************************************************************************************
    //##[LP_DIVI_DW+1]
    assign  w_divi_val  = i_src_dividend - w_divisor_shift;

    //##[LP_NXT_TMP_DW]
    always@(posedge clk) begin
      if(w_divi_val[LP_DIVI_DW]) begin
        r_nxt_dividend_tmp <= i_src_dividend[LP_NXT_TMP_DW-1:0];
      end
      else begin
        r_nxt_dividend_tmp <= w_divi_val    [LP_NXT_TMP_DW-1:0];
      end
    end

    //##[1]
    always@(posedge clk) begin
      r_cur_bit <= ~(w_divi_val[LP_DIVI_DW]);
    end
//************************************************************************************
//**             function pass but more lut(645) , less ff(775)                     **
//************************************************************************************

//##[LP_NXT_DIVIDEND_DW]
assign w_nxt_dividend = {r_nxt_dividend_tmp ,{(LP_FILL_TMP_DW){1'b0}}};

//##[P_DIVISOR_DW]
always@(posedge clk) begin
  r_src_divisor_d1 <= i_src_divisor;
end

generate
  if(P_POS == P_MAX_POS) begin : last_bit

    //##[P_UP+1]
    always@(posedge clk) begin
      r_up_quotient_d1 <= i_up_quotient;
    end

    assign o_down_quotient = {r_up_quotient_d1 ,r_cur_bit};
    assign o_dst_remainder = r_nxt_dividend_tmp;
    assign o_dst_quotient  = o_down_quotient;

  end
  else if(P_POS < P_MAX_POS) begin : next_bit

    if(P_POS > 0) begin : combiane_bit
      //##[P_UP+1]
      always@(posedge clk) begin
        r_up_quotient_d1 <= i_up_quotient;
      end
      assign o_down_quotient = {r_up_quotient_d1 ,r_cur_bit};
    end
    else begin : pos0_quo
      assign o_down_quotient = r_cur_bit;
    end

    cal_divider_bit
    #(
//     .P_TYPE             ( P_TYPE             ),
     .P_POS              ( LP_NXT_POS         ),
     .P_DIVIDEND_DW      ( LP_NXT_DIVIDEND_DW ),//C
     .P_DIVISOR_DW       ( P_DIVISOR_DW       ),//B
     .P_PRECI_NUM        ( P_PRECI_NUM        ),
     .P_REAL_DIVISOR_POS ( P_REAL_DIVISOR_POS ),
     .P_MAX_POS          ( P_MAX_POS          ),
     .P_QUOTIENT_DW      ( P_QUOTIENT_DW      ),//A
     .P_REMAINDER_DW     ( P_REMAINDER_DW     ) //D
    )
    u_divider_bit
    (
     .clk             ( clk              ),//[ I] ,             1-bit
//     .rst             ( rst              ),//[ I] ,             1-bit
    
     .i_src_dividend  ( w_nxt_dividend   ),//[ I] , P_DIVIDEND_DW-bit
     .i_src_divisor   ( r_src_divisor_d1 ),//[ I] ,  P_DIVISOR_DW-bit
     .i_up_quotient   ( o_down_quotient  ),//[ I] ,        P_UP+1-bit
    
     .o_down_quotient (                  ),//[ O] ,       P_POS+1-bit
     .o_dst_quotient  ( o_dst_quotient   ),//[ O] , P_QUOTIENT_DW-bit
     .o_dst_remainder ( o_dst_remainder  ) //[ O] , P_REMAINDER_DW-bit
    );
  end
  else begin : none

  end
endgenerate

endmodule 


