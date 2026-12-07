`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2025/11/27 16:00:10
// Design Name: 
// Module Name: tb_top
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
module tb_lvds10b_multi_lane_DDR;

parameter  P_RXWIDTH   = 8      ; 
parameter  P_DATAWIDTH = 10    ;
parameter  P_SYNC_DW   = P_DATAWIDTH*2;

parameter  P_DATA_CYCLE  = 1.667 ; //600M
parameter  P_DAT_FREQ   = 1000/P_DATA_CYCLE;
parameter  P_DATA_TYPE   = "DDR"  ; 
parameter  P_LVDS_CYCLE  = (P_DATA_TYPE == "SDR") ? P_DATA_CYCLE : P_DATA_CYCLE*2; 

localparam LP_DLY_GEN = "ON";
//localparam LP_DLY_GEN = "OFF";
localparam LP_SINGLE_EN = (P_DATA_TYPE == "SDR") ? 1 : 0;
localparam LP_CH0_DLY = P_DATA_CYCLE*2+0.6;

logic  clk_p ;
logic  clk_n ;
logic  rst ;

logic [P_RXWIDTH-1:0]rxd_p_dly ;
logic [P_RXWIDTH-1:0]rxd_n_dly ;

initial 
begin
    clk_p = 0;
    #100;
    clk_p = 1;
    forever
        #(P_LVDS_CYCLE/2) clk_p = ~clk_p;
end

assign clk_n = ~clk_p;

initial 
begin
    rst = 1;
    #1000;
    rst = 0;
//    #1us;
end



reg  w_data_start ;
reg  w_data_stop ;
reg [P_SYNC_DW-1:0]w_vld_sav ;
reg [P_SYNC_DW-1:0]w_vld_eav ;
wire [P_RXWIDTH-1:0]w_lvds_data_p ;
wire [P_RXWIDTH-1:0]w_lvds_data_n ;
reg  w_unlock ;
wire  w_align_lock ;


initial 
begin
  w_data_start <= 0;
  w_data_stop  <= 0;
  w_unlock  <= 0;
  #100;
  w_vld_sav <= 'h15a_5aeb;
  w_vld_eav <= 'h155_5555;
//  w_vld_eav <= 'h37;
  w_data_start <= 0;
  w_data_stop  <= 0;
  w_unlock  <= 0;
  @(negedge rst);
  #1000;
  w_data_start <= 1;
  #(2*P_DATA_CYCLE);
  w_data_start <= 0;
end

wire  w_lvds_frame_done ;
wire  w_lvds_dat_vld ;
wire [P_DATAWIDTH*P_RXWIDTH-1:0]w_lvds_dat ;

lvds_bfm
#(
     .P_LVDS_LANE     ( P_RXWIDTH     ),
     .LVDS_DAT_PERIOD ( P_DATA_CYCLE ),//ns
     .P_START_MODE    ( "continue"    ),//support:"single","continue"
     .P_MSB           ( 1           ),//1:output msb first
     .P_DAT_SRC       ( "sequence"       ),//support:"file","fixed","sequence"
//     .P_MEM_FILE      (  0     ),//"../xxx.txt"
     .P_BLANK_DW ( 20 ),//blank and gap data width
     //269 355
     .P_BLANK_DAT     (  'h9a755    ),//blank and gap line repeat data
     .P_SYNC_CODE_DW  ( P_SYNC_DW  ),
     .P_LVDS_DW       ( P_DATAWIDTH       ) 
)
u_lvds_bfm
(
     .data_start       ( w_data_start     ),//[ I] ,                     1-bit
     .data_stop        ( w_data_stop      ),//[ I] ,                     1-bit
     .pix_num          ( 'd64          ),//[ I] ,                    16-bit
     .line_num         ( 'd2           ),//[ I] ,                    16-bit
  //When repeat frame_num vld frames,output the invld frame with blank line
     .frame_num        ( 'd1           ),//[ I] ,                    16-bit
     .vld_sav          ( w_vld_sav     ),//[ I] ,        P_SYNC_CODE_DW-bit
     .vld_eav          ( w_vld_eav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_sav        ( 'd0           ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_eav        ( 'd0           ),//[ I] ,        P_SYNC_CODE_DW-bit
     .init_dat         ( 'h01          ),//[ I] ,             P_LVDS_DW-bit
     .blank_pix_num    ( 'd10  ),//[ I] ,                    16-bit: blank line pix number
     .gap_pix_num      ( 'd0    ),//[ I] ,                    16-bit: frame and frame gap pix number
     .invld_line_num   ( 'd0 ),//[ I] ,                    16-bit: invld frame line number

     .lvds_data_p      ( w_lvds_data_p    ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_data_n      ( w_lvds_data_n    ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_frame_done  ( w_lvds_frame_done ),//[ O] ,                     1-bit
     .lvds_dat_vld     ( w_lvds_dat_vld   ),//[ O] ,                     1-bit
     .lvds_dat         ( w_lvds_dat       ) //[ O] , P_LVDS_DW*P_LVDS_LANE-bit
);

logic trig;

initial 
begin
    trig = 0;
//    #1998;
//    trig = 1;
//    #2ns;
//    trig = 0;
end

//generate
//  for(i=0 ;i<P_RXWIDTH ;i=i+1) begin

//    jitter_gen_bfm
//    #(
//      .P_DLY_EN      ( LP_DLY_GEN   ),
//      .P_CLK_PRD     ( P_LVDS_CYCLE ),
//      .P_DATA_DLY    ( 0.0          ),//string
//      .P_JITTER_PROB ( 0.00         ),//string
//      .P_RATE_MODE   ( P_DATA_TYPE  ) //SDR or DDR
//    )
//    u_jitter_gen_bfm
//    (
//      .clk  ( clk_p            ),//[ I] , 1-bit
//      .trig ( trig             ),//[ I] , 1-bit
//      .din  ( w_lvds_data_p[i] ),//[ I] , 1-bit
//      .dout ( rxd_p_dly[i]     ) //[ O] , 1-bit
//    );

//    assign rxd_n_dly[i] = ~rxd_p_dly[i];
//  end
//endgenerate
jitter_gen_bfm
#(
  .P_DLY_EN      ( LP_DLY_GEN   ),
  .P_CLK_PRD     ( P_LVDS_CYCLE ),
  .P_DATA_DLY    ( LP_CH0_DLY   ),//string
  .P_JITTER_PROB ( 0.00         ),//string
  .P_RATE_MODE   ( P_DATA_TYPE  ) //SDR or DDR
)
u_ch0_jitter_gen_bfm
(
  .clk  ( clk_p            ),//[ I] , 1-bit
  .trig ( trig             ),//[ I] , 1-bit
  .din  ( w_lvds_data_p[0] ),//[ I] , 1-bit
  .dout ( rxd_p_dly[0]     ) //[ O] , 1-bit
);

jitter_gen_bfm
#(
  .P_DLY_EN      ( LP_DLY_GEN   ),
  .P_CLK_PRD     ( P_LVDS_CYCLE ),
  .P_DATA_DLY    ( LP_CH0_DLY-0.625   ),//string
  .P_JITTER_PROB ( 0.00         ),//string
  .P_RATE_MODE   ( P_DATA_TYPE  ) //SDR or DDR
)
u_ch1_jitter_gen_bfm
(
  .clk  ( clk_p            ),//[ I] , 1-bit
  .trig ( trig             ),//[ I] , 1-bit
  .din  ( w_lvds_data_p[1] ),//[ I] , 1-bit
  .dout ( rxd_p_dly[1]     ) //[ O] , 1-bit
);

jitter_gen_bfm
#(
  .P_DLY_EN      ( LP_DLY_GEN   ),
  .P_CLK_PRD     ( P_LVDS_CYCLE ),
  .P_DATA_DLY    ( LP_CH0_DLY-P_DATA_CYCLE-0.625   ),//string
  .P_JITTER_PROB ( 0.00         ),//string
  .P_RATE_MODE   ( P_DATA_TYPE  ) //SDR or DDR
)
u_ch2_jitter_gen_bfm
(
  .clk  ( clk_p            ),//[ I] , 1-bit
  .trig ( trig             ),//[ I] , 1-bit
  .din  ( w_lvds_data_p[2] ),//[ I] , 1-bit
  .dout ( rxd_p_dly[2]     ) //[ O] , 1-bit
);

jitter_gen_bfm
#(
  .P_DLY_EN      ( LP_DLY_GEN   ),
  .P_CLK_PRD     ( P_LVDS_CYCLE ),
  .P_DATA_DLY    ( LP_CH0_DLY+P_DATA_CYCLE   ),//string
  .P_JITTER_PROB ( 0.00         ),//string
  .P_RATE_MODE   ( P_DATA_TYPE  ) //SDR or DDR
)
u_ch3_jitter_gen_bfm
(
  .clk  ( clk_p            ),//[ I] , 1-bit
  .trig ( trig             ),//[ I] , 1-bit
  .din  ( w_lvds_data_p[3] ),//[ I] , 1-bit
  .dout ( rxd_p_dly[3]     ) //[ O] , 1-bit
);

jitter_gen_bfm
#(
  .P_DLY_EN      ( LP_DLY_GEN   ),
  .P_CLK_PRD     ( P_LVDS_CYCLE ),
  .P_DATA_DLY    ( LP_CH0_DLY+P_DATA_CYCLE+P_DATA_CYCLE   ),//string
  .P_JITTER_PROB ( 0.00         ),//string
  .P_RATE_MODE   ( P_DATA_TYPE  ) //SDR or DDR
)
u_ch4_jitter_gen_bfm
(
  .clk  ( clk_p            ),//[ I] , 1-bit
  .trig ( trig             ),//[ I] , 1-bit
  .din  ( w_lvds_data_p[4] ),//[ I] , 1-bit
  .dout ( rxd_p_dly[4]     ) //[ O] , 1-bit
);

jitter_gen_bfm
#(
  .P_DLY_EN      ( LP_DLY_GEN   ),
  .P_CLK_PRD     ( P_LVDS_CYCLE ),
  .P_DATA_DLY    ( LP_CH0_DLY-P_DATA_CYCLE-P_DATA_CYCLE   ),//string
  .P_JITTER_PROB ( 0.00         ),//string
  .P_RATE_MODE   ( P_DATA_TYPE  ) //SDR or DDR
)
u_ch5_jitter_gen_bfm
(
  .clk  ( clk_p            ),//[ I] , 1-bit
  .trig ( trig             ),//[ I] , 1-bit
  .din  ( w_lvds_data_p[5] ),//[ I] , 1-bit
  .dout ( rxd_p_dly[5]     ) //[ O] , 1-bit
);

jitter_gen_bfm
#(
  .P_DLY_EN      ( LP_DLY_GEN   ),
  .P_CLK_PRD     ( P_LVDS_CYCLE ),
  .P_DATA_DLY    ( LP_CH0_DLY+P_DATA_CYCLE+0.9   ),//string
  .P_JITTER_PROB ( 0.00         ),//string
  .P_RATE_MODE   ( P_DATA_TYPE  ) //SDR or DDR
)
u_ch6_jitter_gen_bfm
(
  .clk  ( clk_p            ),//[ I] , 1-bit
  .trig ( trig             ),//[ I] , 1-bit
  .din  ( w_lvds_data_p[6] ),//[ I] , 1-bit
  .dout ( rxd_p_dly[6]     ) //[ O] , 1-bit
);

jitter_gen_bfm
#(
  .P_DLY_EN      ( LP_DLY_GEN   ),
  .P_CLK_PRD     ( P_LVDS_CYCLE ),
  .P_DATA_DLY    ( LP_CH0_DLY-P_DATA_CYCLE-0.9   ),//string
  .P_JITTER_PROB ( 0.00         ),//string
  .P_RATE_MODE   ( P_DATA_TYPE  ) //SDR or DDR
)
u_ch7_jitter_gen_bfm
(
  .clk  ( clk_p            ),//[ I] , 1-bit
  .trig ( trig             ),//[ I] , 1-bit
  .din  ( w_lvds_data_p[7] ),//[ I] , 1-bit
  .dout ( rxd_p_dly[7]     ) //[ O] , 1-bit
);

assign  rxd_n_dly = ~rxd_p_dly;


parameter  P_REF_FREQ    = 200.0    ;
parameter  P_REF_CYCLE   = 1000/P_REF_FREQ    ;

logic  w_ref_clk ;
logic  w_ref_clk_rst ;
wire  w_idly_ctrl_rdy ;
logic  s_unlock ;

wire  w_usr_clk ;
wire [P_RXWIDTH-1:0] w_usr_dat_vld ;
wire [P_DATAWIDTH*P_RXWIDTH-1:0]w_usr_dat ;
wire [P_RXWIDTH-1:0]w_ch_lock ;

initial 
begin
    w_ref_clk = 0;
    #100;
    w_ref_clk = 1;
    forever
        #(P_REF_CYCLE/2) w_ref_clk = ~w_ref_clk;
end

initial 
begin
    w_ref_clk_rst = 1;
    #1050;
    w_ref_clk_rst = 0;
end

initial 
begin
    s_unlock = 0;
    #20us;
    s_unlock = 1;
    #100ns;
    s_unlock = 0;
end

cbb_lvds_drv
#(
     .P_IDELAY_CTRL_INST ( 1           ),
     .P_USE_BUFG         ( 0           ),//1:o_dat_clk use bufg
     .P_REF_FREQ         ( P_REF_FREQ  ),
     .P_DAT_FREQ         ( P_DAT_FREQ  ),
     .P_DATA_TYPE        ( P_DATA_TYPE ),//suport"DDR","SDR"
     .P_SYNC_DW          ( P_SYNC_DW   ),
     .P_LANE_NUM         ( P_RXWIDTH   ),
     .P_DATAWIDTH        ( P_DATAWIDTH ) 
)
u_dut_top
(
     .i_ref_clk       ( w_ref_clk       ),//[ I] , 1-bit
     .i_ref_clk_rst   ( w_ref_clk_rst   ),//[ I] , 1-bit
     .o_idly_ctrl_rdy ( w_idly_ctrl_rdy ),//[ O] , 1-bit
     .i_lvds_clk_p    ( clk_p           ),//[ I] , 1-bit
     .i_lvds_clk_n    ( clk_n           ),//[ I] , 1-bit
     .i_rst           ( rst             ),//[ I] , 1-bit
     .i_sync_code     ( w_vld_sav       ),//[ I] ,  P_SYNC_DW-bit
     .i_rxd_p         ( rxd_p_dly       ),//[ I] , P_LANE_NUM-bit
     .i_rxd_n         ( rxd_n_dly       ),//[ I] , P_LANE_NUM-bit
     .i_usr_clk       ( w_ref_clk       ),//[ I] , 1-bit
     .i_usr_unlock    ( s_unlock        ),//[ I] , 1-bit

     .o_dat_clk       ( w_usr_clk       ),//[ O] ,                      1-bit
     .o_dat_vld       ( w_usr_dat_vld   ),//[ O] ,                      1-bit
     .o_dat           ( w_usr_dat       ),//[ O] , P_DATAWIDTH*P_LANE_NUM-bit
     .o_ch_lock       ( w_ch_lock       ) //[ O] ,             P_LANE_NUM-bit
);

logic ch0_vld, ch1_vld, ch2_vld, ch3_vld,ch4_vld,ch5_vld,ch6_vld,ch7_vld;
logic [P_DATAWIDTH-1:0]ch0_dat, ch1_dat, ch2_dat, ch3_dat,ch4_dat,ch5_dat,ch6_dat,ch7_dat;
assign  ch0_vld=w_usr_dat_vld[0];
assign  ch1_vld=w_usr_dat_vld[1];
assign  ch2_vld=w_usr_dat_vld[2];
assign  ch3_vld=w_usr_dat_vld[3];
assign  ch4_vld=w_usr_dat_vld[4];
assign  ch5_vld=w_usr_dat_vld[5];
assign  ch6_vld=w_usr_dat_vld[6];
assign  ch7_vld=w_usr_dat_vld[7];

assign  ch0_dat=w_usr_dat[0 +: P_DATAWIDTH];
assign  ch1_dat=w_usr_dat[P_DATAWIDTH +: P_DATAWIDTH];
assign  ch2_dat=w_usr_dat[2*P_DATAWIDTH +: P_DATAWIDTH];
assign  ch3_dat=w_usr_dat[3*P_DATAWIDTH +: P_DATAWIDTH];
assign  ch4_dat=w_usr_dat[4*P_DATAWIDTH +: P_DATAWIDTH];
assign  ch5_dat=w_usr_dat[5*P_DATAWIDTH +: P_DATAWIDTH];
assign  ch6_dat=w_usr_dat[6*P_DATAWIDTH +: P_DATAWIDTH];
assign  ch7_dat=w_usr_dat[7*P_DATAWIDTH +: P_DATAWIDTH];


logic [P_DATAWIDTH-1:0] lvds_dat;
logic [P_DATAWIDTH-1:0] test;
logic  lvds_dat_vld;

initial begin
  lvds_dat <= 0;
  test <= 0;
  #1;
  @(posedge w_data_start);
  if(P_DATA_TYPE == "DDR")
  begin
    #(3.5*P_DATA_CYCLE);
  end
  else
  begin
    #(2.5*P_DATA_CYCLE);
  end
  forever begin
    for (integer i = 0; i <P_DATAWIDTH ; i++) begin
      if(P_DATA_TYPE == "DDR")
      begin
        @(posedge clk_p or negedge clk_p);
      end
      else
      begin
        @(posedge clk_p);
      end
      lvds_dat[P_DATAWIDTH-i-1] <= w_lvds_data_p[0];
      test <= (P_DATAWIDTH-i-1);
    end
  end
end

initial begin
  lvds_dat_vld <= 0;
  #1;
  @(posedge w_data_start);
  if(P_DATA_TYPE == "DDR")
  begin
    #(3.5*P_DATA_CYCLE);
    @(posedge clk_p or negedge clk_p);
  end
  else
  begin
    #(2.5*P_DATA_CYCLE);
    @(posedge clk_p);
  end

  forever begin
  #((P_DATAWIDTH-1)*P_DATA_CYCLE);
  lvds_dat_vld <= 1;
  #P_DATA_CYCLE;

//  if(P_DATA_TYPE == "DDR")
//  begin
//    #(2*P_DATA_CYCLE);
//  end
//  else
//  begin
//    #P_DATA_CYCLE;
//  end

  lvds_dat_vld <= 0;
  end

end

logic a_pass;
initial begin
  a_pass <=0;
  #2016;
  a_pass <=1;
end


// 仿真测试模块（不可综合）
    logic a_clk, b_clk;
    logic a_vld, b_vld;
    logic[P_DATAWIDTH-1:0] data_a, data_b;
    logic error;
    logic[31:0] data_acnt, data_bcnt;

assign #1 a_clk = clk_p;
//assign  b_clk = u_dut_top.s_bufg_clkdiv;
assign  b_clk = w_usr_clk;

assign  b_vld  = ch0_vld;
assign  data_b = ch0_dat;

assign  a_vld  = w_lvds_dat_vld & a_pass;
assign  data_a = w_lvds_dat[0+:P_DATAWIDTH];

always@(posedge a_clk or posedge rst)
begin
  if(rst)
  begin
    data_acnt <= 'd0;
  end
  else if(a_vld)
  begin
    data_acnt <= data_acnt + 'd1;
  end
  else
  begin
    data_acnt <= data_acnt;
  end
end

always@(posedge b_clk or posedge rst)
begin
  if(rst)
  begin
    data_bcnt <= 'd0;
  end
  else if(b_vld)
  begin
    data_bcnt <= data_bcnt + 'd1;
  end
  else
  begin
    data_bcnt <= data_bcnt;
  end
end


    // 时钟生成等略...

    // 使用队列存储a数据，延迟比较
    logic [P_DATAWIDTH-1:0] a_queue [$];
//    always @(posedge a_clk) begin
    always @(posedge a_vld) begin
        if (a_vld) a_queue.push_back(data_a);
    end

    always @(posedge b_clk) begin
        if (b_vld) begin
            if (a_queue.size() == 0) begin
                $error("No data_a for comparison at time %t", $time);
                error = 1;
            end else begin
                logic [P_DATAWIDTH-1:0] expected = a_queue.pop_front();
                if (expected != data_b) begin
                    $error("Mismatch: expected %h, got %h at time %t", expected, data_b, $time);
                    error = 1;
                end else begin
                    error = 0;
                end
            end
        end
    end

    wire s_clk_59_4m;
    wire [9:0] s_ch0_data_in, s_ch1_data_in, s_ch2_data_in, s_ch3_data_in, s_ch4_data_in, s_ch5_data_in, s_ch6_data_in, s_ch7_data_in;

top16_ddr_rx_8_lines lvds_1_10(
.reset       (rst       ),			// reset (active high)
.delay_ready (w_idly_ctrl_rdy  ),		// Reference clock for input delay control
.clkin_p     (clk_p), 		// lvds clock input
.clkin_n     (clk_n),		// lvds clock input
.datain_p    (rxd_p_dly),     	// lvds data inputs
.datain_n    (rxd_n_dly),		// lvds data inputs
.bit_slip    (4'b0),
.data_out_0  (s_ch0_data_in),
.data_out_1  (s_ch1_data_in),
.data_out_2  (s_ch2_data_in),
.data_out_3  (s_ch3_data_in),
.data_out_4  (s_ch4_data_in),
.data_out_5  (s_ch5_data_in),
.data_out_6  (s_ch6_data_in),
.data_out_7  (s_ch7_data_in),
.pixel_clk   (s_clk_59_4m)
) ;






endmodule


