//////////////////////////////////////////////////////////////
//Copyright(C)[2025][HIKVISION]
//Company:      hikvision
//Engineer:     yanruqi
//Created Time: 2025/05/23 03:50
//Design Name: spad_sys_sch.v
//Module Name: 
//Target Devices: Ultrascale
//Tool Versions: Vivado 2021.2
//Descriprition:
//  system ctrl sch
//Additional Comments :
//      V0.5.0  2025/05/23 03:50 yanruqi
//              1. create file
////////////////////////////////////////////////////////////
module spad_sys_sch
#(
  parameter          P_DATA_WIDTH   = 16, 
  parameter          P_DATA_WIDTH8  = 8 , 
  parameter          P_DATA_WIDTH16 = 16, 
  parameter          P_DATA_WIDTH32 = 32, 
  parameter          P_DFX_DW       = 32 
)
(
  input  wire                                         clk                   , 
  input  wire                                         rst                   , 

  input  wire                                         i_fake_frame_sof      , 
  input  wire                                         i_fake_data_vld       , 
  input  wire          [P_DATA_WIDTH16 -1:0]          i_fake_data           , 

//  input  wire                                         cfg_sys_sch.cfg_fake_en             , 
//  input  wire                                         cfg_sys_sch.usr_rst             , 
//  input  wire                                         cfg_sys_sch.work_start          , 
//  input  wire                                         cfg_sys_sch.work_stop           , 
//  output reg                                          cfg_sys_sch.work_busy      = 'd0, 
//  input  wire          [P_DATA_WIDTH8  -1:0]          cfg_sys_sch.work_frame          , 
//  input  wire          [P_DATA_WIDTH8  -1:0]          cfg_sys_sch.cfg_pic_num         , 
//  input  wire          [P_DATA_WIDTH32 -1:0]          cfg_sys_sch.cfg_data_byte       , 
//  input  wire                                         cfg_sys_sch.cfg_data_type       , //0:lvds rcv , 1:dvp rcv
  cfg_port.cfg_slv  cfg_sys_sch ,

(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg                                          o_sys_stop           = 'd0, 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg                                          o_stop_irq           = 'd0, 

(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg                                          o_pic_sof            = 'd0, 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg                                          o_recv_data_vld      = 'd0, 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg  [P_DATA_WIDTH -1:0]                     o_recv_data          = 'd0, 

(* dont_touch="true" *)(* MARK_DEBUG="true" *)  input  wire                                         i_ddr_wr_req          , 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg                                          o_ddr_wr_acp     = 'd0, 
  input  wire                                         i_ddr_wr_done         , 

(* dont_touch="true" *)(* MARK_DEBUG="true" *)  input wire                                         i_lvds_frm_sof            , 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  input wire          [P_DATA_WIDTH   -1:0]          i_lvds_recv_data          , 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  input wire                                         i_lvds_recv_data_vld      , 

(* dont_touch="true" *)(* MARK_DEBUG="true" *)  input wire                                         i_dvp_sof                 , 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  input wire          [P_DATA_WIDTH   -1:0]          i_dvp_recv_data           , 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  input wire                                         i_dvp_recv_data_vld       , 

(* dont_touch="true" *)(* MARK_DEBUG="true" *)  input  wire                                        i_ddr_can_in              , 
  output wire                                         o_fifo_can_rd         , 
  output reg                                          o_pack_wr_done   = 'd0 , 
  output reg                                          o_slv_stop   = 'd0    , 

  output reg                                          o_usr_rst        = 'd0, 
  output reg                                          o_dfx_pack_resi  = 'd0, 
  output wire          [P_DATA_WIDTH8  -1:0]          o_dfx_sys_state        
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          FSM_IDLE          = 0                       ; 
localparam          FSM_PACK_WAIT_WR  = 1                       ; 
localparam          FSM_PACK_WRITING  = 2                       ; 
localparam          FSM_SYS_WAIT_END  = 3                       ; 
localparam          LP_FSM_NUM        = 4                       ; 
localparam          LP_STATE_DW       = $clog2(LP_FSM_NUM)      ; 

localparam          LP_IRQ_WDT_NUM    = 25                      ; //175ns
localparam          LP_IRQ_WDT_NUM_DW = $clog2(LP_IRQ_WDT_NUM+1); 

localparam          LP_MAX_PIC_NUM    = 4                       ; 
localparam          LP_MAX_PIC_NUM_DW = $clog2(LP_MAX_PIC_NUM+1); 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [LP_STATE_DW       -1:0]          state_n              = 'd0 ; 
reg                                             work_busy_d1       = 'd0 ; 
reg                                             r_writing_flg        = 'd0 ; 
reg                                             r_writing_flg_d1     = 'd0 ; 
reg                                             r_fix_mode           = 'd0 ; 
reg                                             r_recv_data_vld      = 'd0 ; 
reg                                             r_pack_smp_busy      = 'd0 ; 
reg           [LP_IRQ_WDT_NUM_DW -1:0]          r_irq_wdt_cnt        = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg           [LP_STATE_DW       -1:0]          state_c           = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg           [P_DATA_WIDTH8     -1:0]          r_pack_cnt        = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg                                             r_drv_done        = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg                                             r_frm_sof         = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg           [P_DATA_WIDTH32    -1:0]          r_pic_pix_cnt     = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg                                             r_pic_eof         = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg                                             r_pic_wait_start  = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg           [LP_MAX_PIC_NUM_DW -1:0]          r_pic_cnt         = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg                                             r_pack_eof        = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg                                             r_pack_wr_wait_start = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg                                             r_pack_wr_wait_done  = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg                                             r_pack_wait_start = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg                                             r_pack_sof        = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//************************************ inst port ************************************//

//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//##[LP_STATE_DW]
always@(posedge clk) begin
  state_c <= (rst || cfg_sys_sch.usr_rst) ? FSM_IDLE : state_n;
end

always@(*) begin
  if(rst) begin
    state_n = FSM_IDLE;
  end
  else case(state_c)

    FSM_IDLE : begin
      if(cfg_sys_sch.work_start) begin
        state_n = FSM_PACK_WAIT_WR;
      end
      else begin
        state_n = FSM_IDLE;
      end
    end

    FSM_PACK_WAIT_WR : begin
      if(r_drv_done || cfg_sys_sch.work_stop) begin
        state_n = FSM_IDLE;
      end
      else if(r_pack_wr_wait_start && i_ddr_wr_req) begin
        state_n = FSM_PACK_WRITING;
      end
      else begin
        state_n = FSM_PACK_WAIT_WR;
      end
    end

    FSM_PACK_WRITING : begin
      if((r_drv_done || cfg_sys_sch.work_stop) && (r_pack_wr_wait_done && i_ddr_wr_done)) begin
        state_n = FSM_IDLE;
      end
      else if(r_drv_done || cfg_sys_sch.work_stop) begin
        state_n = FSM_SYS_WAIT_END;
      end
      else if(r_pack_wr_wait_done && i_ddr_wr_done) begin
        state_n = FSM_PACK_WAIT_WR;
      end
      else begin
        state_n = FSM_PACK_WRITING;
      end
    end

    FSM_SYS_WAIT_END : begin
      if(r_pack_wr_wait_done && i_ddr_wr_done) begin
        state_n = FSM_IDLE;
      end
      else begin
        state_n = FSM_SYS_WAIT_END;
      end
    end

    default : begin
      state_n = FSM_IDLE;
    end
  endcase
end

//##[1]
always@(posedge clk) begin
  cfg_sys_sch.work_busy    <= (state_n != FSM_IDLE);
  work_busy_d1 <= cfg_sys_sch.work_busy;
end

always@(posedge clk) begin
  r_writing_flg    <= (state_n == FSM_PACK_WRITING);
  r_writing_flg_d1 <= r_writing_flg;
end

always@(posedge clk) begin
  o_ddr_wr_acp <= r_pack_wr_wait_start ? r_writing_flg & (~r_writing_flg_d1)
                                       : i_ddr_wr_req;
end

always@(posedge clk) begin
  o_sys_stop <= work_busy_d1 & (~cfg_sys_sch.work_busy);
end

//##[P_DATA_WIDTH8]
always@(posedge clk) begin
  if(cfg_sys_sch.work_start) begin
    r_pack_cnt <= 'd0;
  end
  else if(r_pack_sof) begin
    r_pack_cnt <= r_pack_cnt + 'd1;
  end
  else begin
    r_pack_cnt <= r_pack_cnt;
  end
end

//##[1]
always@(posedge clk) begin
  r_fix_mode <= (cfg_sys_sch.work_frame != 'd0);
end

always@(posedge clk) begin
  r_drv_done <= r_fix_mode && o_ddr_wr_acp && (r_pack_cnt == cfg_sys_sch.work_frame);
end

always@(posedge clk) begin
  o_slv_stop <= r_drv_done | (cfg_sys_sch.work_stop & (~r_fix_mode));
end

assign o_dfx_sys_state = state_c;

//##[1]
always@(posedge clk) begin
  r_frm_sof  <= cfg_sys_sch.cfg_fake_en ? i_fake_frame_sof : (cfg_sys_sch.cfg_data_type == 'd0) ? i_lvds_frm_sof : i_dvp_sof;
end

always@(posedge clk) begin
  o_recv_data_vld <= (!cfg_sys_sch.work_busy) ? 'd0 : 
                     cfg_sys_sch.cfg_fake_en ? i_fake_data_vld : 
                     (cfg_sys_sch.cfg_data_type == 'd0) ? (i_lvds_recv_data_vld & cfg_sys_sch.work_busy) : i_dvp_recv_data_vld;
end

always@(posedge clk) begin
  r_recv_data_vld <= cfg_sys_sch.cfg_fake_en ? i_fake_data_vld : 
                     (cfg_sys_sch.cfg_data_type == 'd0) ? (i_lvds_recv_data_vld & cfg_sys_sch.work_busy) : i_dvp_recv_data_vld;
end

//##[P_DATA_WIDTH]
always @(posedge clk) begin
  if(cfg_sys_sch.cfg_fake_en && i_fake_data_vld) begin
    o_recv_data <= i_fake_data;
  end
  else if(i_lvds_recv_data_vld && (cfg_sys_sch.cfg_data_type == 'd0)) begin
    o_recv_data <= i_lvds_recv_data;
  end
  else if(i_dvp_recv_data_vld) begin
    o_recv_data <= i_dvp_recv_data;
  end  
  else begin
    o_recv_data <= 'd0;
  end    
end

//##[P_DATA_WIDTH32]
always @(posedge clk) begin
  if(cfg_sys_sch.usr_rst || (r_pic_pix_cnt == cfg_sys_sch.cfg_data_byte[P_DATA_WIDTH32 -1:1])) begin
    r_pic_pix_cnt <= 'd0;
  end
  else if(r_recv_data_vld) begin
    r_pic_pix_cnt <= r_pic_pix_cnt + 'd1;
  end    
  else begin
    r_pic_pix_cnt <= r_pic_pix_cnt;
  end    
end

//##[1]
always@(posedge clk) begin
  r_pic_eof <= (r_pic_pix_cnt == cfg_sys_sch.cfg_data_byte[P_DATA_WIDTH32 -1:1]);
end

//##[LP_MAX_PIC_NUM_DW]
always @(posedge clk) begin
  if(cfg_sys_sch.usr_rst || (r_pic_cnt == cfg_sys_sch.cfg_pic_num)) begin
    r_pic_cnt <= 'd0;
  end
  else if(r_pic_eof) begin
    r_pic_cnt <= r_pic_cnt + 'd1;
  end
  else begin
    r_pic_cnt <= r_pic_cnt;
  end
end

//##[1]
always@(posedge clk) begin
  r_pack_eof <= (r_pic_cnt == cfg_sys_sch.cfg_pic_num);
end

always@(posedge clk) begin
  r_pic_wait_start     <= (cfg_sys_sch.usr_rst || o_sys_stop || r_frm_sof) ? 'd0 : (cfg_sys_sch.work_start || r_pic_eof) ? 'd1 : r_pic_wait_start;
  r_pack_wait_start    <= (cfg_sys_sch.usr_rst || o_sys_stop || r_frm_sof) ? 'd0 : (cfg_sys_sch.work_start || r_pack_eof) ? 'd1 : r_pack_wait_start;
  r_pack_wr_wait_done  <= (cfg_sys_sch.usr_rst || i_ddr_wr_done || cfg_sys_sch.work_start) ? 'd0 : r_pack_eof ? 'd1 : r_pack_wr_wait_done;
  r_pack_wr_wait_start <= (cfg_sys_sch.usr_rst || o_ddr_wr_acp || o_sys_stop) ? 'd0 : (cfg_sys_sch.work_start || (r_pack_wr_wait_done && i_ddr_wr_done)) ? 'd1 : r_pack_wr_wait_start;
end

always@(posedge clk) begin
  o_pic_sof  <= (r_frm_sof & r_pic_wait_start);
  r_pack_sof <= r_pack_wait_start & r_frm_sof;
end

always@(posedge clk) begin
  r_pack_smp_busy <= (cfg_sys_sch.usr_rst || r_pack_eof) ? 'd0 : r_pack_sof ? 'd1 : r_pack_smp_busy;
end

always@(posedge clk) begin
  o_pack_wr_done <= r_pack_wr_wait_done & i_ddr_wr_done;
end

assign o_fifo_can_rd = i_ddr_can_in | (!cfg_sys_sch.work_busy);

//##[LP_IRQ_WDT_NUM_DW]
always@(posedge clk) begin
  if(cfg_sys_sch.usr_rst || (r_irq_wdt_cnt == LP_IRQ_WDT_NUM)) begin
    r_irq_wdt_cnt <= 'd0;
  end
  else if(o_sys_stop) begin
    r_irq_wdt_cnt <= 'd1;
  end    
  else if(|r_irq_wdt_cnt) begin
    r_irq_wdt_cnt <= r_irq_wdt_cnt + 'd1;
  end    
  else begin
    r_irq_wdt_cnt <= r_irq_wdt_cnt;
  end
end

//##[1]
always@(posedge clk) begin
  o_stop_irq <= (|r_irq_wdt_cnt);
end

always@(posedge clk) begin
  o_usr_rst <= rst | cfg_sys_sch.usr_rst;
end

always@(posedge clk) begin
  o_dfx_pack_resi <= r_pack_smp_busy && cfg_sys_sch.work_start;
end

endmodule 
