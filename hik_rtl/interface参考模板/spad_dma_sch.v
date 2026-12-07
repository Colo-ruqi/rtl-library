//////////////////////////////////////////////////////////////
//Copyright(C)[2025][HIKVISION]
//Company:      hikvision
//Engineer:     yanruqi
//Created Time: 2025/05/23 17:59
//Design Name: spad_dma_sch.v
//Module Name: spad_dma_sch
//Target Devices: Ultrascale
//Tool Versions: Vivado 2021.2
//Descriprition:
//  dma sch ctrl
//Additional Comments :
//      V0.5.0  2025/05/23 17:59 yanruqi
//              1. create file
////////////////////////////////////////////////////////////
module spad_dma_sch
#(
  parameter          P_USR_CLK_FRQ  = 200, 
  parameter          P_TIMEOUT_SET  = 5, //unit 1ms
  parameter          P_DATA_WIDTH   = 16, 
  parameter          P_DATA_WIDTH8  = 8 , 
  parameter          P_DATA_WIDTH16 = 16, 
  parameter          P_DATA_WIDTH32 = 32, 
  parameter          P_DFX_DW       = 32 
)
(
  input  wire                                         clk                      , 
  input  wire                                         rst                      , 

//  input  wire                                         cfg_dma_sch.usr_rst                , 
//  input  wire                                         cfg_dma_sch.work_start             , 
//  input  wire                                         work_busy              , 
//  input  wire          [P_DATA_WIDTH32 -1:0]          cfg_dma_sch.cfg_wr_byte            , 
//  input  wire          [P_DATA_WIDTH32 -1:0]          cfg_dma_sch.cfg_data_byte          , 
//  input  wire          [P_DATA_WIDTH32 -1:0]          cfg_dma_sch.cfg_wr_baseaddr        , 
//  output reg           [P_DATA_WIDTH32 -1:0]          cfg_dma_sch.irq_pack_baseaddr ='d0, 
  cfg_port.cfg_device cfg_dma_sch ,

  input  wire                                         i_sys_stop               , 
  input  wire                                         i_ddr_wr_done            , 
  input  wire                                         i_pic_sof                , 
  input  wire                                         i_recv_data_vld          , 
  input  wire          [P_DATA_WIDTH   -1:0]          i_recv_data              , 

  input  wire                                         i_ddr_wr_busy            , 
  output reg                                          o_ddr_wr_req        ='d0 , 
  input  wire                                         i_ddr_wr_acp             , 
  output wire                                         o_ddr_wr_sof             , 
  output wire          [P_DATA_WIDTH32 -1:0]          o_ddr_wr_addr_base       , 
  output wire                                         o_ddr_data_in_vld        , 
  output wire          [P_DATA_WIDTH   -1:0]          o_ddr_data_in            , 

(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DATA_WIDTH32 -1:0]          o_ddr_irq_cnt        = 'd0, 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg                                          o_ddr_irq            = 'd0, 
  output reg                                          o_dfx_wr_byte_err   = 'd0, 
  output reg                                          o_dfx_ddr_timeout_err   = 'd0, 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DFX_DW       -1:0]          o_dfx_max_vld_time   = 'd0, 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DFX_DW       -1:0]          o_dfx_min_vld_time   = 'd0, 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DFX_DW       -1:0]          o_dfx_max_invld_time = 'd0, 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)  output reg           [P_DFX_DW       -1:0]          o_dfx_min_invld_time = 'd0
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_IRQ_WDT_NUM    = 25                      ; //175ns
localparam          LP_IRQ_WDT_NUM_DW = $clog2(LP_IRQ_WDT_NUM+1); 
localparam   LP_1MS_NUM = P_USR_CLK_FRQ*1000 ;

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg                                             r_pic_sof_rdy         = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg                                             r_ddr_start_rdy       = 'd0 ; 
reg                                             r_fill_flg            = 'd0 ; 
reg                                             r_addr_update_flg     = 'd0 ; 
reg                                             r_packaddr_update_flg = 'd0 ; 
reg                                             work_start_d1       = 'd0 ; 
reg           [P_DATA_WIDTH32    -1:0]          r_ddr_wr_addr_base    = 'd0 ; 
reg                                             r_fill_zero_sof       = 'd0 ; 
reg                                             r_fill_zero_eof       = 'd0 ; 
reg           [P_DATA_WIDTH32    -1:0]          r_wr_byte_cnt         = 'd0 ; 
reg                                             r_fill_vld            = 'd0 ; 
reg                                             r_wr_in_vld           = 'd0 ; 
reg                                             r_wr_in_vld_d1        = 'd0 ; 
reg                                             r_wr_in_vld_d2        = 'd0 ; 
reg                                             r_wr_in_vld_d3        = 'd0 ; 
reg                                             r_wr_in_vld_d4        = 'd0 ; 
reg           [LP_IRQ_WDT_NUM_DW -1:0]          r_irq_wdt_cnt         = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg           [P_DFX_DW          -1:0]          r_wr_vld_cnt          = 'd0 ; 
(* dont_touch="true" *)(* MARK_DEBUG="true" *)reg           [P_DFX_DW          -1:0]          r_wr_invld_cnt        = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//************************************ inst port ************************************//
wire          [P_DATA_WIDTH -1:0]          w_recv_data_d4  ; 

//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//##[1]
always@(posedge clk) begin
  r_pic_sof_rdy    <= (rst || cfg_dma_sch.usr_rst || i_sys_stop || o_ddr_wr_req) ? 'd0 : (cfg_dma_sch.work_busy && i_pic_sof) ? 'd1 : r_pic_sof_rdy;
  r_ddr_start_rdy  <= (cfg_dma_sch.usr_rst || i_sys_stop || o_ddr_wr_req) ? 'd0 : (cfg_dma_sch.work_start || i_ddr_wr_done) ? 'd1 : r_ddr_start_rdy;
end

always@(posedge clk) begin
  r_fill_flg        <= cfg_dma_sch.work_start && (cfg_dma_sch.cfg_data_byte != cfg_dma_sch.cfg_wr_byte);
  r_addr_update_flg <= (o_ddr_irq_cnt[1:0] == 'd3);
  r_packaddr_update_flg <= (o_ddr_irq_cnt[1:0] == 'd0);
  work_start_d1   <= cfg_dma_sch.work_start;
end

always@(posedge clk) begin
  o_ddr_wr_req <= o_ddr_wr_req ? 'd0 : (r_pic_sof_rdy && r_ddr_start_rdy) ? 'd1 : o_ddr_wr_req;
end

//##[P_DATA_WIDTH32]
always@(posedge clk) begin
  if(cfg_dma_sch.work_start || cfg_dma_sch.usr_rst) begin
    o_ddr_irq_cnt <= 'd0;
  end
  else if(i_ddr_wr_done) begin
    o_ddr_irq_cnt <= o_ddr_irq_cnt + 'd1;
  end
  else begin
    o_ddr_irq_cnt <= o_ddr_irq_cnt;
  end
end

always@(posedge clk) begin
  if((r_addr_update_flg && i_ddr_wr_done) || work_start_d1 || cfg_dma_sch.usr_rst) begin
    r_ddr_wr_addr_base <= cfg_dma_sch.cfg_wr_baseaddr;
  end
  else if(i_ddr_wr_done) begin
    r_ddr_wr_addr_base <= r_ddr_wr_addr_base + cfg_dma_sch.cfg_wr_byte;
  end
  else begin
    r_ddr_wr_addr_base <= r_ddr_wr_addr_base;
  end
end

always@(posedge clk) begin
  if((r_packaddr_update_flg && i_ddr_wr_done ) || cfg_dma_sch.usr_rst) begin
    cfg_dma_sch.irq_pack_baseaddr <= cfg_dma_sch.cfg_wr_baseaddr;
  end
  else if(i_ddr_wr_done) begin
    cfg_dma_sch.irq_pack_baseaddr <= cfg_dma_sch.irq_pack_baseaddr + cfg_dma_sch.cfg_wr_byte;
  end
  else begin
    cfg_dma_sch.irq_pack_baseaddr <= cfg_dma_sch.irq_pack_baseaddr;
  end
end

assign o_ddr_wr_sof = i_ddr_wr_acp;
assign o_ddr_wr_addr_base  = r_ddr_wr_addr_base;

//##[1]
assign o_ddr_data_in_vld = r_wr_in_vld_d3;

cbb_ssrl #(
//     .P_SRL_TYPE ( LP_SRL_TYPE ),
     .P_SRL_NUM ( 4            ),
     .P_SRL_DW  ( P_DATA_WIDTH )
)
u000_cbb_ssrl
(
     .clk   ( clk            ),//[ I] ,        1-bit
     .i_src ( i_recv_data    ),//[ I] , P_SRC_DW-bit
     .o_dst ( w_recv_data_d4 ) //[ O] , P_DST_DW-bit
);

//##[P_DATA_WIDTH]
assign o_ddr_data_in = w_recv_data_d4;

//##[1]
always@(posedge clk) begin
  r_fill_zero_sof <= r_fill_flg && (r_wr_byte_cnt == cfg_dma_sch.cfg_data_byte);
  r_fill_zero_eof <= (r_wr_byte_cnt == (cfg_dma_sch.cfg_wr_byte - 'd2));
end

//##[P_DATA_WIDTH32]
always @(posedge clk) begin
  if(cfg_dma_sch.usr_rst || r_fill_zero_eof) begin
    r_wr_byte_cnt <= 'd0;
  end
  else if(i_recv_data_vld || r_fill_vld) begin
    r_wr_byte_cnt <= r_wr_byte_cnt + 'd1;
  end
  else begin
    r_wr_byte_cnt <= r_wr_byte_cnt;
  end
end

//##[1]
always@(posedge clk) begin
  r_fill_vld <= (cfg_dma_sch.usr_rst || r_fill_zero_eof) ? 'd0 : (r_fill_zero_sof) ? 'd1 : r_fill_vld;
end

always@(posedge clk) begin
  r_wr_in_vld    <= (i_recv_data_vld | r_fill_vld);
  r_wr_in_vld_d1 <= r_wr_in_vld;
  r_wr_in_vld_d2 <= r_wr_in_vld_d1;
  r_wr_in_vld_d3 <= r_wr_in_vld_d2;
  r_wr_in_vld_d4 <= r_wr_in_vld_d3;
end

//##[LP_IRQ_WDT_NUM_DW]
always@(posedge clk) begin
  if(cfg_dma_sch.usr_rst || (r_irq_wdt_cnt == LP_IRQ_WDT_NUM)) begin
    r_irq_wdt_cnt <= 'd0;
  end
  else if(i_ddr_wr_done) begin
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
  o_ddr_irq  <= (|r_irq_wdt_cnt);
end

always@(posedge clk) begin
  o_dfx_wr_byte_err <= cfg_dma_sch.work_start && (cfg_dma_sch.cfg_wr_byte < cfg_dma_sch.cfg_data_byte);
end

//##[P_DFX_DW]
always @(posedge clk) begin
  if(r_wr_in_vld_d2 && (!r_wr_in_vld_d3)) begin
    r_wr_vld_cnt <= 'd0;
  end
  else if(i_ddr_wr_busy && o_ddr_data_in_vld) begin
    r_wr_vld_cnt <= r_wr_vld_cnt + 'd1;
  end    
  else begin
    r_wr_vld_cnt <= r_wr_vld_cnt;
  end
end

always @(posedge clk) begin
  if(o_dfx_ddr_timeout_err || (r_wr_in_vld_d3 && (!r_wr_in_vld_d2))) begin
    r_wr_invld_cnt <= 'd0;
  end
  else if(i_ddr_wr_busy && (!o_ddr_data_in_vld)) begin
    r_wr_invld_cnt <= r_wr_invld_cnt + 'd1;
  end    
  else begin
    r_wr_invld_cnt <= r_wr_invld_cnt;
  end
end

always@(posedge clk) begin
  if(cfg_dma_sch.work_start) begin
    o_dfx_max_vld_time <= 'd0;
  end
  else if(r_wr_in_vld_d4 && (!r_wr_in_vld_d3) && (r_wr_vld_cnt >= o_dfx_max_vld_time)) begin
    o_dfx_max_vld_time <= r_wr_vld_cnt;
  end
  else begin
    o_dfx_max_vld_time <= o_dfx_max_vld_time;
  end
end

always@(posedge clk) begin
  if(cfg_dma_sch.work_start) begin
    o_dfx_min_vld_time <= {P_DFX_DW{1'b1}};
  end
  else if(r_wr_in_vld_d4 && (!r_wr_in_vld_d3) && (r_wr_vld_cnt <= o_dfx_min_vld_time)) begin
    o_dfx_min_vld_time <= r_wr_vld_cnt;
  end
  else begin
    o_dfx_min_vld_time <= o_dfx_min_vld_time;
  end
end

always@(posedge clk) begin
  if(cfg_dma_sch.work_start) begin
    o_dfx_max_invld_time <= 'd0;
  end
  else if(r_wr_in_vld_d3 && (!r_wr_in_vld_d4) && (r_wr_invld_cnt >= o_dfx_max_invld_time)) begin
    o_dfx_max_invld_time <= r_wr_invld_cnt;
  end
  else begin
    o_dfx_max_invld_time <= o_dfx_max_invld_time;
  end
end

always@(posedge clk) begin
  if(cfg_dma_sch.work_start) begin
    o_dfx_min_invld_time <= {P_DFX_DW{1'b1}};
  end
  else if(r_wr_in_vld_d3 && (!r_wr_in_vld_d4) && (r_wr_invld_cnt <= o_dfx_min_invld_time)) begin
    o_dfx_min_invld_time <= r_wr_invld_cnt;
  end
  else begin
    o_dfx_min_invld_time <= o_dfx_min_invld_time;
  end
end

always@(posedge clk) begin
  o_dfx_ddr_timeout_err <= (r_wr_invld_cnt == LP_1MS_NUM*P_TIMEOUT_SET);
end

endmodule 
