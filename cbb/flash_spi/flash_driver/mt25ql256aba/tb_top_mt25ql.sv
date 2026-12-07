`timescale 1ns / 1ps
//`timescale 1ns / 100fs
`define SIM_EN
module tb_top_mt25ql;

parameter RST_ACTIVE = "HIGH";
parameter RESET_PERIOD = 1000;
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
parameter USR_NUM = 1;
parameter SIO_DW = 4;
parameter WR_DATA_DW = 8;
parameter FLASH_ADDR_DW = 32;

reg clk_div ='d0 ;

reg [USR_NUM-1:0]w_sof ='d0 ;
reg [USR_NUM-1:0]w_operation ='d0 ;
reg [FLASH_ADDR_DW*USR_NUM-1:0]w_op_total_byte_num ='d0;
reg [3*USR_NUM-1:0]w_read_mode ='d0;
reg [FLASH_ADDR_DW*USR_NUM-1:0]w_start_addr ='h00000d;
wire  w_wr_prog_fifo_full ;
wire [USR_NUM-1:0]w_wr_fifo_data_vld ;
wire [WR_DATA_DW*USR_NUM-1:0]w_wr_fifo_data ;
wire [USR_NUM-1:0]w_rd_data_vld ;
wire [8*USR_NUM-1:0]w_rd_data ;
wire  w_init_config_done ;
wire  w_work_busy ;
wire  w_eof ;
wire  w_erase_busy ;
wire  w_sck ;
wire  w_cs ;
wire [SIO_DW-1:0]w_io_sio ;

reg s_test_grad_dat_vld='d0;
reg [FLASH_ADDR_DW-1:0] s_test_grad_dat='d0;

always@(posedge clk_div)
begin
  if(sys_rst || (s_test_grad_dat == w_op_total_byte_num)) begin
    s_test_grad_dat_vld <= 'd0;
  end
  else if(w_sof && (!w_operation)) begin
    s_test_grad_dat_vld <= 'd1;
  end
  else if(s_test_grad_dat != 'd0) begin
    if(w_wr_prog_fifo_full) begin
      s_test_grad_dat_vld <= 'd0;
    end
    else begin
      s_test_grad_dat_vld <= 'd1;
    end
  end
  else begin
    s_test_grad_dat_vld <= s_test_grad_dat_vld;
  end
end

always@(posedge clk_div)
begin
  if(sys_rst || (s_test_grad_dat == w_op_total_byte_num)) begin
    s_test_grad_dat <= 'd0;
  end
  else if(w_sof && (!w_operation)) begin
    s_test_grad_dat <= 'd1;
  end
  else if(s_test_grad_dat != 'd0) begin
    if(!w_wr_prog_fifo_full) begin
      s_test_grad_dat <= s_test_grad_dat + 'd1;
    end
    else begin
      s_test_grad_dat <= s_test_grad_dat;
    end
  end
  else begin
    s_test_grad_dat <= s_test_grad_dat;
  end
end

assign  w_wr_fifo_data_vld = s_test_grad_dat_vld;
assign  w_wr_fifo_data = s_test_grad_dat[7:0];

initial begin
  #1;
  @(posedge w_init_config_done);
  #1000;
  @(posedge clk_div);
  w_sof <= 'd1;
  w_op_total_byte_num <= 'd300;
  @(posedge clk_div);
  w_sof <= 'd0;

  @(posedge w_eof);
  #2000;
  @(posedge clk_div);
  w_sof <= 'd1;
  w_op_total_byte_num <= 'd300;
  w_operation <= 'd1;
  @(posedge clk_div);
  w_sof <= 'd0;

  @(posedge w_eof);
  #2000;
  @(posedge clk_div);
  w_sof <= 'd1;
  w_op_total_byte_num <= 'd300;
  w_operation <= 'd1;
  w_read_mode <= 'd2;
  @(posedge clk_div);
  w_sof <= 'd0;
end

always@(posedge sys_clk)
begin
  clk_div <= ~clk_div;
end

pullup (w_cs);
genvar i;
generate
  for(i=0;i<SIO_DW;i++) begin
    pullup (w_io_sio[i]);
  end
endgenerate

mt25ql256aba_driver_top
#(
     .USR_NUM           ( USR_NUM       ),
     .CLK_PRD           ( CLKIN_PERIOD  ),//unit:ns 
     .SCK_FRQ_DIV       ( 4             ),//support >=4
     .SIO_TYPE          ( "IO"          ),//support "IO","normal"
     .SIO_DW            ( SIO_DW        ),
     .FLASH_WR_BOUNDARY ( 256           ),
     .PLATFORM          ( "amd"         ),//support "amd" or "gowin"
     .WR_DEPTH          ( 512           ),//Recommended greater than 2*FLASH_WR_BOUNDARY
     .WR_DATA_DW        ( WR_DATA_DW    ),
     .FLASH_ADDR_DW     ( FLASH_ADDR_DW ) 
)
u_dut
(
     .clk                 ( clk_div               ),//[ I] ,                     1-bit
     .rst                 ( sys_rst               ),//[ I] ,                     1-bit

     .i_usr_charge_req    ( 'd1    ),//[ I] ,               USR_NUM-bit: [0]have highest prior
     .o_usr_grant         (          ),//[ O] ,               USR_NUM-bit

     .i_sof               ( w_sof               ),//[ I] ,               USR_NUM-bit
     .i_operation         ( w_operation         ),//[ I] ,               USR_NUM-bit: 1:read
     .i_op_total_byte_num ( w_op_total_byte_num ),//[ I] , FLASH_ADDR_DW*USR_NUM-bit: read or write byte num
     .i_start_addr        ( w_start_addr        ),//[ I] , FLASH_ADDR_DW*USR_NUM-bit
     .o_wr_prog_fifo_full ( w_wr_prog_fifo_full ),//[ O] ,                     1-bit
     .i_wr_fifo_data_vld  ( w_wr_fifo_data_vld  ),//[ I] ,               USR_NUM-bit
     .i_wr_fifo_data      ( w_wr_fifo_data      ),//[ I] ,    WR_DATA_DW*USR_NUM-bit
     .o_rd_data_vld       ( w_rd_data_vld       ),//[ O] ,               USR_NUM-bit
     .o_rd_data           ( w_rd_data           ),//[ O] ,             8*USR_NUM-bit
     .o_init_config_done  ( w_init_config_done  ),//[ O] , 1-bit
     .o_work_busy         ( w_work_busy         ),//[ O] ,                     1-bit
     .o_eof               ( w_eof               ),//[ O] ,                     1-bit
     .o_erase_busy        ( w_erase_busy        ),//[ O] ,                     1-bit

     .o_sck               ( w_sck               ),//[ O] ,                     1-bit
     .o_cs                ( w_cs                ),//[ O] ,                     1-bit
     .io_sio              ( w_io_sio            ) //[IO] ,                SIO_DW-bit
);

mt25ql256aba_flash_bfm
#(
     .SIO_TYPE     ( "IO"   ),//support "IO","normal"
     .SIO_DW       ( SIO_DW ),
     .MIN_USE_ADDR ( 'h5      ),//use to addr offset
     .MEM_FILE     ( "D:/My_folder/rtl/cbb/spi_master/flash_driver/mt25ql256aba/flash_mem.txt" ) 
)
u_mt25ql256aba_flash_bfm
(
     .clk    ( sys_clk  ),//[ I] ,      1-bit
     .rst    ( sys_rst  ),//[ I] ,      1-bit

     .i_sck  ( w_sck    ),//[ I] ,      1-bit
     .i_cs   ( w_cs     ),//[ I] ,      1-bit
     .io_sio ( w_io_sio ) //[IO] , SIO_DW-bit
);

/* GTKWave */
initial
begin            
    $dumpfile("wave.vcd"); //生成的vcd文件名称
    $dumpvars(0, tb_top_mt25ql);    //tb模块名称
end
/* GTKWave */

endmodule
