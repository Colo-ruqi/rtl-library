//////////////////////////////////////////////////////////////
//Company:      hikvision
//Engineer:     yanruqi
// 
//Created Time: 2025/03/21 16:58
//File Name:    cbb_adder_tree.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.5 , Initial Version
//Additional Comments
////////////////////////////////////////////////////////////
module cbb_adder_tree
#(
  parameter          P_PARALLEL_NUM = 9                       , 
  parameter          P_DIN_MAX      = 255                     , 
  parameter          P_DIN_WIDTH    = $clog2(P_DIN_MAX+1)     , 
  parameter          P_RESI1_MAX    = P_DIN_MAX               , 
  parameter          P_RESI2_MAX    = P_DIN_MAX               , 
  parameter          P_RESI1_WIDTH  = $clog2(P_RESI1_MAX+1)   , 
  parameter          P_RESI2_WIDTH  = $clog2(P_RESI2_MAX+1)   , 
  parameter          P_DOUT_MAX     = P_DIN_MAX*P_PARALLEL_NUM, 
  parameter          P_DOUT_WIDTH   = $clog2(P_DOUT_MAX+1)     
)
(
  input  wire                                                     clk          , 
  input  wire                                                     rst          , 
  input  wire                                                     din_vld      , 
  input  wire          [P_PARALLEL_NUM*P_DIN_WIDTH -1:0]          i_din        , 

  output wire                                                     o_dout_vld   , 
  output wire          [P_DOUT_WIDTH               -1:0]          o_dout        
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_PARA_RESI_NUM    = P_PARALLEL_NUM%3                                                               ; 

localparam          LP_ADD_TIME         = (P_PARALLEL_NUM <= 3) ? 2 :                                                     
                                          (P_PARALLEL_NUM-LP_PARA_RESI_NUM)/3; 

localparam          LP_RESI1_WIDTH      = $clog2(P_RESI1_MAX+1)                                                          ; 
localparam          LP_RESI2_WIDTH      = $clog2(P_RESI2_MAX+1)                                                          ; 

localparam          LP_NEXT_RESI1_MAX   = (LP_PARA_RESI_NUM == 0) ? (P_DIN_MAX + P_RESI1_MAX + P_RESI2_MAX) : P_RESI1_MAX; 

localparam          LP_NEXT_RESI2_MAX   = (LP_PARA_RESI_NUM == 0) ? P_DIN_MAX*3                :                          
                                          (LP_PARA_RESI_NUM == 1) ? (P_DIN_MAX*2+P_RESI2_MAX) : P_RESI2_MAX              ;

localparam          LP_NEXT_DIN_MAX     = ((P_PARALLEL_NUM == 4) || (P_PARALLEL_NUM == 6)) ? LP_NEXT_RESI2_MAX :          
                                          (P_PARALLEL_NUM == 2) ? (P_RESI1_MAX + P_RESI2_MAX) :
                                          (P_PARALLEL_NUM == 3) ? (P_RESI1_MAX + P_RESI2_MAX + P_DIN_MAX) :
                                          P_DIN_MAX*3                                                                    ; 

localparam          LP_NEXT_DIN_WIDTH   = $clog2(LP_NEXT_DIN_MAX+1)                                                      ; 
localparam          LP_NEXT_RESI1_WIDTH = $clog2(LP_NEXT_RESI1_MAX+1)                                                    ; 
localparam          LP_NEXT_RESI2_WIDTH = $clog2(LP_NEXT_RESI2_MAX+1)                                                    ; 
localparam          LP_NEXT_PARA_NUM    = LP_ADD_TIME + LP_PARA_RESI_NUM                                                 ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [(LP_ADD_TIME-1)*LP_NEXT_DIN_WIDTH -1:0]          r_add_rslt     = 'd0 ; 
reg           [LP_NEXT_DIN_WIDTH                 -1:0]          r_first_rslt   = 'd0 ; 
reg           [P_DIN_WIDTH                       -1:0]          r_resi1_din_d1 = 'd0 ; 
reg           [P_DIN_WIDTH                       -1:0]          r_resi2_din_d1 = 'd0 ; 
reg                                                             r_add_vld      = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//************************************ inst port ************************************//
wire          [LP_NEXT_PARA_NUM*LP_NEXT_DIN_WIDTH -1:0]          w_next_din   ; 

//************************************ inst port ************************************//
wire          [P_DIN_WIDTH                        -1:0]          w_resi1_din  ; 
wire          [P_DIN_WIDTH                        -1:0]          w_resi2_din  ; 
wire          [P_DIN_WIDTH                        -1:0]          w_first_din  ; 
wire          [P_DIN_WIDTH                        -1:0]          w_second_din ; 
wire          [P_DIN_WIDTH                        -1:0]          w_third_din  ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//##[P_DIN_WIDTH]
assign w_resi1_din  = i_din[ P_PARALLEL_NUM   *P_DIN_WIDTH-1 -: P_DIN_WIDTH];
assign w_resi2_din  = i_din[(P_PARALLEL_NUM-1)*P_DIN_WIDTH-1 -: P_DIN_WIDTH];

generate
if(P_PARALLEL_NUM == 2) begin : u_add2

  //##[(LP_ADD_TIME-1)*LP_NEXT_DIN_WIDTH]
  always@(posedge clk) begin
    r_add_rslt <= w_resi1_din[LP_RESI1_WIDTH-1:0] + w_resi2_din[LP_RESI2_WIDTH-1:0];
  end

  assign o_dout = r_add_rslt;
  assign o_dout_vld = r_add_vld;

end
else if(P_PARALLEL_NUM == 3) begin : u_add3

  always@(posedge clk) begin
    r_add_rslt <= i_din[0 +: P_DIN_WIDTH] + w_resi1_din[LP_RESI1_WIDTH-1:0] + w_resi2_din[LP_RESI2_WIDTH-1:0];
  end

  assign o_dout = r_add_rslt;
  assign o_dout_vld = r_add_vld;

end
else begin : u_add_branch

  genvar i;
  for(i = 0 ; i < (LP_ADD_TIME-1); i = i + 1) begin : add3_branch
    always@(posedge clk) begin
      r_add_rslt[i*LP_NEXT_DIN_WIDTH +: LP_NEXT_DIN_WIDTH] <= i_din[3*i*P_DIN_WIDTH +: P_DIN_WIDTH] + i_din[(3*i+1)*P_DIN_WIDTH +: P_DIN_WIDTH] + i_din[(3*i+2)*P_DIN_WIDTH +: P_DIN_WIDTH];
    end
  end
  
  //##[P_DIN_WIDTH]
  assign w_first_din  = i_din[(P_PARALLEL_NUM-2)*P_DIN_WIDTH-1 -: P_DIN_WIDTH];
  assign w_second_din = i_din[(P_PARALLEL_NUM-3)*P_DIN_WIDTH-1 -: P_DIN_WIDTH];

  if(P_PARALLEL_NUM >= 5) begin
    assign w_third_din  = i_din[(P_PARALLEL_NUM-4)*P_DIN_WIDTH-1 -: P_DIN_WIDTH];
  end

  //##[LP_NEXT_DIN_WIDTH]
  if(LP_PARA_RESI_NUM == 0) begin : r_resi_num0_condition
    always@(posedge clk) begin
      r_first_rslt <= w_resi1_din[LP_RESI1_WIDTH-1:0] + w_resi2_din[LP_RESI2_WIDTH-1:0] + w_first_din;
    end
  end
  else if(LP_PARA_RESI_NUM == 1) begin : r_resi_num1_condition
    always@(posedge clk) begin
      r_first_rslt <= w_resi2_din[LP_RESI2_WIDTH-1:0] + w_first_din + w_second_din;
    end 
  end
  else begin : r_resi_num2_condition
    always@(posedge clk) begin
      r_first_rslt <= w_first_din + w_second_din + w_third_din;
    end 
  end

  if(P_PARALLEL_NUM == 4) begin : paral_num4_condition
    //##[P_DIN_WIDTH]
    always@(posedge clk) begin
      r_resi1_din_d1 <= w_resi1_din;
    end
    //##[LP_NEXT_PARA_NUM*LP_NEXT_DIN_WIDTH]
    assign w_next_din  = { {{(LP_NEXT_DIN_WIDTH-P_DIN_WIDTH){1'b0}} ,r_resi1_din_d1} ,r_first_rslt };
  end
  else if(P_PARALLEL_NUM == 5) begin : paral_num5_condition
    //##[P_DIN_WIDTH]
    always@(posedge clk) begin
      r_resi1_din_d1 <= w_resi1_din;
      r_resi2_din_d1 <= w_resi2_din;
    end
    assign w_next_din  = { {{(LP_NEXT_DIN_WIDTH-P_DIN_WIDTH){1'b0}} ,r_resi1_din_d1} ,{{(LP_NEXT_DIN_WIDTH-P_DIN_WIDTH){1'b0}} ,r_resi2_din_d1} ,r_first_rslt };
  end
  else if(LP_PARA_RESI_NUM == 0) begin : resi_num0_condition
    assign w_next_din  = {r_first_rslt ,r_add_rslt};
  end
  else if(LP_PARA_RESI_NUM == 1) begin : resi_num1_condition
    always@(posedge clk) begin
      r_resi1_din_d1 <= w_resi1_din;
    end
    assign w_next_din  = { {{(LP_NEXT_DIN_WIDTH-P_DIN_WIDTH){1'b0}} ,r_resi1_din_d1} ,r_first_rslt ,r_add_rslt };
  end
  else begin : resi_num2_condition
    always@(posedge clk) begin
      r_resi1_din_d1 <= w_resi1_din;
      r_resi2_din_d1 <= w_resi2_din;
    end
    assign w_next_din  = { {{(LP_NEXT_DIN_WIDTH-P_DIN_WIDTH){1'b0}} ,r_resi1_din_d1} ,{{(LP_NEXT_DIN_WIDTH-P_DIN_WIDTH){1'b0}} ,r_resi2_din_d1} ,r_first_rslt ,r_add_rslt };
  end

  cbb_adder_tree
  #(
     .P_PARALLEL_NUM ( LP_NEXT_PARA_NUM    ),
     .P_DIN_WIDTH    ( LP_NEXT_DIN_WIDTH   ),
     .P_RESI1_WIDTH  ( LP_NEXT_RESI1_WIDTH ),
     .P_RESI2_WIDTH  ( LP_NEXT_RESI2_WIDTH ),
     .P_DIN_MAX      ( LP_NEXT_DIN_MAX     ),
     .P_RESI1_MAX    ( LP_NEXT_RESI1_MAX   ),
     .P_RESI2_MAX    ( LP_NEXT_RESI2_MAX   ),
     .P_DOUT_MAX     ( P_DOUT_MAX          ),
     .P_DOUT_WIDTH   ( P_DOUT_WIDTH        ) 
  )
  u_cbb_adder_tree
  (
     .clk        ( clk        ),//[ I] ,                          1-bit
     .rst        ( rst        ),//[ I] ,                          1-bit
     .din_vld    ( r_add_vld  ),//[ I] ,                          1-bit
     .i_din      ( w_next_din ),//[ I] , P_PARALLEL_NUM*P_DIN_WIDTH-bit
  
     .o_dout_vld ( o_dout_vld ),//[ O] ,                          1-bit
     .o_dout     ( o_dout     ) //[ O] ,               P_DOUT_WIDTH-bit
  );

end
endgenerate

//##[1]
always@(posedge clk) begin
  r_add_vld <= din_vld;
end

endmodule 


