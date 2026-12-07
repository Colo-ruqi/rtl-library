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


module async_samp4x_3b;

parameter  P_CLKIN_PRD   = 8.000  ; 
parameter  P_REF_FREQ    = 310    ;
parameter  P_RXWIDTH     = 2      ; 
parameter  P_IDLY_TAP_M  = 0      ; 
parameter  P_IDLY_TAP_S  = 4      ; 
parameter  P_CLK_PATTERN = 4'b1010; 
parameter  P_DATAWIDTH   = 8     ;
parameter  P_SYNC_DW   = P_DATAWIDTH*2;

//parameter  P_DATA_RATE   = 0.8  ; //800ps ,1.25G
//parameter  P_DATA_RATE   = 0.78  ; //800ps ,1.25G
parameter  P_DATA_RATE   = 0.798  ; //800ps ,1.25G

localparam LP_DLY_GEN = "ON";

logic  clk_p ;
logic  data_clk ;
logic  clk_n ;
logic  rst ;
logic  dat_en ;
reg [P_RXWIDTH-1:0]rxd_p ='d0 ;
logic [P_RXWIDTH-1:0]rxd_n ;
logic [P_RXWIDTH-1:0]rxd_p_dly ;
logic [P_RXWIDTH-1:0]rxd_n_dly ;
logic [P_RXWIDTH-1:0]rxdata_vld ;
logic [P_RXWIDTH*P_DATAWIDTH-1:0]rxdata ;

initial 
begin
    clk_p = 0;
    #100;
    clk_p = 1;
    forever
        #(P_CLKIN_PRD/2) clk_p = ~clk_p;
end

assign clk_n = ~clk_p;

initial 
begin
    rst = 1;
    dat_en = 0;
    #500;
    rst = 0;
    #1us;
    dat_en = 1;
end

initial 
begin
    data_clk = 0;
    #100;
    data_clk = 1;
    forever
        #(P_DATA_RATE/2) data_clk = ~data_clk;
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
  #1;
  w_vld_sav <= 'h5aeb;
//  w_vld_eav <= 'h5555;
  w_vld_eav <= 'h37;
  w_data_start <= 0;
  w_data_stop  <= 0;
  w_unlock  <= 0;
  @(negedge rst);
  #1000;
  w_data_start <= 1;
  #P_DATA_RATE;
  w_data_start <= 0;
end

genvar i;
generate 
  for(i=0 ;i<P_RXWIDTH ;i=i+1) begin

//    always@(posedge data_clk)
//    begin
//      if(dat_en)
//      begin
//        rxd_p[i] <= ~rxd_p[i];
//      end
//      else
//      begin
//        rxd_p[i] <= 'd0;
//      end
//    end

//    assign rxd_n[i] = ~rxd_p[i];

lvds_bfm
#(
     .P_FRAME_INTERVAL ( 0 ),
     .P_LVDS_LANE ( 1 ),
     .LVDS_CLK_PERIOD ( P_DATA_RATE ),//ns
     .P_MSB_FIRST ( 1 ),
     .P_SINGLE_EN ( 1 ),
//     .P_MEM_FILE (  ),
//     .P_LVDS_BLANK_NUM ( P_LVDS_BLANK_NUM ),
     .P_SYNC_CODE_DW ( P_SYNC_DW ),
     .P_LVDS_DW ( P_DATAWIDTH ) 
)
u_lvds_bfm
(

     .lvds_clk         ( data_clk      ),//[ I] ,                     1-bit
     .data_start       ( w_data_start  ),//[ I] ,                     1-bit
     .data_stop        ( w_data_stop   ),//[ I] ,                     1-bit
     .pix_num          ( 'd64          ),//[ I] ,                    16-bit
     .line_num         ( 'd2           ),//[ I] ,                    16-bit
     .frame_num        ( 'd1           ),//[ I] ,                    16-bit
     .cfg_lvds_clk_sel ( 'd0           ),//[ I] ,  1-bit: 1://first bit present at fall edge
     .vld_sav          ( w_vld_sav     ),//[ I] ,        P_SYNC_CODE_DW-bit
     .vld_eav          ( w_vld_eav     ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_sav        ( 'd0           ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_eav        ( 'd0           ),//[ I] ,        P_SYNC_CODE_DW-bit
     .init_dat         ( 'h01          ),//[ I] , P_LVDS_LANE*P_LVDS_DW-bit

     .lvds_data_p      ( w_lvds_data_p[i] ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_data_n      ( w_lvds_data_n[i] ) //[ O] ,           P_LVDS_LANE-bit
);

    assign rxd_p_dly[i] = w_lvds_data_p[i];
    assign rxd_n_dly[i] = w_lvds_data_n[i];

  end
endgenerate

//logic trig;

//initial 
//begin
//    trig = 0;
//    #1998;
//    trig = 1;
//    #2ns;
//    trig = 0;
//end

//generate
//  for(i=0 ;i<P_RXWIDTH ;i=i+1) begin

//    jitter_gen_bfm
//    #(
//       .P_DLY_EN      ( LP_DLY_GEN  ),
//       .P_CLK_PRD     ( P_DATA_RATE ),
////       .P_DATA_DLY    ( P_DATA_RATE+0.200       ),//string
//       .P_DATA_DLY    ( 0.392       ),//string
//       .P_JITTER_PROB ( 0.00         ),//string
//       .P_RATE_MODE   ( "SDR"       ) //SDR or DDR
//    )
//    u_jitter_gen_bfm
//    (
//       .clk  ( data_clk     ),//[ I] , 1-bit
//       .trig ( trig         ),//[ I] , 1-bit
//       .din  ( rxd_p[i]     ),//[ I] , 1-bit
//       .dout ( rxd_p_dly[i] ) //[ O] , 1-bit
//    );

//    assign rxd_n_dly[i] = ~rxd_p_dly[i];

//  end
//endgenerate

oversamp4x_template_top
#(
     .P_FIFO_TPYE ( "distributed" ),
     .P_CLKIN_PRD   ( P_CLKIN_PRD   ),
     .P_REF_FREQ    ( P_REF_FREQ    ),
     .P_SYNC_DW ( P_SYNC_DW ),
     .P_RXWIDTH     ( P_RXWIDTH     ),
     .P_DATA_RATE ( 800 ), //unit:ps
//     .P_IDLY_TAP_M  ( P_IDLY_TAP_M  ),
//     .P_IDLY_TAP_S  ( P_IDLY_TAP_S  ),
     .P_CLK_PATTERN ( P_CLK_PATTERN ),
     .P_DATAWIDTH   ( P_DATAWIDTH   ) 
)
u_dut_top
(
     .i_unlock     ( w_unlock     ),//[ I] ,         1-bit
     .i_sync_code  ( w_vld_sav  ),//[ I] , P_SYNC_DW-bit
     .o_align_lock ( w_align_lock ),//[ O] ,         1-bit
     .i_clk_p      ( clk_p      ),//[ I] ,         1-bit
     .i_clk_n      ( clk_n      ),//[ I] ,         1-bit
     .i_rst        ( rst        ),//[ I] ,         1-bit
     .i_rxd_p      ( rxd_p_dly  ),//[ I] , P_RXWIDTH-bit
     .i_rxd_n      ( rxd_n_dly  ),//[ I] , P_RXWIDTH-bit

     .o_rxdata_vld ( rxdata_vld ),//[ O] ,             P_RXWIDTH-bit
     .o_rxdata     ( rxdata     ) //[ O] , P_RXWIDTH*P_DATAWIDTH-bit
);

logic [P_DATAWIDTH-1:0] lvds_dat;
logic [P_DATAWIDTH-1:0] test;
logic  lvds_dat_vld;

initial begin
//  lvds_dat_vld <= 0;
  lvds_dat <= 0;
  test <= 0;
  #1;
  @(posedge w_data_start);
  #(1.5*P_DATA_RATE);
  forever begin
    for (integer i = 0; i <P_DATAWIDTH ; i++) begin
      @(posedge data_clk);
      lvds_dat[P_DATAWIDTH-i-1] <= w_lvds_data_p[0];
      test <= (P_DATAWIDTH-i-1);
//      if(i == (P_DATAWIDTH-1))
//      begin
//        lvds_dat_vld <= 1;
//        #(P_DATA_RATE/2);
//        lvds_dat_vld <= 0;
//      end
    end
  end
end

initial begin
  lvds_dat_vld <= 0;
  #1;
  @(posedge w_data_start);
  #(1.5*P_DATA_RATE);
  @(posedge data_clk);

  forever begin
  #((P_DATAWIDTH-1)*P_DATA_RATE);
  lvds_dat_vld <= 1;
  #P_DATA_RATE;
  lvds_dat_vld <= 0;
  end

end


// 仿真测试模块（不可综合）
//module tb_compare;
    logic a_clk, b_clk;
    logic a_vld, b_vld;
    logic[P_DATAWIDTH-1:0] data_a, data_b;
    logic error;
    logic[31:0] data_acnt, data_bcnt;

assign  a_clk = data_clk;
assign  b_clk = u_dut_top.s_bufg_clkdiv;

assign  b_vld  = rxdata_vld[0];
assign  data_b = rxdata[0 +: P_DATAWIDTH];

assign  a_vld  = lvds_dat_vld;
assign  data_a = lvds_dat;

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
    always @(posedge a_clk) begin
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
//endmodule

endmodule


