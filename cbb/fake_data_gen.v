//////////////////////////////////////////////////////////////
//Copyright(C)[2025][HIKVISION]
//Company:      hikvision
//Engineer:     yanruqi
//Created Time: 2025/04/25 21:45
//Design Name: fake_data_gen.v
//Module Name: 
//Target Devices: Ultrascale
//Tool Versions: Vivado 2021.2
//Descriprition:
//  
//Additional Comments :
//      V0.5.0  2025/04/25 21:45 yanruqi
//              1. create file
////////////////////////////////////////////////////////////
module fake_data_gen
#(
  parameter          P_DATA_WIDTH   = 16, 
  parameter          P_DATA_WIDTH16 = 16 
)
(
  input  wire                                         clk                    , 
  input  wire                                         rst                    , 

  input  wire                                         i_data_start           , 
  input  wire                                         i_data_stop            , 
  input  wire                                         i_data_can_out         , 
  input  wire                                         i_continuous_mode      , 
  input  wire                                         i_fix_mode             , //0:frame , 1:pack
  input  wire          [P_DATA_WIDTH16 -1:0]          i_pix_num              , 
  input  wire          [P_DATA_WIDTH16 -1:0]          i_line_num             , 
  input  wire          [P_DATA_WIDTH16 -1:0]          i_frame_num            , 
  input  wire          [P_DATA_WIDTH16 -1:0]          i_pack_num             , 

  output reg                                          o_frame_sof       = 'd0, 
  output reg                                          o_pack_sof        = 'd0, 
  output wire                                         o_work_eof             , 
  output wire                                         o_data_vld             , 
  output wire          [P_DATA_WIDTH   -1:0]          o_data                  
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_WAIT_NUM = 1023; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [P_DATA_WIDTH16 -1:0]          r_wait_cnt       = 'd0 ; 
reg                                          r_data_sof       = 'd0 ; 
reg                                          r_generate_busy  = 'd0 ; 
reg                                          r_data_vld       = 'd0 ; 
reg           [P_DATA_WIDTH   -1:0]          r_data_sequence  = 'd0 ; 
reg           [P_DATA_WIDTH16 -1:0]          r_pix_cnt        = 'd0 ; 
reg                                          r_last_pix_pre   = 'd0 ; 
reg                                          r_last_pix       = 'd0 ; 
reg           [P_DATA_WIDTH16 -1:0]          r_line_cnt       = 'd0 ; 
reg                                          r_last_line_eof  = 'd0 ; 
reg           [P_DATA_WIDTH16 -1:0]          r_frame_cnt      = 'd0 ; 
reg                                          r_last_frame_eof = 'd0 ; 
reg           [P_DATA_WIDTH16 -1:0]          r_pack_cnt       = 'd0 ; 
reg                                          r_last_line      = 'd0 ; 
reg                                          r_last_line_d1   = 'd0 ; 
reg                                          r_last_frame     = 'd0 ; 
reg                                          r_last_pack      = 'd0 ; 
reg                                          r_last_time      = 'd0 ; 
reg                                          r_end_shake1     = 'd0 ; 
reg                                          r_end_shake2     = 'd0 ; 
reg                                          r_gen_stop       = 'd0 ; 
reg                                          r_data_can_gen   = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire Design
//-----------------------------------------------------------------------------------//
wire                         w_gen_end ; 
wire                         w_usr_end ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//[P_DATA_WIDTH16]
always@(posedge clk) begin
  if(rst || (r_wait_cnt == LP_WAIT_NUM)) begin
    r_wait_cnt <= 'd0;
  end
  else if(i_data_start || (r_last_pix)) begin
    r_wait_cnt <= 'd1;
  end
  else if(|r_wait_cnt) begin
    r_wait_cnt <= r_wait_cnt + 'd1;
  end
  else begin
    r_wait_cnt <= r_wait_cnt;
  end
end

//[1]
always@(posedge clk) begin
  r_data_sof <= r_data_can_gen && (r_wait_cnt == LP_WAIT_NUM) && (!w_usr_end) && (!r_end_shake2);
end

always@(posedge clk) begin
  r_generate_busy <= (rst || r_last_pix_pre) ? 'd0 : r_data_sof ? 'd1 : r_generate_busy;
end

always@(posedge clk) begin
  r_data_vld <= r_generate_busy && i_data_can_out;
end

//[P_DATA_WIDTH]
always@(posedge clk) begin
  if(rst || (((!i_fix_mode) && r_last_line_eof) || (i_fix_mode && r_last_frame_eof))) begin//every frame have same data
    r_data_sequence <= 'd0;
  end
  else if(r_data_vld) begin
    r_data_sequence <= r_data_sequence + 'd1;
  end
  else begin
    r_data_sequence <= r_data_sequence;
  end
end

//[P_DATA_WIDTH16]
always@(posedge clk) begin
  if(rst || r_last_pix) begin
    r_pix_cnt <= 'd0;
  end
  else if(r_data_vld) begin
    r_pix_cnt <= r_pix_cnt + 'd1;
  end
  else begin
    r_pix_cnt <= r_pix_cnt;
  end
end

//[1]
always@(posedge clk) begin
  r_last_pix_pre    <= (r_pix_cnt == (i_pix_num - 'd3));
  r_last_pix <= r_last_pix_pre;
end

//[P_DATA_WIDTH16]
always@(posedge clk) begin
  if(rst || r_last_line_eof) begin
    r_line_cnt <= 'd0;
  end
  else if(r_last_pix) begin
    r_line_cnt <= r_line_cnt + 'd1;
  end
  else begin
    r_line_cnt <= r_line_cnt;
  end
end

//[1]
always@(posedge clk) begin
  r_last_line_eof <= r_last_line_eof ? 'd0 : (r_line_cnt == i_line_num) ? 'd1 : r_last_line_eof;
end

//[P_DATA_WIDTH16]
always@(posedge clk) begin
  if(rst || r_last_frame_eof) begin
    r_frame_cnt <= 'd0;
  end
  else if(r_last_line_eof) begin
    r_frame_cnt <= r_frame_cnt + 'd1;
  end
  else begin
    r_frame_cnt <= r_frame_cnt;
  end
end

//[1]
always@(posedge clk) begin
  r_last_frame_eof <= r_last_frame_eof ? 'd0 : (r_frame_cnt == i_frame_num) ? 'd1 : r_last_frame_eof;
end

//[P_DATA_WIDTH16]
always@(posedge clk) begin
  if(i_data_start || rst) begin
    r_pack_cnt <= 'd0;
  end
  else if(r_last_frame_eof) begin
    r_pack_cnt <= r_pack_cnt + 'd1;
  end
  else begin
    r_pack_cnt <= r_pack_cnt;
  end
end

//[1]
always@(posedge clk) begin
  o_frame_sof <= r_data_sof && (r_line_cnt == 'd0);
  o_pack_sof  <= r_data_sof && (r_line_cnt == 'd0) && (r_frame_cnt == 'd0);
end

always@(posedge clk) begin
  r_last_line    <= (r_line_cnt == (i_line_num  - 'd1));
  r_last_line_d1 <= r_last_line;

  r_last_frame <= (r_frame_cnt == (i_frame_num - 'd1));

  r_last_pack <= (r_pack_cnt == (i_pack_num - 'd1));
end

always@(posedge clk) begin
  if((!i_fix_mode) && i_continuous_mode) begin
    r_last_time <= r_last_line;
  end
  else if((i_continuous_mode && i_fix_mode) || ((!i_continuous_mode) && (!i_fix_mode))) begin
    r_last_time <= r_last_line & r_last_frame;
  end
  else begin
    r_last_time <= r_last_line & r_last_frame & r_last_pack;
  end
end

assign  w_gen_end = r_last_time & r_last_pix;
assign  w_usr_end = (i_continuous_mode & i_data_stop) | ((~i_continuous_mode) & w_gen_end);

always@(posedge clk) begin
  r_end_shake1 <= (rst || r_gen_stop) ? 'd0 : w_gen_end ? 'd1 : r_end_shake1;
  r_end_shake2 <= (rst || r_gen_stop) ? 'd0 : w_usr_end ? 'd1 : r_end_shake2;
end

always@(posedge clk) begin
  r_gen_stop <= (rst || r_gen_stop) ? 'd0 : (r_end_shake1 && r_end_shake2) ? 'd1 : r_gen_stop;
end

always@(posedge clk) begin
  r_data_can_gen <= (rst || r_gen_stop) ? 'd0 : i_data_start ? 'd1 : r_data_can_gen;
end

assign  o_work_eof = r_gen_stop;

assign o_data_vld = r_data_vld;
assign o_data     = r_data_sequence;

endmodule 


