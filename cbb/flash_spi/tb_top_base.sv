`timescale 1ns / 1ps
//`timescale 1ns / 100fs
`define SIM_EN
module tb_top;

parameter RST_ACTIVE = "HIGH";
parameter RESET_PERIOD = 100;
parameter CLKIN_PERIOD = 10;

//**************************************************************************//
//DDR Reset Generation
//**************************************************************************//
reg                                sys_rst_n;
wire                               sys_rst             ; 

initial begin
  sys_rst_n = 1'b0;
  #RESET_PERIOD
    sys_rst_n = 1'b1;
 end

 assign sys_rst = (RST_ACTIVE == "LOW") ? sys_rst_n : (RST_ACTIVE == "HIGH") ? ~sys_rst_n : 1'bz;

//**************************************************************************//
//DDR Clock Generation
//**************************************************************************//
reg                          sys_clk    ; 

  initial
    sys_clk = 1'b0;
  always
    sys_clk = #(CLKIN_PERIOD/2.0) ~sys_clk;





//**************************************************************************//
//        USER PART
//**************************************************************************//

  parameter          WR_DATA_DW   = 8           ; 
  parameter          RD_DATA_DW   = 8          ; 
  parameter          USR_NUM_DW   = 8           ; 

reg  w_sof ;
reg [USR_NUM_DW-1:0]w_wr_num ;
reg [USR_NUM_DW-1:0]w_rd_start_bit ;
wire  w_spi_busy ;
wire  w_eof ;
reg  w_wr_vld ;

reg [WR_DATA_DW-1:0]w_wr_data ;
wire  w_wr_rdy ;
wire  w_rd_vld ;
wire [RD_DATA_DW-1:0]w_rd_data ;
wire  w_cs ;
wire  w_mosi ;
wire  s_sdout ;
wire  w_sck ;

bit [31:0] num;

//always@(posedge w_sck)
always@(negedge w_sck)
begin
  num = $urandom;
end 

assign  s_sdout = num[0];

initial begin
  w_sof <= 'd0;
  w_wr_num <= 'd0;
  w_rd_start_bit <= 'd0;
  w_wr_vld <= 'd0;
  w_wr_data <= 'd0;
  #1;
  @(negedge sys_rst);
  #100;
  @(posedge sys_clk);

//first time

  w_sof <= 'd1;
//  w_wr_num <= 'd5;
  w_wr_num <= 'd1;
  w_rd_start_bit <= 'd9;
  #CLKIN_PERIOD;
  w_sof    <= 'd0;

  @(posedge w_wr_rdy);
  #(0*CLKIN_PERIOD);
  w_wr_vld <= 'd1;
  w_wr_data <= 'h47;
  #CLKIN_PERIOD;
  w_wr_vld <= 'd0;

//  @(posedge w_wr_rdy);
//  #(1*CLKIN_PERIOD);
//  w_wr_vld <= 'd1;
//  w_wr_data <= 'h96;
//  #CLKIN_PERIOD;
//  w_wr_vld <= 'd0;

//  @(posedge w_wr_rdy);
//  #(3*CLKIN_PERIOD);
//  w_wr_vld <= 'd1;
//  w_wr_data <= 'h19;
//  #CLKIN_PERIOD;
//  w_wr_vld <= 'd0;

//  @(posedge w_wr_rdy);
//  #(4*CLKIN_PERIOD);
//  w_wr_vld <= 'd1;
//  w_wr_data <= 'h77;
//  #CLKIN_PERIOD;
//  w_wr_vld <= 'd0;

//  @(posedge w_wr_rdy);
//  #(0*CLKIN_PERIOD);
//  w_wr_vld <= 'd1;
//  w_wr_data <= 'h35;
//  #CLKIN_PERIOD;
//  w_wr_vld <= 'd0;

//second time

  @(posedge w_eof);
  #1000;

  w_sof <= 'd1;
  w_wr_num <= 'd0;
  w_rd_start_bit <= 'd0;
  #CLKIN_PERIOD;
  w_sof    <= 'd0;

//third time

  @(posedge w_eof);
  #1000;

  w_sof <= 'd1;
  w_wr_num <= 'd5;
  w_rd_start_bit <= 'd8;
  #CLKIN_PERIOD;
  w_sof    <= 'd0;

  @(posedge w_wr_rdy);
  #(0*CLKIN_PERIOD);
  w_wr_vld <= 'd1;
  w_wr_data <= 'h47;
  #CLKIN_PERIOD;
  w_wr_vld <= 'd0;

  @(posedge w_wr_rdy);
  #(1*CLKIN_PERIOD);
  w_wr_vld <= 'd1;
  w_wr_data <= 'h96;
  #CLKIN_PERIOD;
  w_wr_vld <= 'd0;

  @(posedge w_wr_rdy);
  #(0*CLKIN_PERIOD);
  w_wr_vld <= 'd1;
  w_wr_data <= 'h19;
  #CLKIN_PERIOD;
  w_wr_vld <= 'd0;

  @(posedge w_wr_rdy);
  #(0*CLKIN_PERIOD);
  w_wr_vld <= 'd1;
  w_wr_data <= 'h77;
  #CLKIN_PERIOD;
  w_wr_vld <= 'd0;

  @(posedge w_wr_rdy);
  #(0*CLKIN_PERIOD);
  w_wr_vld <= 'd1;
  w_wr_data <= 'h35;
  #CLKIN_PERIOD;
  w_wr_vld <= 'd0;

end

spi_master
#(
     .FRQ_DIV    ( 2   ),//support >=2
     .CPOL       ( 0   ),//clk default level
     .CPHA       ( 0   ),//data sample edge,0:first edge capture,1:first edge launch
     .WR_DATA_DW ( WR_DATA_DW   ),
     .RD_DATA_DW ( RD_DATA_DW   ),
     .USR_NUM_DW ( 8   ),
     .MSB        ( 1   ) 
)
u_spi
(
     .clk            ( sys_clk        ),//[ I] ,          1-bit
     .rst            ( sys_rst        ),//[ I] ,          1-bit

     .i_sof          ( w_sof          ),//[ I] ,          1-bit
     .i_wr_num       ( w_wr_num       ),//[ I] , USR_NUM_DW-bit
     .i_rd_start_bit ( w_rd_start_bit ),//[ I] , USR_NUM_DW-bit: 
     .i_sck_num      ( 'd40           ),//[ I] , USR_NUM_DW-bit
     .o_spi_busy     ( w_spi_busy     ),//[ O] ,          1-bit
     .o_eof          ( w_eof          ),//[ O] ,          1-bit
     .i_wr_vld       ( w_wr_vld       ),//[ I] ,          1-bit
     .i_wr_data      ( w_wr_data      ),//[ I] , WR_DATA_DW-bit
     .o_wr_rdy       ( w_wr_rdy       ),//[ O] ,          1-bit
     .o_rd_vld       ( w_rd_vld       ),//[ O] ,          1-bit
     .o_rd_data      ( w_rd_data      ),//[ O] , RD_DATA_DW-bit

     .o_sck          ( w_sck          ),//[ O] ,          1-bit
     .o_cs           ( w_cs           ),//[ O] ,          1-bit
     .i_miso         ( s_sdout        ),//[ I] ,          1-bit
     .o_mosi         ( w_mosi         ) //[ O] ,          1-bit
);


/* GTKWave */
initial
begin            
    $dumpfile("wave.vcd"); //生成的vcd文件名称
    $dumpvars(0, tb_top);    //tb模块名称
end
/* GTKWave */

endmodule
