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
module test_cdc
#(
  parameter          P_DW = 16 
)
(
  input  wire                               src_clk     , 
  input  wire                               dest_clk    , 
  input  wire                               src_rst     , 
  input  wire          [P_DW -1:0]          src_num     , 
  input  wire                               src_sig     , 
  output wire          [P_DW -1:0]          o_cdc_num   , 
  output wire                               o_cdc_sig    
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                          r_reg_1st = 'd0 ; 
reg                          r_reg_2nd = 'd0 ; 


//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//


//************************************ inst port ************************************//

//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
   xpm_cdc_async_rst #(
      .DEST_SYNC_FF(3),    // DECIMAL; range: 2-10
      .INIT_SYNC_FF(0),    // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
      .RST_ACTIVE_HIGH(1)  // DECIMAL; 0=active low reset, 1=active high reset
   )
   xpm_cdc_async_rst_inst (
      .dest_arst(o_cdc_sig), // 1-bit output: src_arst asynchronous reset signal synchronized to destination
                             // clock domain. This output is registered. NOTE: Signal asserts asynchronously
                             // but deasserts synchronously to dest_clk. Width of the reset signal is at least
                             // (DEST_SYNC_FF*dest_clk) period.

      .dest_clk(dest_clk),   // 1-bit input: Destination clock.
      .src_arst(src_rst)    // 1-bit input: Source asynchronous reset signal.
   );

////##[1]
//always@(posedge dest_clk or posedge src_rst) begin
//  if(src_rst) begin
//    r_reg_1st <= 'd1;
//  end
//  else begin
//    r_reg_1st <= 'd0;
//  end
//end

//always@(posedge dest_clk or posedge src_rst) begin
//  if(src_rst) begin
//    r_reg_2nd <= 'd1;
//  end
//  else begin
//    r_reg_2nd <= r_reg_1st;
//  end
//end

//assign o_cdc_sig = r_reg_2nd;

endmodule 


