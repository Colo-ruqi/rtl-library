module uart_tx
#(
  parameter          BAUD_NUM         = 1000, 
  parameter          STOP_BIT_NUM     = 1   , 
  parameter          DATA_BIT         = 8   , //data bit width
  parameter          UART_PARITY_TYPE = "0" , //suport "none","odd","even","1","0"
  parameter          MSB              = 0    //default 0 :LSB
)
(
  input                                         clk       , 
  input                                         rst       , 

  input                                         tx_en     , 
  input                [DATA_BIT -1:0]          tx_data   , 

  output reg                                    tx_idle   ,
  output reg                                    txd
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_PARITY_EN       = (UART_PARITY_TYPE == "none") ? 'd0 : 'd1; 
localparam          LP_BUAD_CNT_DW     = $clog2(BAUD_NUM)                        ; 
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
localparam          FSM_STOP_CNT_CLR   = 8                                       ; 
localparam          LP_FSM_NUM         = 9                                       ; 
localparam          LP_FSM_DW          = $clog2(LP_FSM_NUM)                      ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [LP_FSM_DW      -1:0]          s_fsm_cur       = 'd0 ; 
reg           [LP_FSM_DW      -1:0]          s_fsm_nxt       = 'd0 ; 
reg           [LP_BUAD_CNT_DW -1:0]          s_baud_cnt      = 'd0 ; 
reg           [LP_BIT_CNT_DW  -1:0]          s_bit_cnt       = 'd0 ; 
reg           [3                :0]          s_stop_cnt      = 'd0 ; 
reg           [DATA_BIT       -1:0]          s_tx_data_shift = 'd0 ; 
reg                                          s_cur_parity    = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                         s_baud_end ; 
wire                         s_tx_bit   ; 
wire                         s_tx_parity; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
always@(posedge clk)
begin
  tx_idle <= s_fsm_cur == IDLE;
end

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
      if(tx_en)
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
        s_fsm_nxt = FSM_STOP_CNT_CLR;
      end
      else
      begin
        s_fsm_nxt = FSM_STOP_BIT;
      end
    end

    FSM_STOP_CNT_CLR:
    begin
      if(s_stop_cnt == STOP_BIT_NUM-1)
      begin
        s_fsm_nxt = IDLE;
      end
      else
      begin
        s_fsm_nxt = FSM_STOP_BIT;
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

//[4]
always@(posedge clk)
begin
  if(rst)
  begin
    s_stop_cnt <= 'd0;
  end
  else if(s_fsm_cur == IDLE)
  begin
    s_stop_cnt <= 'd0;
  end
  else if(s_fsm_cur == FSM_STOP_CNT_CLR)
  begin
    s_stop_cnt <= s_stop_cnt + 'd1;
  end
  else
  begin
    s_stop_cnt <= s_stop_cnt;
  end
end

always@(posedge clk)
begin
  if(rst)
  begin
    txd <= 'd1;
  end
  else
  begin
    case(s_fsm_cur)

      FSM_START_CNT_CLR:
      begin
        txd <= 1'b0;
      end

      FSM_DATA_CNT_CLR:
      begin
        txd <= s_tx_bit;
      end

      FSM_PARITY_CNT_CLR:
      begin
        txd <= s_tx_parity;
      end

      FSM_STOP_CNT_CLR:
      begin
        txd <= 1'b1;
      end

      default : 
      begin
        txd <= txd;
      end
    endcase
  end
end

generate
  if(MSB)
  begin : msb_1st

    //[DATA_BIT]
    always@(posedge clk)
    begin
      if(tx_en && (s_fsm_cur == IDLE))
      begin
        s_tx_data_shift <= tx_data;
      end
      else if(s_fsm_cur == FSM_DATA_CNT_CLR)
      begin
        s_tx_data_shift <= {s_tx_data_shift[DATA_BIT -2:0], 1'b0};
      end
      else
      begin
        s_tx_data_shift <= s_tx_data_shift;
      end
    end

    //[1]
    assign  s_tx_bit = s_tx_data_shift[DATA_BIT-1];

  end
  else
  begin : lsb_1st

    always@(posedge clk)
    begin
      if(tx_en && (s_fsm_cur == IDLE))
      begin
        s_tx_data_shift <= tx_data;
      end
      else if(s_fsm_cur == FSM_DATA_CNT_CLR)
      begin
        s_tx_data_shift <= {1'b0, s_tx_data_shift[DATA_BIT -1:1]};
      end
      else
      begin
        s_tx_data_shift <= s_tx_data_shift;
      end
    end

    assign  s_tx_bit = s_tx_data_shift[0];

  end
endgenerate

generate
  if(UART_PARITY_TYPE == "none")
  begin : parity_none

  end
  else if((UART_PARITY_TYPE == "1"))
  begin : parity_1

    //[1]
    assign  s_tx_parity = 'd1;

  end
  else if((UART_PARITY_TYPE == "0"))
  begin : parity_0

    assign  s_tx_parity = 'd0;

  end
  else if((UART_PARITY_TYPE == "even"))
  begin : parity_even

    //[1]
    always@(posedge clk)
    begin
      if(s_fsm_cur == IDLE)
      begin
        s_cur_parity <= 'd0;
      end
      else if(s_fsm_cur == FSM_DATA_CNT_CLR)
      begin
        s_cur_parity <= s_cur_parity + s_tx_bit;
      end
      else
      begin
        s_cur_parity <= s_cur_parity;
      end
    end

    assign  s_tx_parity = s_cur_parity;

  end
  else if((UART_PARITY_TYPE == "odd"))
  begin : parity_odd

    always@(posedge clk)
    begin
      if(s_fsm_cur == IDLE)
      begin
        s_cur_parity <= 'd0;
      end
      else if(s_fsm_cur == FSM_DATA_CNT_CLR)
      begin
        s_cur_parity <= s_cur_parity + (~s_tx_bit);
      end
      else
      begin
        s_cur_parity <= s_cur_parity;
      end
    end

    assign  s_tx_parity = ~s_cur_parity;

  end
endgenerate

endmodule 
