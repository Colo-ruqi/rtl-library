`timescale 1ns / 1ps
//`timescale 1ns / 100fs
`define SIM_EN
module tb_top_iic_slv;

parameter RST_ACTIVE = "HIGH";
parameter RESET_PERIOD = 1000;
parameter CLKIN_PERIOD = 50;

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
  parameter          WR_SPLIT   = 0;
  parameter          FRQ_DIV    = 8; //support >=4
  parameter          ID_DW      = 7; //8n-1
  parameter          ADDR_DW    = 16; //interger multiple of 8
  parameter          WR_DATA_DW = 16; //interger multiple of 8
  parameter          RD_DATA_DW = 16; //interger multiple of 8
  parameter          USR_NUM_DW = 8;

//  parameter          WR_SPLIT   = 1;
//  parameter          FRQ_DIV    = 40; //support >=4
//  parameter          ID_DW      = 7; //8n-1
//  parameter          ADDR_DW    = 8; //interger multiple of 8
//  parameter          WR_DATA_DW = 8; //interger multiple of 8
//  parameter          RD_DATA_DW = 8; //interger multiple of 8
//  parameter          USR_NUM_DW = 8;

reg  w_sof ;
wire  w_eof ;
reg  w_wr_vld ;
reg [WR_DATA_DW-1:0]w_wr_data ;
wire  w_wr_rdy ;

wire  w_rd_vld ;
wire [RD_DATA_DW-1:0]w_rd_data ;


reg  w_rd_mode ;
reg  w_command ;
reg [USR_NUM_DW-1:0]w_op_num ;
wire  w_iic_busy ;
reg [ID_DW-1:0]w_device_id ;
reg [ADDR_DW-1:0]w_addr ;

wire  w_scl ;
wire  w_sda ;

    pullup (w_sda);

initial begin
  w_device_id <= 7'b1101000;

  w_sof <= 'd0;
  w_op_num <= 'd0;
  w_wr_vld <= 'd0;
  w_wr_data <= 'd0;

  w_rd_mode <= 'd0;
  w_command <= 'd0;
  w_addr <= 'd0;
  #1;
  @(negedge sys_rst);
  #100;

//first time

  w_sof <= 'd1;
  w_op_num <= 'd1;
  w_wr_vld <= 'd1;
  w_wr_data <= 'h4726;
  w_rd_mode <= 'd0;
  w_command <= 'd0;
  w_addr <= 'h9527;
  #CLKIN_PERIOD;
  w_sof    <= 'd0;
  w_wr_vld <= 'd0;

//second time

  @(posedge w_eof);
  #1000;

  w_sof <= 'd1;
  w_op_num <= 'd2;
  w_wr_vld <= 'd1;
  w_wr_data <= 'h2981;
  w_rd_mode <= 'd0;
  w_command <= 'd0;
  w_addr <= 'h3618;
  #CLKIN_PERIOD;
  w_sof    <= 'd0;
  w_wr_vld <= 'd0;

  @(posedge w_wr_rdy);
  #(4*CLKIN_PERIOD);
  w_wr_vld <= 'd1;
  w_wr_data <= 'h4715;
  #CLKIN_PERIOD;
  w_wr_vld <= 'd0;

//third time

  @(posedge w_eof);
  #1000;

  w_sof <= 'd1;
  w_op_num <= 'd1;
  w_wr_vld <= 'd0;
  w_wr_data <= 'h2981;
  w_rd_mode <= 'd0;
  w_command <= 'd1;
  w_addr <= 'h5a5a;
  #CLKIN_PERIOD;
  w_sof    <= 'd0;

//forth time

  if(WR_SPLIT) begin
    @(posedge w_eof);
    #1000;
    w_sof <= 'd1;
    w_op_num <= 'd0;
    w_rd_mode <= 'd1;
    w_command <= 'd0;
    w_addr <= 'h3069;
    #CLKIN_PERIOD;
    w_sof    <= 'd0;
  end

  @(posedge w_eof);
  #1000;
  w_sof <= 'd1;
  w_op_num <= 'd3;
  w_wr_vld <= 'd0;
  w_wr_data <= 'h2981;
  w_rd_mode <= 'd1;
  w_command <= 'd1;
  w_addr <= 'h3069;
  #CLKIN_PERIOD;
  w_sof    <= 'd0;

  //========== end =====
  @(posedge w_eof);
  #1000;
  w_sof <= 'd1;
  w_op_num <= 'd0;
  w_command <= 'd1;
  #CLKIN_PERIOD;
  w_sof    <= 'd0;

end


iic_master
#(
     .WR_SPLIT   ( WR_SPLIT   ),
     .FRQ_DIV    ( FRQ_DIV    ),//support >=4,recommand interger multiple of 4
     .ID_DW      ( ID_DW      ),//8n-1
     .ADDR_DW    ( ADDR_DW    ),//interger multiple of 8
     .WR_DATA_DW ( WR_DATA_DW ),//interger multiple of 8
     .RD_DATA_DW ( RD_DATA_DW ),//interger multiple of 8
     .USR_NUM_DW ( USR_NUM_DW ) 
)
u_iic
(
     .clk         ( sys_clk       ),//[ I] ,          1-bit
     .rst         ( sys_rst       ),//[ I] ,          1-bit

     .i_sof       ( w_sof       ),//[ I] ,          1-bit
     .i_rd_mode   ( w_rd_mode   ),//[ I] ,          1-bit: 0:repeat read 1:split read
     .i_command   ( w_command   ),//[ I] ,          1-bit: 0:write 1:read
     .i_op_num    ( w_op_num    ),//[ I] , USR_NUM_DW-bit: write or read number
     .o_iic_busy  ( w_iic_busy  ),//[ O] ,          1-bit
     .o_eof       ( w_eof       ),//[ O] ,          1-bit

     .i_device_id ( w_device_id ),//[ I] ,      ID_DW-bit
     .i_addr      ( w_addr      ),//[ I] ,    ADDR_DW-bit
     .o_wr_rdy    ( w_wr_rdy    ),//[ O] ,          1-bit
     .i_wr_vld    ( w_wr_vld    ),//[ I] ,          1-bit
     .i_wr_data   ( w_wr_data   ),//[ I] , WR_DATA_DW-bit
     .o_rd_vld    ( w_rd_vld    ),//[ O] ,          1-bit
     .o_rd_data   ( w_rd_data   ),//[ O] , RD_DATA_DW-bit

     .scl         ( w_scl       ),//[ O] ,          1-bit
     .sda         ( w_sda       ) //[IO] ,          1-bit
);

wire  w_id_vld ;
wire [6:0]w_recv_id ;
wire  w_addr_vld ;
wire [ADDR_DW-1:0]w_bfm_addr ;
wire  w_mst_wr_flg ;
wire  w_mst_rd_flg ;
wire  w_mst_wr_dat_vld ;
wire [7:0]w_mst_wr_dat ;
wire [31:0]w_wr_num ;
wire  w_mst_rd_dat_vld ;
wire [7:0]w_mst_rd_dat ;
wire [31:0]w_rd_num ;
wire  w_mst_wr_error ;

//iic_slave_bfm
//#(
//     .MSB                 ( 1            ),
//     .ADDR_BYTE_NUM       ( 2            ),
//     .DEVICE_ID           ( 7'b1101000   ),
////     .PATTERN             ( 8'h10        ),//"SEQUEN","FILE",others:"1"
//     .PATTERN             ( "FILE"       ),//"SEQUEN","FILE",others:"1"
//     .MST_RD_FILE         ( "D:/My_folder/rtl/cbb/iic/iic_rd_sim.txt"),
//     .MST_WR_COMPARE_FILE ( "none"),//surport "none"
//     .SCL_PRD             ( CLKIN_PERIOD*FRQ_DIV     ) //unit:ns
//)
//u_iic_slave_bfm
//(
//     .scl              ( w_scl  ),//[ I] ,  1-bit
//     .sda              ( w_sda ),//[IO] ,  1-bit
//     .o_id_vld         ( w_id_vld          ),//[ O] ,  1-bit
//     .o_recv_id        ( w_recv_id         ),//[ O] ,  7-bit
//     .o_addr_vld       ( w_addr_vld        ),//[ O] ,  1-bit
//     .o_addr           ( w_bfm_addr            ),//[ O] ,  [ADDR_BYTE_NUM*8-1:0]-bit
//     .o_mst_wr_flg     ( w_mst_wr_flg      ),//[ O] ,  1-bit
//     .o_mst_rd_flg     ( w_mst_rd_flg      ),//[ O] ,  1-bit
//     .o_mst_wr_dat_vld ( w_mst_wr_dat_vld  ),//[ O] ,  1-bit
//     .o_mst_wr_dat     ( w_mst_wr_dat      ),//[ O] ,  8-bit
//     .o_wr_num         ( w_wr_num          ),//[ O] , 32-bit
//     .o_mst_rd_dat_vld ( w_mst_rd_dat_vld  ),//[ O] ,  1-bit
//     .o_mst_rd_dat     ( w_mst_rd_dat      ),//[ O] ,  8-bit
//     .o_rd_num         ( w_rd_num          ),//[ O] , 32-bit
//     .o_mst_wr_error   ( w_mst_wr_error    ) //[ O] ,  1-bit
//);


wire  w_slv_nack_en ;
wire  w_iic_slv_busy ;
wire  w_slv_eof ;
wire  w_recv_error_id ;
wire  w_addr_slv_vld ;
wire [ADDR_DW-1:0]w_slv_addr ;
wire  w_rx_vld ;
wire [WR_DATA_DW-1:0]w_rx_data ;
wire  w_tx_rdy ;
reg  w_tx_vld ;
reg [RD_DATA_DW-1:0]w_tx_data ;

iic_slave
#(
     .ID_DW      ( ID_DW      ),//8n-1
     .SLV_ID     ( 7'b1101000 ),
     .ADDR_DW    ( ADDR_DW    ),//interger multiple of 8
     .TX_DATA_DW ( RD_DATA_DW ),//interger multiple of 8
     .RX_DATA_DW ( WR_DATA_DW ) //interger multiple of 8
)
u_iic_slave
(
     .clk             ( sys_clk         ),//[ I] ,          1-bit
     .rst             ( sys_rst         ),//[ I] ,          1-bit

     .i_slv_nack_en   ( 'd0             ),//[ I] ,          1-bit
     .o_iic_busy      ( w_iic_slv_busy  ),//[ O] ,          1-bit
     .o_eof           ( w_slv_eof       ),//[ O] ,          1-bit
     .o_recv_error_id ( w_recv_error_id ),//[ O] ,          1-bit
     .o_addr_vld      ( w_addr_slv_vld  ),//[ O] ,          1-bit
     .o_addr          ( w_slv_addr      ),//[ O] ,    ADDR_DW-bit
     .o_rx_vld        ( w_rx_vld        ),//[ O] ,          1-bit
     .o_rx_data       ( w_rx_data       ),//[ O] , RX_DATA_DW-bit
     .o_tx_rdy        ( w_tx_rdy        ),//[ O] ,          1-bit
     .i_tx_vld        ( w_tx_vld        ),//[ I] ,          1-bit
     .i_tx_data       ( w_tx_data       ),//[ I] , TX_DATA_DW-bit

     .scl             ( w_scl           ),//[ I] ,          1-bit
     .sda             ( w_sda           ) //[IO] ,          1-bit
);

initial begin
  w_tx_vld <= 'd0;
  w_tx_data <= 'd0;
  #1;
  @(negedge sys_rst);
  #100;

  @(posedge w_tx_rdy);
  w_tx_vld <= 'd1;
  w_tx_data <= 'h7a19;
  #CLKIN_PERIOD;
  w_tx_vld <= 'd0;

  @(posedge w_tx_rdy);
  w_tx_vld <= 'd1;
  w_tx_data <= 'h325a;
  #CLKIN_PERIOD;
  w_tx_vld <= 'd0;

  @(posedge w_tx_rdy);
  w_tx_vld <= 'd1;
  w_tx_data <= 'h0400;
  #CLKIN_PERIOD;
  w_tx_vld <= 'd0;

  @(posedge w_tx_rdy);
  w_tx_vld <= 'd1;
  w_tx_data <= 'hff01;
  #CLKIN_PERIOD;
  w_tx_vld <= 'd0;

  @(posedge w_tx_rdy);
  w_tx_vld <= 'd1;
  w_tx_data <= 'h02ff;
  #CLKIN_PERIOD;
  w_tx_vld <= 'd0;

  @(posedge w_tx_rdy);
  w_tx_vld <= 'd1;
  w_tx_data <= 'h0101;
  #CLKIN_PERIOD;
  w_tx_vld <= 'd0;

  @(posedge w_tx_rdy);
  w_tx_vld <= 'd1;
  w_tx_data <= 'hff5a;
  #CLKIN_PERIOD;
  w_tx_vld <= 'd0;

  @(posedge w_tx_rdy);
  w_tx_vld <= 'd1;
  w_tx_data <= 'h5a5a;
  #CLKIN_PERIOD;
  w_tx_vld <= 'd0;

  @(posedge w_tx_rdy);
  w_tx_vld <= 'd1;
  w_tx_data <= 'h5a5a;
  #CLKIN_PERIOD;
  w_tx_vld <= 'd0;

  @(posedge w_tx_rdy);
  w_tx_vld <= 'd1;
  w_tx_data <= 'h5a5a;
  #CLKIN_PERIOD;
  w_tx_vld <= 'd0;

end

/* GTKWave */
initial
begin            
    $dumpfile("wave.vcd"); //生成的vcd文件名称
    $dumpvars(0, tb_top_iic_slv);    //tb模块名称
end
/* GTKWave */

//wire    [6:0]          s_dev_addr;   
//wire                   s_iic_wr_en;     
//wire    [7:0]          s_iic_wr_data;   
//wire                   s_iic_rd_en;     
//wire    [7:0]          s_iic_rd_data;   
//wire                   o_iic_write_done;     
//wire                   o_iic_read_done;     

//    iic_slave u_usb_iic (
//     .clk              ( sys_clk          ),
//     .rst_n            ( ~sys_rst         ),
//     .i_scl            ( w_scl            ),
//     .i_sda            ( w_sda            ),
//     .o_sda            ( w_sda            ),
//     .o_dev_addr       ( s_dev_addr       ),
//     .o_write_en       ( s_iic_wr_en      ),
//     .o_write_data     ( s_iic_wr_data    ),
//     .o_write_clk      (                  ),
//     .o_read_en        ( s_iic_rd_en      ),
//     .i_read_data      ( 'h5b    ),
//     .o_read_clk       (                  ),
//     .o_iic_write_done ( o_iic_write_done ),
//     .o_iic_read_done  ( o_iic_read_done  ) 
//     );


endmodule
