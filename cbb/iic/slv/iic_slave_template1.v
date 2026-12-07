//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/09/27 14:06
//File Name:    iic_slave_template1.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition: 
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module iic_slave_template1
#(
  parameter          ID_DW      = 7         , //8n-1
  parameter          SLV_ID     = 7'b0000000, 
  parameter          ADDR_DW    = 8         , //interger multiple of 8
  parameter          TX_DATA_DW = 8         , //interger multiple of 8
  parameter          RX_DATA_DW = 8          //interger multiple of 8
)
(
  input                                           clk               , 
  input                                           rst               , 

  output                                          o_iic_busy        , 
  output                                          o_eof             , 
  output                                          o_recv_error_id   , 
  output                                          o_addr_vld        , 
  output               [ADDR_DW    -1:0]          o_addr            , 
  output                                          o_rx_vld          , 
  output               [RX_DATA_DW -1:0]          o_rx_data         , 
  output                                          o_tx_rdy          , 
  input                                           i_tx_vld          , 
  input                [TX_DATA_DW -1:0]          i_tx_data         , 

  input                                           scl               , 
  inout                                           sda
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//

localparam          IDLE          = 0                     ; 
localparam          FSM_START     = 1                     ; 
localparam          FSM_RECV_ID   = 2                     ; 
localparam          FSM_ID_ACK    = 3                     ; 
localparam          FSM_RECV_ADDR = 4                     ; 
localparam          FSM_ADDR_ACK  = 5                     ; 
localparam          FSM_RECV_DAT  = 6                     ; 
localparam          FSM_DAT_ACK   = 7                     ; 
localparam          FSM_TX_DAT    = 8                     ; 
localparam          FSM_MST_ACK   = 9                     ; 
localparam          LP_FSM_NUM    = 10                    ; 
localparam          LP_FSM_DW     = $clog2(LP_FSM_NUM)    ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//


//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//


//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//



iic_slave
#(
     .ID_DW      ( ID_DW      ),//8n-1
     .SLV_ID     ( SLV_ID     ),
     .ADDR_DW    ( ADDR_DW    ),//interger multiple of 8
     .TX_DATA_DW ( TX_DATA_DW ),//interger multiple of 8
     .RX_DATA_DW ( RX_DATA_DW ) //interger multiple of 8
)
u_iic_slave
(
     .clk             ( clk         ),//[ I] ,          1-bit
     .rst             ( rst         ),//[ I] ,          1-bit

     .i_slv_nack_en   ( 'd0             ),//[ I] ,          1-bit
     .o_iic_busy      ( o_iic_busy  ),//[ O] ,          1-bit
     .o_eof           ( o_eof       ),//[ O] ,          1-bit
     .o_recv_error_id ( o_recv_error_id ),//[ O] ,          1-bit
     .o_addr_vld      ( o_addr_vld  ),//[ O] ,          1-bit
     .o_addr          ( o_addr      ),//[ O] ,    ADDR_DW-bit
     .o_rx_vld        ( o_rx_vld        ),//[ O] ,          1-bit
     .o_rx_data       ( o_rx_data       ),//[ O] , RX_DATA_DW-bit
     .o_tx_rdy        ( o_tx_rdy        ),//[ O] ,          1-bit
     .i_tx_vld        ( i_tx_vld        ),//[ I] ,          1-bit
     .i_tx_data       ( i_tx_data       ),//[ I] , TX_DATA_DW-bit

     .scl             ( scl           ),//[ I] ,          1-bit
     .sda             ( sda           ) //[IO] ,          1-bit
);

endmodule
