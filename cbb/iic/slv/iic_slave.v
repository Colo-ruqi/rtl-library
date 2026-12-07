//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/09/27 14:06
//File Name:    iic_slave.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition: Support clk to be more than 8 times the scl frequency
//               8 times is recommanded for simulation only
//               o_tx_rdy only use in read iic commend,when o_tx_rdy=1 indicate a i_tx_vld can pull
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module iic_slave
#(
  parameter          ID_DW      = 7         , //8n-1
  parameter          SLV_ID     = 7'b0000000, 
  parameter          ADDR_DW    = 8         , //interger multiple of 8
  parameter          TX_DATA_DW = 8         , //interger multiple of 8
  parameter          RX_DATA_DW = 8           //interger multiple of 8
)
(
  input                                           clk                  , 
  input                                           rst                  , 

  input                                           i_slv_nack_en        , 
  output reg                                      o_iic_busy      = 'd0, 
  output reg                                      o_eof           = 'd0, 
  output reg                                      o_recv_error_id = 'd0, 
  output reg                                      o_addr_vld      = 'd0, 
  output reg           [ADDR_DW    -1:0]          o_addr               , 
  output reg                                      o_rx_vld        = 'd0, 
  output reg           [RX_DATA_DW -1:0]          o_rx_data            , 
  output reg                                      o_tx_rdy        = 'd0, 
  input                                           i_tx_vld             , 
  input                [TX_DATA_DW -1:0]          i_tx_data            , 

  input                                           scl                  , 
  inout                                           sda
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_MAX_RX1_DW = (RX_DATA_DW>ADDR_DW)   ? RX_DATA_DW : ADDR_DW                ; 
localparam          LP_MAX_RX2_DW = (RX_DATA_DW>(ID_DW+1)) ? RX_DATA_DW : (ID_DW+1)              ; 
localparam          LP_MAX_RX_DW  = (LP_MAX_RX1_DW>LP_MAX_RX2_DW) ? LP_MAX_RX1_DW : LP_MAX_RX2_DW; 
localparam          LP_RX_CNT_DW  = $clog2(LP_MAX_RX_DW+1); 
localparam          LP_TX_CNT_DW  = $clog2(TX_DATA_DW+1)  ; 
localparam          LP_CYCLE_DW   = 18                    ; 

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
reg                                        s_scl_cdc        = 'd0 ; 
reg                                        s_scl_sync       = 'd0 ; 
reg                                        s_scl_sync_d     = 'd0 ; 
reg                                        s_sda_cdc        = 'd0 ; 
reg                                        s_sda_sync       = 'd0 ; 
reg                                        s_sda_sync_d     = 'd0 ; 
reg           [LP_FSM_DW    -1:0]          s_fsm_cur        = 'd0 ; 
reg           [LP_FSM_DW    -1:0]          s_fsm_nxt        = 'd0 ; 
reg                                        s_locked         = 'd0 ; 
reg           [LP_CYCLE_DW  -1:0]          s_cycle_cnt      = 'd0 ; 
reg           [LP_CYCLE_DW  -2:0]          s_scl_center     = 'd0 ; 
reg           [LP_CYCLE_DW  -2:0]          s_clk_cnt        = 'd0 ; 
reg           [LP_RX_CNT_DW -1:0]          s_rx_bit_cnt     = 'd0 ; 
reg           [LP_TX_CNT_DW -1:0]          s_tx_bit_cnt     = 'd0 ; 
reg                                        s_id_done        = 'd0 ; 
reg                                        s_addr_done      = 'd0 ; 
reg           [LP_MAX_RX_DW -1:0]          s_rx_reg         = 'd0 ; 
reg                                        s_mst_nack       = 'd0 ; 
reg                                        s_mst_ack_vld    = 'd0 ; 
reg                                        s_scl_center_flg = 'd0 ; 
reg                                        s_recv_id_vld    = 'd0 ; 
reg                                        s_cmd            = 'd0 ; 
reg                                        s_cmd_d1         = 'd0 ; 
reg           [ID_DW        -1:0]          s_recv_id        = 'd0 ; 
reg           [TX_DATA_DW   -1:0]          s_tx_dat_reg     = 'd0 ; 
reg                                        s_tx_busy        = 'd0 ; 
reg                                        s_oe             = 'd0 ; 
reg                                        s_iic_busy_d     = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                         s_sda       ; 
wire                         s_scl_pos   ; 
wire                         s_scl_neg   ; 
wire                         s_sda_pos   ; 
wire                         s_sda_neg   ; 
wire                         s_start_cmd ; 
wire                         s_stop_cmd  ; 
wire                         s_clk_en1   ; 
wire                         s_clk_en2   ; 
wire                         s_clk_en3   ; 
wire                         s_clk_en4   ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
//[1]
always@(posedge clk)
begin
  s_scl_cdc    <= scl;
  s_scl_sync   <= s_scl_cdc;
  s_scl_sync_d <= s_scl_sync;

  s_sda_cdc    <= s_sda;
  s_sda_sync   <= s_sda_cdc;
  s_sda_sync_d <= s_sda_sync;
end

assign  s_scl_pos = s_scl_sync & (~s_scl_sync_d);
assign  s_scl_neg = s_scl_sync_d & (~s_scl_sync);

assign  s_sda_pos = s_sda_sync & (~s_sda_sync_d);
assign  s_sda_neg = s_sda_sync_d & (~s_sda_sync);

assign  s_start_cmd = s_scl_sync_d & s_sda_neg;
assign  s_stop_cmd  = s_scl_sync_d & s_sda_pos;

//[LP_FSM_DW]
always@(posedge clk)
begin
  if(rst) begin
    s_fsm_cur <= IDLE;
  end
  else if(s_stop_cmd) begin
    s_fsm_cur <= IDLE;
  end
  else if(s_start_cmd) begin
    s_fsm_cur <= FSM_START;
  end
  else begin
    s_fsm_cur <= s_fsm_nxt;
  end
end

always @(*) 
begin
  case(s_fsm_cur)

    IDLE:
    begin
      s_fsm_nxt = IDLE;
    end

    FSM_START:
    begin
      if(s_scl_neg) begin
        s_fsm_nxt = FSM_RECV_ID;
      end
      else begin
        s_fsm_nxt = FSM_START;
      end
    end

    FSM_RECV_ID:
    begin
      if(s_scl_neg && (s_rx_bit_cnt[2:0] == 'd0) && (s_recv_id != SLV_ID)) begin
        s_fsm_nxt = IDLE;
      end
      else if(s_scl_neg && (s_rx_bit_cnt[2:0] == 'd0)) begin
        s_fsm_nxt = FSM_ID_ACK;
      end
      else begin
        s_fsm_nxt = FSM_RECV_ID;
      end
    end

    FSM_ID_ACK:
    begin
      if(s_scl_neg && s_id_done && s_cmd) begin
        s_fsm_nxt = FSM_TX_DAT;
      end
      else if(s_scl_neg && s_id_done) begin
        s_fsm_nxt = FSM_RECV_ADDR;
      end
      else if(s_scl_neg) begin
        s_fsm_nxt = FSM_RECV_ID;
      end
      else begin
        s_fsm_nxt = FSM_ID_ACK;
      end
    end

    FSM_RECV_ADDR:
    begin
      if(s_scl_neg && (s_rx_bit_cnt[2:0] == 'd0) && i_slv_nack_en) begin
        s_fsm_nxt = IDLE;
      end
      else if(s_scl_neg && (s_rx_bit_cnt[2:0] == 'd0)) begin
        s_fsm_nxt = FSM_ADDR_ACK;
      end
      else begin
        s_fsm_nxt = FSM_RECV_ADDR;
      end
    end

    FSM_ADDR_ACK:
    begin
      if(s_scl_neg && s_addr_done) begin
        s_fsm_nxt = FSM_RECV_DAT;
      end
      else if(s_scl_neg) begin
        s_fsm_nxt = FSM_RECV_ADDR;
      end
      else begin
        s_fsm_nxt = FSM_ADDR_ACK;
      end
    end

    FSM_RECV_DAT:
    begin
      if(s_scl_neg && (s_rx_bit_cnt[2:0] == 'd0) && i_slv_nack_en) begin
        s_fsm_nxt = IDLE;
      end
      else if(s_scl_neg && (s_rx_bit_cnt[2:0] == 'd0)) begin
        s_fsm_nxt = FSM_DAT_ACK;
      end
      else begin
        s_fsm_nxt = FSM_RECV_DAT;
      end
    end

    FSM_DAT_ACK:
    begin
      if(s_scl_neg) begin
        s_fsm_nxt = FSM_RECV_DAT;
      end
      else begin
        s_fsm_nxt = FSM_DAT_ACK;
      end
    end

    FSM_TX_DAT:
    begin
      if(s_scl_neg && (s_tx_bit_cnt[2:0] == 'd0)) begin
        s_fsm_nxt = FSM_MST_ACK;
      end
      else begin
        s_fsm_nxt = FSM_TX_DAT;
      end
    end

    FSM_MST_ACK:
    begin
      if(s_scl_neg && s_mst_nack) begin
        s_fsm_nxt = IDLE;
      end
      else if(s_scl_neg) begin
        s_fsm_nxt = FSM_TX_DAT;
      end
      else begin
        s_fsm_nxt = FSM_MST_ACK;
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
  if(rst || (s_fsm_cur == IDLE)) begin
    s_locked <= 'd0;
  end
  else if(s_scl_pos) begin
    s_locked <= 'd1;
  end
  else begin
    s_locked <= s_locked;
  end
end

//[LP_CYCLE_DW]
always@(posedge clk)
begin
  if(rst || (s_fsm_cur == IDLE)) begin
    s_cycle_cnt <= 'd0;
  end
  else if((!s_locked) && s_scl_neg) begin
    s_cycle_cnt <= 'd1;
  end
  else if((!s_locked) && (!s_scl_sync)) begin
    s_cycle_cnt <= s_cycle_cnt + 'd1;
  end
  else begin
    s_cycle_cnt <= s_cycle_cnt;
  end
end

//[LP_CYCLE_DW-1]
always@(posedge clk)
begin
  if((!s_locked) && s_scl_pos) begin
    if(s_cycle_cnt <= 'd7) begin
      s_scl_center <= 'd1;
    end
    else begin
      s_scl_center <= s_cycle_cnt[LP_CYCLE_DW-1:1] - 'd3;
    end
  end
  else begin
    s_scl_center <= s_scl_center;
  end
end

//[1]
assign  s_clk_en1 = ((s_fsm_cur == FSM_RECV_ID) || (s_fsm_cur == FSM_RECV_ADDR) || (s_fsm_cur == FSM_RECV_DAT)) && (s_scl_pos || (s_scl_neg && (s_rx_bit_cnt[2:0] == 'd0)));
assign  s_clk_en2 = (s_fsm_cur == FSM_ID_ACK) && s_cmd && s_scl_neg;
assign  s_clk_en3 = (s_fsm_cur == FSM_TX_DAT) && s_scl_neg && (s_tx_bit_cnt[2:0] != 'd0);
assign  s_clk_en4 = (s_fsm_cur == FSM_MST_ACK) && (s_scl_pos || s_scl_neg);

//[LP_CYCLE_DW-1]
always@(posedge clk)
begin
  if(rst || (s_clk_cnt > s_scl_center)) begin
    s_clk_cnt <= 'd0;
  end
  else if(s_clk_en1 || s_clk_en2 || s_clk_en3 || s_clk_en4) begin
    s_clk_cnt <= 'd1;
  end
  else if(s_clk_cnt != 'd0) begin
    s_clk_cnt <= s_clk_cnt + 'd1;
  end
  else begin
    s_clk_cnt <= s_clk_cnt;
  end
end

//[LP_RX_CNT_DW]
always@(posedge clk)
begin
  if(rst || (s_fsm_cur == FSM_START)) begin
    s_rx_bit_cnt <= 'd0;
  end
  else begin
    case(s_fsm_cur)

      FSM_ID_ACK : begin
        if(s_rx_bit_cnt == (ID_DW+1)) begin
          s_rx_bit_cnt <= 'd0;
        end
        else begin
          s_rx_bit_cnt <= s_rx_bit_cnt;
        end
      end

      FSM_ADDR_ACK : begin
        if(s_rx_bit_cnt == ADDR_DW) begin
          s_rx_bit_cnt <= 'd0;
        end
        else begin
          s_rx_bit_cnt <= s_rx_bit_cnt;
        end
      end

      FSM_DAT_ACK : begin
        if(s_rx_bit_cnt == RX_DATA_DW) begin
          s_rx_bit_cnt <= 'd0;
        end
        else begin
          s_rx_bit_cnt <= s_rx_bit_cnt;
        end
      end

      FSM_RECV_ID,FSM_RECV_ADDR,FSM_RECV_DAT : begin
        if(s_clk_cnt == s_scl_center) begin
          s_rx_bit_cnt <= s_rx_bit_cnt + 'd1;
        end
        else begin
          s_rx_bit_cnt <= s_rx_bit_cnt;
        end
      end

      default : begin
        s_rx_bit_cnt <= s_rx_bit_cnt;
      end
    endcase
  end
end

//[LP_TX_CNT_DW]
always@(posedge clk)
begin
  if(rst || (s_fsm_cur == FSM_START)) begin
    s_tx_bit_cnt <= 'd0;
  end
  else if((s_fsm_cur == FSM_MST_ACK) && (s_tx_bit_cnt == TX_DATA_DW)) begin
    s_tx_bit_cnt <= 'd0;
  end
  else if((s_fsm_cur == FSM_TX_DAT) && (s_clk_cnt == s_scl_center)) begin
    s_tx_bit_cnt <= s_tx_bit_cnt + 'd1;
  end
  else begin
    s_tx_bit_cnt <= s_tx_bit_cnt;
  end
end

//[1]
always@(posedge clk)
begin
  if(rst || (s_fsm_cur == FSM_TX_DAT) || (s_fsm_cur == FSM_RECV_ADDR) || (s_fsm_cur == FSM_START)) begin
    s_id_done <= 'd0;
  end
  else if((s_fsm_cur == FSM_RECV_ID) && (s_rx_bit_cnt == (ID_DW+1))) begin
    s_id_done <= 'd1;
  end
  else begin
    s_id_done <= s_id_done;
  end
end

always@(posedge clk)
begin
  if(rst || (s_fsm_cur == FSM_RECV_DAT) || (s_fsm_cur == FSM_START)) begin
    s_addr_done <= 'd0;
  end
  else if((s_fsm_cur == FSM_RECV_ADDR) && (s_rx_bit_cnt == ADDR_DW)) begin
    s_addr_done <= 'd1;
  end
  else begin
    s_addr_done <= s_addr_done;
  end
end

//[LP_MAX_RX_DW]
always@(posedge clk)
begin
  if(((s_fsm_cur == FSM_RECV_ID) || (s_fsm_cur == FSM_RECV_ADDR) || (s_fsm_cur == FSM_RECV_DAT)) && (s_clk_cnt == s_scl_center)) begin
    s_rx_reg <= {s_rx_reg[LP_MAX_RX_DW-2:0], s_sda};
  end
  else begin
    s_rx_reg <= s_rx_reg;
  end
end

//[1]
always@(posedge clk)
begin
  if((s_fsm_cur == FSM_MST_ACK) && (s_clk_cnt == s_scl_center)) begin
    s_mst_nack <= s_sda;
  end
  else begin
    s_mst_nack <= s_mst_nack;
  end
end

always@(posedge clk)
begin
  s_mst_ack_vld    <= rst ? 'd0 : (s_fsm_cur == FSM_MST_ACK) && (s_clk_cnt == s_scl_center);
  s_scl_center_flg <= rst ? 'd0 : (s_clk_cnt == s_scl_center);
  s_recv_id_vld    <= rst ? 'd0 : (s_fsm_cur == FSM_RECV_ID) && (s_rx_bit_cnt == (ID_DW+1)) && s_scl_center_flg;
  o_addr_vld       <= rst ? 'd0 : (s_fsm_cur == FSM_RECV_ADDR) && (s_rx_bit_cnt == ADDR_DW) && s_scl_center_flg;
  o_rx_vld         <= rst ? 'd0 : (s_fsm_cur == FSM_RECV_DAT) && (s_rx_bit_cnt == RX_DATA_DW) && s_scl_center_flg;
end

always@(posedge clk)
begin
  o_recv_error_id  <= rst ? 'd0 : (s_recv_id_vld && (s_recv_id != SLV_ID));
end

always@(posedge clk)
begin
  if(rst || s_stop_cmd || s_start_cmd) begin
    s_cmd <= 'd0;
  end
  else if((s_fsm_cur == FSM_RECV_ID) && (s_rx_bit_cnt == (ID_DW+1)) && s_scl_center_flg) begin
    s_cmd <= s_rx_reg[0];
  end
  else begin
    s_cmd <= s_cmd;
  end
end

always@(posedge clk)
begin
  s_cmd_d1 <= s_cmd;
end

//[ID_DW]
always@(posedge clk)
begin
  if((s_fsm_cur == FSM_RECV_ID) && (s_rx_bit_cnt == (ID_DW+1)) && s_scl_center_flg) begin
    s_recv_id <= s_rx_reg[1 +: ID_DW];
  end
  else begin
    s_recv_id <= s_recv_id;
  end
end

//[ADDR_DW]
always@(posedge clk)
begin
  if((s_fsm_cur == FSM_RECV_ADDR) && (s_rx_bit_cnt == ADDR_DW) && s_scl_center_flg) begin
    o_addr <= s_rx_reg[0 +: ADDR_DW];
  end
  else begin
    o_addr <= o_addr;
  end
end

//[RX_DATA_DW]
always@(posedge clk)
begin
  if((s_fsm_cur == FSM_RECV_DAT) && (s_rx_bit_cnt == RX_DATA_DW) && s_scl_center_flg) begin
    o_rx_data <= s_rx_reg[0 +: RX_DATA_DW];
  end
  else begin
    o_rx_data <= o_rx_data;
  end
end

//[TX_DATA_DW]
always@(posedge clk)
begin
//  if(i_tx_vld && o_tx_rdy) begin
  if(i_tx_vld) begin
    s_tx_dat_reg <= i_tx_data;
  end
  else if((s_fsm_cur == FSM_TX_DAT) && (s_clk_cnt == s_scl_center)) begin
    s_tx_dat_reg <= {s_tx_dat_reg[TX_DATA_DW-2:0], 1'b0};
  end
  else begin
    s_tx_dat_reg <= s_tx_dat_reg;
  end
end

//[1]
//always@(posedge clk)
//begin
//  if(rst || ((s_fsm_cur == FSM_TX_DAT) && (s_clk_cnt == s_scl_center) && (s_tx_bit_cnt == (TX_DATA_DW-1)))) begin
//    s_tx_busy <= 'd0;
//  end
//  else if((s_fsm_cur == FSM_TX_DAT) && (s_clk_cnt == s_scl_center) && (s_tx_bit_cnt == 'd0)) begin
//    s_tx_busy <= 'd1;
//  end
//  else begin
//    s_tx_busy <= s_tx_busy;
//  end
//end

always@(posedge clk)
begin
  if(rst || (o_tx_rdy && i_tx_vld) || s_stop_cmd || s_start_cmd || (s_fsm_cur == IDLE)) begin
    o_tx_rdy <= 'd0;
  end
  else if((s_mst_ack_vld && (!s_mst_nack) && (s_tx_bit_cnt == 'd0)) || (s_cmd && (!s_cmd_d1))) begin
    o_tx_rdy <= 'd1;
  end
  else begin
    o_tx_rdy <= o_tx_rdy;
  end
end
//always@(posedge clk)
//begin
//  if(rst || (o_tx_rdy && i_tx_vld) || s_stop_cmd || s_start_cmd || (s_fsm_cur == IDLE)) begin
//    o_tx_rdy <= 'd0;
//  end
//  else if(((s_fsm_cur == FSM_TX_DAT) && (s_clk_cnt == s_scl_center) && (s_tx_bit_cnt == (TX_DATA_DW-1))) || (s_cmd && (!s_cmd_d1))) begin
//    o_tx_rdy <= 'd1;
//  end
//  else begin
//    o_tx_rdy <= o_tx_rdy;
//  end
//end
//always@(posedge clk)
//begin
//  if(rst || ((s_fsm_cur == FSM_TX_DAT) && (s_clk_cnt == s_scl_center) && (s_tx_bit_cnt == (TX_DATA_DW-1))) || ((s_start_cmd || s_stop_cmd) && s_tx_busy)) begin
//    o_tx_rdy <= 'd1;
//  end
//  else if(o_tx_rdy && i_tx_vld) begin
//    o_tx_rdy <= 'd0;
//  end
//  else begin
//    o_tx_rdy <= o_tx_rdy;
//  end
//end

always@(posedge clk)
begin
  if(rst || (s_fsm_cur == IDLE) || s_start_cmd) begin
    s_oe <= 'd0;
  end
  else begin
    case(s_fsm_cur)

      FSM_ID_ACK,FSM_ADDR_ACK,FSM_DAT_ACK : begin
        if(s_scl_neg) begin
          s_oe <= 'd0;
        end
        else if(s_clk_cnt == s_scl_center) begin
          s_oe <= 'd1;
        end
        else begin
          s_oe <= s_oe;
        end
      end

      FSM_TX_DAT : begin
        if(s_scl_neg && (s_tx_bit_cnt[2:0] == 'd0)) begin
          s_oe <= 'd0;
        end
        else if(s_clk_cnt == s_scl_center) begin
          s_oe <= ~s_tx_dat_reg[TX_DATA_DW-1];
        end
        else begin
          s_oe <= s_oe;
        end
      end

      default : begin
        s_oe <= s_oe;
      end
    endcase
  end
end

always@(posedge clk)
begin
  o_iic_busy   <= (s_fsm_cur != IDLE);
  s_iic_busy_d <= o_iic_busy;
  o_eof <= rst ? 'd0 : (s_iic_busy_d & (~o_iic_busy));
end

IOBUF #(
   .DRIVE(12), // Specify the output drive strength
   .IBUF_LOW_PWR("TRUE"),  // Low Power - "TRUE", High Performance = "FALSE" 
   .IOSTANDARD("DEFAULT"), // Specify the I/O standard
   .SLEW("SLOW") // Specify the output slew rate
) IOBUF_inst (
   .O(s_sda),     // Buffer output
   .IO(sda),   // Buffer inout port (connect directly to top-level port)
   .I(1'b0),     // Buffer input
   .T(~s_oe)      // 3-state enable input, high=input, low=output
);

//assign  s_sda = sda;
//assign  sda = s_oe ? 1'b0 : 1'bz;

endmodule
