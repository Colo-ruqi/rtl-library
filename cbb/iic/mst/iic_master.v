//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/09/27 14:06
//File Name:    iic_master.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition: write operation support i_op_num=0,but read operation do not support
//               when WR_SPLIT=0,read command will execute write operation automatically first(write ID,addr,then stop),then execute read operation
//               when i_rd_mode=0,WR_SPLIT must set 0,read command execute read operation will restart after write operation automatically
//               when WR_SPLIT=1,read command need execute write command manually with i_op_num=0 previously
//               first i_wr_vld should assert after or at the same time with i_sof,then o_wr_rdy will work reasonably
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module iic_master
#(
//  parameter          SIM_EN     = 1,
  parameter          WR_SPLIT      = 1      , //write and read operation split completely
  parameter          FRQ_DIV       = 4      , //support >=4,recommand interger multiple of 4
  parameter          STOP_INTERVAL = FRQ_DIV, //stop and start interval,unit: clk cycle
  parameter          ID_DW         = 7      , //8n-1
  parameter          ADDR_DW       = 8      , //interger multiple of 8
  parameter          WR_DATA_DW    = 8      , //interger multiple of 8
  parameter          RD_DATA_DW    = 8      , //interger multiple of 8
  parameter          USR_NUM_DW    = 8
)
(
  input                                           clk                 , 
  input                                           rst                 , 

  input                                           i_sof               , 
  input                                           i_rd_mode           , //0:restart read 1:split read
  input                                           i_command           , //0:write 1:read
  input                [USR_NUM_DW -1:0]          i_op_num            , //write or read number
  output reg                                      o_iic_busy     = 'd0, 
  output reg                                      o_eof               , 
  output reg                                      o_sda_hold_err = 'd0, 

  input                [ID_DW      -1:0]          i_device_id         , 
  input                [ADDR_DW    -1:0]          i_addr              , 
  output reg                                      o_wr_rdy       = 'd0, 
  input                                           i_wr_vld            , 
  input                [WR_DATA_DW -1:0]          i_wr_data           , 
  output reg                                      o_rd_vld       = 'd0, 
  output reg           [RD_DATA_DW -1:0]          o_rd_data           , 

  output reg                                      scl            = 'd1, 
  inout                                           sda
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_CLK_POSEDGE = FRQ_DIV/2-1           ; 
localparam          LP_CLK_NEGEDGE = FRQ_DIV-1             ; 
localparam          LP_LAUNCH_EDGE = FRQ_DIV/4-1           ; 
localparam          LP_SAMPLE_EDGE = FRQ_DIV*3/4-1         ; 

localparam          LP_MAX_WR1_DW  = (WR_DATA_DW>ADDR_DW) ? WR_DATA_DW : ADDR_DW                  ; 
localparam          LP_MAX_WR2_DW  = (WR_DATA_DW>(ID_DW+1)) ? WR_DATA_DW : (ID_DW+1)              ; 
localparam          LP_MAX_WR_DW   = (LP_MAX_WR1_DW>LP_MAX_WR2_DW) ? LP_MAX_WR1_DW : LP_MAX_WR2_DW; 
localparam          LP_WR_CNT_DW   = $clog2(LP_MAX_WR_DW+1); 
localparam          LP_RD_CNT_DW   = $clog2(RD_DATA_DW+1)  ; 
localparam          LP_SCK_CNT_DW  = $clog2(FRQ_DIV)       ; 
localparam          LP_WAIT_CNT_DW = $clog2(STOP_INTERVAL) ; 

localparam          IDLE           = 0                     ; 
localparam          FSM_START      = 1                     ; 
localparam          FSM_WAIT_STOP  = 2                     ; 
localparam          FSM_RESTART    = 3                     ; 
localparam          FSM_SEND_ID    = 4                     ; 
localparam          FSM_ID_ACK     = 5                     ; 
localparam          FSM_SEND_ADDR  = 6                     ; 
localparam          FSM_ADDR_ACK   = 7                     ; 
localparam          FSM_SEND_DATA  = 8                     ; 
localparam          FSM_DATA_ACK   = 9                     ; 
localparam          FSM_READ_DATA  = 10                    ; 
localparam          FSM_MST_ACK    = 11                    ; 
localparam          FSM_MST_NACK   = 12                    ; 
localparam          FSM_SEND_STOP  = 13                    ; 
localparam          LP_FSM_NUM     = 14                    ; 
localparam          LP_FSM_DW      = $clog2(LP_FSM_NUM)    ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [LP_FSM_DW      -1:0]          s_fsm_cur         = 'd0 ; 
reg           [LP_FSM_DW      -1:0]          s_fsm_nxt         = 'd0 ; 
reg           [USR_NUM_DW     -1:0]          s_op_num_reg      = 'd0 ; 
reg                                          s_rd_op           = 'd0 ; 
reg                                          s_mode_reg        = 'd0 ; 
reg           [ID_DW          -1:0]          s_id_reg          = 'd0 ; 
reg           [ID_DW            :0]          s_id_tx_reg       = 'd0 ; 
reg           [ADDR_DW        -1:0]          s_addr_reg        = 'd0 ; 
reg           [WR_DATA_DW     -1:0]          s_wr_dat_reg      = 'd0 ; 
reg           [LP_SCK_CNT_DW  -1:0]          s_clk_cnt         = 'd0 ; 
reg           [LP_WAIT_CNT_DW -1:0]          s_wait_cnt        = 'd0 ; 
reg           [LP_WR_CNT_DW   -1:0]          s_wr_bit_cnt      = 'd0 ; 
reg           [LP_RD_CNT_DW   -1:0]          s_rd_bit_cnt      = 'd0 ; 
reg                                          s_id_done         = 'd0 ; 
reg                                          s_addr_done       = 'd0 ; 
reg                                          s_rd_switch       = 'd0 ; 
reg                                          s_slv_ack         = 'd0 ; 
reg           [USR_NUM_DW     -1:0]          s_wr_cnt          = 'd0 ; 
reg           [USR_NUM_DW     -1:0]          s_rd_cnt          = 'd0 ; 
reg                                          s_oe              = 'd0 ; 
reg                                          s_wr_sof          = 'd0 ; 
reg                                          s_sda_check_hold  = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                         s_scl_end        ; 
wire                         s_addr_ack2stop  ; 
wire                         s_sda            ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//[LP_FSM_DW]
always@(posedge clk)
begin
  if(rst) begin
    s_fsm_cur <= IDLE;
  end
  else if(((s_fsm_cur == FSM_ID_ACK) || (s_fsm_cur == FSM_ADDR_ACK) || (s_fsm_cur == FSM_DATA_ACK)) && s_scl_end && s_slv_ack) begin
    s_fsm_cur <= FSM_SEND_STOP;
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
      if(i_sof && ((i_op_num != 'd0) || (!i_command))) begin
        s_fsm_nxt = FSM_START;
      end
      else begin
        s_fsm_nxt = IDLE;
      end      
    end

    FSM_START:
    begin
      s_fsm_nxt = FSM_SEND_ID;
    end

    FSM_RESTART:
    begin
      if(s_scl_end) begin
        s_fsm_nxt = FSM_SEND_ID;
      end
      else begin
        s_fsm_nxt = FSM_RESTART;
      end      
    end

    FSM_SEND_ID:
    begin
      if(s_scl_end && (s_wr_bit_cnt[2:0] == 'd0)) begin
        s_fsm_nxt = FSM_ID_ACK;
      end
      else begin
        s_fsm_nxt = FSM_SEND_ID;
      end      
    end

    FSM_ID_ACK:
    begin
      if(s_scl_end && s_id_done && s_rd_switch) begin
        s_fsm_nxt = FSM_READ_DATA;
      end
      else if(s_scl_end && s_id_done) begin
        s_fsm_nxt = FSM_SEND_ADDR;
      end
      else if(s_scl_end) begin
        s_fsm_nxt = FSM_SEND_ID;
      end
      else begin
        s_fsm_nxt = FSM_ID_ACK;
      end      
    end

    FSM_SEND_ADDR:
    begin
      if(s_scl_end && (s_wr_bit_cnt[2:0] == 'd0)) begin
        s_fsm_nxt = FSM_ADDR_ACK;
      end
      else begin
        s_fsm_nxt = FSM_SEND_ADDR;
      end      
    end

    FSM_ADDR_ACK:
    begin
      if(s_addr_ack2stop) begin
        s_fsm_nxt = FSM_SEND_STOP;
      end
      else if(s_scl_end && s_addr_done && s_rd_op) begin
        s_fsm_nxt = FSM_RESTART;
      end
      else if(s_scl_end && s_addr_done) begin
        s_fsm_nxt = FSM_SEND_DATA;
      end
      else if(s_scl_end) begin
        s_fsm_nxt = FSM_SEND_ADDR;
      end
      else begin
        s_fsm_nxt = FSM_ADDR_ACK;
      end      
    end

    FSM_SEND_DATA:
    begin
      if(s_scl_end && (s_wr_bit_cnt[2:0] == 'd0)) begin
        s_fsm_nxt = FSM_DATA_ACK;
      end
      else begin
        s_fsm_nxt = FSM_SEND_DATA;
      end      
    end

    FSM_DATA_ACK:
    begin
      if(s_scl_end && (s_wr_cnt == s_op_num_reg)) begin
        s_fsm_nxt = FSM_SEND_STOP;
      end
      else if(s_scl_end) begin
        s_fsm_nxt = FSM_SEND_DATA;
      end
      else begin
        s_fsm_nxt = FSM_DATA_ACK;
      end      
    end

    FSM_READ_DATA:
    begin
      if(s_scl_end && (s_rd_cnt == s_op_num_reg)) begin
        s_fsm_nxt = FSM_MST_NACK;
      end
      else if(s_scl_end && (s_rd_bit_cnt[2:0] == 'd0)) begin
        s_fsm_nxt = FSM_MST_ACK;
      end
      else begin
        s_fsm_nxt = FSM_READ_DATA;
      end      
    end

    FSM_MST_ACK:
    begin
      if(s_scl_end) begin
        s_fsm_nxt = FSM_READ_DATA;
      end
      else begin
        s_fsm_nxt = FSM_MST_ACK;
      end      
    end

    FSM_MST_NACK:
    begin
      if(s_scl_end) begin
        s_fsm_nxt = FSM_SEND_STOP;
      end
      else begin
        s_fsm_nxt = FSM_MST_NACK;
      end      
    end

    FSM_SEND_STOP:
    begin
      if(s_scl_end) begin
        s_fsm_nxt = FSM_WAIT_STOP;
      end
      else begin
        s_fsm_nxt = FSM_SEND_STOP;
      end      
    end

    FSM_WAIT_STOP:
    begin
      if((s_wait_cnt == (STOP_INTERVAL-1)) && s_rd_switch) begin
        s_fsm_nxt = FSM_START;
      end
      else if(s_wait_cnt == (STOP_INTERVAL-1)) begin
        s_fsm_nxt = IDLE;
      end
      else begin
        s_fsm_nxt = FSM_WAIT_STOP;
      end      
    end

    default :
    begin
      s_fsm_nxt = IDLE;
    end
  endcase
end

//[USR_NUM_DW]
always@(posedge clk)
begin
  s_op_num_reg <= i_sof ? i_op_num : s_op_num_reg;
end

//[1]
always@(posedge clk)
begin
  s_rd_op      <= i_sof ? i_command : s_rd_op;
  s_mode_reg   <= i_sof ? i_rd_mode : s_mode_reg;
end

//[ID_DW]
always@(posedge clk)
begin
  s_id_reg <= i_sof ? i_device_id : s_id_reg;
end

generate
  if(WR_SPLIT) begin
    //[ID_DW+1]
    always@(posedge clk)
    begin
      if(i_sof) begin
        s_id_tx_reg <= {i_device_id, i_command};
      end
      else if((s_fsm_cur == FSM_SEND_ID) && (s_clk_cnt == LP_LAUNCH_EDGE)) begin
        s_id_tx_reg <= {s_id_tx_reg[ID_DW-1:0], 1'b0};
      end
      else begin
        s_id_tx_reg <= s_id_tx_reg;
      end
    end
  end
  else begin
    always@(posedge clk)
    begin
      if(i_sof) begin
        s_id_tx_reg <= {i_device_id, 1'b0};
      end
      else if((s_fsm_cur == FSM_WAIT_STOP) || (s_fsm_cur == FSM_RESTART)) begin
        s_id_tx_reg <= {s_id_reg, 1'b1};
      end
      else if((s_fsm_cur == FSM_SEND_ID) && (s_clk_cnt == LP_LAUNCH_EDGE)) begin
        s_id_tx_reg <= {s_id_tx_reg[ID_DW-1:0], 1'b0};
      end
      else begin
        s_id_tx_reg <= s_id_tx_reg;
      end
    end
  end
endgenerate

//[ADDR_DW]
always@(posedge clk)
begin
  if(i_sof) begin
    s_addr_reg <= i_addr;
  end
  else if((s_fsm_cur == FSM_SEND_ADDR) && (s_clk_cnt == LP_LAUNCH_EDGE)) begin
    s_addr_reg <= {s_addr_reg[ADDR_DW-2:0], 1'b0};
  end
  else begin
    s_addr_reg <= s_addr_reg;
  end
end

//[WR_DATA_DW]
always@(posedge clk)
begin
//  if(i_wr_vld && o_wr_rdy) begin
  if(i_wr_vld) begin
    s_wr_dat_reg <= i_wr_data;
  end
  else if((s_fsm_cur == FSM_SEND_DATA) && (s_clk_cnt == LP_LAUNCH_EDGE)) begin
    s_wr_dat_reg <= {s_wr_dat_reg[WR_DATA_DW-2:0], 1'b0};
  end
  else begin
    s_wr_dat_reg <= s_wr_dat_reg;
  end
end

//[1]
assign  s_scl_end = s_clk_cnt == FRQ_DIV-1;

//[LP_SCK_CNT_DW]
always@(posedge clk)
begin
  if(rst || s_scl_end) begin
    s_clk_cnt <= 'd0;
  end
  else if(s_fsm_cur >= FSM_RESTART) begin
    s_clk_cnt <= s_clk_cnt + 'd1;
  end
  else begin
    s_clk_cnt <= s_clk_cnt;
  end
end

//[LP_WAIT_CNT_DW]
always@(posedge clk)
begin
  if(s_fsm_cur == FSM_WAIT_STOP) begin
    s_wait_cnt <= s_wait_cnt + 'd1;
  end
  else begin
    s_wait_cnt <= 'd0;
  end
end

//[LP_WR_CNT_DW]
always@(posedge clk)
begin
  if(rst) begin
    s_wr_bit_cnt <= 'd0;
  end
  else begin
    case(s_fsm_cur)

      FSM_ID_ACK : begin
        if(s_wr_bit_cnt == (ID_DW+1)) begin
          s_wr_bit_cnt <= 'd0;
        end
        else begin
          s_wr_bit_cnt <= s_wr_bit_cnt;
        end
      end

      FSM_ADDR_ACK : begin
        if(s_wr_bit_cnt == ADDR_DW) begin
          s_wr_bit_cnt <= 'd0;
        end
        else begin
          s_wr_bit_cnt <= s_wr_bit_cnt;
        end
      end

      FSM_DATA_ACK : begin
        if(s_wr_bit_cnt == WR_DATA_DW) begin
          s_wr_bit_cnt <= 'd0;
        end
        else begin
          s_wr_bit_cnt <= s_wr_bit_cnt;
        end
      end

      FSM_SEND_ID,FSM_SEND_ADDR,FSM_SEND_DATA : begin
        if(s_clk_cnt == LP_LAUNCH_EDGE) begin
          s_wr_bit_cnt <= s_wr_bit_cnt + 'd1;
        end
        else begin
          s_wr_bit_cnt <= s_wr_bit_cnt;
        end
      end

      default : begin
        s_wr_bit_cnt <= s_wr_bit_cnt;
      end
    endcase
  end
end

//[LP_RD_CNT_DW]
always@(posedge clk)
begin
  if(rst || (((s_fsm_cur == FSM_MST_ACK) || (s_fsm_cur == FSM_MST_NACK)) && (s_rd_bit_cnt == RD_DATA_DW))) begin
    s_rd_bit_cnt <= 'd0;
  end
  else if((s_clk_cnt == LP_SAMPLE_EDGE) && (s_fsm_cur == FSM_READ_DATA)) begin
    s_rd_bit_cnt <= s_rd_bit_cnt + 'd1;
  end
  else begin
    s_rd_bit_cnt <= s_rd_bit_cnt;
  end
end

//[1]
always@(posedge clk)
begin
  if(rst || (s_fsm_cur == FSM_READ_DATA) || (s_fsm_cur == FSM_SEND_ADDR)) begin
    s_id_done <= 'd0;
  end
  else if((s_fsm_cur == FSM_SEND_ID) && (s_wr_bit_cnt == (ID_DW+1))) begin
    s_id_done <= 'd1;
  end
  else begin
    s_id_done <= s_id_done;
  end
end

always@(posedge clk)
begin
  if(rst || (s_fsm_cur == FSM_SEND_STOP) || (s_fsm_cur == FSM_RESTART) || (s_fsm_cur == FSM_SEND_DATA)) begin
    s_addr_done <= 'd0;
  end
  else if((s_fsm_cur == FSM_SEND_ADDR) && (s_wr_bit_cnt == ADDR_DW)) begin
    s_addr_done <= 'd1;
  end
  else begin
    s_addr_done <= s_addr_done;
  end
end

generate
  if(WR_SPLIT) begin
    always@(posedge clk)
    begin
      if(rst || (s_fsm_cur == FSM_READ_DATA) || (((s_fsm_cur == FSM_ID_ACK) || (s_fsm_cur == FSM_ADDR_ACK) || (s_fsm_cur == FSM_DATA_ACK)) && s_scl_end && s_slv_ack)) begin
        s_rd_switch <= 'd0;
      end
      else if((s_fsm_cur == FSM_SEND_ID) && s_rd_op) begin
        s_rd_switch <= 'd1;
      end
      else begin
        s_rd_switch <= s_rd_switch;
      end
    end

    assign  s_addr_ack2stop = (s_scl_end && s_addr_done && (s_op_num_reg == 'd0));
  end
  else begin
    always@(posedge clk)
    begin
      if(rst || (s_fsm_cur == FSM_READ_DATA) || (((s_fsm_cur == FSM_ID_ACK) || (s_fsm_cur == FSM_ADDR_ACK) || (s_fsm_cur == FSM_DATA_ACK)) && s_scl_end && s_slv_ack)) begin
        s_rd_switch <= 'd0;
      end
      else if((s_fsm_cur == FSM_SEND_ADDR) && s_rd_op) begin
        s_rd_switch <= 'd1;
      end
      else begin
        s_rd_switch <= s_rd_switch;
      end
    end

    assign  s_addr_ack2stop = (s_scl_end && s_addr_done && ((s_rd_op && s_mode_reg) || ((!s_rd_op) && (s_op_num_reg == 'd0))));
  end
endgenerate

always@(posedge clk)
begin
  if(((s_fsm_cur == FSM_ID_ACK) || (s_fsm_cur == FSM_ADDR_ACK) || (s_fsm_cur == FSM_DATA_ACK)) && (s_clk_cnt == LP_SAMPLE_EDGE)) begin
    s_slv_ack <= s_sda;
  end
  else begin
    s_slv_ack <= s_slv_ack;
  end
end

//[USR_NUM_DW]
always@(posedge clk)
begin
  if(rst || (s_fsm_cur == FSM_SEND_STOP)) begin
    s_wr_cnt <= 'd0;
  end
  else if((s_fsm_cur == FSM_SEND_DATA) && (s_clk_cnt == LP_LAUNCH_EDGE) && (s_wr_bit_cnt == (WR_DATA_DW-1))) begin
    s_wr_cnt <= s_wr_cnt + 'd1;
  end
  else begin
    s_wr_cnt <= s_wr_cnt;
  end
end

always@(posedge clk)
begin
  if(rst || (s_fsm_cur == FSM_SEND_STOP)) begin
    s_rd_cnt <= 'd0;
  end
  else if((s_clk_cnt == LP_SAMPLE_EDGE) && (s_rd_bit_cnt == (RD_DATA_DW-1))) begin
    s_rd_cnt <= s_rd_cnt + 'd1;
  end
  else begin
    s_rd_cnt <= s_rd_cnt;
  end
end

//[1]
//generate
//  if(SIM_EN) begin

//    always@(posedge clk)
//    begin
//      if(rst) begin
//        s_sda_tx <= 'd1;
//      end
//      else if(((s_fsm_cur == IDLE) && i_sof && (i_op_num != 'd0)) || (s_scl_end && (s_fsm_cur == FSM_WAIT_STOP))) begin
//        s_sda_tx <= 'd0;
//      end
//      else if(s_clk_cnt == LP_SAMPLE_EDGE) begin
//        if((s_fsm_cur == FSM_SEND_STOP)) begin
//          s_sda_tx <= 'd1;
//        end
//        else if(s_fsm_cur == FSM_RESTART) begin
//          s_sda_tx <= 'd0;
//        end
//        else begin
//          s_sda_tx <= s_sda_tx;
//        end
//      end
//      else if(s_clk_cnt == LP_LAUNCH_EDGE) begin
//        if((s_fsm_cur == FSM_SEND_STOP) || (s_fsm_cur == FSM_MST_ACK)) begin
//          s_sda_tx <= 'd0;
//        end
//        else if(s_fsm_cur == FSM_RESTART) begin
//          s_sda_tx <= 'd1;
//        end
//        else begin
//          case(s_fsm_cur)
//            FSM_SEND_ID : begin
//              s_sda_tx <= s_id_tx_reg[ID_DW];
//            end
          
//            FSM_SEND_ADDR : begin
//              s_sda_tx <= s_addr_reg[ADDR_DW-1];
//            end
          
//            FSM_SEND_DATA : begin
//              s_sda_tx <= s_wr_dat_reg[WR_DATA_DW-1];
//            end
          
//            default : begin
//              s_sda_tx <= s_sda_tx;
//            end
//          endcase
//        end
//      end
//      else begin
//        s_sda_tx <= s_sda_tx;
//      end
//    end

//    always@(posedge clk)
//    begin
//      if(rst || ((s_fsm_cur == FSM_SEND_STOP) && s_scl_end) || ()) begin
//        s_oe <= 'd0;
//      end
//      else if(((s_fsm_cur == IDLE) && i_sof && (i_op_num != 'd0)) || ((s_fsm_cur == FSM_WAIT_STOP) && s_scl_end))
//      begin
//        s_oe <= 'd1;
//      end
//      else begin
//        s_oe <= s_oe;
//      end
//    end

//  end
//  else begin

    always@(posedge clk)
    begin
      if(rst) begin
        s_oe <= 'd0;
      end
      else if(((s_fsm_cur == IDLE) && (i_sof && ((i_op_num != 'd0) || (!i_command)))) || ((s_wait_cnt == (STOP_INTERVAL-1)) && (s_fsm_cur == FSM_WAIT_STOP) && s_rd_switch))  begin
        s_oe <= 'd1;
      end
      else if(s_clk_cnt == LP_SAMPLE_EDGE) begin
        if(s_fsm_cur == FSM_SEND_STOP) begin
          s_oe <= 'd0;
        end
        else if(s_fsm_cur == FSM_RESTART) begin
          s_oe <= 'd1;
        end
        else begin
          s_oe <= s_oe;
        end
      end
      else if(s_clk_cnt == LP_LAUNCH_EDGE) begin
        if((s_fsm_cur == FSM_ID_ACK) || (s_fsm_cur == FSM_ADDR_ACK) || (s_fsm_cur == FSM_DATA_ACK) || (s_fsm_cur == FSM_READ_DATA)) begin
          s_oe <= 'd0;
        end
        else if((s_fsm_cur == FSM_SEND_STOP) || (s_fsm_cur == FSM_MST_ACK)) begin
          s_oe <= 'd1;
        end
        else begin
          case(s_fsm_cur)
            FSM_SEND_ID : begin
              s_oe <= ~s_id_tx_reg[ID_DW];
            end
          
            FSM_SEND_ADDR : begin
              s_oe <= ~s_addr_reg[ADDR_DW-1];
            end
          
            FSM_SEND_DATA : begin
              s_oe <= ~s_wr_dat_reg[WR_DATA_DW-1];
            end
          
            default : begin
              s_oe <= s_oe;
            end
          endcase
        end
      end
      else begin
        s_oe <= s_oe;
      end
    end

//  end
//endgenerate

always@(posedge clk)
begin
  if(rst || (s_clk_cnt == LP_CLK_POSEDGE)) begin
    scl <= 'd1;
  end
  else if((s_fsm_cur == FSM_START) || ((s_fsm_cur != FSM_SEND_STOP) && (s_clk_cnt == LP_CLK_NEGEDGE))) begin
    scl <= 'd0;
  end
  else begin
    scl <= scl;
  end
end

always@(posedge clk)
begin
  if(i_sof && (i_op_num != 'd0) && (!i_command)) begin
    s_wr_sof <= 'd1;
  end
  else begin
    s_wr_sof <= 'd0;
  end
end

generate
  if(LP_LAUNCH_EDGE) begin
//    always@(posedge clk)
//    begin
//      if(rst || ((s_fsm_cur == FSM_SEND_DATA) && (s_clk_cnt == LP_LAUNCH_EDGE-1) && (s_wr_bit_cnt == WR_DATA_DW-1))) begin
//        o_wr_rdy <= 'd1;
//      end
//      else if(o_wr_rdy && i_wr_vld) begin
//        o_wr_rdy <= 'd0;
//      end
//      else begin
//        o_wr_rdy <= o_wr_rdy;
//      end
//    end
    always@(posedge clk)
    begin
      if(rst || (o_wr_rdy && i_wr_vld)) begin
        o_wr_rdy <= 'd0;
      end
      else if(((s_fsm_cur == FSM_SEND_DATA) && (s_clk_cnt == LP_LAUNCH_EDGE-1) && (s_wr_bit_cnt == WR_DATA_DW-1) && (s_wr_cnt < (s_op_num_reg-'d1))) || s_wr_sof) begin
        o_wr_rdy <= 'd1;
      end
      else begin
        o_wr_rdy <= o_wr_rdy;
      end
    end
  end
  else begin
//    always@(posedge clk)
//    begin
//      if(rst || ((s_fsm_cur == FSM_SEND_DATA) && s_scl_end && (s_wr_bit_cnt == WR_DATA_DW-1))) begin
//        o_wr_rdy <= 'd1;
//      end
//      else if(o_wr_rdy && i_wr_vld) begin
//        o_wr_rdy <= 'd0;
//      end
//      else begin
//        o_wr_rdy <= o_wr_rdy;
//      end
//    end
    always@(posedge clk)
    begin
      if(rst || (o_wr_rdy && i_wr_vld)) begin
        o_wr_rdy <= 'd1;
      end
      else if(((s_fsm_cur == FSM_SEND_DATA) && s_scl_end && (s_wr_bit_cnt == WR_DATA_DW-1) && (s_wr_cnt < (s_op_num_reg-'d1))) || s_wr_sof) begin
        o_wr_rdy <= 'd0;
      end
      else begin
        o_wr_rdy <= o_wr_rdy;
      end
    end
  end
endgenerate

//always@(posedge clk)
//begin
//  sda_reg1 <= s_sda;
//  sda_reg2 <= sda_reg1;

//  sda_sample_edge_d1 <= ((s_fsm_cur == FSM_READ_DATA) && (s_clk_cnt == LP_SAMPLE_EDGE));
//  sda_sample_edge_d2 <= sda_sample_edge_d1;
//end

always@(posedge clk)
begin
  if(rst) begin
    o_rd_vld <= 'd0;
  end
  else if((s_fsm_cur == FSM_READ_DATA) && (s_clk_cnt == LP_SAMPLE_EDGE) && (s_rd_bit_cnt == RD_DATA_DW-1)) begin
    o_rd_vld <= 'd1;
  end
  else begin
    o_rd_vld <= 'd0;
  end
end

//[RD_DATA_DW]
always@(posedge clk)
begin
  if((s_fsm_cur == FSM_READ_DATA) && (s_clk_cnt == LP_SAMPLE_EDGE)) begin
    o_rd_data <= {o_rd_data[RD_DATA_DW-2:0], s_sda};
  end
  else begin
    o_rd_data <= o_rd_data;
  end
end

//[1]
always@(posedge clk)
begin
  if(s_clk_cnt == LP_CLK_POSEDGE+1) begin
    s_sda_check_hold <= s_sda;
  end
  else begin
    s_sda_check_hold <= s_sda_check_hold;
  end
end

always@(posedge clk)
begin
  if(rst || i_sof) begin
    o_sda_hold_err <= 'd0;
  end
  else if((s_clk_cnt > LP_CLK_POSEDGE+1) && (s_clk_cnt <= LP_CLK_NEGEDGE)) begin
    if(s_sda_check_hold != s_sda) begin
      o_sda_hold_err <= 'd1;
    end
    else begin
      o_sda_hold_err <= o_sda_hold_err;
    end
  end
  else begin
    o_sda_hold_err <= o_sda_hold_err;
  end
end

always@(posedge clk)
begin
  o_eof <= rst ? 'd0 : ((s_fsm_cur == FSM_WAIT_STOP) && (s_wait_cnt == (STOP_INTERVAL-1)) && (!s_rd_switch));
  o_iic_busy <= (rst || o_eof) ? 'd0 : (i_sof && ((i_op_num != 'd0) || (!i_command))) ? 'd1 : o_iic_busy;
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
