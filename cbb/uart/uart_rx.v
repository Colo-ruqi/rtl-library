module uart_rx
#(
  parameter          BAUD_NUM         = 1000, 
  parameter          DATA_BIT         = 8   , //data bit width
  parameter          UART_PARITY_TYPE = "0" , //suport "none","odd","even","1","0"
  parameter          MSB              = 0    //default 0 :LSB
)
(
  input                                         clk           , 
  input                                         rst           , 
  input                                         rxd           , 

  output reg                                    rx_vld        , 
  output reg           [DATA_BIT -1:0]          rx_data  = 'd0, 
  output reg                                    rx_error = 'd0
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_PARITY_EN       = (UART_PARITY_TYPE == "none") ? 'd0 : 'd1; 
localparam          LP_BUAD_CNT_DW     = $clog2(BAUD_NUM+1)                      ; 
localparam          LP_BIT_CNT_DW      = $clog2(DATA_BIT+2)                      ; 
localparam          LP_THRESHOLD       = BAUD_NUM/2                              ; 

localparam          IDLE               = 0                                       ; 
localparam          FSM_START_BIT      = 1                                       ; 
localparam          FSM_START_CNT_CLR  = 2                                       ; 
localparam          FSM_DATA_BIT       = 3                                       ; 
localparam          FSM_DATA_CNT_CLR   = 4                                       ; 
localparam          FSM_PARITY_BIT     = 5                                       ; 
localparam          FSM_PARITY_CNT_CLR = 6                                       ; 
localparam          FSM_STOP_BIT       = 7                                       ; 
localparam          FSM_WAIT_END       = 8                                       ; 
localparam          LP_FSM_NUM         = 9                                       ; 
localparam          LP_FSM_DW          = $clog2(LP_FSM_NUM)                      ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                          s_rx_cdc     = 'd0 ; 
reg                                          s_rx_reg     = 'd0 ; 
reg                                          s_rx_reg_d1  = 'd0 ; 
reg           [LP_FSM_DW      -1:0]          s_fsm_cur    = 'd0 ; 
reg           [LP_FSM_DW      -1:0]          s_fsm_cur_d1 = 'd0 ; 
reg           [LP_FSM_DW      -1:0]          s_fsm_nxt    = 'd0 ; 
reg           [LP_BUAD_CNT_DW -1:0]          s_baud_cnt   = 'd0 ; 
reg           [LP_BUAD_CNT_DW -1:0]          s_filter_cnt = 'd0 ; 
reg           [LP_BIT_CNT_DW  -1:0]          s_bit_cnt    = 'd0 ; 
reg                                          s_parity_bit = 'd0 ; 
reg                                          s_cur_parity = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                         s_rx_pos   ; 
wire                         s_rx_neg   ; 
wire                         s_baud_end ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
//[1]
always@(posedge clk)
begin
  if(rst)
  begin
    s_rx_cdc    <= 'd0;
    s_rx_reg    <= 'd0;
    s_rx_reg_d1 <= 'd0;
  end
  else
  begin
    s_rx_cdc    <= rxd;
    s_rx_reg    <= s_rx_cdc;
    s_rx_reg_d1 <= s_rx_reg;
  end
end

assign  s_rx_pos = s_rx_reg & (~s_rx_reg_d1);
assign  s_rx_neg = s_rx_reg_d1 & (~s_rx_reg);

//[LP_FSM_DW]
always@(posedge clk)
begin
  if(rst)
  begin
    s_fsm_cur    <= IDLE;
    s_fsm_cur_d1 <= IDLE;
  end
  else
  begin
    s_fsm_cur    <= s_fsm_nxt;
    s_fsm_cur_d1 <= s_fsm_cur;
  end
end

always @(*) 
begin
  case(s_fsm_cur)

    IDLE:
    begin
      if(s_rx_neg)
      begin
        s_fsm_nxt = FSM_START_BIT;
      end
      else begin
        s_fsm_nxt = IDLE;
      end      
    end

    FSM_START_BIT:
    begin
      if(s_baud_end)
      begin
        s_fsm_nxt = FSM_START_CNT_CLR;
      end
      else
      begin
        s_fsm_nxt = FSM_START_BIT;
      end
    end

    FSM_START_CNT_CLR:
    begin
      s_fsm_nxt = FSM_DATA_BIT;
    end

    FSM_DATA_BIT:
    begin
      if(s_baud_end)
      begin
        s_fsm_nxt = FSM_DATA_CNT_CLR;
      end
      else
      begin
        s_fsm_nxt = FSM_DATA_BIT;
      end
    end

    FSM_DATA_CNT_CLR:
    begin
      if(LP_PARITY_EN)
      begin
        if(s_bit_cnt == DATA_BIT)
        begin
          s_fsm_nxt = FSM_PARITY_BIT;
        end
        else
        begin
          s_fsm_nxt = FSM_DATA_BIT;
        end
      end
      else
      begin
        if(s_bit_cnt == DATA_BIT)
        begin
          s_fsm_nxt = FSM_STOP_BIT;
        end
        else
        begin
          s_fsm_nxt = FSM_DATA_BIT;
        end
      end
    end

    FSM_PARITY_BIT:
    begin
      if(s_baud_end)
      begin
        s_fsm_nxt = FSM_PARITY_CNT_CLR;
      end
      else
      begin
        s_fsm_nxt = FSM_PARITY_BIT;
      end
    end

    FSM_PARITY_CNT_CLR:
    begin
      s_fsm_nxt = FSM_STOP_BIT;
    end

    FSM_STOP_BIT:
    begin
      if(s_baud_end)
      begin
        s_fsm_nxt = FSM_WAIT_END;
      end
      else
      begin
        s_fsm_nxt = FSM_STOP_BIT;
      end
    end

    FSM_WAIT_END:
    begin
      if(s_rx_reg_d1)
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

//[LP_BUAD_CNT_DW]
always@(posedge clk)
begin
  if(rst)
  begin
    s_baud_cnt <= 'd0;
  end
  else if((s_fsm_cur == FSM_START_BIT) || (s_fsm_cur == FSM_DATA_BIT) || (s_fsm_cur == FSM_PARITY_BIT) || (s_fsm_cur == FSM_STOP_BIT))
  begin
    s_baud_cnt <= s_baud_cnt + 'd1;
  end
  else
  begin
    s_baud_cnt <= 'd0;
  end
end

always@(posedge clk)
begin
  if(rst)
  begin
    s_filter_cnt <= 'd0;
  end
  else if(((s_fsm_cur_d1 == FSM_DATA_CNT_CLR) && (s_fsm_cur == FSM_DATA_BIT)) || ((s_fsm_cur_d1 == FSM_DATA_CNT_CLR) && (s_fsm_cur == FSM_PARITY_BIT)))
  begin

    if(s_rx_reg_d1)
    begin
      s_filter_cnt <= 'd1;
    end
    else
    begin
      s_filter_cnt <= 'd0;
    end

  end
  else if((s_fsm_cur == FSM_DATA_BIT) || (s_fsm_cur == FSM_DATA_CNT_CLR) || (s_fsm_cur == FSM_PARITY_BIT) || (s_fsm_cur == FSM_PARITY_CNT_CLR))
  begin
    s_filter_cnt <= s_filter_cnt + s_rx_reg_d1;
  end
  else
  begin
    s_filter_cnt <= 'd0;
  end
end

//[1]
assign  s_baud_end = (s_baud_cnt == BAUD_NUM-2);

//[LP_BIT_CNT_DW]
always@(posedge clk)
begin
  if(rst)
  begin
    s_bit_cnt <= 'd0;
  end
  else if(s_fsm_cur == IDLE)
  begin
    s_bit_cnt <= 'd0;
  end
  else if((s_fsm_cur == FSM_START_CNT_CLR) || (s_fsm_cur == FSM_DATA_CNT_CLR))
  begin
    s_bit_cnt <= s_bit_cnt + 'd1;
  end
  else
  begin
    s_bit_cnt <= s_bit_cnt;
  end
end

generate
  if(MSB)
  begin : msb_1st

    always@(posedge clk)
    begin
      if(s_fsm_cur_d1 == FSM_DATA_CNT_CLR)
      begin
        if(s_filter_cnt >= LP_THRESHOLD)
        begin
          rx_data <= {rx_data[DATA_BIT -2:0], 1'b1};
        end
        else
        begin
          rx_data <= {rx_data[DATA_BIT -2:0], 1'b0};
        end
      end
      else
      begin
        rx_data <= rx_data;
      end
    end

  end
  else
  begin : lsb_1st

    always@(posedge clk)
    begin
      if(s_fsm_cur_d1 == FSM_DATA_CNT_CLR)
      begin
        if(s_filter_cnt >= LP_THRESHOLD)
        begin
          rx_data <= {1'b1, rx_data[DATA_BIT -1:1]};
        end
        else
        begin
          rx_data <= {1'b0, rx_data[DATA_BIT -1:1]};
        end
      end
      else
      begin
        rx_data <= rx_data;
      end
    end

  end
endgenerate

generate
  if(UART_PARITY_TYPE == "none")
  begin : parity_none

    always@(posedge clk)
    begin
      if(rst)
      begin
        rx_vld <= 'd0;
      end
      else if((s_fsm_cur == FSM_STOP_BIT) && s_baud_end)
      begin
        rx_vld <= 'd1;
      end
      else
      begin
        rx_vld <= 'd0;
      end
    end

    always@(posedge clk)
    begin
      rx_error <= 'd0;
    end

  end
  else if((UART_PARITY_TYPE == "1"))
  begin : parity_1

    //[1]
    always@(posedge clk)
    begin
      if(s_fsm_cur_d1 == FSM_PARITY_CNT_CLR)
      begin
        if(s_filter_cnt >= LP_THRESHOLD)
        begin
          s_parity_bit <= 1'b1;
        end
        else
        begin
          s_parity_bit <= 1'b0;
        end
      end
      else
      begin
        s_parity_bit <= s_parity_bit;
      end
    end

    always@(posedge clk)
    begin
      if(rst)
      begin
        rx_vld <= 'd0;
      end
      else if((s_fsm_cur == FSM_STOP_BIT) && s_baud_end && s_parity_bit)
      begin
        rx_vld <= 'd1;
      end
      else
      begin
        rx_vld <= 'd0;
      end
    end

    always@(posedge clk)
    begin
      rx_error <= rst ? 'd0 : ((s_fsm_cur == FSM_STOP_BIT) && s_baud_end && (!s_parity_bit)) ? 'd1 : rx_error;
    end

  end
  else if((UART_PARITY_TYPE == "0"))
  begin : parity_0

    //[1]
    always@(posedge clk)
    begin
      if(s_fsm_cur_d1 == FSM_PARITY_CNT_CLR)
      begin
        if(s_filter_cnt >= LP_THRESHOLD)
        begin
          s_parity_bit <= 1'b1;
        end
        else
        begin
          s_parity_bit <= 1'b0;
        end
      end
      else
      begin
        s_parity_bit <= s_parity_bit;
      end
    end

    always@(posedge clk)
    begin
      if(rst)
      begin
        rx_vld <= 'd0;
      end
      else if((s_fsm_cur == FSM_STOP_BIT) && s_baud_end && (!s_parity_bit))
      begin
        rx_vld <= 'd1;
      end
      else
      begin
        rx_vld <= 'd0;
      end
    end

    always@(posedge clk)
    begin
      rx_error <= rst ? 'd0 : ((s_fsm_cur == FSM_STOP_BIT) && s_baud_end && s_parity_bit) ? 'd1 : rx_error;
    end

  end
  else if((UART_PARITY_TYPE == "even"))
  begin : parity_even

    //[1]
    always@(posedge clk)
    begin
      if(s_fsm_cur_d1 == FSM_PARITY_CNT_CLR)
      begin
        if(s_filter_cnt >= LP_THRESHOLD)
        begin
          s_parity_bit <= 1'b1;
        end
        else
        begin
          s_parity_bit <= 1'b0;
        end
      end
      else
      begin
        s_parity_bit <= s_parity_bit;
      end
    end

    always@(posedge clk)
    begin
      if(s_fsm_cur_d1 == IDLE)
      begin
        s_cur_parity <= 'd0;
      end
      else if(s_fsm_cur_d1 == FSM_DATA_CNT_CLR)
      begin
        if(s_filter_cnt >= LP_THRESHOLD)
        begin
          s_cur_parity <= s_cur_parity + 'd1;
        end
        else
        begin
          s_cur_parity <= s_cur_parity;
        end
      end
      else
      begin
        s_cur_parity <= s_cur_parity;
      end
    end

    always@(posedge clk)
    begin
      if(rst)
      begin
        rx_vld <= 'd0;
      end
      else if((s_fsm_cur == FSM_STOP_BIT) && s_baud_end && (s_parity_bit == s_cur_parity))
      begin
        rx_vld <= 'd1;
      end
      else
      begin
        rx_vld <= 'd0;
      end
    end

    always@(posedge clk)
    begin
      rx_error <= rst ? 'd0 : ((s_fsm_cur == FSM_STOP_BIT) && s_baud_end && (s_parity_bit != s_cur_parity)) ? 'd1 : rx_error;
    end

  end
  else if((UART_PARITY_TYPE == "odd"))
  begin : parity_odd

    //[1]
    always@(posedge clk)
    begin
      if(s_fsm_cur_d1 == FSM_PARITY_CNT_CLR)
      begin
        if(s_filter_cnt >= LP_THRESHOLD)
        begin
          s_parity_bit <= 1'b1;
        end
        else
        begin
          s_parity_bit <= 1'b0;
        end
      end
      else
      begin
        s_parity_bit <= s_parity_bit;
      end
    end

    always@(posedge clk)
    begin
      if(s_fsm_cur_d1 == IDLE)
      begin
        s_cur_parity <= 'd0;
      end
      else if(s_fsm_cur_d1 == FSM_DATA_CNT_CLR)
      begin
        if(s_filter_cnt >= LP_THRESHOLD)
        begin
          s_cur_parity <= s_cur_parity + 'd1;
        end
        else
        begin
          s_cur_parity <= s_cur_parity;
        end
      end
      else
      begin
        s_cur_parity <= s_cur_parity;
      end
    end

    always@(posedge clk)
    begin
      if(rst)
      begin
        rx_vld <= 'd0;
      end
      else if((s_fsm_cur == FSM_STOP_BIT) && s_baud_end && (s_parity_bit != s_cur_parity))
      begin
        rx_vld <= 'd1;
      end
      else
      begin
        rx_vld <= 'd0;
      end
    end

    always@(posedge clk)
    begin
      rx_error <= rst ? 'd0 : ((s_fsm_cur == FSM_STOP_BIT) && s_baud_end && (s_parity_bit == s_cur_parity)) ? 'd1 : rx_error;
    end

  end
endgenerate

endmodule 
