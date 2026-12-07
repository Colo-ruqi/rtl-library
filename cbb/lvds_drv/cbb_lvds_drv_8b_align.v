//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/01/17 22:05
//File Name:    oversamp4x_dru_align.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition: 196LUT,116FF
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
//`define DRV_ALIGN_DBG
module cbb_lvds_drv_8b_align
#(
  parameter          P_SYNC_DW   = 32, 
  parameter          P_DATAWIDTH = 10 
)
(
  input                                            clkdiv           , 
  input                                            clkdiv_rst       , 
  input                                            i_unlock         , 
  input                [P_SYNC_DW   -1:0]          i_sync_code      , 
  input                                            i_rx_dat_vld     , 
  input                [7             :0]          i_rx_dat         , 
  output reg                                       o_align_lock     , 
  output reg                                       o_deserial_vld   , 
  output reg           [P_DATAWIDTH -1:0]          o_deserial        
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam  real    LP_SYNC_EXPAND_NUM   = P_SYNC_DW+7                       ; 
localparam  real    LP_SYNC_SLICE_NUM_RE = $ceil(LP_SYNC_EXPAND_NUM/8)       ; 
localparam  integer LP_SYNC_SLICE_NUM    = LP_SYNC_SLICE_NUM_RE              ; 
localparam          LP_SYNC_REG_DW       = LP_SYNC_SLICE_NUM*8               ;

localparam  real    LP_RX_EXPAND_NUM     = P_DATAWIDTH+7                     ; 
localparam  real    LP_RX_SLICE_NUM_RE   = $ceil(LP_RX_EXPAND_NUM/8)         ; 
localparam  integer LP_RX_SLICE_NUM      = LP_RX_SLICE_NUM_RE                ; 
localparam          LP_RX_REG_DW         = LP_RX_SLICE_NUM*8                 ; 
localparam          LP_RX_REG_NUM_DW     = $clog2(LP_RX_REG_DW+1)            ; 

localparam          LP_SYNC_DLY          = LP_SYNC_SLICE_NUM+1               ; 
localparam          LP_POS1_NUM          = 8                                 ; 
localparam          LP_POS2_NUM          = 7                                 ; 
localparam          LP_POS3_NUM          = 6                                 ; 
localparam          LP_POS4_NUM          = 5                                 ; 
localparam          LP_POS5_NUM          = 4                                 ; 
localparam          LP_POS6_NUM          = 3                                 ; 
localparam          LP_POS7_NUM          = 2                                 ; 
localparam          LP_POS8_NUM          = 1                                 ; 
localparam          LP_AVAI_NUM          = (LP_RX_SLICE_NUM-1)*8             ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif reg           [LP_SYNC_REG_DW   -1:0]          s_sync_rx_reg  = 'd0 ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif reg                                            s_match_pos1   = 'd0 ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif reg                                            s_match_pos2   = 'd0 ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif reg                                            s_match_pos3   = 'd0 ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif reg                                            s_match_pos4   = 'd0 ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif reg                                            s_match_pos5   = 'd0 ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif reg                                            s_match_pos6   = 'd0 ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif reg                                            s_match_pos7   = 'd0 ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif reg                                            s_match_pos8   = 'd0 ; 
reg           [8*LP_SYNC_DLY    -1:0]          s_dat_dly_reg  = 'd0 ; 
reg           [LP_RX_REG_DW     -1:0]          s_rx_shift_reg = 'd0 ; 
reg           [LP_RX_REG_NUM_DW -1:0]          s_rx_cnt       = 'd0 ; 
reg           [2                  :0]          s_start_point  = 'd0 ; 
 
//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif wire          [P_SYNC_DW -1:0]          s_sync_code1    ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif wire          [P_SYNC_DW -1:0]          s_sync_code2    ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif wire          [P_SYNC_DW -1:0]          s_sync_code3    ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif wire          [P_SYNC_DW -1:0]          s_sync_code4    ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif wire          [P_SYNC_DW -1:0]          s_sync_code5    ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif wire          [P_SYNC_DW -1:0]          s_sync_code6    ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif wire          [P_SYNC_DW -1:0]          s_sync_code7    ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif wire          [P_SYNC_DW -1:0]          s_sync_code8    ; 
wire                                    s_match_posn    ; 
`ifdef DRV_ALIGN_DBG (* MARK_DEBUG="true" *) `endif wire                                    s_match_posedge ; 
wire          [7           :0]          s_dat_dly       ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//[LP_SYNC_REG_DW]
always@(posedge clkdiv)
begin
  if(clkdiv_rst)
  begin
    s_sync_rx_reg <= 'd0;
  end
  else if(!i_rx_dat_vld)
  begin
    s_sync_rx_reg <= 'd0;
  end
  else
  begin
    s_sync_rx_reg <= {s_sync_rx_reg[LP_SYNC_REG_DW-9:0], i_rx_dat};
  end
end

//[P_SYNC_DW]
assign  s_sync_code1 = s_sync_rx_reg[LP_SYNC_REG_DW-1 -: P_SYNC_DW];
assign  s_sync_code2 = s_sync_rx_reg[LP_SYNC_REG_DW-2 -: P_SYNC_DW];
assign  s_sync_code3 = s_sync_rx_reg[LP_SYNC_REG_DW-3 -: P_SYNC_DW];
assign  s_sync_code4 = s_sync_rx_reg[LP_SYNC_REG_DW-4 -: P_SYNC_DW];
assign  s_sync_code5 = s_sync_rx_reg[LP_SYNC_REG_DW-5 -: P_SYNC_DW];
assign  s_sync_code6 = s_sync_rx_reg[LP_SYNC_REG_DW-6 -: P_SYNC_DW];
assign  s_sync_code7 = s_sync_rx_reg[LP_SYNC_REG_DW-7 -: P_SYNC_DW];
assign  s_sync_code8 = s_sync_rx_reg[LP_SYNC_REG_DW-8 -: P_SYNC_DW];

//[1]
always@(posedge clkdiv)
begin
  s_match_pos1 <= clkdiv_rst ? 'd0 : i_unlock ? 'd0 : ((s_sync_code1 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos1;
  s_match_pos2 <= clkdiv_rst ? 'd0 : i_unlock ? 'd0 : ((s_sync_code2 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos2;
  s_match_pos3 <= clkdiv_rst ? 'd0 : i_unlock ? 'd0 : ((s_sync_code3 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos3;
  s_match_pos4 <= clkdiv_rst ? 'd0 : i_unlock ? 'd0 : ((s_sync_code4 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos4;
  s_match_pos5 <= clkdiv_rst ? 'd0 : i_unlock ? 'd0 : ((s_sync_code5 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos5;
  s_match_pos6 <= clkdiv_rst ? 'd0 : i_unlock ? 'd0 : ((s_sync_code6 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos6;
  s_match_pos7 <= clkdiv_rst ? 'd0 : i_unlock ? 'd0 : ((s_sync_code7 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos7;
  s_match_pos8 <= clkdiv_rst ? 'd0 : i_unlock ? 'd0 : ((s_sync_code8 == i_sync_code) && (i_sync_code != 'd0)) ? 'd1 : s_match_pos8;
end

assign  s_match_posn = s_match_pos1 | s_match_pos2 | s_match_pos3 | s_match_pos4 | s_match_pos5 | s_match_pos6 | s_match_pos7 | s_match_pos8;

always@(posedge clkdiv)
begin
  if(clkdiv_rst)
  begin
    o_align_lock <= 'd0;
  end
  else if(i_unlock)
  begin
    o_align_lock <= 'd0;
  end
  else 
  begin
    o_align_lock <= s_match_posn;
  end
end

assign  s_match_posedge = s_match_posn & (~o_align_lock);

//[8*LP_SYNC_DLY]
always@(posedge clkdiv)
begin
  if(clkdiv_rst)
  begin
    s_dat_dly_reg <= 'd0;
  end
  else 
  begin
    s_dat_dly_reg <= {s_dat_dly_reg[0 +: 8*(LP_SYNC_DLY-1)] ,i_rx_dat};
  end
end

//[8]
assign  s_dat_dly = s_dat_dly_reg[8*LP_SYNC_DLY-1 -: 8];

//[LP_RX_REG_DW]
always@(posedge clkdiv)
begin
  if(clkdiv_rst)
  begin
    s_rx_shift_reg <= 'd0;
  end
  else if(!i_rx_dat_vld)
  begin
    s_rx_shift_reg <= 'd0;
  end
  else
  begin
    s_rx_shift_reg <= {s_rx_shift_reg[LP_RX_REG_DW-9:0], s_dat_dly};
  end
end

//[LP_RX_REG_NUM_DW]
//需实时和当前s_rx_shift_reg比特量对齐
always@(posedge clkdiv)
begin
  if(clkdiv_rst)
  begin
    s_rx_cnt <= 'd0;
  end
  else if(i_unlock)
  begin
    s_rx_cnt <= 'd0;
  end
  else if(s_match_posedge)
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
    else if(s_match_pos6)
    begin
      s_rx_cnt <= LP_POS6_NUM;
    end
    else if(s_match_pos7)
    begin
      s_rx_cnt <= LP_POS7_NUM;
    end
    else if(s_match_pos8)
    begin
      s_rx_cnt <= LP_POS8_NUM;
    end
    else
    begin
      s_rx_cnt <= s_rx_cnt;
    end
  end
  else if(o_align_lock && (s_rx_cnt > LP_AVAI_NUM))
  begin
    s_rx_cnt <= s_rx_cnt - P_DATAWIDTH + 8;
  end
  else if(o_align_lock)
  begin
    s_rx_cnt <= s_rx_cnt + 'd8;
  end
  else
  begin
    s_rx_cnt <= s_rx_cnt;
  end
end

//[3]
always@(posedge clkdiv)
begin
  if(clkdiv_rst)
  begin
    s_start_point <= 'd0;
  end
  else if(s_match_posedge)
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
    else if(s_match_pos6)
    begin
      s_start_point <= 'd5;
    end
    else if(s_match_pos7)
    begin
      s_start_point <= 'd6;
    end
    else if(s_match_pos8)
    begin
      s_start_point <= 'd7;
    end
    else
    begin
      s_start_point <= s_start_point;
    end
  end
  else if(o_align_lock && (s_rx_cnt > LP_AVAI_NUM))
  begin
    s_start_point <= s_start_point + P_DATAWIDTH;
  end
  else begin
    s_start_point <= s_start_point;
  end
end

//[1]
always@(posedge clkdiv)
begin
  o_deserial_vld <= clkdiv_rst ? 'd0 : i_unlock ? 'd0 : (o_align_lock && (s_rx_cnt > LP_AVAI_NUM));
end

//[P_DATAWIDTH]
always@(posedge clkdiv)
begin
  if(clkdiv_rst)
  begin
    o_deserial <= 'd0;
  end
  else
  begin
    case(s_start_point)
      'd0:
      begin
        o_deserial <= s_rx_shift_reg[LP_RX_REG_DW-1 -: P_DATAWIDTH];
      end

      'd1:
      begin
        o_deserial <= s_rx_shift_reg[LP_RX_REG_DW-2 -: P_DATAWIDTH];
      end

      'd2:
      begin
        o_deserial <= s_rx_shift_reg[LP_RX_REG_DW-3 -: P_DATAWIDTH];
      end

      'd3:
      begin
        o_deserial <= s_rx_shift_reg[LP_RX_REG_DW-4 -: P_DATAWIDTH];
      end

      'd4:
      begin
        o_deserial <= s_rx_shift_reg[LP_RX_REG_DW-5 -: P_DATAWIDTH];
      end

      'd5:
      begin
        o_deserial <= s_rx_shift_reg[LP_RX_REG_DW-6 -: P_DATAWIDTH];
      end

      'd6:
      begin
        o_deserial <= s_rx_shift_reg[LP_RX_REG_DW-7 -: P_DATAWIDTH];
      end

      'd7:
      begin
        o_deserial <= s_rx_shift_reg[LP_RX_REG_DW-8 -: P_DATAWIDTH];
      end

      default : 
      begin
        o_deserial <= 'd0;
      end
    endcase
  end
end

endmodule
