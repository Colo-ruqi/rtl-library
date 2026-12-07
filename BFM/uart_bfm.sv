`timescale 1ns / 1ps

module uart_bfm
#(
  parameter          BAUD_RATE           = 115200            ,
  parameter          DATA_BIT            = 8                 , //data bit width
  parameter          UART_PARITY_TYPE    = "0"               , //suport "none","odd","even","1","0"
//  parameter          CHECK_SUM_EN        = 1                 ,
  parameter          TX_SRC              = "../table/xxx.txt", //suport "input",or "<file name>",attention must use /
  parameter          RX_SRC              = "../table/xxx.txt", //suport "none",or "<file name>"
  parameter          MSB                 = 0                   //default 0 :LSB
)
(
  input                                         rxd                , 
  output reg                                    txd                , 

  input                                         usr_clk            , 
  input                                         tx_en              , 
  input                [31         :0]          tx_num             , //uart start number per tx_en
  input                                         tx_dat_vld         , 
  input                [DATA_BIT -1:0]          tx_dat             , 
  output reg                                    o_tx_busy          , 
  output reg                                    o_tx_done          , 
  output                                        o_tx_queue_empty   , 
  output reg                                    o_rx_vld           , 
  output               [DATA_BIT -1:0]          o_rx_dat           , 
  output reg                                    o_rx_busy          , 

  output reg                                    o_tx_uart_done     , 
  output reg                                    o_tx_vld           , 
  output               [DATA_BIT -1:0]          o_tx_dat           , 
  output reg           [31         :0]          o_tx_num           , 
  output reg           [31         :0]          o_rx_num           , 
  output reg                                    o_rx_error          
);

localparam  LP_MEM_DEPTH = 16384; 
localparam  LP_DATA_LOG  = $clog2(DATA_BIT); 
real        LP_BIT_TIME  = 1000000000/BAUD_RATE; 

reg [DATA_BIT   -1:0] rx_reg;
reg [DATA_BIT   -1:0] tx_reg;
reg [LP_DATA_LOG-1:0] rx_index;
reg [LP_DATA_LOG-1:0] tx_index;
reg                   rx_parity_bit;
reg                   tx_parity_bit;
reg   [DATA_BIT-1:0] tx_mem [0:LP_MEM_DEPTH-1];
reg   [DATA_BIT-1:0] rx_mem [0:LP_MEM_DEPTH-1];
event rx_end;
event tx_end;

logic [DATA_BIT-1:0] tx_queue [$];

always @(posedge usr_clk) begin
  if (tx_dat_vld) begin
    tx_queue.push_front(tx_dat);
  end
end

//assign  o_tx_queue_empty = tx_queue.empty();
assign  o_tx_queue_empty = (tx_queue.size() == 0);

initial begin
  o_rx_vld <=0;
  #1ns;
  forever @(rx_end) begin
    @(posedge usr_clk);
    o_rx_vld <=1;
    @(posedge usr_clk);
    o_rx_vld <=0;
  end
end

initial begin
  o_tx_vld <=0;
  #1ns;
  forever @(tx_end) begin
    @(posedge usr_clk);
    o_tx_vld <=1;
    @(posedge usr_clk);
    o_tx_vld <=0;
  end
end

//rx process
initial begin
rx_reg = 0;
rx_index = 0;
rx_parity_bit = 0;
o_rx_num = 0;
o_rx_busy = 0;

  forever@(negedge rxd) begin
    o_rx_busy = 1;
    rx_index = 0;
    #(LP_BIT_TIME/2);//start bit
  
    repeat(DATA_BIT) begin
      #LP_BIT_TIME;
      if(MSB) begin
        rx_reg[DATA_BIT-1-rx_index] = rxd;
      end
      else begin
        rx_reg[rx_index] = rxd;
      end
      rx_index = rx_index + 1;
    end
  
    -> rx_end;
    if((UART_PARITY_TYPE == "odd") || (UART_PARITY_TYPE == "even") || (UART_PARITY_TYPE == "1") || (UART_PARITY_TYPE == "0")) begin
      #LP_BIT_TIME;
      rx_parity_bit = rxd;
    end
  
    #LP_BIT_TIME;
    o_rx_num = o_rx_num + 1;
    #LP_BIT_TIME;
    o_rx_busy = 0;
  end
end

//tx process
initial begin
o_tx_uart_done = 0;
o_tx_busy = 0;
o_tx_done = 0;
txd = 1;
o_tx_num = 0;
tx_reg = 0;
tx_index = 0;
tx_parity_bit = 0;

  forever@(posedge tx_en) begin
    o_tx_busy = 1;
    repeat(tx_num) begin
        tx_parity_bit = 0;
        tx_index = 0;
        if(TX_SRC == "input") begin
          tx_reg = tx_queue.pop_back;
        end
        else begin
          tx_reg = tx_mem[o_tx_num];
        end
        #5ns;
  
        //tx start bit
        txd = 0;
  
        //tx data
        repeat(DATA_BIT) begin
          #LP_BIT_TIME;
          if(MSB) begin
            txd = tx_reg[DATA_BIT-1-tx_index];
          end
          else begin
            txd = tx_reg[tx_index];
          end
          tx_index = tx_index + 1;
          if(txd) begin
            tx_parity_bit = tx_parity_bit + 1'b1;
          end
        end
        -> tx_end;
  
        //tx parity bit
        if(UART_PARITY_TYPE == "odd") begin
          #LP_BIT_TIME;
          txd = tx_parity_bit + 1'b1;
        end
        else if(UART_PARITY_TYPE == "even") begin
          #LP_BIT_TIME;
          txd = tx_parity_bit;
        end
        else if(UART_PARITY_TYPE == "1") begin
          #LP_BIT_TIME;
          txd = 1;
        end
        else if(UART_PARITY_TYPE == "0") begin
          #LP_BIT_TIME;
          txd = 0;
        end
  
        //tx stop bit
        #LP_BIT_TIME;
        txd = 1;
  
        //finish one tx
        o_tx_uart_done = 1;
        #LP_BIT_TIME;
        o_tx_uart_done = 0;
        o_tx_num = o_tx_num + 1;
        #1us;
    end

    o_tx_done = 1;
    #LP_BIT_TIME;
    o_tx_busy = 0;
    o_tx_done = 0;
  end

end

initial begin
  if(TX_SRC != "input") begin
    $readmemh(TX_SRC,tx_mem);
    //$display("XXXXX---TXDAT---XXXXXXXX is %p",tx_mem);
  end
end

initial begin
  o_rx_error = 0;
  if(RX_SRC == "none") begin
    #5ns;
    o_rx_error = 0;
  end
  else begin
    $readmemh(RX_SRC,rx_mem);
//    $display("XXXXX---WRDAT---XXXXXXXX is %p",rx_mem);
    forever @(posedge o_rx_vld)begin
      #1ns;
      if(rx_mem[o_rx_num-1] != rx_reg) begin
        o_rx_error = 1;
        #LP_BIT_TIME;
        o_rx_error = 0;
      end
    end
  end
end

assign  o_tx_dat = tx_reg;
assign  o_rx_dat = rx_reg;

endmodule
