//////////////////////////////////////////////////////////////
//Company:
//Engineer:     ruqi.yan
// 
//Created Time: 2026/12/04 16:02
//File Name:    mst_encode.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module mst_encode
#(
  parameter          CHECKSUM_SWITH = "on" //support "on" or "off"
)
(
  input                                 clk                     , 
  input                                 rst                     , 
  input                                 i_phy_tx_fifo_full      , 
  output reg                            o_phy_tx_dat_vld   = 'd0, 
  output reg           [7  :0]          o_phy_tx_dat            , 

  input                                 i_tx_en                 , 
  output reg                            o_encode_done      = 'd0, 
  output reg                            o_encoding         = 'd0, 
  input                [7  :0]          i_tx_seq_num            , 
  input                [7  :0]          i_tx_device_id          , 
  input                [7  :0]          i_tx_ack_code           , 
  input                [7  :0]          i_tx_cmd_code           , 
  input                [7  :0]          i_tx_reply_index        , 
  input                [15 :0]          i_data_length           , 
  output reg                            o_tx_ram_rd_en     = 'd0, 
  output reg           [15 :0]          o_tx_ram_rd_addr   = 'd0, 
  input                                 i_tx_ram_rd_vld         , 
  input                [7  :0]          i_tx_ram_rd_dat
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_PREFIX1 = 8'h55             ; 
localparam          LP_PREFIX2 = 8'hab             ; 
localparam          LP_PREFIX3 = 8'h00             ; 
localparam          LP_PREFIX4 = 8'h00             ; 
localparam          LP_PREFIX5 = 8'h55             ; 
localparam          LP_POSTFIX = 8'haa             ; 

localparam          IDLE              = 0; 
localparam          FSM_TX_PREFIX1    = 1; 
localparam          FSM_TX_PREFIX2    = 2; 
localparam          FSM_TX_PREFIX3    = 3; 
localparam          FSM_TX_PREFIX4    = 4; 
localparam          FSM_TX_PREFIX5    = 5; 
localparam          FSM_TX_LEN_H      = 6; 
localparam          FSM_TX_LEN_L      = 7; 
localparam          FSM_TX_SEQ_NUM    = 8; 
localparam          FSM_TX_DEVIC_ID   = 9; 
localparam          FSM_TX_ACK_CODE   = 10; 
localparam          FSM_TX_CMD_CODE   = 11; 
localparam          FSM_TX_RPLY_INDEX = 12; 
localparam          FSM_TX_DATA       = 13; 
localparam          FSM_CAL_CHECKSUM  = 14; 
localparam          FSM_TX_CHECKSUM   = 15; 
localparam          FSM_TX_POSTFIX    = 16; 
localparam          LP_FSM_NUM        = 17; 
localparam          LP_FSM_DW  = $clog2(LP_FSM_NUM); 
//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                     s_tx_en_d1           = 'd0   ; 
reg           [LP_FSM_DW -1:0]          s_fsm_cur            = 'd0   ; 
reg           [LP_FSM_DW -1:0]          s_fsm_cur_d1         = 'd0   ; 
reg           [LP_FSM_DW -1:0]          s_fsm_nxt            = 'd0   ; 
reg           [7           :0]          s_tx_seq_num_reg     = 'd0   ; 
reg           [7           :0]          s_tx_device_id_reg   = 'd0   ; 
reg           [7           :0]          s_tx_ack_code_reg    = 'd0   ; 
reg           [7           :0]          s_tx_cmd_code_reg    = 'd0   ; 
reg           [7           :0]          s_tx_reply_index_reg = 'd0   ; 
reg           [15          :0]          s_data_length_reg    = 'd0   ; 
reg           [15          :0]          s_tx_length          = 'd0   ; 
reg           [15          :0]          s_tx_rd_cnt          = 'd0   ; 
reg           [15          :0]          s_tx_cnt             = 'd0   ; 
reg           [31          :0]          s_check_sum          = 'h1fe ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                          s_tx_en_pos    ; 
wire                          s_tx_dat_end   ; 
wire          [7 :0]          s_tx_check_sum ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
//[1]
always@(posedge clk)
begin
  s_tx_en_d1 <= rst ? 'd0 : i_tx_en; 
end

assign  s_tx_en_pos = i_tx_en & (~s_tx_en_d1);

//[LP_FSM_DW]
always@(posedge clk)
begin
  if(rst) begin
    s_fsm_cur    <= IDLE;
    s_fsm_cur_d1 <= IDLE;
  end
  else begin
    s_fsm_cur    <= s_fsm_nxt;
    s_fsm_cur_d1 <= s_fsm_cur;
  end
end

always @(*)
begin
  case(s_fsm_cur)

    IDLE:
    begin
      if(i_tx_en) begin
        s_fsm_nxt = FSM_TX_PREFIX1;
      end
      else begin
        s_fsm_nxt = IDLE;
      end
    end

    FSM_TX_PREFIX1:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_PREFIX2;
      end
      else begin
        s_fsm_nxt = FSM_TX_PREFIX1;
      end
    end

    FSM_TX_PREFIX2:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_PREFIX3;
      end
      else begin
        s_fsm_nxt = FSM_TX_PREFIX2;
      end
    end

    FSM_TX_PREFIX3:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_PREFIX4;
      end
      else begin
        s_fsm_nxt = FSM_TX_PREFIX3;
      end
    end

    FSM_TX_PREFIX4:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_PREFIX5;
      end
      else begin
        s_fsm_nxt = FSM_TX_PREFIX4;
      end
    end

    FSM_TX_PREFIX5:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_LEN_H;
      end
      else begin
        s_fsm_nxt = FSM_TX_PREFIX5;
      end
    end

    FSM_TX_LEN_H:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_LEN_L;
      end
      else begin
        s_fsm_nxt = FSM_TX_LEN_H;
      end
    end

    FSM_TX_LEN_L:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_SEQ_NUM;
      end
      else begin
        s_fsm_nxt = FSM_TX_LEN_L;
      end
    end

    FSM_TX_SEQ_NUM:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_DEVIC_ID;
      end
      else begin
        s_fsm_nxt = FSM_TX_SEQ_NUM;
      end
    end

    FSM_TX_DEVIC_ID:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_ACK_CODE;
      end
      else begin
        s_fsm_nxt = FSM_TX_DEVIC_ID;
      end
    end

    FSM_TX_ACK_CODE:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_CMD_CODE;
      end
      else begin
        s_fsm_nxt = FSM_TX_ACK_CODE;
      end
    end

    FSM_TX_CMD_CODE:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_RPLY_INDEX;
      end
      else begin
        s_fsm_nxt = FSM_TX_CMD_CODE;
      end
    end

    FSM_TX_RPLY_INDEX:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_DATA;
      end
      else begin
        s_fsm_nxt = FSM_TX_RPLY_INDEX;
      end
    end

    FSM_TX_DATA:
    begin
      if(s_tx_dat_end) begin
        s_fsm_nxt = FSM_CAL_CHECKSUM;
      end
      else begin
        s_fsm_nxt = FSM_TX_DATA;
      end
    end

    FSM_CAL_CHECKSUM:
    begin
      if(s_check_sum[31:8] == 'd0) begin
        s_fsm_nxt = FSM_TX_CHECKSUM;
      end
      else begin
        s_fsm_nxt = FSM_CAL_CHECKSUM;
      end
    end

    FSM_TX_CHECKSUM:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = FSM_TX_POSTFIX;
      end
      else begin
        s_fsm_nxt = FSM_TX_CHECKSUM;
      end
    end

    FSM_TX_POSTFIX:
    begin
      if(!i_phy_tx_fifo_full) begin
        s_fsm_nxt = IDLE;
      end
      else begin
        s_fsm_nxt = FSM_TX_POSTFIX;
      end
    end

    default :
    begin
      s_fsm_nxt = IDLE;
    end
  endcase
end

//[8]
always@(posedge clk)
begin
  s_tx_seq_num_reg <= s_tx_en_pos ? i_tx_seq_num : 'd0;
  s_tx_device_id_reg <= s_tx_en_pos ? i_tx_device_id : 'd0;
  s_tx_ack_code_reg <= s_tx_en_pos ? i_tx_ack_code : 'd0;
  s_tx_cmd_code_reg <= s_tx_en_pos ? i_tx_cmd_code : 'd0;
  s_tx_reply_index_reg <= s_tx_en_pos ? i_tx_reply_index : 'd0;
end

//[16]
always@(posedge clk)
begin
  s_data_length_reg <= s_tx_en_pos ? i_data_length : 'd0;
end

always@(posedge clk)
begin
  s_tx_length <= s_data_length_reg + 'd5;
end

always@(posedge clk)
begin
  if(rst) begin
    s_tx_rd_cnt <= 'd0;
  end
  else if(s_fsm_cur == FSM_TX_DATA) begin
    if(s_tx_rd_cnt >= s_data_length_reg) begin
      s_tx_rd_cnt <= s_tx_rd_cnt;
    end
    else if(!i_phy_tx_fifo_full) begin 
      s_tx_rd_cnt <= s_tx_rd_cnt + 'd1;
    end
    else begin
      s_tx_rd_cnt <= s_tx_rd_cnt;
    end
  end
  else begin
    s_tx_rd_cnt <= 'd0;
  end
end

always@(posedge clk)
begin
  o_tx_ram_rd_addr <= s_tx_rd_cnt;
end

always@(posedge clk)
begin
  if(rst) begin
    s_tx_cnt <= 'd0;
  end
  else if(s_fsm_cur == FSM_TX_DATA) begin
    if(s_tx_cnt >= s_data_length_reg) begin
      s_tx_cnt <= s_tx_cnt;
    end
    else if(i_tx_ram_rd_vld) begin 
      s_tx_cnt <= s_tx_cnt + 'd1;
    end
    else begin
      s_tx_cnt <= s_tx_cnt;
    end
  end
  else begin
    s_tx_cnt <= 'd0;
  end
end

//[1]
assign  s_tx_dat_end = s_tx_cnt == s_data_length_reg;

always@(posedge clk)
begin
  if(rst) begin
    o_tx_ram_rd_en <= 'd0;
  end
  else begin
    case(s_fsm_cur)

      FSM_TX_DATA:
      begin
        if(s_tx_rd_cnt < s_data_length_reg) begin
          o_tx_ram_rd_en <= ~i_phy_tx_fifo_full;
        end
        else begin
          o_tx_ram_rd_en <= 'd0;
        end
      end

      default :
      begin
        o_tx_ram_rd_en <= 'd0;
      end
    endcase
  end
end

always@(posedge clk)
begin
  if(rst) begin
    o_phy_tx_dat_vld <= 'd0;
  end
  else begin
    case(s_fsm_cur)
      FSM_TX_PREFIX1,FSM_TX_PREFIX2,FSM_TX_PREFIX3,FSM_TX_PREFIX4,FSM_TX_PREFIX5,FSM_TX_LEN_H,FSM_TX_LEN_L,FSM_TX_SEQ_NUM,FSM_TX_DEVIC_ID,FSM_TX_ACK_CODE,FSM_TX_CMD_CODE,FSM_TX_RPLY_INDEX,FSM_TX_CHECKSUM,FSM_TX_POSTFIX:
      begin
        o_phy_tx_dat_vld <= ~i_phy_tx_fifo_full;
      end

      FSM_TX_DATA:
      begin
        o_phy_tx_dat_vld <= i_tx_ram_rd_vld;
      end

      default :
      begin
        o_phy_tx_dat_vld <= 'd0;
      end
    endcase
  end
end

always@(posedge clk)
begin
  case(s_fsm_cur)

    FSM_TX_PREFIX1:
    begin
      o_phy_tx_dat <= LP_PREFIX1;
    end

    FSM_TX_PREFIX2:
    begin
      o_phy_tx_dat <= LP_PREFIX2;
    end

    FSM_TX_PREFIX3:
    begin
      o_phy_tx_dat <= LP_PREFIX3;
    end

    FSM_TX_PREFIX4:
    begin
      o_phy_tx_dat <= LP_PREFIX4;
    end

    FSM_TX_PREFIX5:
    begin
      o_phy_tx_dat <= LP_PREFIX5;
    end

    FSM_TX_LEN_H:
    begin
      o_phy_tx_dat <= s_tx_length[15:8];
    end

    FSM_TX_LEN_L:
    begin
      o_phy_tx_dat <= s_tx_length[7:0];
    end

    FSM_TX_SEQ_NUM:
    begin
      o_phy_tx_dat <= s_tx_seq_num_reg;
    end

    FSM_TX_DEVIC_ID:
    begin
      o_phy_tx_dat <= s_tx_device_id_reg;
    end

    FSM_TX_ACK_CODE:
    begin
      o_phy_tx_dat <= s_tx_ack_code_reg;
    end

    FSM_TX_CMD_CODE:
    begin
      o_phy_tx_dat <= s_tx_cmd_code_reg;
    end

    FSM_TX_RPLY_INDEX:
    begin
      o_phy_tx_dat <= s_tx_reply_index_reg;
    end

    FSM_TX_DATA:
    begin
      o_phy_tx_dat <= i_tx_ram_rd_dat;
    end

    FSM_TX_CHECKSUM:
    begin
      o_phy_tx_dat <= s_tx_check_sum;
    end

    FSM_TX_POSTFIX:
    begin
      o_phy_tx_dat <= LP_POSTFIX;
    end

    default :
    begin
      o_phy_tx_dat <= 'd0;
    end
  endcase
end

always@(posedge clk)
begin
  o_encode_done <= (s_fsm_cur == FSM_TX_POSTFIX) && (!i_phy_tx_fifo_full);
  o_encoding <= (s_fsm_cur != IDLE);
end

generate
  if(CHECKSUM_SWITH == "on") begin
    //[32,0,0,0,'h1fe]
    always@(posedge clk) begin
      case(s_fsm_cur_d1)
        IDLE:
        begin
          s_check_sum <= 'h1fe;
        end

        FSM_TX_LEN_H,FSM_TX_LEN_L,FSM_TX_SEQ_NUM,FSM_TX_DEVIC_ID,FSM_TX_ACK_CODE,FSM_TX_CMD_CODE,FSM_TX_RPLY_INDEX,FSM_TX_DATA:
        begin
          if(o_phy_tx_dat_vld) begin
            s_check_sum <= s_check_sum + o_phy_tx_dat;
          end
          else begin
            s_check_sum <= s_check_sum;
          end
        end
    
        FSM_CAL_CHECKSUM:
        begin
          if(s_check_sum[31:16] != 'd0) begin
            s_check_sum <= s_check_sum[31:16] + s_check_sum[15:0];
          end
          else if(s_check_sum[15:8] != 'd0) begin
            s_check_sum <= s_check_sum[15:8] + s_check_sum[7:0];
          end
          else begin
            s_check_sum <= s_check_sum;
          end
        end
    
        default : 
        begin
          s_check_sum <= s_check_sum;
        end
      endcase
    end

    //[8]
    assign  s_tx_check_sum = s_check_sum[7:0];
  end
  else if(CHECKSUM_SWITH == "off") begin
    assign  s_tx_check_sum = 'd0;
  end
endgenerate

endmodule 
