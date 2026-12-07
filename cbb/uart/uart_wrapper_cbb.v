//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/09/27 14:06
//File Name:    uart_template_top2.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition: 10**9/CLK_PRD/BAUD_RATE must lager or equal 2
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module uart_template_top2
#(
  parameter          MEMORY_TYPE      = "auto", //support "auto","block","distributed","ultra"
  parameter          FIFO_DEPTH       = 2048  , 
  parameter          CLK_PRD          = 10    , //unit:ns 
  parameter          BAUD_RATE        = 115200, 
  parameter          STOP_BIT_NUM     = 1     , 
  parameter          DATA_BIT         = 8     , //data bit width
  parameter          UART_PARITY_TYPE = "0"   , //suport "none","odd","even","1","0"
  parameter          MSB              = 0      //default 0 :LSB
)
(
  input                                         rxd           , 
  output                                        txd           , 

  input                                         clk           , 
  input                                         rst           , 
  input                                         tx_data_vld   , 
  input                [DATA_BIT -1:0]          tx_data       , 

  input                                         rx_rd_en      , 
  output                                        rx_empty      , 

  output                                        rx_vld        , 
  output               [DATA_BIT -1:0]          rx_data       , 
  output                                        rx_error
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          IDLE         = 0                 ; 
localparam          FSM_RD       = 1                 ; 
localparam          FSM_WAIT_END = 2                 ; 
localparam          LP_FSM_NUM   = 3                 ; 
localparam          LP_FSM_DW    = $clog2(LP_FSM_NUM); 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [LP_FSM_DW -1:0]          s_fsm_cur    = 'd0 ; 
reg           [LP_FSM_DW -1:0]          s_fsm_nxt    = 'd0 ; 
reg                                     s_tx_rd_en   = 'd0 ; 
reg                                     s_tx_idle_d1 = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire          [DATA_BIT -1:0]          s_rx_data        ; 
wire                                   s_rx_data_vld    ; 
wire                                   s_rx_full       ; 
wire                                   s_rx_overflow   ; 
wire                                   s_rx_underflow  ; 
wire          [DATA_BIT -1:0]          tx_dat          ; 
wire                                   tx_dat_en       ; 
wire                                   s_tx_empty      ; 
wire                                   s_tx_full       ; 
wire                                   s_tx_overflow   ; 
wire                                   s_tx_underflow  ; 

wire                                   w_tx_idle       ; 
wire                                   tx_idle_pos     ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
`ifdef SIM_EN

reg  w_tx_en ;

reg  w_tx_dat_vld ;
wire  w_tx_done ;
wire  w_tx_queue_empty ;
wire  w_rx_vld ;
wire [7:0]w_rx_dat ;
wire  w_tx_busy ;
wire  w_rx_busy ;

reg w_tx_fifo_rd_en;

initial begin
w_tx_fifo_rd_en <= 'd0;
#100;
  forever begin
    #100;
    if((!tx_fifo_rd_empty) && (!w_tx_busy)) begin
      @(posedge tx_fifo_wr_clk);
      w_tx_fifo_rd_en <= 'd1;
      @(posedge tx_fifo_wr_clk);
      w_tx_fifo_rd_en <= 'd0;
    end
  end
end

initial begin
  w_tx_en <= 'd0;
  forever @(negedge w_tx_dat_vld) begin
    #50;
    w_tx_en <= 'd1;
    #50;
    w_tx_en <= 'd0;
  end
end

always@(posedge tx_fifo_wr_clk)
begin
  w_tx_dat_vld <= w_tx_fifo_rd_en;
end

fifo_8x2048
uart_rx_fifo(
				.rst(fifo_reset),
				.wr_clk(tx_fifo_wr_clk),
				.rd_clk(rx_fifo_rd_clk),
				.din(w_rx_dat),
				.wr_en(w_rx_vld),
				.rd_en(rx_fifo_rd_en),
				.dout(rx_fifo_rd_data),
				.full(),
				.empty(rx_fifo_rd_empty)
				);


fifo_8x2048
uart_tx_fifo(
				.rst(fifo_reset),
				.wr_clk(tx_fifo_wr_clk),
				.rd_clk(tx_fifo_wr_clk),
				.din(tx_fifo_wr_data),
				.wr_en(tx_fifo_wr_en),
				.rd_en(w_tx_fifo_rd_en),
				.dout(tx_fifo_rd_data),
				.full(),
				.empty(tx_fifo_rd_empty)
				);


uart_bfm
#(
     .BAUD_RATE        ( 100000000 ),
     .DATA_BIT         ( 8         ),//data bit width
     .UART_PARITY_TYPE ( "none"    ),//suport "none","odd","even","1","0"
     .TX_SRC           ( "input"   ),//suport "input",or "<file name>",attention must use /
     .RX_SRC           ( "none"    ),//suport "none",or "<file name>"
     .MSB              ( 0         ) //default LSB
)
u_uart_bfm
(
     .rxd              ( rxd            ),//[ I] ,        1-bit
     .txd              ( txd            ),//[ O] ,        1-bit

     .usr_clk          ( tx_fifo_wr_clk        ),//[ I] ,        1-bit
     .tx_en            ( w_tx_en          ),//[ I] ,        1-bit
     .tx_num           ( 1         ),//[ I] ,       32-bit: uart start number per tx_en
     .tx_dat_vld       ( w_tx_dat_vld     ),//[ I] ,        1-bit
     .tx_dat           ( tx_fifo_rd_data         ),//[ I] , DATA_BIT-bit
     .o_tx_busy        ( w_tx_busy        ),//[ O] ,        1-bit
     .o_tx_done        ( w_tx_done        ),//[ O] ,        1-bit
     .o_tx_queue_empty ( w_tx_queue_empty ),//[ O] ,        1-bit
     .o_rx_vld         ( w_rx_vld         ),//[ O] ,        1-bit
     .o_rx_dat         ( w_rx_dat         ),//[ O] , DATA_BIT-bit
     .o_rx_busy        ( w_rx_busy        ),//[ O] ,        1-bit

     .o_tx_uart_done   (       ),//[ O] ,        1-bit
     .o_tx_vld         (          ),//[ O] ,        1-bit
     .o_tx_dat         (          ),//[ O] , DATA_BIT-bit
     .o_tx_num         (          ),//[ O] ,       32-bit
     .o_rx_num         (          ),//[ O] ,       32-bit
     .o_rx_error       (        ) //[ O] ,        1-bit
);

`else

//[LP_FSM_DW]
always@(posedge clk)
begin
  if(rst)
  begin
    s_fsm_cur <= IDLE;
  end
  else
  begin
    s_fsm_cur <= s_fsm_nxt;
  end
end

always @(*) 
begin
  case(s_fsm_cur)

    IDLE:
    begin
      if(!s_tx_empty)
      begin
        s_fsm_nxt = FSM_RD;
      end
      else begin
        s_fsm_nxt = IDLE;
      end      
    end

    FSM_RD:
    begin
      s_fsm_nxt = FSM_WAIT_END;
    end

    FSM_WAIT_END:
    begin
      if(tx_idle_pos)
      begin
        s_fsm_nxt = IDLE;
      end
      else
      begin
        s_fsm_nxt = FSM_WAIT_END;
      end
    end

    default :
    begin
      s_fsm_nxt = IDLE;
    end
  endcase
end

//[1]
always@(posedge clk)
begin
  s_tx_rd_en <= rst ? 'd0 : (s_fsm_cur == FSM_RD);

  s_tx_idle_d1 <= rst ? 'd0 : w_tx_idle;
end

assign  tx_idle_pos = w_tx_idle & (~s_tx_idle_d1);

xpm_fifo_sync #(
     .DOUT_RESET_VALUE    ( "0"         ),// String
     .ECC_MODE            ( "no_ecc"    ),// String
     .FIFO_MEMORY_TYPE    ( MEMORY_TYPE ),// String
     .FIFO_READ_LATENCY   ( 1           ),// DECIMAL
     .FIFO_WRITE_DEPTH    ( FIFO_DEPTH  ),// DECIMAL
     .FULL_RESET_VALUE    ( 0           ),// DECIMAL
     .PROG_EMPTY_THRESH   ( 10          ),// DECIMAL
     .PROG_FULL_THRESH    ( 10          ),// DECIMAL
     .RD_DATA_COUNT_WIDTH ( 1           ),// DECIMAL
     .READ_DATA_WIDTH     ( DATA_BIT    ),// DECIMAL
     .READ_MODE           ( "std"       ),// String
     .SIM_ASSERT_CHK      ( 0           ),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
     .USE_ADV_FEATURES    ( "1101"      ),// String
     .WAKEUP_TIME         ( 0           ),// DECIMAL
     .WRITE_DATA_WIDTH    ( DATA_BIT    ),// DECIMAL
     .WR_DATA_COUNT_WIDTH ( 1           ) // DECIMAL
)
u_tx_fifo (
     .almost_empty  (                ),// 1-bit output: Almost Empty : When asserted, this signal indicates that
     .almost_full   (                ),// 1-bit output: Almost Full: When asserted, this signal indicates that
     .data_valid    ( tx_dat_en      ),// 1-bit output: Read Data Valid: When asserted, this signal indicates
     .dbiterr       (                ),// 1-bit output: Double Bit Error: Indicates that the ECC decoder detected
     .dout          ( tx_dat         ),// READ_DATA_WIDTH-bit output: Read Data: The output data bus is driven
     .empty         ( s_tx_empty     ),// 1-bit output: Empty Flag: When asserted, this signal indicates that the
     .full          ( s_tx_full      ),// 1-bit output: Full Flag: When asserted, this signal indicates that the
     .overflow      ( s_tx_overflow  ),// 1-bit output: Overflow: This signal indicates that a write request
     .prog_empty    (                ),// 1-bit output: Programmable Empty: This signal is asserted when the
     .prog_full     (                ),// 1-bit output: Programmable Full: This signal is asserted when the
     .rd_data_count (                ),// RD_DATA_COUNT_WIDTH-bit output: Read Data Count: This bus indicates the
     .rd_rst_busy   (                ),// 1-bit output: Read Reset Busy: Active-High indicator that the FIFO read
     .sbiterr       (                ),// 1-bit output: Single Bit Error: Indicates that the ECC decoder detected
     .underflow     ( s_tx_underflow ),// 1-bit output: Underflow: Indicates that the read request (rd_en) during
     .wr_ack        (                ),// 1-bit output: Write Acknowledge: This signal indicates that a write
     .wr_data_count (                ),// WR_DATA_COUNT_WIDTH-bit output: Write Data Count: This bus indicates
     .wr_rst_busy   (                ),// 1-bit output: Write Reset Busy: Active-High indicator that the FIFO

     .din           ( tx_data        ),// WRITE_DATA_WIDTH-bit input: Write Data: The input data bus used when
     .injectdbiterr ( 'd0            ),// 1-bit input: Double Bit Error Injection: Injects a double bit error if
     .injectsbiterr ( 'd0            ),// 1-bit input: Single Bit Error Injection: Injects a single bit error if
     .rd_en         ( s_tx_rd_en     ),// 1-bit input: Read Enable: If the FIFO is not empty, asserting this
     .rst           ( rst            ),// 1-bit input: Reset: Must be synchronous to wr_clk. The clock(s) can be
     .sleep         ( 'd0            ),// 1-bit input: Dynamic power saving- If sleep is High, the memory/fifo
     .wr_clk        ( clk            ),// 1-bit input: Write clock: Used for write operation. wr_clk must be a
     .wr_en         ( tx_data_vld    ) // 1-bit input: Write Enable: If the FIFO is not full, asserting this
);

xpm_fifo_sync #(
     .DOUT_RESET_VALUE    ( "0"         ),// String
     .ECC_MODE            ( "no_ecc"    ),// String
     .FIFO_MEMORY_TYPE    ( MEMORY_TYPE ),// String
     .FIFO_READ_LATENCY   ( 1           ),// DECIMAL
     .FIFO_WRITE_DEPTH    ( FIFO_DEPTH  ),// DECIMAL
     .FULL_RESET_VALUE    ( 0           ),// DECIMAL
     .PROG_EMPTY_THRESH   ( 10          ),// DECIMAL
     .PROG_FULL_THRESH    ( 10          ),// DECIMAL
     .RD_DATA_COUNT_WIDTH ( 1           ),// DECIMAL
     .READ_DATA_WIDTH     ( DATA_BIT    ),// DECIMAL
     .READ_MODE           ( "std"       ),// String
     .SIM_ASSERT_CHK      ( 0           ),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
     .USE_ADV_FEATURES    ( "1101"      ),// String
     .WAKEUP_TIME         ( 0           ),// DECIMAL
     .WRITE_DATA_WIDTH    ( DATA_BIT    ),// DECIMAL
     .WR_DATA_COUNT_WIDTH ( 1           ) // DECIMAL
)
u_rx_fifo (
     .almost_empty  (                ),// 1-bit output: Almost Empty : When asserted, this signal indicates that
     .almost_full   (                ),// 1-bit output: Almost Full: When asserted, this signal indicates that
     .data_valid    ( rx_vld         ),// 1-bit output: Read Data Valid: When asserted, this signal indicates
     .dbiterr       (                ),// 1-bit output: Double Bit Error: Indicates that the ECC decoder detected
     .dout          ( rx_data        ),// READ_DATA_WIDTH-bit output: Read Data: The output data bus is driven
     .empty         ( rx_empty       ),// 1-bit output: Empty Flag: When asserted, this signal indicates that the
     .full          ( s_rx_full      ),// 1-bit output: Full Flag: When asserted, this signal indicates that the
     .overflow      ( s_rx_overflow  ),// 1-bit output: Overflow: This signal indicates that a write request
     .prog_empty    (                ),// 1-bit output: Programmable Empty: This signal is asserted when the
     .prog_full     (                ),// 1-bit output: Programmable Full: This signal is asserted when the
     .rd_data_count (                ),// RD_DATA_COUNT_WIDTH-bit output: Read Data Count: This bus indicates the
     .rd_rst_busy   (                ),// 1-bit output: Read Reset Busy: Active-High indicator that the FIFO read
     .sbiterr       (                ),// 1-bit output: Single Bit Error: Indicates that the ECC decoder detected
     .underflow     ( s_rx_underflow ),// 1-bit output: Underflow: Indicates that the read request (rd_en) during
     .wr_ack        (                ),// 1-bit output: Write Acknowledge: This signal indicates that a write
     .wr_data_count (                ),// WR_DATA_COUNT_WIDTH-bit output: Write Data Count: This bus indicates
     .wr_rst_busy   (                ),// 1-bit output: Write Reset Busy: Active-High indicator that the FIFO

     .din           ( s_rx_data      ),// WRITE_DATA_WIDTH-bit input: Write Data: The input data bus used when
     .injectdbiterr ( 'd0            ),// 1-bit input: Double Bit Error Injection: Injects a double bit error if
     .injectsbiterr ( 'd0            ),// 1-bit input: Single Bit Error Injection: Injects a single bit error if
     .rd_en         ( rx_rd_en       ),// 1-bit input: Read Enable: If the FIFO is not empty, asserting this
     .rst           ( rst            ),// 1-bit input: Reset: Must be synchronous to wr_clk. The clock(s) can be
     .sleep         ( 'd0            ),// 1-bit input: Dynamic power saving- If sleep is High, the memory/fifo
     .wr_clk        ( clk            ),// 1-bit input: Write clock: Used for write operation. wr_clk must be a
     .wr_en         ( s_rx_data_vld  ) // 1-bit input: Write Enable: If the FIFO is not full, asserting this
);

uart_top
#(
     .CLK_PRD          ( CLK_PRD          ),//unit:ns 
     .BAUD_RATE        ( BAUD_RATE        ),
     .STOP_BIT_NUM     ( STOP_BIT_NUM     ),
     .DATA_BIT         ( DATA_BIT         ),//data bit width
     .UART_PARITY_TYPE ( UART_PARITY_TYPE ),//suport "none","odd","even","1","0"
     .MSB              ( MSB              ) //default 0 :LSB
)
u_uart_top
(
     .rxd      ( rxd           ),//[ I] ,        1-bit
     .txd      ( txd           ),//[ O] ,        1-bit

     .clk      ( clk           ),//[ I] ,        1-bit
     .rst      ( rst           ),//[ I] ,        1-bit
     .tx_en    ( tx_dat_en     ),//[ I] ,        1-bit
     .tx_data  ( tx_dat        ),//[ I] , DATA_BIT-bit

     .tx_idle  ( w_tx_idle     ),//[ O] ,        1-bit
     .rx_vld   ( s_rx_data_vld ),//[ O] ,        1-bit
     .rx_data  ( s_rx_data     ),//[ O] , DATA_BIT-bit
     .rx_error ( rx_error      ) //[ O] ,        1-bit
);
`endif

endmodule 
