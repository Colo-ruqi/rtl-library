//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/09/27 14:06
//File Name:    uart_top.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition: LP_BAUD_NUM must lager or equal 2
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
//`define SIM_EN
module uart_top
#(
  parameter          CLK_PRD          = 10, //unit:ns 
  parameter          BAUD_RATE        = 115200, 
  parameter          STOP_BIT_NUM     = 1, 
  parameter          DATA_BIT         = 8     , //data bit width
  parameter          UART_PARITY_TYPE = "0"   , //suport "none","odd","even","1","0"
  parameter          MSB              = 0      //default 0 :LSB
)
(
  input                                         rxd       , 
  output                                        txd       , 

  input                                         clk       , 
  input                                         rst       , 
  input                                         tx_en     , 
  input                [DATA_BIT -1:0]          tx_data   , 

  output                                        tx_idle   , 
  output                                        rx_vld    , 
  output               [DATA_BIT -1:0]          rx_data   ,
  output                                        rx_error
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam LP_BAUD_NUM = 10**9/CLK_PRD/BAUD_RATE ;

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
`ifdef SIM_EN
wire w_tx_busy;
reg tx_sof;

always@(posedge clk)
begin
  tx_sof <= tx_en;
end

uart_bfm
#(
     .BAUD_RATE        ( BAUD_RATE        ),
     .DATA_BIT         ( DATA_BIT         ),//data bit width
     .UART_PARITY_TYPE ( UART_PARITY_TYPE ),//suport "none","odd","even","1","0"
     .TX_SRC           ( "input"          ),//suport "input",or "<file name>",attention must use /
     .RX_SRC           ( "none"           ),//suport "none",or "<file name>"
     .MSB              ( MSB              ) //default LSB
)
u_uart_bfm
(
     .rxd              ( rxd       ),//[ I] ,        1-bit
     .txd              ( txd       ),//[ O] ,        1-bit

     .usr_clk          ( clk       ),//[ I] ,        1-bit
     .tx_en            ( tx_sof    ),//[ I] ,        1-bit
     .tx_num           ( 1         ),//[ I] ,       32-bit: uart start number per tx_en
     .tx_dat_vld       ( tx_en     ),//[ I] ,        1-bit
     .tx_dat           ( tx_data   ),//[ I] , DATA_BIT-bit
     .o_tx_busy        ( w_tx_busy ),//[ O] ,        1-bit
     .o_tx_done        ( w_tx_done ),//[ O] ,        1-bit
     .o_tx_queue_empty (           ),//[ O] ,        1-bit
     .o_rx_vld         ( rx_vld    ),//[ O] ,        1-bit
     .o_rx_dat         ( rx_data   ),//[ O] , DATA_BIT-bit
     .o_rx_busy        (           ),//[ O] ,        1-bit

     .o_tx_uart_done   (           ),//[ O] ,        1-bit
     .o_tx_vld         (           ),//[ O] ,        1-bit
     .o_tx_dat         (           ),//[ O] , DATA_BIT-bit
     .o_tx_num         (           ),//[ O] ,       32-bit
     .o_rx_num         (           ),//[ O] ,       32-bit
     .o_rx_error       (           ) //[ O] ,        1-bit
);

assign  tx_idle = ~w_tx_busy;

`else

uart_rx
#(
     .BAUD_NUM         ( LP_BAUD_NUM      ),
     .DATA_BIT         ( DATA_BIT         ),//data bit width
     .UART_PARITY_TYPE ( UART_PARITY_TYPE ),//suport "none","odd","even","1","0"
     .MSB              ( MSB              ) //default 0 :LSB
)
u_uart_rx
(
     .clk      ( clk      ),//[ I] ,        1-bit
     .rst      ( rst      ),//[ I] ,        1-bit
     .rxd      ( rxd      ),//[ I] ,        1-bit

     .rx_vld   ( rx_vld   ),//[ O] ,        1-bit
     .rx_data  ( rx_data  ),//[ O] , DATA_BIT-bit
     .rx_error ( rx_error ) //[ O] ,        1-bit
);

uart_tx
#(
     .BAUD_NUM         ( LP_BAUD_NUM      ),
     .STOP_BIT_NUM     ( STOP_BIT_NUM     ),
     .DATA_BIT         ( DATA_BIT         ),//data bit width
     .UART_PARITY_TYPE ( UART_PARITY_TYPE ),//suport "none","odd","even","1","0"
     .MSB              ( MSB              ) //default 0 :LSB
)
u_uart_tx
(
     .clk     ( clk     ),//[ I] ,        1-bit
     .rst     ( rst     ),//[ I] ,        1-bit

     .tx_en   ( tx_en   ),//[ I] ,        1-bit
     .tx_data ( tx_data ),//[ I] , DATA_BIT-bit

     .tx_idle ( tx_idle ),//[ O] ,        1-bit
     .txd     ( txd     ) //[ O] ,        1-bit
);
`endif

endmodule 
