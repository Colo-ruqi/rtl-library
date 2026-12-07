`timescale 1ns / 1ps
//`timescale 1ns / 100fs
`define SIM_EN
module tb_top_uart;

parameter RST_ACT_LOW = 0;
parameter RESET_PERIOD = 1000;
parameter CLKIN_PERIOD = 100;

//**************************************************************************//
//DDR Reset Generation
//**************************************************************************//
reg                                sys_rst_n;
wire                               sys_rst             ; 

initial begin
  sys_rst_n = 1'b0;
  #RESET_PERIOD
    sys_rst_n = 1'b1;
 end

 assign sys_rst = RST_ACT_LOW ? sys_rst_n : ~sys_rst_n;

//**************************************************************************//
//DDR Clock Generation
//**************************************************************************//
reg                          sys_clk    ; 

  initial
    sys_clk = 1'b0;
  always
    sys_clk = #(CLKIN_PERIOD/2.0) ~sys_clk;





//**************************************************************************//
//        USER PART
//**************************************************************************//
parameter DATA_BIT = 8;

wire  w_rxd ;
wire  w_txd ;
wire  w_uart_net ;

wire  w_rx_vld ;
wire [DATA_BIT-1:0]w_rx_data ;
wire  w_rx_error ;

reg  w_tx_en ;
reg [DATA_BIT-1:0]w_tx_data ;

initial begin
  w_tx_en <= 'd0;
  w_tx_data <= 'd0;
  #1;

  @(negedge sys_rst);
  #1000;
  w_tx_en <= 'd1;
  w_tx_data <= 'ha5;
  #CLKIN_PERIOD;
  w_tx_en <= 'd1;
  w_tx_data <= 'hbd;
  #CLKIN_PERIOD;
  w_tx_en <= 'd0;

end

uart_template_top
#(
     .CLK_PRD          ( CLKIN_PERIOD ),//unit:ns 
     .BAUD_RATE        ( 5000000      ),
     .STOP_BIT_NUM     ( 1            ),
     .DATA_BIT         ( DATA_BIT     ),//data bit width
     .UART_PARITY_TYPE ( "none"       ),//suport "none","odd","even","1","0"
     .MSB              ( 1            ) //default 0 :LSB
)
u_dut_top
(
     .rxd         ( w_uart_net ),//[ I] ,        1-bit
     .txd         ( w_uart_net ),//[ O] ,        1-bit

     .clk         ( sys_clk    ),//[ I] ,        1-bit
     .rst         ( sys_rst    ),//[ I] ,        1-bit
     .tx_data_vld ( w_tx_en    ),//[ I] ,        1-bit
     .tx_data     ( w_tx_data  ),//[ I] , DATA_BIT-bit

     .rx_vld      ( w_rx_vld   ),//[ O] ,        1-bit
     .rx_data     ( w_rx_data  ),//[ O] , DATA_BIT-bit
     .rx_error    ( w_rx_error ) //[ O] ,        1-bit
);

/* GTKWave */
initial
begin            
    $dumpfile("wave.vcd"); //生成的vcd文件名称
    $dumpvars(0, tb_top_uart);    //tb模块名称
end
/* GTKWave */

endmodule
