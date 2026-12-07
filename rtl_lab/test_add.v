//////////////////////////////////////////////////////////////
//Company:      hikvision
//Engineer:     yanruqi
// 
//Created Time: 2024/12/07 00:44
//File Name:    test_add.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.5 , Initial Version
//Additional Comments
////////////////////////////////////////////////////////////
module test_add
#(
parameter  P_DW = 16

)
(
input  wire        clk ,
input  wire        rst,
input  wire [P_DW-1:0] i_number1 ,
input  wire [P_DW-1:0] i_number2 ,
input  wire [P_DW-1:0] i_number3 ,
input  wire [P_DW-1:0] i_number4 ,
output wire [P_DW-1:0] o_rslt
//output wire [P_DW+1:0] o_rslt

);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg [P_DW-1:0] r_rslt1 ='d0;
reg [P_DW-1:0] r_rslt2 ='d0;

reg [P_DW-1:0] r_rslt  ='d0;
//reg [P_DW+1:0] r_rslt  ='d0;

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
//(* dont_touch="true" *)wire [P_DW-1:0] w_rslt;
wire [P_DW-1:0] w_rslt;
//wire [P_DW+1:0] w_rslt;

//************************************ inst port ************************************//

//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//assign w_rslt =  (i_number1 + 'd1);

//always@(posedge clk) begin
//  r_rslt1 <= (i_number1 + i_number2);
//  r_rslt2 <= (i_number3 + i_number4);
//end

//always@(posedge clk) begin
//  r_rslt <= r_rslt1 + r_rslt2;
////  r_rslt <= (i_number1 + i_number2 + i_number3 + i_number4);
//end

//assign w_rslt =  (i_number1 + i_number2);

//assign w_rslt =  (i_number1 + i_number2 + 'd253);

assign w_rslt =  (i_number1 + i_number2 + i_number3);

//assign w_rslt =  (i_number1 + i_number2 + i_number3 + i_number4);

always@(posedge clk) begin
  r_rslt <= w_rslt;
end

assign o_rslt =  r_rslt;

endmodule 

