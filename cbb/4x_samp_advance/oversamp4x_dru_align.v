//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/01/17 22:05
//File Name:    oversamp4x_dru_align.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition: Only supports when P_SYNC_DW is an integer multiple of P_DATAWIDTH, and P_SYNC_DW >= P_DATAWIDTH
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module oversamp4x_dru_align
#(
  parameter          P_SYNC_DW   = 10, 
  parameter          P_DATAWIDTH = 10 
)
(
  input                                            clkdiv                   , 
  input                                            clkdiv_rst               , 
  input                                            i_unlock                 , 
  input                [P_SYNC_DW   -1:0]          i_sync_code              , 
  input                                            i_rx_dat_vld             , 
  input                [4             :0]          i_rx_dat                 , 
  output reg                                       o_align_lock        = 'd0, 
  output reg                                       o_deserialz_out_vld = 'd0, 
  output reg           [P_DATAWIDTH -1:0]          o_deserialz_out     = 'd0 
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam  real    LP_SYNC_EXPAND_NUM   = P_SYNC_DW+4                       ; 
localparam  real    LP_SYNC_SLICE_NUM_RE = $ceil(LP_SYNC_EXPAND_NUM/5)       ; 
localparam  integer LP_SYNC_SLICE_NUM    = LP_SYNC_SLICE_NUM_RE              ; 
localparam          LP_SYNC_REG_DW       = LP_SYNC_SLICE_NUM*5               ; 

localparam  real    LP_RX_EXPAND_NUM     = P_DATAWIDTH+4                     ; 
localparam  real    LP_RX_SLICE_NUM_RE   = $ceil(LP_RX_EXPAND_NUM/5)         ; 
localparam  integer LP_RX_SLICE_NUM      = LP_RX_SLICE_NUM_RE                ; 
localparam          LP_RX_REG_DW         = LP_RX_SLICE_NUM*5                 ; 
localparam          LP_RX_REG_NUM_DW     = $clog2(LP_RX_REG_DW+1)            ; 

localparam          LP_RX_DLY_NUM        = LP_SYNC_SLICE_NUM+1               ; 
localparam          LP_POS1_NUM          = 5                                 ; 
localparam          LP_POS2_NUM          = 4                                 ; 
localparam          LP_POS3_NUM          = 3                                 ; 
localparam          LP_POS4_NUM          = 2                                 ; 
localparam          LP_POS5_NUM          = 1                                 ; 
localparam          LP_AVAI_NUM          = (LP_RX_SLICE_NUM-1)*5             ; 

localparam  real    LP_DATAWID_RE        = P_DATAWIDTH                       ; 
localparam  real    LP_DATAWID_SLICE_RE  = $floor(LP_DATAWID_RE/5)           ; 
localparam  integer LP_DATAWID_SLICE_NUM = LP_DATAWID_SLICE_RE               ; 
localparam          LP_DATAWID_MOD5      = P_DATAWIDTH-LP_DATAWID_SLICE_NUM*5; 
localparam LP_POS0_NXT = (LP_DATAWID_MOD5 == 0) ? 0 :
                         (LP_DATAWID_MOD5 == 1) ? 1 :
                         (LP_DATAWID_MOD5 == 2) ? 2 :
                         (LP_DATAWID_MOD5 == 3) ? 3 :
                         (LP_DATAWID_MOD5 == 4) ? 4 : 0;

localparam LP_POS1_NXT = (LP_DATAWID_MOD5 == 0) ? 1 :
                         (LP_DATAWID_MOD5 == 1) ? 2 :
                         (LP_DATAWID_MOD5 == 2) ? 3 :
                         (LP_DATAWID_MOD5 == 3) ? 4 :
                         (LP_DATAWID_MOD5 == 4) ? 0 : 0;

localparam LP_POS2_NXT = (LP_DATAWID_MOD5 == 0) ? 2 :
                         (LP_DATAWID_MOD5 == 1) ? 3 :
                         (LP_DATAWID_MOD5 == 2) ? 4 :
                         (LP_DATAWID_MOD5 == 3) ? 0 :
                         (LP_DATAWID_MOD5 == 4) ? 1 : 0;

localparam LP_POS3_NXT = (LP_DATAWID_MOD5 == 0) ? 3 :
                         (LP_DATAWID_MOD5 == 1) ? 4 :
                         (LP_DATAWID_MOD5 == 2) ? 0 :
                         (LP_DATAWID_MOD5 == 3) ? 1 :
                         (LP_DATAWID_MOD5 == 4) ? 2 : 0;

localparam LP_POS4_NXT = (LP_DATAWID_MOD5 == 0) ? 4 :
                         (LP_DATAWID_MOD5 == 1) ? 0 :
                         (LP_DATAWID_MOD5 == 2) ? 1 :
                         (LP_DATAWID_MOD5 == 3) ? 2 :
                         (LP_DATAWID_MOD5 == 4) ? 3 : 0;

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                            s_unlock_d1     = 'd0 ; 
reg           [LP_SYNC_REG_DW   -1:0]          s_sync_rx_reg   = 'd0 ; 
reg                                            s_match_pos1    = 'd0 ; 
reg                                            s_match_pos2    = 'd0 ; 
reg                                            s_match_pos3    = 'd0 ; 
reg                                            s_match_pos4    = 'd0 ; 
reg                                            s_match_pos5    = 'd0 ; 
reg                                            s_rx_vld_dly    = 'd0 ; 
reg                                            s_rx_vld_dly_d1 = 'd0 ; 
reg           [5*LP_RX_DLY_NUM  -1:0]          s_rx_dat_reg    = 'd0 ; 
reg           [LP_RX_REG_DW     -1:0]          s_rx_shift_reg  = 'd0 ; 
reg                                            s_align_lock_d1 = 'd0 ; 
reg                                            s_lock_pass_n   = 'd0 ; 
reg           [LP_RX_REG_NUM_DW -1:0]          s_rx_cnt        = 'd0 ; 
reg           [2                  :0]          s_start_point   = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire          [P_SYNC_DW -1:0]          s_sync_code1      ; 
wire          [P_SYNC_DW -1:0]          s_sync_code2      ; 
wire          [P_SYNC_DW -1:0]          s_sync_code3      ; 
wire          [P_SYNC_DW -1:0]          s_sync_code4      ; 
wire          [P_SYNC_DW -1:0]          s_sync_code5      ; 
wire                                    s_rx_vld_dly_pos  ; 
wire          [4           :0]          s_rx_dat_dly      ; 
wire                                    s_align_lock_pos  ; 
wire                                    s_cnt_init        ; 
wire                                    s_match_posn      ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
//[1]
always@(posedge clkdiv)
begin
  s_unlock_d1 <= i_unlock;
end

//[LP_SYNC_REG_DW]
always@(posedge clkdiv)
begin
  if(clkdiv_rst || (i_unlock && (!s_unlock_d1)))
  begin
    s_sync_rx_reg <= 'd0;
  end
  else if(i_rx_dat_vld)
  begin
    s_sync_rx_reg <= {s_sync_rx_reg[LP_SYNC_REG_DW-6:0], i_rx_dat};
  end
  else
  begin
    s_sync_rx_reg <= s_sync_rx_reg;
  end
end

//[P_SYNC_DW]
assign  s_sync_code1 = s_sync_rx_reg[LP_SYNC_REG_DW-1 -: P_SYNC_DW];
assign  s_sync_code2 = s_sync_rx_reg[LP_SYNC_REG_DW-2 -: P_SYNC_DW];
assign  s_sync_code3 = s_sync_rx_reg[LP_SYNC_REG_DW-3 -: P_SYNC_DW];
assign  s_sync_code4 = s_sync_rx_reg[LP_SYNC_REG_DW-4 -: P_SYNC_DW];
assign  s_sync_code5 = s_sync_rx_reg[LP_SYNC_REG_DW-5 -: P_SYNC_DW];

//[1]
always@(posedge clkdiv)
begin
  s_match_pos1 <= (clkdiv_rst || (i_unlock && (!s_unlock_d1))) ? 'd0 : ((s_sync_code1 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos1;
  s_match_pos2 <= (clkdiv_rst || (i_unlock && (!s_unlock_d1))) ? 'd0 : ((s_sync_code2 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos2;
  s_match_pos3 <= (clkdiv_rst || (i_unlock && (!s_unlock_d1))) ? 'd0 : ((s_sync_code3 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos3;
  s_match_pos4 <= (clkdiv_rst || (i_unlock && (!s_unlock_d1))) ? 'd0 : ((s_sync_code4 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos4;
  s_match_pos5 <= (clkdiv_rst || (i_unlock && (!s_unlock_d1))) ? 'd0 : ((s_sync_code5 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos5;
end

assign  s_match_posn = s_match_pos1 | s_match_pos2 | s_match_pos3 | s_match_pos4 | s_match_pos5;

//[1]
//s_rx_dat_dly的有效信号只能是i_rx_dat_vld延迟后的一拍
always@(posedge clkdiv)
begin
  s_rx_vld_dly    <= clkdiv_rst ? 'd0 : i_rx_dat_vld;
  s_rx_vld_dly_d1 <= clkdiv_rst ? 'd0 : s_rx_vld_dly;
end

assign  s_rx_vld_dly_pos = (s_rx_vld_dly & (~s_rx_vld_dly_d1));

//[5*LP_RX_DLY_NUM]
always@(posedge clkdiv)
begin
  if(i_rx_dat_vld)
  begin
    s_rx_dat_reg <= {s_rx_dat_reg[0 +: 5*(LP_RX_DLY_NUM-1)] ,i_rx_dat};
  end
  else 
  begin
    s_rx_dat_reg <= s_rx_dat_reg;
  end
end

//[5]
assign  s_rx_dat_dly = s_rx_dat_reg[5*LP_RX_DLY_NUM-1 -: 5];

//[LP_RX_REG_DW]
always@(posedge clkdiv)
begin
  if(s_rx_vld_dly)
  begin
    s_rx_shift_reg <= {s_rx_shift_reg[LP_RX_REG_DW-6:0], s_rx_dat_dly};
  end
  else
  begin
    s_rx_shift_reg <= s_rx_shift_reg;
  end
end

//[1]
//always@(posedge clkdiv)
//begin
//  if(clkdiv_rst || (i_unlock && (!s_unlock_d1)))
//  begin
//    o_align_lock <= 'd0;
//  end
//  else if(s_rx_vld_dly && ((s_sync_code1 == i_sync_code) || (s_sync_code2 == i_sync_code) || (s_sync_code3 == i_sync_code) || (s_sync_code4 == i_sync_code) || (s_sync_code5 == i_sync_code)))
//  begin
//    o_align_lock <= 'd1;
//  end
//  else
//  begin
//    o_align_lock <= o_align_lock;
//  end
//end
always@(posedge clkdiv)
begin
  if(clkdiv_rst || (i_unlock && (!s_unlock_d1)))
  begin
    o_align_lock <= 'd0;
  end
  else
  begin
    o_align_lock <= s_match_posn;
  end
end

//always@(posedge clkdiv)
//begin
//  s_align_lock_d1 <= o_align_lock;
//end

assign  s_align_lock_pos = (s_match_posn & (~o_align_lock));

always@(posedge clkdiv)
begin
  s_lock_pass_n <= (clkdiv_rst || (i_unlock && (!s_unlock_d1))) ? 'd0 : s_cnt_init ? 'd1 : s_lock_pass_n;
end

assign  s_cnt_init = ((s_rx_vld_dly & s_align_lock_pos) | (o_align_lock & s_rx_vld_dly_pos)) & (~s_lock_pass_n);

//[LP_RX_REG_NUM_DW]
//需实时和当前s_rx_shift_reg比特量对齐
always@(posedge clkdiv)
begin
  if(clkdiv_rst || (i_unlock && (!s_unlock_d1)))
  begin
    s_rx_cnt <= 'd0;
  end
  else if(s_cnt_init)
  begin
    if(s_match_pos1)
    begin
      s_rx_cnt <= LP_POS1_NUM;
    end
    else if(s_match_pos2)
    begin
      s_rx_cnt <= LP_POS2_NUM;
    end
    else if(s_match_pos3)
    begin
      s_rx_cnt <= LP_POS3_NUM;
    end
    else if(s_match_pos4)
    begin
      s_rx_cnt <= LP_POS4_NUM;
    end
    else if(s_match_pos5)
    begin
      s_rx_cnt <= LP_POS5_NUM;
    end
    else
    begin
      s_rx_cnt <= s_rx_cnt;
    end
  end
  //s_rx_vld_dly=0时s_rx_cnt不计数
  else if(o_align_lock && s_rx_vld_dly && (s_rx_cnt > LP_AVAI_NUM))
  begin
    s_rx_cnt <= s_rx_cnt - P_DATAWIDTH + 5;
  end
  else if(o_align_lock && s_rx_vld_dly)
  begin
    s_rx_cnt <= s_rx_cnt + 'd5;
  end
  else
  begin
    s_rx_cnt <= s_rx_cnt;
  end
end

//[3]
always@(posedge clkdiv)
begin
  if(s_cnt_init)
  begin
    if(s_match_pos1)
    begin
      s_start_point <= 'd0;
    end
    else if(s_match_pos2)
    begin
      s_start_point <= 'd1;
    end
    else if(s_match_pos3)
    begin
      s_start_point <= 'd2;
    end
    else if(s_match_pos4)
    begin
      s_start_point <= 'd3;
    end
    else if(s_match_pos5)
    begin
      s_start_point <= 'd4;
    end
    else
    begin
      s_start_point <= s_start_point;
    end
  end
  else if(o_align_lock && s_rx_vld_dly && (s_rx_cnt > LP_AVAI_NUM))
  begin
    case(s_start_point)

      'd0 :
      begin
        s_start_point <= LP_POS0_NXT;
      end
      'd1 :
      begin
        s_start_point <= LP_POS1_NXT;
      end
      'd2 :
      begin
        s_start_point <= LP_POS2_NXT;
      end
      'd3 :
      begin
        s_start_point <= LP_POS3_NXT;
      end
      'd4 :
      begin
        s_start_point <= LP_POS4_NXT;
      end

      default : 
      begin
        s_start_point <= 'd0;
      end
    endcase
  end
  else begin
    s_start_point <= s_start_point;
  end
end

//[P_DATAWIDTH]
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

    'd4:
    begin
      o_deserialz_out <= s_rx_shift_reg[LP_RX_REG_DW-5 -: P_DATAWIDTH];
    end

    default : 
    begin
      o_deserialz_out <= 'd0;
    end
  endcase
end

//[1]
always@(posedge clkdiv)
begin
  o_deserialz_out_vld <= clkdiv_rst ? 'd0 : (o_align_lock && s_rx_vld_dly && (s_rx_cnt > LP_AVAI_NUM));
end

endmodule
