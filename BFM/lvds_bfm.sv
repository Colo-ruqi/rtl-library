`timescale 1ns / 1ps

module lvds_bfm
#(
  parameter          P_LVDS_LANE      = 4                 , 
  parameter          LVDS_DAT_PERIOD  = 5.0               , //ns
  parameter          P_START_MODE     = "continue"        , //support:"single","continue"
  parameter          P_MSB            = 0                 , //1:output msb first
  parameter          P_DAT_SRC        = "sequence"        , //support:"file","fixed","sequence"
  parameter          P_MEM_FILE       = 0                 , //"../xxx.txt"
  parameter          P_BLANK_DW       = 16                , //blank and gap data width
  parameter          P_BLANK_DAT      = 1                 , //blank and gap line repeat data
  parameter          P_SYNC_CODE_DW   = 32                , 
  parameter          P_LVDS_DW        = 32                 
)
(
//  input  wire                                                lvds_clk              , 
  input  wire                                                data_start            , 
  input  wire                                                data_stop             , 
  input  wire          [15                      :0]          pix_num               , 
  input  wire          [15                      :0]          line_num              , 
  //When repeat frame_num vld frames,output the invld frame with blank line
  input  wire          [15                      :0]          frame_num             , 
  input  wire          [P_SYNC_CODE_DW        -1:0]          vld_sav               , 
  input  wire          [P_SYNC_CODE_DW        -1:0]          vld_eav               , 
  input  wire          [P_SYNC_CODE_DW        -1:0]          invld_sav             , 
  input  wire          [P_SYNC_CODE_DW        -1:0]          invld_eav             , 
  input  wire          [P_LVDS_DW             -1:0]          init_dat              , 
  input  wire          [15                      :0]          blank_pix_num         , //blank line pix number
  input  wire          [15                      :0]          gap_pix_num           , //frame and frame gap pix number
  input  wire          [15                      :0]          invld_line_num        , //invld frame line number

  output reg           [P_LVDS_LANE           -1:0]          lvds_data_p      = 'd0, 
  output wire          [P_LVDS_LANE           -1:0]          lvds_data_n           ,
  output reg                                                 lvds_frame_done       ,
  output reg                                                 lvds_dat_vld         ,
  output reg           [P_LVDS_DW*P_LVDS_LANE -1:0]          lvds_dat
);

localparam real LP_DLY  = 101.3; 
localparam LP_MAX2  = (P_SYNC_CODE_DW >= P_LVDS_DW) ? P_SYNC_CODE_DW : P_LVDS_DW; 
localparam LP_REG_DW  = (LP_MAX2 >= P_BLANK_DW) ? LP_MAX2 : P_BLANK_DW; 
localparam real P_DATA_CYCLE = LVDS_DAT_PERIOD;

integer dat_seq;
integer pix_tmp;
integer blank_pix_tmp;
integer gap_pix_tmp;
real real_pix = pix_num;
reg [LP_REG_DW-1:0] lvds_mem [0:16383];
wire [LP_REG_DW-1:0] src_dat[0:P_LVDS_LANE-1];
wire [LP_REG_DW-1:0]w_usr_vld_sav[0:P_LVDS_LANE-1] ;
wire [LP_REG_DW-1:0]w_usr_vld_eav[0:P_LVDS_LANE-1] ;
wire [LP_REG_DW-1:0]w_usr_invld_sav[0:P_LVDS_LANE-1] ;
wire [LP_REG_DW-1:0]w_usr_invld_eav[0:P_LVDS_LANE-1] ;
wire [LP_REG_DW-1:0] s_blank_dat [0:P_LVDS_LANE-1];

event index_plus;
event index_clr;

reg  lvds_continue ='d0;
reg init_gen,blk_gen,vld_gen,invld_gen,gap_gen;
event frame_end;
wire lvds_stop;

//initial begin
//  dat_seq = 0;
//  #1;
//  forever @(index_plus or index_clr) begin
//    if(index_clr) begin
//      dat_seq = 0;
//    end
//    else if(index_plus) begin
//      dat_seq = dat_seq + 1;
//    end
//  end
//end

genvar ii;
generate
  for( ii=0;ii<P_LVDS_LANE;ii++) begin
    if(P_DAT_SRC == "fixed") begin
      assign  src_dat[ii] = init_dat;
    end
    else if(P_DAT_SRC == "sequence") begin
      assign  src_dat[ii] = dat_seq + init_dat +ii;
    end
    else if(P_DAT_SRC == "file") begin
      assign  src_dat[ii] = lvds_mem[dat_seq + ii];
    end
  end
endgenerate

generate 
  for(ii = 0 ; ii < P_LVDS_LANE; ii = ii + 1) begin
    assign lvds_data_n[ii] = ~lvds_data_p[ii];

    assign w_usr_vld_sav[ii] = vld_sav;
    assign w_usr_vld_eav[ii] = vld_eav;
    assign w_usr_invld_sav[ii] = invld_sav;
    assign w_usr_invld_eav[ii] = invld_eav;
    assign s_blank_dat[ii] = P_BLANK_DAT;

  end
endgenerate

assign  pix_tmp = pix_num/P_LVDS_LANE;
//assign  pix_tmp = pix_num;
assign  blank_pix_tmp = blank_pix_num;
assign  gap_pix_tmp = gap_pix_num;

generate 
  if(P_START_MODE == "continue")
  begin
    assign  lvds_stop = data_stop;
  end
  else if(P_START_MODE == "single")
  begin
    assign  lvds_stop = blk_gen;
  end
endgenerate

initial begin
  lvds_continue <=0;
  #1ns;
  forever begin
    @(posedge data_start);
    lvds_continue <= 'd1;
    #1;
    @(posedge lvds_stop);
    lvds_continue <= 'd0;
  end
end

initial begin
  lvds_frame_done <=0;
  #1ns;
  forever @(frame_end) begin
    lvds_frame_done <=1;
    #P_DATA_CYCLE;
    lvds_frame_done <=0;
  end
end

initial begin
  if(P_MEM_FILE) begin
    $readmemh(P_MEM_FILE,lvds_mem);
//    $display("BBBBB lvds_mem is %p",lvds_mem);
  end

  dat_seq = 0;
  init_gen = 0;
  blk_gen = 0;
  vld_gen = 0;
  invld_gen = 0;
  gap_gen = 0;
  
  #1;
  #LP_DLY;
 
  forever begin

    begin : loop_block
      forever begin
        gen_init_line;
        if(lvds_continue) begin
          disable loop_block;
        end
      end
    end

    while(lvds_continue) begin

        repeat(frame_num) begin
          repeat(line_num) begin
            gen_vld_line;
            gen_blk_line;
          end
          dat_seq = 0;
          -> frame_end;
          if(gap_pix_num>0) begin
            gen_gap_line;
          end
        end
  
        repeat(invld_line_num) begin
          gen_invld_line;
          gen_blk_line;
        end
        dat_seq = 0;
    end

  end
end

task gen_vld_line;
  vld_gen = 1;
  gen_col_lvds(P_SYNC_CODE_DW,w_usr_vld_sav);
  repeat(pix_tmp) begin
    dat_seq = dat_seq + P_LVDS_LANE;
    gen_col_lvds(P_LVDS_DW,src_dat);
//    -> index_plus;
  end
  gen_col_lvds(P_SYNC_CODE_DW,w_usr_vld_eav);
  vld_gen = 0;
endtask

task gen_invld_line;
  invld_gen = 1;
  gen_col_lvds(P_SYNC_CODE_DW,w_usr_invld_sav);
  repeat(pix_tmp) begin
    dat_seq = dat_seq + P_LVDS_LANE;
    gen_col_lvds(P_LVDS_DW,src_dat);
  end
  gen_col_lvds(P_SYNC_CODE_DW,w_usr_invld_eav);
  invld_gen = 0;
endtask

task gen_init_line;
  init_gen = 1;
  gen_col_lvds(P_BLANK_DW,s_blank_dat);
  init_gen = 0;
endtask

task gen_blk_line;
  blk_gen = 1;
  repeat(blank_pix_tmp) begin
    gen_col_lvds(P_BLANK_DW,s_blank_dat);
  end
  blk_gen = 0;
endtask

task gen_gap_line;
  gap_gen = 1;
  repeat(gap_pix_tmp) begin
    gen_col_lvds(P_BLANK_DW,s_blank_dat);
  end
  gap_gen = 0;
endtask

//task中input只会取调用瞬间的数值，中途改变不会更新到input接口中
task gen_col_lvds(input integer DAT_WIDTH,input [LP_REG_DW-1:0] lvds_src[0:P_LVDS_LANE-1]);
  begin

    for(integer i=0;i<DAT_WIDTH;i++) begin
      //product every lane data
      //all lane have the same value
      for(integer j=0;j<P_LVDS_LANE;j++) begin
        if(P_MSB) begin
          lvds_data_p[j] = lvds_src[j][DAT_WIDTH-i-1];//first bit is msb
        end
        else begin
          lvds_data_p[j] = lvds_src[j][i];//low bit first gen
        end
      end

      #P_DATA_CYCLE;
    end

  end
endtask

initial begin
  lvds_dat <= 0;
  #1;
  #LP_DLY;

  forever begin

    for (integer i = 0; i <P_LVDS_DW ; i++) begin
      for (integer j = 0; j <P_LVDS_LANE ; j++) begin
        if(P_MSB) begin
          lvds_dat[P_LVDS_DW-i-1+j*P_LVDS_DW] <= lvds_data_p[j];
        end
        else begin
          lvds_dat[i+j*P_LVDS_DW] <= lvds_data_p[j];
        end
      end

      #P_DATA_CYCLE;
    end

  end
end

initial begin
  lvds_dat_vld <= 0;
  #1;
  #LP_DLY;

  forever begin
  #((P_LVDS_DW-1)*P_DATA_CYCLE);
  lvds_dat_vld <= 1;
  #P_DATA_CYCLE;

  lvds_dat_vld <= 0;
  end

end

endmodule
