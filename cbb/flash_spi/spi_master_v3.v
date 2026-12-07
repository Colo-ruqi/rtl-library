//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/09/27 14:06
//File Name:    spi_master_v3.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition: NOT SUPPORT MULTI IO WRITE,but support multi io read
//               if CPHA=0,io_sio will switch to input at the (i_rd_start_bit-1)th SCK's launch edge
//               SO,MAKE SURE i_rd_start_bit lager than i_sck_num if you only want to operate write ***

//               if CPHA=1,io_sio will switch to input at the (i_rd_start_bit)th SCK's launch edge
//               SO,MAKE SURE i_rd_start_bit lager or equal i_sck_num if you only want to operate write ***

//               i_wr_vld must be asserted for the first FRQ_DIV cycles when o_wr_rdy=1
//               first i_wr_vld should assert after or at the same time with i_sof,then o_wr_rdy will work right
//Dependencies:
//Revision:      V0.01 , File Created
//               V2.0  ,set i_multi_io_mode=1:use for flash,only use io_sio[0] for write,use io_sio[SIO_DW-1:0] use for read
//                      support normal spi protocol by set i_multi_io_mode=0,sio[0]=mosi,sio[1]=miso,sio[SIO_DW -1:2] discard
//                      becareful,when SIO_TYPE set "normal",i_multi_io_mode must set 0
//               V3.0  ,set i_multi_io_mode=1:use for flash,use io_sio[SIO_DW-1:0] write and read
//                      support normal spi protocol by set i_multi_io_mode=0,sio[0]=mosi,sio[1]=miso,sio[SIO_DW -1:2] discard
//                      becareful,when SIO_TYPE set "normal",i_multi_io_mode must set 0
//Additional Comments
////////////////////////////////////////////////////////////
//`define SPI_MST_DBG
module spi_master_v3
#(
  parameter          FRQ_DIV     = 4       , //support >=2
  parameter          CPOL        = 0       , //clk default level
  parameter          CPHA        = 1       , //data sample edge,0:first edge capture,1:first edge launch
  parameter          SIO_TYPE    = "normal", //support "IO","normal"
  parameter          SIO_DW      = 4       , 
  parameter          WR_DATA_DW  = 8       , 
  parameter          RD_DATA_DW  = 16      , 
  parameter          USR_NUM_DW  = 8       , 
  parameter          CS_INTERVAL = FRQ_DIV , //cs posedge and negedge min interval,unit: clk cycle
  parameter          MSB         = 1
)
(
  input                                           clk                   , 
  input                                           rst                   , 

  input                                           i_sof                 , 
  input                [USR_NUM_DW -1:0]          i_wr_num              , 
  input                                           i_multi_io_mode       , 
  input                [USR_NUM_DW -1:0]          i_rd_start_bit        , 
  input                [USR_NUM_DW -1:0]          i_sck_num             , 
  output reg                                      o_spi_busy      = 'd0 , 
  output reg                                      o_eof                 , 
  input                                           i_wr_vld              , 
  input                [WR_DATA_DW -1:0]          i_wr_data             , 
  output reg                                      o_wr_rdy        = 'd0 , 
  output reg                                      o_rd_vld        = 'd0 , 
  output reg           [RD_DATA_DW -1:0]          o_rd_data             , 

`ifdef SPI_MST_DBG (* MARK_DEBUG="true" *) `endif   output reg                                      o_sck           = CPOL, 
`ifdef SPI_MST_DBG (* MARK_DEBUG="true" *) `endif   output reg                                      o_cs            = 'd1 , 
  inout                [SIO_DW     -1:0]          io_sio
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_SAMPLE_EDGE4 = CPHA ? (FRQ_DIV*3/4-1) : (FRQ_DIV/4-1)            ; 
localparam          LP_LAUNCH_EDGE4 = CPHA ? (FRQ_DIV/4-1) : (FRQ_DIV*3/4-1)            ; 
localparam          LP_SAMPLE_EDGE2 = CPHA ? FRQ_DIV/2 : 0                              ; 
localparam          LP_LAUNCH_EDGE2 = CPHA ? 0 : FRQ_DIV/2                              ; 
localparam          LP_SAMPLE_EDGE  = (FRQ_DIV <= 3) ? LP_SAMPLE_EDGE2 : LP_SAMPLE_EDGE4; 
localparam          LP_LAUNCH_EDGE  = (FRQ_DIV <= 3) ? LP_LAUNCH_EDGE2 : LP_LAUNCH_EDGE4; 
localparam          LP_SCK_CNT_DW   = $clog2(FRQ_DIV)                                   ; 
localparam          LP_WR_CNT_DW    = $clog2(WR_DATA_DW+1)                              ; 
localparam          LP_RD1_CNT_DW   = $clog2(RD_DATA_DW+1)                              ; 
localparam          LP_RD2_CNT_DW   = $clog2(RD_DATA_DW/SIO_DW+1)                       ; 
localparam          LP_WAIT_CNT_DW  = $clog2(CS_INTERVAL); 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                          s_sof_d1        = 'd0 ; 
reg                                          s_wr_vld_d1     = 'd0 ; 
reg                                          s_wr_flg        = 'd0 ; 
reg                                          s_cnt_flg       = 'd0 ; 
reg                                          s_cnt_flg_d1    = 'd0 ; 
reg                                          s_spi_done      = 'd0 ; 
reg                                          s_mode_reg      = 'd0 ; 
reg           [USR_NUM_DW     -1:0]          s_wr_num_reg    = 'd0 ; 
reg           [USR_NUM_DW     -1:0]          s_sck_num_reg   = 'd0 ; 
reg           [USR_NUM_DW     -1:0]          s_rd_start_reg  = 'd0 ; 
reg           [USR_NUM_DW     -1:0]          s_wr_cnt        = 'd0 ; 
reg           [LP_WR_CNT_DW   -1:0]          s_wr_bit_cnt    = 'd0 ; 
reg           [LP_RD1_CNT_DW  -1:0]          s_rd_bit_cnt    = 'd0 ; 
reg           [USR_NUM_DW     -1:0]          s_sck_cnt       = 'd0 ; 
reg           [LP_SCK_CNT_DW  -1:0]          s_clk_cnt       = 'd0 ; 
`ifdef SPI_MST_DBG (* MARK_DEBUG="true" *) `endif reg                                          s_oe            = 'd0 ; 
reg           [WR_DATA_DW     -1:0]          s_wr_dat_reg    = 'd0 ; 
`ifdef SPI_MST_DBG (* MARK_DEBUG="true" *) `endif reg           [SIO_DW         -1:0]          s_mosi          = 'd0 ; 
reg           [LP_WAIT_CNT_DW -1:0]          s_end_cnt       = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
`ifdef SPI_MST_DBG (* MARK_DEBUG="true" *) `endif wire          [SIO_DW     -1:0]            s_sio     ; 
`ifdef SPI_MST_DBG (* MARK_DEBUG="true" *) `endif wire          [SIO_DW     -1:0]            s_oe_sio  ; 
wire                                       s_sample_edge     ; 
wire                                       s_launch_edge     ; 
wire          [LP_WR_CNT_DW -1:0]          s_wr_bit_boundary ; 
wire                                       s_sck_cycle_end   ; 
wire                                       s_rdy_pos         ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//[1]
always@(posedge clk)
begin
  s_sof_d1 <= i_sof;
  s_wr_vld_d1 <= i_wr_vld;
end

assign  s_sample_edge = s_cnt_flg && (s_clk_cnt == LP_SAMPLE_EDGE);

generate
  if(CPHA) begin
    assign  s_launch_edge = s_cnt_flg && (s_clk_cnt == LP_LAUNCH_EDGE);
  end
  else begin
    assign  s_launch_edge = (s_cnt_flg && (s_clk_cnt == LP_LAUNCH_EDGE)) || ((!s_cnt_flg) && s_wr_vld_d1);
  end
endgenerate

always@(posedge clk)
begin
  if(rst || (!o_spi_busy)) begin
    s_wr_flg <= 'd0;
  end
  else if((s_clk_cnt == LP_LAUNCH_EDGE) && (s_wr_cnt == s_wr_num_reg)) begin
    s_wr_flg <= 'd0;
  end
  else if(s_sof_d1 && (s_wr_num_reg != {USR_NUM_DW{1'b1}})) begin
    s_wr_flg <= 'd1;
  end
  else begin
    s_wr_flg <= s_wr_flg;
  end
end

always@(posedge clk)
begin
  if(rst || (s_sck_cycle_end && (s_sck_cnt == s_sck_num_reg)) || (!o_spi_busy)) begin
    s_cnt_flg <= 'd0;
  end
  //until wr data exist assert after sof,if no wr data ,start immediately
  else if((s_sof_d1 && (s_wr_num_reg == {USR_NUM_DW{1'b1}})) || (s_wr_flg && (!o_wr_rdy))) begin
    s_cnt_flg <= 'd1;
  end
  else begin
    s_cnt_flg <= s_cnt_flg;
  end
end

always@(posedge clk)
begin
  o_spi_busy <= (rst || o_eof) ? 'd0 : (i_sof && (i_sck_num != 'd0)) ? 'd1 : o_spi_busy;
end

always@(posedge clk)
begin
  s_cnt_flg_d1 <= s_cnt_flg;
  s_spi_done   <= s_cnt_flg_d1 & (~s_cnt_flg);
end

always@(posedge clk)
begin
  s_mode_reg   <= i_sof ? i_multi_io_mode : s_mode_reg;
end

//[USR_NUM_DW]
always@(posedge clk)
begin
  s_wr_num_reg   <= i_sof ? (i_wr_num - 'd1) : s_wr_num_reg;
  s_sck_num_reg  <= i_sof ? i_sck_num : s_sck_num_reg;
  s_rd_start_reg <= i_sof ? i_rd_start_bit : s_rd_start_reg;
end

always@(posedge clk)
begin
  if(rst || (!o_spi_busy)) begin
    s_wr_cnt <= 'd0;
  end
  else if(s_launch_edge && (s_wr_bit_cnt == s_wr_bit_boundary-1)) begin
    s_wr_cnt <= s_wr_cnt + 'd1;
  end
  else begin
    s_wr_cnt <= s_wr_cnt;
  end
end

//[LP_WR_CNT_DW]
always@(posedge clk)
begin
  if(rst || (!o_spi_busy)) begin
    s_wr_bit_cnt <= 'd0;
  end
  else if(s_wr_bit_cnt == s_wr_bit_boundary) begin
    s_wr_bit_cnt <= 'd0;
  end
  else if(s_launch_edge) begin
    s_wr_bit_cnt <= s_wr_bit_cnt + 'd1;
  end
  else begin
    s_wr_bit_cnt <= s_wr_bit_cnt;
  end
end

assign  s_wr_bit_boundary = s_mode_reg ? (WR_DATA_DW/SIO_DW) : WR_DATA_DW;

//[LP_RD1_CNT_DW]
always@(posedge clk)
begin
  if(rst || (!o_spi_busy)) begin
    s_rd_bit_cnt <= 'd0;
  end
  else if(((!s_mode_reg) && (s_rd_bit_cnt == RD_DATA_DW)) || (s_mode_reg && (s_rd_bit_cnt == RD_DATA_DW/SIO_DW))) begin
    s_rd_bit_cnt <= 'd0;
  end
  else if(s_sck_cnt >= s_rd_start_reg) begin
    if(s_sample_edge) begin
      s_rd_bit_cnt <= s_rd_bit_cnt + 'd1;
    end
    else begin
      s_rd_bit_cnt <= s_rd_bit_cnt;
    end
  end
  else begin
    s_rd_bit_cnt <= s_rd_bit_cnt;
  end
end

//[USR_NUM_DW]
always@(posedge clk)
begin
  if(rst || (!o_spi_busy)) begin
    s_sck_cnt <= 'd0;
  end
  else if(s_sof_d1 && (s_sck_num_reg != 'd0)) begin
    s_sck_cnt <= 'd1;
  end
  else if(s_sck_cycle_end) begin
    s_sck_cnt <= s_sck_cnt + 'd1;
  end
  else begin
    s_sck_cnt <= s_sck_cnt;
  end
end

//[LP_SCK_CNT_DW]
always@(posedge clk)
begin
  if(rst || (!s_cnt_flg)) begin
    s_clk_cnt <= 'd0;
  end
  else if(s_sck_cycle_end) begin
    s_clk_cnt <= 'd0;
  end
  else if(s_cnt_flg) begin
    s_clk_cnt <= s_clk_cnt + 'd1;
  end
  else begin
    s_clk_cnt <= s_clk_cnt;
  end
end

//[1]
assign  s_sck_cycle_end = s_clk_cnt == FRQ_DIV-1;

generate
  if(LP_LAUNCH_EDGE==0) begin : u_launch0
    //[1]
    assign  s_rdy_pos = (s_cnt_flg && s_sck_cycle_end && (s_wr_bit_cnt == s_wr_bit_boundary-1));
  end
  else begin :u_launch_r
    assign  s_rdy_pos = (s_cnt_flg && (s_clk_cnt == LP_LAUNCH_EDGE-1) && (s_wr_bit_cnt == s_wr_bit_boundary-1));
  end
endgenerate

always@(posedge clk)
begin
  if(rst || i_wr_vld) begin
    o_wr_rdy <= 'd0;
  end
  else if((s_rdy_pos && (s_wr_cnt < s_wr_num_reg) && (s_wr_num_reg != {USR_NUM_DW{1'b1}})) || (i_sof && (i_wr_num != 'd0))) begin
    o_wr_rdy <= 'd1;
  end
  else begin
    o_wr_rdy <= o_wr_rdy;
  end
end

always@(posedge clk)
begin
  if((s_sck_cnt >= s_rd_start_reg) && s_sample_edge && (((!s_mode_reg) && (s_rd_bit_cnt == RD_DATA_DW-1)) || (s_mode_reg && (s_rd_bit_cnt == RD_DATA_DW/SIO_DW-1)))) begin
    o_rd_vld <= 'd1;
  end
  else begin
    o_rd_vld <= 'd0;
  end
end

genvar i;
generate
  if(SIO_TYPE == "normal") begin
    assign  io_sio[0] = s_mosi[0];//mosi
    assign  io_sio[1] = 1'bz  ;//miso
    assign  io_sio[SIO_DW-1:2] = {(SIO_DW-2){1'bz}}  ;//miso
  end
  else if(SIO_TYPE == "IO") begin

    if(CPHA) begin
      always@(posedge clk)
      begin
        if(((s_sck_cnt == s_rd_start_reg) && (s_clk_cnt == LP_LAUNCH_EDGE)) || (!o_spi_busy)) begin
          s_oe <= 'd0;
        end
        else if((!s_cnt_flg) && s_wr_vld_d1 && (s_rd_start_reg > 'd1)) begin
          s_oe <= 'd1;
        end
        else begin
          s_oe <= s_oe;
        end
      end
    end
    else begin
      always@(posedge clk)
      begin
        if(((s_sck_cnt == (s_rd_start_reg-'d1)) && (s_clk_cnt == LP_LAUNCH_EDGE)) || (!o_spi_busy)) begin
          s_oe <= 'd0;
        end
        else if((!s_cnt_flg) && s_wr_vld_d1 && (s_rd_start_reg > 'd1)) begin
          s_oe <= 'd1;
        end
        else begin
          s_oe <= s_oe;
        end
      end
    end

    for(i = 0 ; i < SIO_DW; i = i + 1) begin
      if(i==0) begin
        assign  s_oe_sio[i] = s_oe;
      end
      else begin
        assign  s_oe_sio[i] = s_mode_reg & s_oe;
//        assign  s_oe_sio[i] = s_oe;//error,flash will hold
      end

      IOBUF #(
         .DRIVE(12), // Specify the output drive strength
         .IBUF_LOW_PWR("TRUE"),  // Low Power - "TRUE", High Performance = "FALSE" 
         .IOSTANDARD("DEFAULT"), // Specify the I/O standard
         .SLEW("SLOW") // Specify the output slew rate
      ) IOBUF_inst (
         .O(s_sio[i]),     // Buffer output
         .IO(io_sio[i]),   // Buffer inout port (connect directly to top-level port)
         .I(s_mosi[i]),     // Buffer input
         .T(~s_oe_sio[i])      // 3-state enable input, high=input, low=output
      );

//      assign  io_sio = s_oe_sio[i] ? s_mosi[i] : 1'bz;
    end

//    assign  io_sio = s_oe ? s_mosi : {SIO_DW{1'bz}};
  end
endgenerate

generate
  if(MSB) begin

    //[RD_DATA_DW]
    always@(posedge clk)
    begin
      if((s_sck_cnt >= s_rd_start_reg) && s_sample_edge) begin
        if(s_mode_reg) begin
          o_rd_data <= {o_rd_data[RD_DATA_DW-1-SIO_DW:0], s_sio};
        end
        else begin
          o_rd_data <= {o_rd_data[RD_DATA_DW-2:0], s_sio[1]};
        end
      end
      else begin
        o_rd_data <= o_rd_data;
      end
    end

    //[WR_DATA_DW]
    always@(posedge clk)
    begin
//      if(o_wr_rdy && i_wr_vld) begin
      if(i_wr_vld) begin
        s_wr_dat_reg <= i_wr_data;
      end
      else if(s_launch_edge) begin
        if(s_mode_reg) begin
          s_wr_dat_reg <= {s_wr_dat_reg[WR_DATA_DW-1-SIO_DW:0], {SIO_DW{1'b0}}};
        end
        else begin
          s_wr_dat_reg <= {s_wr_dat_reg[WR_DATA_DW-2:0], 1'b0};
        end
      end
      else begin
        s_wr_dat_reg <= s_wr_dat_reg;
      end
    end

    //[SIO_DW]
    always@(posedge clk)
    begin
      if(o_cs) begin
        s_mosi <= 'd0;
      end
      else if(s_launch_edge) begin
        if(s_mode_reg) begin
          s_mosi <= s_wr_dat_reg[WR_DATA_DW-1 -: SIO_DW];
        end
        else begin
          s_mosi <= {{(SIO_DW-1){1'b0}}, s_wr_dat_reg[WR_DATA_DW-1]};
        end
      end
      else begin
        s_mosi <= s_mosi;
      end
    end

  end
  else begin

    always@(posedge clk)
    begin
      if((s_sck_cnt >= s_rd_start_reg) && s_sample_edge) begin
        if(s_mode_reg) begin
          o_rd_data <= {s_sio, o_rd_data[RD_DATA_DW-1:SIO_DW]};
        end
        else begin
          o_rd_data <= {s_sio[1], o_rd_data[RD_DATA_DW-1:1]};
        end
      end
      else begin
        o_rd_data <= o_rd_data;
      end
    end

    always@(posedge clk)
    begin
//      if(o_wr_rdy && i_wr_vld) begin
      if(i_wr_vld) begin
        s_wr_dat_reg <= i_wr_data;
      end
      else if(s_launch_edge) begin
        if(s_mode_reg) begin
          s_wr_dat_reg <= {{SIO_DW{1'b0}}, s_wr_dat_reg[WR_DATA_DW-1:SIO_DW]};
        end
        else begin
          s_wr_dat_reg <= {1'b0, s_wr_dat_reg[WR_DATA_DW-1:1]};
        end
      end
      else begin
        s_wr_dat_reg <= s_wr_dat_reg;
      end
    end

    always@(posedge clk)
    begin
      if(o_cs) begin
        s_mosi <= 'd0;
      end
      else if(s_launch_edge) begin
        if(s_mode_reg) begin
          s_mosi <= s_wr_dat_reg[0 +: SIO_DW];
        end
        else begin
          s_mosi <= {{(SIO_DW-1){1'b0}}, s_wr_dat_reg[0]};
        end
      end
      else begin
        s_mosi <= s_mosi;
      end
    end

  end
endgenerate

always@(posedge clk)
begin
  o_sck <= rst ? CPOL : (s_cnt_flg && ((s_clk_cnt == LP_LAUNCH_EDGE) || (s_clk_cnt == LP_SAMPLE_EDGE))) ? ~o_sck : o_sck;
end

always@(posedge clk)
begin
  o_cs <= (rst || s_spi_done) ? 'd1 : (i_sof && (i_sck_num != 'd0)) ? 'd0 : o_cs;
end

//[LP_WAIT_CNT_DW]
always@(posedge clk)
begin
  if(rst || (s_end_cnt == (CS_INTERVAL-1))) begin
    s_end_cnt <= 'd0;
  end
  else if(s_spi_done) begin
    s_end_cnt <= 'd1;
  end
  else if(|s_end_cnt) begin
    s_end_cnt <= s_end_cnt + 'd1;
  end
  else begin
    s_end_cnt <= s_end_cnt;
  end
end

always@(posedge clk)
begin
  o_eof <= (rst || o_eof) ? 'd0 : (s_end_cnt == (CS_INTERVAL-1)) ? 'd1 : o_eof;
end

endmodule
