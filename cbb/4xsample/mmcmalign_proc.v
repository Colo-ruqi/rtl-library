//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2025/12/05 17:03
//File Name:    mmcmalign.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module mmcmalign_proc
#(
  parameter          P_CLK_PATTERN = 4'b1010
)
(
  input                                i_refclk          , 
  input                                i_target_clk      , //frequence equal i_refclk
  input                                i_target_divclk   , //half of i_target_clk
  input                                i_target_rst      , 
  input                [3 :0]          i_clk_pattern     ,
  input                                i_mmcm_locked     , 
  input                                i_psdone          , 
  output reg                           o_ps_inc          , 
  output reg                           o_ps_ine          , 
  output reg                           o_align_done       
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_INVER_PATERN = ~P_CLK_PATTERN ; 

localparam          IDLE             = 0              ; 
localparam          LP_WAIT_INIT     = 1              ; 
localparam          LP_CLR_TIME      = 2              ; 
localparam          LP_CHECK_PATTERN = 3              ; 
localparam          LP_OUT_TRAINSI   = 4              ; 
localparam          LP_RIGHT_SHIFT   = 5              ; 
localparam          LP_CHECK_POS     = 6              ; 
localparam          LP_LEFT_SHIFT    = 7              ; 
localparam          LP_CHECK_RISE    = 8              ; 
localparam          LP_COMPES_OFB    = 9              ; 
localparam          LP_WAIT_COMPES   = 10             ; 
localparam          LP_ALIGN_DONE    = 11             ; 
localparam          FSM_NUM          = 12             ; 
localparam          LP_FSM_DW        = $clog2(FSM_NUM); 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                     s_psdone_d1      = 'd0 ; 
reg           [5           :0]          s_val_cnt        = 'd0 ; 
reg           [3           :0]          s_clk_pattern_d1 = 'd0 ; 
reg           [3           :0]          s_clk_pattern_d2 = 'd0 ; 
reg           [LP_FSM_DW -1:0]          s_fsm_cur        = 'd0 ; 
reg           [LP_FSM_DW -1:0]          s_fsm_nxt        = 'd0 ; 
reg                                     s_ps_inc         = 'd0 ; 
reg                                     s_ps_ine         = 'd0 ; 
reg                                     s_cnt_flg        = 'd0 ; 
reg                                     s_ud             = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//[1]
always@(posedge i_target_divclk or posedge i_target_rst)
begin
  if(i_target_rst)
  begin
    s_psdone_d1 <= 'd0;
  end
  else begin
    s_psdone_d1 <= i_psdone;
  end
end

//[6]
always@(posedge i_target_divclk or posedge i_target_rst)
begin
  if(i_target_rst)
  begin
    s_val_cnt <= 'd0;
  end
  else begin
    case({s_cnt_flg ,s_ud})
      2'b00 : begin
        s_val_cnt <= 'd0;
      end
      2'b01 : begin
        s_val_cnt <= s_val_cnt;
      end
      2'b10 : begin
        s_val_cnt <= s_val_cnt - 'd1;
      end
      default : 
      begin
        s_val_cnt <= s_val_cnt + 'd1;
      end
    endcase
  end
end

//[4]
always@(posedge i_target_divclk or posedge i_target_rst)
begin
  if(i_target_rst)
  begin
    s_clk_pattern_d1 <= 'd0;
    s_clk_pattern_d2 <= 'd0;
  end
  else begin
    s_clk_pattern_d1 <= i_clk_pattern;
    s_clk_pattern_d2 <= s_clk_pattern_d1;
  end
end

//[LP_FSM_DW]
always@(posedge i_target_divclk or posedge i_target_rst)
begin
  if(i_target_rst)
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
      if(i_mmcm_locked)
      begin
        s_fsm_nxt = LP_WAIT_INIT;
      end
      else begin
        s_fsm_nxt = IDLE;
      end      
    end

    LP_WAIT_INIT:
    begin
      if(s_val_cnt > 'd15)
      begin
        s_fsm_nxt = LP_CLR_TIME;
      end
      else begin
        s_fsm_nxt = LP_WAIT_INIT;
      end     
    end

    LP_CLR_TIME:
    begin
      s_fsm_nxt = LP_CHECK_PATTERN;
    end

    LP_CHECK_PATTERN:
    begin
      //1.MMCM初始化后ISERDES未恢复
      //2.采数期间出现亚稳态,在沿附近
      if((i_clk_pattern != s_clk_pattern_d1) || (s_clk_pattern_d1 != s_clk_pattern_d2))
      begin
        s_fsm_nxt = LP_OUT_TRAINSI;
      end
      else if(i_clk_pattern == P_CLK_PATTERN)
      begin
        s_fsm_nxt = LP_LEFT_SHIFT;
      end
      else if(i_clk_pattern == LP_INVER_PATERN)
      begin
        s_fsm_nxt = LP_RIGHT_SHIFT;
      end
      else begin
        s_fsm_nxt = LP_CHECK_PATTERN;
      end
    end
    
    LP_OUT_TRAINSI:
    begin
      if(!s_psdone_d1)
      begin
        s_fsm_nxt = LP_OUT_TRAINSI;
      end
      else begin
        s_fsm_nxt = LP_CHECK_PATTERN;
      end
    end

    LP_RIGHT_SHIFT:
    begin
      s_fsm_nxt = LP_CHECK_POS;
    end

    LP_CHECK_POS:
    begin
      if(!s_psdone_d1)
      begin
        s_fsm_nxt = LP_CHECK_POS;
      end
      else if(i_clk_pattern != P_CLK_PATTERN)
      begin
        s_fsm_nxt = LP_RIGHT_SHIFT;
      end
      else begin
        s_fsm_nxt = LP_CHECK_PATTERN;
      end
    end

    LP_LEFT_SHIFT:
    begin
      s_fsm_nxt = LP_CHECK_RISE;
    end
    
    LP_CHECK_RISE:
    begin
      if(!s_psdone_d1)
      begin
        s_fsm_nxt = LP_CHECK_RISE;
      end
      else if(i_clk_pattern != P_CLK_PATTERN)
      begin
        s_fsm_nxt = LP_COMPES_OFB;
      end
      else begin
        s_fsm_nxt = LP_LEFT_SHIFT;
      end
    end

    LP_COMPES_OFB:
    begin
      s_fsm_nxt = LP_WAIT_COMPES;
    end

    LP_WAIT_COMPES:
    begin
      if(s_psdone_d1)
      begin
        s_fsm_nxt = LP_ALIGN_DONE;
      end
      else begin
        s_fsm_nxt = LP_WAIT_COMPES;
      end
    end

    LP_ALIGN_DONE:
    begin
      s_fsm_nxt = LP_ALIGN_DONE;
    end

    default :
    begin
      s_fsm_nxt = IDLE;
    end
  endcase
end

//[1]
always@(s_fsm_cur)
begin
  case(s_fsm_cur)
    
    IDLE:
    begin
      s_ps_inc = 'd0;
      s_ps_ine = 'd0;
      s_cnt_flg = 'd0;
      s_ud      = 'd0;
    end

    LP_WAIT_INIT:
    begin
      s_ps_inc = 'd0;
      s_ps_ine = 'd0;
      s_cnt_flg = 'd1;
      s_ud      = 'd1;
    end

    LP_CLR_TIME:
    begin
      s_ps_inc = 'd0;
      s_ps_ine = 'd0;
      s_cnt_flg = 'd0;
      s_ud      = 'd0;
    end

    LP_CHECK_PATTERN:
    begin
      s_ps_inc = 'd0;
      s_ps_ine = 'd0;
      s_cnt_flg = 'd0;
      s_ud      = 'd0;
    end

    LP_OUT_TRAINSI:
    begin
      s_ps_inc = 'd1;
      s_ps_ine = 'd1;
      s_cnt_flg = 'd0;
      s_ud      = 'd0;
    end

    LP_RIGHT_SHIFT:
    begin
      s_ps_inc = 'd1;
      s_ps_ine = 'd1;
      s_cnt_flg = 'd0;
      s_ud      = 'd0;
    end

    LP_CHECK_POS:
    begin
      s_ps_inc = 'd0;
      s_ps_ine = 'd0;
      s_cnt_flg = 'd0;
      s_ud      = 'd0;
    end

    LP_LEFT_SHIFT:
    begin
      s_ps_inc = 'd0;
      s_ps_ine = 'd1;
      s_cnt_flg = 'd0;
      s_ud      = 'd0;
    end

    LP_CHECK_RISE:
    begin
      s_ps_inc = 'd0;
      s_ps_ine = 'd0;
      s_cnt_flg = 'd0;
      s_ud      = 'd0;
    end

    LP_COMPES_OFB:
    begin
      s_ps_inc = 'd1;
      s_ps_ine = 'd1;
      s_cnt_flg = 'd0;
      s_ud      = 'd0;
    end

    LP_WAIT_COMPES:
    begin
      s_ps_inc = 'd0;
      s_ps_ine = 'd0;
      s_cnt_flg = 'd0;
      s_ud      = 'd0;
    end

    LP_ALIGN_DONE:
    begin
      s_ps_inc = 'd0;
      s_ps_ine = 'd0;
      s_cnt_flg = 'd0;
      s_ud      = 'd0;
    end

    default : 
    begin
      s_ps_inc = 'd0;
      s_ps_ine = 'd0;
      s_cnt_flg = 'd0;
      s_ud      = 'd0;
    end
  endcase
end

always@(posedge i_target_divclk or posedge i_target_rst)
begin
  if(i_target_rst)
  begin
    o_ps_ine <= 'd0;
    o_ps_inc <= 'd0;
  end
  else begin
    o_ps_ine <= s_ps_ine;
    o_ps_inc <= s_ps_inc;
  end
end

always@(posedge i_target_divclk or posedge i_target_rst)
begin
  if(i_target_rst)
  begin
    o_align_done <= 'd0;
  end
  else if(s_fsm_cur == LP_ALIGN_DONE)
  begin
    o_align_done <= 'd1;
  end
  else begin
    o_align_done <= o_align_done;
  end
end

endmodule 

