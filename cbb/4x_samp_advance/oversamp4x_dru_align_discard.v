//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/01/17 22:05
//File Name:    oversamp4x_dru_align.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module oversamp4x_dru_align_discard
#(
  parameter          P_SYNC_DW   = 32, 
  parameter          P_DATAWIDTH = 10 
)
(
  input                                            clkdiv                , 
  input                                            i_unlock              , 
  input                [P_SYNC_DW   -1:0]          i_sync_code           , 
  input                                            i_rx_dat_vld          , 
  input                [3             :0]          i_rx_dat              , 
  output reg                                       o_align_lock          , 
  output reg                                       o_deserialz_out_vld   , 
  output reg           [P_DATAWIDTH -1:0]          o_deserialz_out        
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_SYNC_SLICE_NUM  = $ceil((P_SYNC_DW+3)/4)     ; 
localparam          LP_SYNC_REG_DW     = LP_SYNC_SLICE_NUM*4        ; 
localparam          LP_SYNC_RESI       = LP_SYNC_REG_DW-P_SYNC_DW   ; //[0,3]

localparam          LP_SYNC_FET_MAX_DW = (LP_SYNC_RESI+3+8)         ; //2 rx_dat,3 mod4
localparam          LP_SYNC_FET_NUM    = $ceil(LP_SYNC_FET_MAX_DW/4); //3 or 4
localparam          LP_SYNC_FET_REG_DW = LP_SYNC_FET_NUM*4          ; 

localparam          LP_RX_SLICE_NUM    = $ceil((P_DATAWIDTH+3)/4)   ; 
localparam          LP_RX_SLICE_REG_DW = LP_RX_SLICE_NUM*4          ; 
localparam          LP_RX_REG_DW       = (LP_RX_SLICE_REG_DW >= LP_SYNC_FET_REG_DW) ? LP_RX_SLICE_REG_DW : LP_SYNC_FET_REG_DW; 
localparam          LP_RX_RESI         = LP_RX_REG_DW-P_DATAWIDTH   ; 
localparam          LP_RX_REG_NUM_DW   = $clog2(LP_RX_REG_DW+1)     ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                            s_unlock_d1     = 'd0 ; 
reg                                            s_rx_dat_vld_d1 = 'd0 ; 
reg           [LP_SYNC_REG_DW   -1:0]          s_sync_rx_reg   = 'd0 ; 
reg                                            s_match_pos1    = 'd0 ; 
reg                                            s_match_pos2    = 'd0 ; 
reg                                            s_match_pos3    = 'd0 ; 
reg                                            s_match_pos4    = 'd0 ; 
reg                                            s_align_lock_d1 = 'd0 ; 
reg                                            s_lock_pos_d1   = 'd0 ; 
reg                                            s_vld_pos_d1    = 'd0 ; 
reg           [LP_RX_REG_DW     -1:0]          s_rx_shift_reg  = 'd0 ; 
reg           [LP_RX_REG_NUM_DW -1:0]          s_rx_cnt        = 'd0 ; 
reg           [1                  :0]          s_start_point   = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire          [LP_SYNC_REG_DW -1:0]          s_sync_code1 ; 
wire          [LP_SYNC_REG_DW -1:0]          s_sync_code2 ; 
wire          [LP_SYNC_REG_DW -1:0]          s_sync_code3 ; 
wire          [LP_SYNC_REG_DW -1:0]          s_sync_code4 ; 
wire                                         s_lock_pos   ; 
wire                                         s_vld_pos    ; 
wire                                         s_pos_limit  ; 
wire                                         s_dout_vld   ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
//[1]
always@(posedge clkdiv)
begin
  s_unlock_d1     <= i_unlock;
  s_rx_dat_vld_d1 <= i_rx_dat_vld;
end

//[LP_SYNC_REG_DW]
always@(posedge clkdiv)
begin
  if(i_rx_dat_vld)
  begin
    s_sync_rx_reg <= {s_sync_rx_reg[LP_SYNC_REG_DW-5:0], i_rx_dat};
  end
  else
  begin
    s_sync_rx_reg <= s_sync_rx_reg;
  end
end

//[LP_SYNC_REG_DW]
assign  s_sync_code1 = s_sync_rx_reg[LP_SYNC_REG_DW-1 -: P_SYNC_DW];
assign  s_sync_code2 = s_sync_rx_reg[LP_SYNC_REG_DW-2 -: P_SYNC_DW];
assign  s_sync_code3 = s_sync_rx_reg[LP_SYNC_REG_DW-3 -: P_SYNC_DW];
assign  s_sync_code4 = s_sync_rx_reg[LP_SYNC_REG_DW-4 -: P_SYNC_DW];

//[1]
always@(posedge clkdiv)
begin
  s_match_pos1 <= (i_unlock && (!s_unlock_d1)) ? 'd0 : (s_sync_code1 == i_sync_code) ? 'd1 : s_match_pos1;
  s_match_pos2 <= (i_unlock && (!s_unlock_d1)) ? 'd0 : (s_sync_code2 == i_sync_code) ? 'd1 : s_match_pos2;
  s_match_pos3 <= (i_unlock && (!s_unlock_d1)) ? 'd0 : (s_sync_code3 == i_sync_code) ? 'd1 : s_match_pos3;
  s_match_pos4 <= (i_unlock && (!s_unlock_d1)) ? 'd0 : (s_sync_code4 == i_sync_code) ? 'd1 : s_match_pos4;
end

always@(posedge clkdiv)
begin
  if(i_unlock && (!s_unlock_d1))
  begin
    o_align_lock <= 'd0;
  end
  else if(s_rx_dat_vld_d1 && ((s_sync_code1 == i_sync_code) || (s_sync_code2 == i_sync_code) || (s_sync_code3 == i_sync_code) || (s_sync_code4 == i_sync_code)))
  begin
    o_align_lock <= 'd1;
  end
  else
  begin
    o_align_lock <= o_align_lock;
  end
end

always@(posedge clkdiv)
begin
  s_align_lock_d1 <= o_align_lock;
end

assign  s_lock_pos = (o_align_lock && (!s_align_lock_d1));

always@(posedge clkdiv)
begin
  s_lock_pos_d1 <= s_lock_pos;
end

//after sync 1 clk,i_rx_dat_vld=0
assign  s_vld_pos = (i_rx_dat_vld && (!s_rx_dat_vld_d1));

//after sync i_rx_dat_vld=0 immedetly
always@(posedge clkdiv)
begin
  s_vld_pos_d1 <= s_vld_pos;
end

//[LP_RX_REG_DW]
always@(posedge clkdiv)
begin
  //可能此时恰好rx低电平
  if(s_lock_pos || (s_lock_pos_d1 && (s_vld_pos_d1 || s_vld_pos)))
  begin
//    if((!o_align_lock) && (s_sync_code1 == i_sync_code))
    if(s_match_pos1)
    begin
      s_rx_shift_reg <= {{(LP_RX_REG_DW-LP_SYNC_RESI-11){1'b0}}, s_sync_rx_reg[0 +: (LP_SYNC_RESI+7)], i_rx_dat};
    end
    else if(s_match_pos2)
    begin
      s_rx_shift_reg <= {{(LP_RX_REG_DW-LP_SYNC_RESI-10){1'b0}}, s_sync_rx_reg[0 +: (LP_SYNC_RESI+6)], i_rx_dat};
    end
    else if(s_match_pos3)
    begin
      s_rx_shift_reg <= {{(LP_RX_REG_DW-LP_SYNC_RESI-9){1'b0}}, s_sync_rx_reg[0 +: (LP_SYNC_RESI+5)], i_rx_dat};
    end
    else if(s_match_pos4)
    begin
      s_rx_shift_reg <= {{(LP_RX_REG_DW-LP_SYNC_RESI-8){1'b0}}, s_sync_rx_reg[0 +: (LP_SYNC_RESI+4)], i_rx_dat};
    end
  end
  else if(i_rx_dat_vld)
  begin
    s_rx_shift_reg <= {s_rx_shift_reg[LP_RX_REG_DW-5:0], i_rx_dat};
  end
  begin
    s_rx_shift_reg <= s_rx_shift_reg;
  end
end

//[LP_RX_REG_NUM_DW]
//需实时和s_rx_shift_reg对齐
always@(posedge clkdiv)
begin
  if(s_lock_pos || (s_lock_pos_d1 && (s_vld_pos_d1 || s_vld_pos)))
  begin
    if(s_match_pos1)
    begin
      s_rx_cnt <= LP_SYNC_FET_MAX_DW;
    end
    else if(s_match_pos2)
    begin
      s_rx_cnt <= (LP_SYNC_FET_MAX_DW-1);
    end
    else if(s_match_pos3)
    begin
      s_rx_cnt <= (LP_SYNC_FET_MAX_DW-2);
    end
    else if(s_match_pos4)
    begin
      s_rx_cnt <= (LP_SYNC_FET_MAX_DW-3);
    end
  end
  //i_rx_dat_vld=0时s_rx_cnt不计数
  else if(o_align_lock && i_rx_dat_vld && (s_rx_cnt > (LP_RX_REG_DW-4)))
  begin
    s_rx_cnt <= s_rx_cnt - P_DATAWIDTH + 4;
  end
  else if(o_align_lock && i_rx_dat_vld)
  begin
    s_rx_cnt <= s_rx_cnt + 'd4;
  end
  else
  begin
    s_rx_cnt <= s_rx_cnt;
  end
end

//[1]
//限制i_rx_dat_vld=0在极限情况出现
assign  s_pos_limit = s_lock_pos_d1 & (~s_vld_pos) & (~s_vld_pos_d1);

//必须同时满足数量够且外部vld=1才可以取数
//s_dout_vld本质上只对齐s_rx_cnt，但由于s_rx_cnt需要i_rx_dat_vld=1
//从而s_dout_vld对i_rx_dat_vld有了要求
assign  s_dout_vld = (s_pos_limit && s_align_lock_d1 && i_rx_dat_vld && (s_rx_cnt > (LP_RX_REG_DW-4)));

//[2]
always@(posedge clkdiv)
begin
  if(s_lock_pos)
  begin
    if(s_match_pos1)
    begin
      s_start_point <= (LP_SYNC_RESI+3);
    end
    else if(s_match_pos2)
    begin
      s_start_point <= (LP_SYNC_RESI+2);
    end
    else if(s_match_pos3)
    begin
      s_start_point <= (LP_SYNC_RESI+1);
    end
    else if(s_match_pos4)
    begin
      s_start_point <= LP_SYNC_RESI;
    end
  end
  else if(s_dout_vld)
  begin
    s_start_point <= s_start_point + P_DATAWIDTH;
  end
  else begin
    s_start_point <= s_start_point;
  end
end

always@(posedge clkdiv)
begin
  case(s_start_point)
    'd0:
    begin
      o_deserialz_out <= s_rx_shift_reg[LP_RX_REG_DW-1 -: P_DATAWIDTH];
    end

    'd1:
    begin
      o_deserialz_out <= s_rx_shift_reg[LP_RX_REG_DW-2 -: P_DATAWIDTH];
    end

    'd2:
    begin
      o_deserialz_out <= s_rx_shift_reg[LP_RX_REG_DW-3 -: P_DATAWIDTH];
    end

    'd3:
    begin
      o_deserialz_out <= s_rx_shift_reg[LP_RX_REG_DW-4 -: P_DATAWIDTH];
    end

    default : 
    begin
      o_deserialz_out <= 'd0;
    end
  endcase
end

always@(posedge clkdiv)
begin
  o_deserialz_out_vld <= s_dout_vld;
end

endmodule
