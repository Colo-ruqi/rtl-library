//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/09/27 14:06
//File Name:    spi_slave_v3.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition: Support clk to be more than 8 times the i_sck frequency;
//               i_tx_en is real-time to user to decide when tx data,recommend assert at the last sample_edge before the launch time you want;
//               user can assert i_tx_en when detect i_cs last sample edge immediately or last o_rx_vld immediately

//               i_multi_io_en is real-time to user to decide when tx data in multi io,recommend assert as fast as u can;
//               during i_cs=0 and I_TX_EN=0!!!(use for flash),every i_sck will sample bit to rx data;
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module spi_slave_v3
#(
  parameter          CPOL       = 0       , //clk default level
  parameter          CPHA       = 1       , //data sample edge,0:first edge capture,1:first edge launch
  parameter          SIO_TYPE   = "normal", //support "IO","normal"
  parameter          SIO_DW     = 4       , 
  parameter          TX_DATA_DW = 8       , 
  parameter          RX_DATA_DW = 16      , 
  parameter          MSB        = 1
)
(
  input                                           clk                , 
  input                                           rst                , 

  input                                           i_multi_io_en      , //real-time
  input                                           i_tx_en            , //real-time
  output                                          o_spi_busy         , 
  output                                          o_eof              , 
  input                                           i_tx_vld           , 
  input                [TX_DATA_DW -1:0]          i_tx_data          , 
  output reg                                      o_tx_rdy      = 'd0, 
  output reg                                      o_rx_vld      = 'd0, 
  output reg           [RX_DATA_DW -1:0]          o_rx_data          , 

  input                                           i_sck              , 
  input                                           i_cs               , 
  inout                [SIO_DW     -1:0]          io_sio
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_TX_BIT_CNT_DW  = $clog2(TX_DATA_DW+1)       ; 
localparam          LP_MTX_BIT_CNT_DW = $clog2(TX_DATA_DW/SIO_DW+1); 
localparam          LP_RX_BIT_CNT_DW  = $clog2(RX_DATA_DW+1)       ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                             s_sck_cdc     = 'd0 ; 
reg                                             s_sck_sync    = 'd0 ; 
reg                                             s_sck_sync_d  = 'd0 ; 
reg                                             s_cs_cdc      = 'd0 ; 
reg                                             s_cs_sync     = 'd0 ; 
reg                                             s_cs_sync_d   = 'd0 ; 
reg           [SIO_DW            -1:0]          s_sio_cdc     = 'd0 ; 
reg           [SIO_DW            -1:0]          s_sio_sync    = 'd0 ; 
reg           [LP_RX_BIT_CNT_DW  -1:0]          s_rx_bit_cnt  = 'd0 ; 
reg           [LP_TX_BIT_CNT_DW  -1:0]          s_tx_bit_cnt  = 'd0 ; 
reg           [LP_MTX_BIT_CNT_DW -1:0]          s_mtx_bit_cnt = 'd0 ; 
reg           [TX_DATA_DW        -1:0]          s_tx_dat_reg  = 'd0 ; 
reg           [SIO_DW            -1:0]          s_miso        = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                                           s_sck_pos         ; 
wire                                           s_sck_neg         ; 
wire                                           s_cs_pos          ; 
wire                                           s_cs_neg          ; 
wire                                           s_sample_edge     ; 
wire                                           s_launch_edge     ; 
wire          [LP_RX_BIT_CNT_DW -1:0]          s_rx_bit_boundary ; 
wire                                           s_oe              ; 
 
//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
//[1]
always@(posedge clk)
begin
  s_sck_cdc    <= rst ? 'd0 : i_sck;
  s_sck_sync   <= rst ? 'd0 : s_sck_cdc;
  s_sck_sync_d <= rst ? 'd0 : s_sck_sync;

  s_cs_cdc    <= rst ? 'd0 : i_cs;
  s_cs_sync   <= rst ? 'd0 : s_cs_cdc;
  s_cs_sync_d <= rst ? 'd0 : s_cs_sync;
end

//[SIO_DW]
always@(posedge clk)
begin
  s_sio_cdc  <= io_sio;
  s_sio_sync <= s_sio_cdc;
end

//[1]
assign  s_sck_pos = s_sck_sync & (~s_sck_sync_d);
assign  s_sck_neg = s_sck_sync_d & (~s_sck_sync);

assign  s_cs_pos = s_cs_sync & (~s_cs_sync_d);
assign  s_cs_neg = s_cs_sync_d & (~s_cs_sync);

generate
  if(((!CPOL) && (!CPHA)) || (CPOL && CPHA)) begin
    assign  s_sample_edge = s_sck_pos;
    assign  s_launch_edge = s_sck_neg;
  end
  else begin
    assign  s_sample_edge = s_sck_neg;
    assign  s_launch_edge = s_sck_pos;
  end
endgenerate

//[LP_RX_BIT_CNT_DW]
assign  s_rx_bit_boundary = i_multi_io_en ? (RX_DATA_DW/SIO_DW) : RX_DATA_DW;

always@(posedge clk)
begin
  if(rst || s_cs_sync || (s_rx_bit_cnt == s_rx_bit_boundary)) begin
    s_rx_bit_cnt <= 'd0;
  end
  else if(s_sample_edge) begin
    s_rx_bit_cnt <= s_rx_bit_cnt + 'd1;
  end
  else begin
    s_rx_bit_cnt <= s_rx_bit_cnt;
  end
end

//[LP_TX_BIT_CNT_DW]
always@(posedge clk)
begin
  if(rst || s_cs_sync || (s_tx_bit_cnt == TX_DATA_DW)) begin
    s_tx_bit_cnt <= 'd0;
  end
  else if(s_launch_edge && i_tx_en) begin
    s_tx_bit_cnt <= s_tx_bit_cnt + 'd1;
  end
  else begin
    s_tx_bit_cnt <= s_tx_bit_cnt;
  end
end

//[LP_MTX_BIT_CNT_DW]
always@(posedge clk)
begin
  if(rst || s_cs_sync || (s_mtx_bit_cnt == TX_DATA_DW/SIO_DW)) begin
    s_mtx_bit_cnt <= 'd0;
  end
  else if(s_launch_edge && i_tx_en) begin
    s_mtx_bit_cnt <= s_mtx_bit_cnt + 'd1;
  end
  else begin
    s_mtx_bit_cnt <= s_mtx_bit_cnt;
  end
end

//[1]
always@(posedge clk)
begin
  if(rst || s_cs_sync || (o_tx_rdy && i_tx_vld)) begin
    o_tx_rdy <= 'd0;
  end
  else if(s_cs_neg) begin
    o_tx_rdy <= 'd1;
  end
  else if(i_multi_io_en && (s_mtx_bit_cnt == (TX_DATA_DW/SIO_DW-1)) && s_launch_edge) begin
    o_tx_rdy <= 'd1;
  end
  else if((s_tx_bit_cnt == (TX_DATA_DW-1)) && s_launch_edge) begin
    o_tx_rdy <= 'd1;
  end
  else begin
    o_tx_rdy <= o_tx_rdy;
  end
end

always@(posedge clk)
begin
  if(rst || s_cs_sync || i_tx_en) begin
    o_rx_vld <= 'd0;
  end
  else if(s_sample_edge && (s_rx_bit_cnt == (s_rx_bit_boundary-'d1))) begin
    o_rx_vld <= 'd1;
  end
  else begin
    o_rx_vld <= 'd0;
  end
end

assign  o_spi_busy = ~s_cs_sync;
assign  o_eof = s_cs_pos;

generate
  if(MSB) begin
    //[RX_DATA_DW]
    always@(posedge clk)
    begin
      if(s_sample_edge && (!s_cs_sync)) begin
        if(i_multi_io_en) begin
          o_rx_data <= {o_rx_data[RX_DATA_DW-1-SIO_DW:0], s_sio_sync};
        end
        else begin
          o_rx_data <= {o_rx_data[RX_DATA_DW-2:0], s_sio_sync[0]};
        end
      end
      else begin
        o_rx_data <= o_rx_data;
      end
    end

    //[TX_DATA_DW]
    always@(posedge clk)
    begin
//      if(o_tx_rdy && i_tx_vld) begin
      if(i_tx_vld) begin
        s_tx_dat_reg <= i_tx_data;
      end
      else if(i_multi_io_en && s_launch_edge && i_tx_en && (!s_cs_sync)) begin
        s_tx_dat_reg <= {s_tx_dat_reg[TX_DATA_DW-1-SIO_DW:0], {SIO_DW{1'b0}}};
      end
      else if(s_launch_edge && i_tx_en && (!s_cs_sync)) begin
        s_tx_dat_reg <= {s_tx_dat_reg[TX_DATA_DW-2:0], 1'b0};
      end
      else begin
        s_tx_dat_reg <= s_tx_dat_reg;
      end
    end

    //[SIO_DW]
    always@(posedge clk)
    begin
      if(s_cs_sync) begin
        s_miso <= 'd0;
      end
      else if(s_launch_edge && i_tx_en && (!s_cs_sync)) begin
        if(i_multi_io_en) begin
          s_miso <= s_tx_dat_reg[TX_DATA_DW-1 -: SIO_DW];
        end
        else begin
          s_miso <= {{(SIO_DW-2){1'b0}}, s_tx_dat_reg[TX_DATA_DW-1],1'b0};
        end
      end
      else begin
        s_miso <= s_miso;
      end
    end

  end
  else begin
    always@(posedge clk)
    begin
      if(s_sample_edge && (!s_cs_sync)) begin
        if(i_multi_io_en) begin
          o_rx_data <= {s_sio_sync, o_rx_data[RX_DATA_DW-1:SIO_DW]};
        end
        else begin
          o_rx_data <= {s_sio_sync[0], o_rx_data[RX_DATA_DW-1:1]};
        end
      end
      else begin
        o_rx_data <= o_rx_data;
      end
    end

    always@(posedge clk)
    begin
//      if(o_tx_rdy && i_tx_vld) begin
      if(i_tx_vld) begin
        s_tx_dat_reg <= i_tx_data;
      end
      else if(s_launch_edge && i_tx_en && (!s_cs_sync)) begin
        s_tx_dat_reg <= {1'b0, s_tx_dat_reg[TX_DATA_DW-1:1]};
      end
      else begin
        s_tx_dat_reg <= s_tx_dat_reg;
      end
    end

    always@(posedge clk)
    begin
      if(s_cs_sync) begin
        s_miso <= 'd0;
      end
      else if(s_launch_edge && i_tx_en && (!s_cs_sync)) begin
        if(i_multi_io_en) begin
          s_miso <= s_tx_dat_reg[0 +: SIO_DW];
        end
        else begin
          s_miso <= {{(SIO_DW-2){1'b0}}, s_tx_dat_reg[0],1'b0};
        end
      end
      else begin
        s_miso <= s_miso;
      end
    end

  end
endgenerate

genvar i;
generate
  if(SIO_TYPE == "normal") begin
    assign  io_sio[0] = 1'bz;//mosi
    assign  io_sio[1] = s_miso  ;//miso
    assign  io_sio[SIO_DW-1:2] = {(SIO_DW-2){1'bz}};//miso
  end
  else if(SIO_TYPE == "IO") begin
    //[1]
    assign  s_oe = i_tx_en;

//    assign  io_sio = s_oe ? s_miso : {SIO_DW{1'bz}};

    for(i=0;i<SIO_DW;i=i+1) begin
      if(i==1) begin
        assign  io_sio[i] = s_oe ? s_miso[i] : 1'bz;
      end
      else begin
        assign  io_sio[i] = (s_oe && i_multi_io_en) ? s_miso[i] : 1'bz;
      end
    end

  end
endgenerate

endmodule
