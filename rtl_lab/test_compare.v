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
module test_compare
#(
parameter  P_DW = 16,
parameter  P_DW2 = 16

)
(
input  wire        clk ,
input  wire        rst,
input  wire [P_DW-1:0] i_number1 ,
input  wire [P_DW-1:0] i_number2 ,
input  wire [P_DW-1:0] i_number3 ,
input  wire [P_DW2-1:0] i_number4 ,
output wire  o_rslt

);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg r_rslt = 'd0;

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire  w_rslt;

//************************************ inst port ************************************//

//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

assign w_rslt =  (i_number1 >= i_number2);

//assign w_rslt =  (i_number1 >= i_number2) && (i_number1 >= i_number3);

//always@(posedge clk) begin
//  r_rslt <= w_rslt;
//end

assign o_rslt =  w_rslt;

endmodule 

