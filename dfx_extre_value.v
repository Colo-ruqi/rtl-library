//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/06/16 10:13
//File Name:    dfx_extre_value.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
`define DFX_DBG
module dfx_extre_value
#(
  parameter          P_EXTRE_CNT_DW = 16 
)
(
  input                               i_sys_clk      , 
  input                               i_target_en    , 
  input                               i_target_vld    
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                          s_target_vld_d1 = 'd0 ; 
`ifdef DFX_DBG (* MARK_DEBUG="true" *) `endif reg           [P_EXTRE_CNT_DW -1:0]          s_high_cnt      = 'd0 ; 
`ifdef DFX_DBG (* MARK_DEBUG="true" *) `endif reg           [P_EXTRE_CNT_DW -1:0]          s_high_max      = 'd0 ; 
`ifdef DFX_DBG (* MARK_DEBUG="true" *) `endif reg           [P_EXTRE_CNT_DW -1:0]          s_high_min      = 'd0 ; 
`ifdef DFX_DBG (* MARK_DEBUG="true" *) `endif reg           [P_EXTRE_CNT_DW -1:0]          s_low_cnt       = 'd0 ; 
`ifdef DFX_DBG (* MARK_DEBUG="true" *) `endif reg           [P_EXTRE_CNT_DW -1:0]          s_low_max       = 'd0 ; 
`ifdef DFX_DBG (* MARK_DEBUG="true" *) `endif reg           [P_EXTRE_CNT_DW -1:0]          s_low_min       = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//************************************ inst port ************************************//

//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
//[1]
always@(posedge i_sys_clk)
begin
  s_target_vld_d1 <= i_target_vld;
end

//[P_EXTRE_CNT_DW]
always@(posedge i_sys_clk)
begin
  if(!i_target_vld)
  begin
    s_high_cnt <= 'd0;
  end
  else if(i_target_vld && i_target_en)
  begin
    s_high_cnt <= s_high_cnt + 'd1;
  end
  else
  begin
    s_high_cnt <= s_high_cnt;
  end
end

//[P_EXTRE_CNT_DW]
always@(posedge i_sys_clk)
begin
  if(!i_target_en)
  begin
    s_high_max <= 'd0;
  end
  else if(i_target_en && s_target_vld_d1 && (!i_target_vld) && (s_high_cnt >= s_high_max))
  begin
    s_high_max <= s_high_cnt;
  end
  else 
  begin
    s_high_max <= s_high_max;
  end
end

//[P_EXTRE_CNT_DW]
always@(posedge i_sys_clk)
begin
  if(!i_target_en)
  begin
    s_high_min <= -1;
  end
  else if(i_target_en && s_target_vld_d1 && (!i_target_vld) && (s_high_cnt <= s_high_min))
  begin
    s_high_min <= s_high_cnt;
  end
  else 
  begin
    s_high_min <= s_high_min;
  end
end

//[P_EXTRE_CNT_DW]
always@(posedge i_sys_clk)
begin
  if(i_target_vld)
  begin
    s_low_cnt <= 'd0;
  end
  else if((!i_target_vld) && i_target_en)
  begin
    s_low_cnt <= s_low_cnt + 'd1;
  end
  else
  begin
    s_low_cnt <= s_low_cnt;
  end
end

//[P_EXTRE_CNT_DW]
always@(posedge i_sys_clk)
begin
  if(!i_target_en)
  begin
    s_low_max <= 'd0;
  end
  else if(i_target_en && i_target_vld && (!s_target_vld_d1) && (s_low_cnt >= s_low_max))
  begin
    s_low_max <= s_low_cnt;
  end
  else 
  begin
    s_low_max <= s_low_max;
  end
end

//[P_EXTRE_CNT_DW]
always@(posedge i_sys_clk)
begin
  if(!i_target_en)
  begin
    s_low_min <= -1;
  end
  else if(i_target_en && i_target_vld && (!s_target_vld_d1) && (s_low_cnt <= s_low_min))
  begin
    s_low_min <= s_low_cnt;
  end
  else 
  begin
    s_low_min <= s_low_min;
  end
end

endmodule 
