//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/09/27 14:06
//File Name:    spi_slave.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition: Support clk to be more than 8 times the i_sck frequency;
//               i_tx_en is real-time to user to decide when tx data,recommend assert at the last sample_edge before the launch time you want;
//               user can assert i_tx_en when detect i_cs last sample edge immediately or last o_rx_vld immediately

//               during i_cs=0,every i_sck will sample bit to rx data;
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module spi_slave
#(
  parameter          CPOL       = 0 , //clk default level
  parameter          CPHA       = 1 , //data sample edge,0:first edge capture,1:first edge launch
  parameter          TX_DATA_DW = 8 , 
  parameter          RX_DATA_DW = 16, 
//  parameter          USR_NUM_DW = 8 , 
  parameter          MSB        = 1
)
(
  input                                           clk                 , 
  input                                           rst                 , 

//  input                [USR_NUM_DW -1:0]          i_rx_num            , 
//  input                [USR_NUM_DW -1:0]          i_tx_start_sck      , 
  input                                           i_tx_en             , //real-time
  output                                          o_spi_busy          , 
  output                                          o_eof               , 
  input                                           i_tx_vld            , 
  input                [TX_DATA_DW -1:0]          i_tx_data           , 
  output reg                                      o_tx_rdy       = 'd0, 
  output reg                                      o_rx_vld       = 'd0, 
  output reg           [RX_DATA_DW -1:0]          o_rx_data           , 

  input                                           i_sck               , 
  input                                           i_cs                , 
  output reg                                      o_miso         = 'd0, 
  input                                           i_mosi
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_TX_BIT_CNT_DW = $clog2(TX_DATA_DW+1); 
localparam          LP_RX_BIT_CNT_DW = $clog2(RX_DATA_DW+1); 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                            s_sck_cdc          = 'd0 ; 
reg                                            s_sck_sync         = 'd0 ; 
reg                                            s_sck_sync_d       = 'd0 ; 
reg                                            s_cs_cdc           = 'd0 ; 
reg                                            s_cs_sync          = 'd0 ; 
reg                                            s_cs_sync_d        = 'd0 ; 
reg                                            s_si_cdc           = 'd0 ; 
reg                                            s_si_sync          = 'd0 ; 
//reg           [USR_NUM_DW       -1:0]          s_rx_num_reg       = 'd0 ; 
//reg           [USR_NUM_DW       -1:0]          s_tx_start_sck_reg = 'd0 ; 
//reg           [USR_NUM_DW       -1:0]          s_sck_cnt          = 'd0 ; 
reg           [LP_RX_BIT_CNT_DW -1:0]          s_rx_bit_cnt       = 'd0 ; 
//reg           [USR_NUM_DW       -1:0]          s_rx_cnt           = 'd0 ; 
reg           [LP_TX_BIT_CNT_DW -1:0]          s_tx_bit_cnt       = 'd0 ; 
reg           [TX_DATA_DW       -1:0]          s_tx_dat_reg       = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                         s_sck_pos     ; 
wire                         s_sck_neg     ; 
wire                         s_cs_pos      ; 
wire                         s_cs_neg      ; 
wire                         s_sample_edge ; 
wire                         s_launch_edge ; 
//wire                         s_edge_2nd    ; 
 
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

  s_si_cdc    <= i_mosi;
  s_si_sync   <= s_si_cdc;
//  s_si_sync_d <= s_si_sync;
end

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

//generate
//  if(CPOL) begin
//    assign  s_edge_2nd = s_sck_pos;
//  end
//  else begin
//    assign  s_edge_2nd = s_sck_neg;
//  end
//endgenerate

////[USR_NUM_DW]
//always@(posedge clk)
//begin
//  s_rx_num_reg <= s_cs_neg ? i_rx_num : s_rx_num_reg;
//  s_tx_start_sck_reg <= s_cs_neg ? i_tx_start_sck : s_tx_start_sck_reg;
//end

////[USR_NUM_DW]
//always@(posedge clk)
//begin
//  if(rst || s_cs_sync) begin
//    s_sck_cnt <= 'd0;
//  end
//  else if(s_edge_2nd || s_cs_neg) begin
//    s_sck_cnt <= s_sck_cnt + 'd1;
//  end
//  else begin
//    s_sck_cnt <= s_sck_cnt;
//  end
//end

//[LP_RX_BIT_CNT_DW]
always@(posedge clk)
begin
  if(rst || s_cs_sync || (s_rx_bit_cnt == RX_DATA_DW)) begin
    s_rx_bit_cnt <= 'd0;
  end
  else if(s_sample_edge) begin
    s_rx_bit_cnt <= s_rx_bit_cnt + 'd1;
  end
  else begin
    s_rx_bit_cnt <= s_rx_bit_cnt;
  end
end

////[USR_NUM_DW]
//always@(posedge clk)
//begin
//  if(rst || s_cs_sync) begin
//    s_rx_cnt <= 'd0;
//  end
//  else if(s_rx_cnt >= s_rx_num_reg) begin
//    s_rx_cnt <= s_rx_cnt;
//  end
//  else if(s_sample_edge && (s_rx_bit_cnt == (RX_DATA_DW-1))) begin
//    s_rx_cnt <= s_rx_cnt + 'd1;
//  end
//  else begin
//    s_rx_cnt <= s_rx_cnt;
//  end
//end

//[LP_TX_BIT_CNT_DW]
always@(posedge clk)
begin
  if(rst || s_cs_sync || (s_tx_bit_cnt == TX_DATA_DW)) begin
    s_tx_bit_cnt <= 'd0;
  end
//  else if(s_launch_edge && (s_sck_cnt >= s_tx_start_sck_reg)) begin
  else if(s_launch_edge && i_tx_en) begin
    s_tx_bit_cnt <= s_tx_bit_cnt + 'd1;
  end
  else begin
    s_tx_bit_cnt <= s_tx_bit_cnt;
  end
end

//[1]
always@(posedge clk)
begin
  if(rst || s_cs_sync || (o_tx_rdy && i_tx_vld)) begin
    o_tx_rdy <= 'd0;
  end
  else if(s_cs_neg || ((s_tx_bit_cnt == (TX_DATA_DW-1)) && s_launch_edge)) begin
    o_tx_rdy <= 'd1;
  end
  else begin
    o_tx_rdy <= o_tx_rdy;
  end
end

always@(posedge clk)
begin
  if(rst || s_cs_sync) begin
    o_rx_vld <= 'd0;
  end
//  else if((s_rx_bit_cnt == RX_DATA_DW) && (s_rx_cnt < s_rx_num_reg)) begin
  else if(s_rx_bit_cnt == RX_DATA_DW) begin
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
        o_rx_data <= {o_rx_data[RX_DATA_DW-2:0], s_si_sync};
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
//      else if(s_launch_edge && (s_sck_cnt >= s_tx_start_sck_reg)) begin
      else if(s_launch_edge && i_tx_en && (!s_cs_sync)) begin
        s_tx_dat_reg <= {s_tx_dat_reg[TX_DATA_DW-2:0], 1'b0};
      end
      else begin
        s_tx_dat_reg <= s_tx_dat_reg;
      end
    end

    always@(posedge clk)
    begin
//      o_miso <= s_cs_sync ? 'd0 : (s_launch_edge && (s_sck_cnt >= s_tx_start_sck_reg)) ? s_tx_dat_reg[TX_DATA_DW-1] : o_miso;
      o_miso <= s_cs_sync ? 'd0 : (s_launch_edge && i_tx_en) ? s_tx_dat_reg[TX_DATA_DW-1] : o_miso;
    end

  end
  else begin
    always@(posedge clk)
    begin
      if(s_sample_edge && (!s_cs_sync)) begin
        o_rx_data <= {s_si_sync, o_rx_data[RX_DATA_DW-1:1]};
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
//      else if(s_launch_edge && (s_sck_cnt >= s_tx_start_sck_reg)) begin
      else if(s_launch_edge && i_tx_en && (!s_cs_sync)) begin
        s_tx_dat_reg <= {1'b0, s_tx_dat_reg[TX_DATA_DW-1:1]};
      end
      else begin
        s_tx_dat_reg <= s_tx_dat_reg;
      end
    end

    always@(posedge clk)
    begin
//      o_miso <= s_cs_sync ? 'd0 : (s_launch_edge && (s_sck_cnt >= s_tx_start_sck_reg)) ? s_tx_dat_reg[0] : o_miso;
      o_miso <= s_cs_sync ? 'd0 : (s_launch_edge && i_tx_en) ? s_tx_dat_reg[0] : o_miso;
    end
  end
endgenerate

endmodule
