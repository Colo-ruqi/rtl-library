//`timescale 1ns / 1ps
`timescale 1ns / 100fs
//`timescale 1ps/100fs
`define SIM_EN

`include "ddr3_param.vh"

module tb_top;

//**************************************************************************//
//DDR Reset Generation
//**************************************************************************//
reg                                ddr_sys_rst_n;
wire                               ddr_sys_rst             ; 

wire          [DQ_WIDTH  -1:0]          ddr3_dq_fpga        ; 
wire          [DQS_WIDTH -1:0]          ddr3_dqs_p_fpga     ; 
wire          [DQS_WIDTH -1:0]          ddr3_dqs_n_fpga     ; 
wire          [ROW_WIDTH -1:0]          ddr3_addr_fpga      ; 
wire          [3         -1:0]          ddr3_ba_fpga        ; 
wire                                    ddr3_ras_n_fpga     ; 
wire                                    ddr3_cas_n_fpga     ; 
wire                                    ddr3_we_n_fpga      ; 
wire                                    ddr3_reset_n        ; 
wire          [1         -1:0]          ddr3_cke_fpga       ; 
wire          [1         -1:0]          ddr3_ck_p_fpga      ; 
wire          [1         -1:0]          ddr3_ck_n_fpga      ; 
wire          [DM_WIDTH  -1:0]          ddr3_dm_fpga        ; 
wire          [ODT_WIDTH -1:0]          ddr3_odt_fpga       ; 
wire                                    init_calib_complete ; 

initial begin
  ddr_sys_rst_n = 1'b0;
  #(RESET_PERIOD/1000.0);//switch to ns
    ddr_sys_rst_n = 1'b1;
 end

 assign ddr_sys_rst = RST_ACT_LOW ? ddr_sys_rst_n : ~ddr_sys_rst_n;

//**************************************************************************//
//DDR Clock Generation
//**************************************************************************//
reg                          ddr_sys_clk_i    ; 
reg                          ddr_clk_ref_i    ; 

  initial
    ddr_sys_clk_i = 1'b0;
  always
    ddr_sys_clk_i = #(CLKIN_PERIOD/2.0/1000.0) ~ddr_sys_clk_i;//switch to ns


  initial
    ddr_clk_ref_i = 1'b0;
  always
    ddr_clk_ref_i = #(REFCLK_PERIOD/1000.0) ~ddr_clk_ref_i;//switch to ns


//**************************************************************************//
//        USER PART
//**************************************************************************//
  parameter          WR_MODE                = "break"                      ; //support "block" ,"break" 
  parameter          RD_MODE                = "break"                      ; //support "block" ,"break" 
  parameter          WR_TIME_MODE           = "cycle"                      ; //break write process select
                                                                             //support "time" unit:ns ,or "cycle" 
  parameter          WR_WAIT_TIME           = 100                         ; //break write process time,unit:ns or cycle
  parameter          C0_WR_USER_NUM         = 2                            ; 
  parameter          C0_RD_USER_NUM         = 2                            ; 
  parameter          C0_USER_NUM            = C0_WR_USER_NUM+C0_RD_USER_NUM;
  parameter          CMD_MODE               = "SINGLE"                     ; //support "SINGLE","STORE"
  parameter          C0_WR_DATA_WIDTH       = 128                          ; 
  parameter          C0_RD_DATA_WIDTH       = 128                          ; 
  parameter          START_ADDR_W           = 17                           ; 
  parameter          SKIP_ADDR_W            = 16                           ; 
  parameter          BURST_LEN_W            = 16                           ; 
  parameter          BURST_NUM_W            = 16                           ; 
  parameter          CMD_FIFO_DEPTH         = 512                          ; 
  parameter          CMD_FIFO_PROG_FULL     = 3                            ; //cmd arbit level up num
  parameter          WR_DATA_FIFO_DEPTH     = 2048                         ; //usr write port depth
  parameter          WR_DATA_FIFO_PROG_FULL = WR_DATA_FIFO_DEPTH/2         ; 
  parameter          RD_DATA_FIFO_DEPTH     = 2048                         ; //usr read port depth
  parameter          RD_DATA_FIFO_RDY_NUM   = RD_DATA_FIFO_DEPTH/2         ; //c0_user_rd_rdy=1 when fifo save RD_DATA_FIFO_RDY_NUM num
  parameter          RD_DATA_FIFO_PROG_FULL = RD_DATA_FIFO_DEPTH*7/8       ;

  parameter          USR_PRD =  30      ;

wire [C0_USER_NUM-1:0]w_c0_user_clk_i ;
wire [C0_USER_NUM-1:0]w_c0_user_rst_i ;
wire [C0_USER_NUM-1:0]w_c0_user_cmd_en ;
wire [C0_USER_NUM*BURST_LEN_W-1:0]w_c0_user_busrt_length ;
wire [C0_USER_NUM*BURST_NUM_W-1:0]w_c0_user_busrt_num ;
wire [C0_USER_NUM*START_ADDR_W-1:0]w_c0_user_start_addr ;
wire [C0_USER_NUM*SKIP_ADDR_W-1:0]w_c0_user_skip_addr ;
wire [C0_USER_NUM-1:0]w_c0_user_done ;
wire [C0_USER_NUM-1:0]w_c0_user_cmd_tready ;
wire [C0_USER_NUM-1:0]w_c0_user_dat_prog_full ;
wire [C0_WR_USER_NUM-1:0]w_c0_user_wr_en ;
wire [C0_WR_USER_NUM*C0_WR_DATA_WIDTH-1:0]w_c0_user_wr_data ;
wire [C0_RD_USER_NUM-1:0]w_c0_user_rd_en ;
wire [C0_RD_USER_NUM-1:0]w_c0_user_rd_empty ;
wire [C0_RD_USER_NUM-1:0]w_c0_user_rd_rdy ;
wire [C0_RD_USER_NUM-1:0]w_c0_user_rvld ;
wire [C0_RD_USER_NUM*C0_RD_DATA_WIDTH-1:0]w_c0_user_rdata ;
wire                                    s_usr_clk ; 
wire                                    s_ddr_clk_sync_rst ; 

reg usr_clk='d0;
always #(USR_PRD/2) usr_clk = ~usr_clk;

reg rd_cmd_en1='d0;
reg rd_cmd_en0='d0;
reg wr_cmd_en1='d0;
reg wr_cmd_en0='d0;
reg [BURST_LEN_W-1:0] wr_bl0 ='d0;
reg [BURST_LEN_W-1:0] wr_bl1 ='d0;
reg [BURST_LEN_W-1:0] rd_bl0 ='d0;
reg [BURST_LEN_W-1:0] rd_bl1 ='d0;

reg [BURST_NUM_W-1:0] wr_bn0 ='d0;
reg [BURST_NUM_W-1:0] wr_bn1 ='d0;
reg [BURST_NUM_W-1:0] rd_bn0 ='d0;
reg [BURST_NUM_W-1:0] rd_bn1 ='d0;

reg [START_ADDR_W-1:0] wr_start_addr0 ='d0;
reg [START_ADDR_W-1:0] wr_start_addr1 ='d0;
reg [START_ADDR_W-1:0] rd_start_addr0 ='d0;
reg [START_ADDR_W-1:0] rd_start_addr1 ='d0;

reg [SKIP_ADDR_W-1:0] wr_skip_addr0 ='d0;
reg [SKIP_ADDR_W-1:0] wr_skip_addr1 ='d0;
reg [SKIP_ADDR_W-1:0] rd_skip_addr0 ='d0;
reg [SKIP_ADDR_W-1:0] rd_skip_addr1 ='d0;

reg wr_en0='d0;
reg wr_en1='d0;
wire rd_en0;
wire rd_en1;
wire rd_dat0_vld;
wire rd_dat1_vld;
wire [C0_RD_DATA_WIDTH-1:0] rd_dat0;
wire [C0_RD_DATA_WIDTH-1:0] rd_dat1;

reg [C0_WR_DATA_WIDTH-1:0] wr_dat0 ='d0;
reg [C0_WR_DATA_WIDTH-1:0] wr_dat1 ='d0;

assign  w_c0_user_clk_i = {4{usr_clk}};
assign  w_c0_user_rst_i = 'd0;
assign  w_c0_user_cmd_en = {rd_cmd_en1, rd_cmd_en0, wr_cmd_en1,wr_cmd_en0};
assign  w_c0_user_busrt_length = {rd_bl1, rd_bl0, wr_bl1,wr_bl0};
assign  w_c0_user_busrt_num = {rd_bn1, rd_bn0, wr_bn1,wr_bn0};
assign  w_c0_user_start_addr = {rd_start_addr1, rd_start_addr0, wr_start_addr1,wr_start_addr0};
assign  w_c0_user_skip_addr = {rd_skip_addr1, rd_skip_addr0, wr_skip_addr1,wr_skip_addr0};
assign  w_c0_user_wr_en = {wr_en1,wr_en0};
assign  w_c0_user_wr_data = {wr_dat1,wr_dat0};

assign  rd_en0 = ~w_c0_user_rd_empty[0];
assign  rd_en1 = ~w_c0_user_rd_empty[1];
assign  w_c0_user_rd_en = {rd_en1,rd_en0};
assign  rd_dat0_vld = w_c0_user_rvld[0];
assign  rd_dat1_vld = w_c0_user_rvld[1];
assign  rd_dat0 = w_c0_user_rdata[0 +: C0_WR_DATA_WIDTH];
assign  rd_dat1 = w_c0_user_rdata[C0_WR_DATA_WIDTH +: C0_WR_DATA_WIDTH];

initial begin
  wr_cmd_en0 <= 'd0;
  wr_start_addr0 <= 'd0;
  wr_skip_addr0 <= 'd0;
  wr_bl0 <= 'd0;
  wr_bn0 <= 'd0;
  wr_en0 <= 'd0;
  wr_dat0 <= 'd0;
  #1;
  @(posedge init_calib_complete);
  #1000;
//  wr_cmd_en0 <= 'd1;
//  wr_start_addr0 <= 'd0;
//  wr_skip_addr0 <= 'd0;
//  wr_bl0 <= 'd1;
//  wr_bn0 <= 'd1;
//  wr_en0 <= 'd1;
//  wr_dat0 <= 'heb90_55ab_eb90_55ab;
//  #USR_PRD;
//  wr_cmd_en0 <= 'd0;
//  wr_start_addr0 <= 'd0;
//  wr_skip_addr0 <= 'd0;
//  wr_bl0 <= 'd1;
//  wr_bn0 <= 'd1;
//  wr_en0 <= 'd0;
//  wr_dat0 <= 'h0;

  wr_cmd_en0 <= 'd1;
  wr_start_addr0 <= 'd0;
  wr_skip_addr0 <= 'd0;
  wr_bl0 <= 'd2;
  wr_bn0 <= 'd1;
  wr_en0 <= 'd1;
  wr_dat0 <= 'heb90_55ab_eb90_0001;
  #USR_PRD;
  wr_cmd_en0 <= 'd0;
  wr_dat0 <= 'heb90_55ab_eb90_0002;
  #USR_PRD;
  wr_start_addr0 <= 'd0;
  wr_skip_addr0 <= 'd0;
  wr_bl0 <= 'd2;
  wr_bn0 <= 'd1;
  wr_en0 <= 'd0;
  wr_dat0 <= 'h0;
end

initial begin
  wr_cmd_en1 <= 'd0;
  wr_start_addr1 <= 'd0;
  wr_skip_addr1 <= 'd0;
  wr_bl1 <= 'd0;
  wr_bn1 <= 'd0;
  wr_en1 <= 'd0;
  wr_dat1 <= 'd0;
  #1;
  @(posedge init_calib_complete);
  #1000;
  $display("***********************************************************************");
  $display("********************START WR*******************************************");
  $display("***********************************************************************");
  wr_cmd_en1 <= 'd1;
  wr_start_addr1 <= 'h1_0000;
  wr_skip_addr1 <= 'h1000;
  wr_bl1 <= 'd1;
  wr_bn1 <= 'd16;
  #USR_PRD;
  wr_cmd_en1 <= 'd0;
  wr_start_addr1 <= 'h1_0000;
  wr_skip_addr1 <= 'h1000;
  wr_bl1 <= 'd1;
  wr_bn1 <= 'd16;
  #USR_PRD;
  gen_dat1('h8765_0000,16);
end

initial begin
  rd_cmd_en0 <= 'd0;
  rd_start_addr0 <= 'd0;
  rd_skip_addr0 <= 'd0;
  rd_bl0 <= 'd0;
  rd_bn0 <= 'd0;
  #1;

  @(posedge wr_cmd_en0);
  #200;
  @(posedge w_c0_user_done[0]);
  #1000;
  rd_cmd_en0 <= 'd1;
  rd_start_addr0 <= 'd0;
  rd_skip_addr0 <= 'd0;
  rd_bl0 <= 'd2;
  rd_bn0 <= 'd1;
  #USR_PRD;
  rd_cmd_en0 <= 'd0;
  rd_start_addr0 <= 'd0;
  rd_skip_addr0 <= 'd0;
  rd_bl0 <= 'd2;
  rd_bn0 <= 'd1;
end

initial begin
  rd_cmd_en1 <= 'd0;
  rd_start_addr1 <= 'd0;
  rd_skip_addr1 <= 'd0;
  rd_bl1 <= 'd0;
  rd_bn1 <= 'd0;
  #1;

  @(posedge wr_cmd_en1);
  #200;
  @(posedge w_c0_user_done[1]);
  #1000;
  $display("***********************************************************************");
  $display("********************START RD*******************************************");
  $display("***********************************************************************");
  rd_cmd_en1 <= 'd1;
  rd_start_addr1 <= 'h1_0000;
  rd_skip_addr1 <= 'h1000;
  rd_bl1 <= 'd1;
  rd_bn1 <= 'd16;
  #USR_PRD;
  rd_cmd_en1 <= 'd0;
  rd_start_addr1 <= 'h1_0000;
  rd_skip_addr1 <= 'h1000;
  rd_bl1 <= 'd1;
  rd_bn1 <= 'd16;
  @(posedge w_c0_user_done[3]);
  $display("***********************************************************************");
  $display("**********************END RD*******************************************");
  $display("***********************************************************************");
end

ddr3_ctrl#(
     .WR_MODE            ( WR_MODE            ),//support "block" ,"break" 
     .RD_MODE            ( RD_MODE            ),//support "block" ,"break" 
     .WR_TIME_MODE       ( WR_TIME_MODE       ),//break write process select
                                                //support "time" unit:ns ,or "cycle" 
     .WR_WAIT_TIME       ( WR_WAIT_TIME       ),//break write process time,unit:ns or cycle
     .C0_WR_USER_NUM     ( C0_WR_USER_NUM     ),
     .C0_RD_USER_NUM     ( C0_RD_USER_NUM     ),
     .CMD_MODE           ( CMD_MODE           ),//support "SINGLE","STORE"
     .C0_WR_DATA_WIDTH   ( C0_WR_DATA_WIDTH   ),
     .C0_RD_DATA_WIDTH   ( C0_RD_DATA_WIDTH   ),
     .START_ADDR_W       ( START_ADDR_W       ),
     .SKIP_ADDR_W        ( SKIP_ADDR_W        ),
     .BURST_LEN_W        ( BURST_LEN_W        ),
     .BURST_NUM_W        ( BURST_NUM_W        ),
     .CMD_FIFO_DEPTH     ( CMD_FIFO_DEPTH     ),
     .CMD_FIFO_PROG_FULL ( CMD_FIFO_PROG_FULL ),//cmd arbit level up num
     .WR_DATA_FIFO_DEPTH ( WR_DATA_FIFO_DEPTH ),//usr write port depth
     .RD_DATA_FIFO_DEPTH ( RD_DATA_FIFO_DEPTH ) //usr read port depth
)
u_dut_top
(
	// Single-ended iodelayctrl clk (reference clock)
     .clk_ref_i              ( ddr_clk_ref_i            ),//[ I] ,                               1-bit
     .sys_clk_i              ( ddr_sys_clk_i            ),//[ I] ,                               1-bit
     .sys_rst                ( ddr_sys_rst              ),//[ I] ,                               1-bit

    // ddr3_c0 memery interface
     .c0_ddr3_dq             ( ddr3_dq_fpga        ),//[IO] ,                              32-bit
     .c0_ddr3_dqs_n          ( ddr3_dqs_n_fpga     ),//[IO] ,                               4-bit
     .c0_ddr3_dqs_p          ( ddr3_dqs_p_fpga     ),//[IO] ,                               4-bit
     .c0_ddr3_reset_n        ( ddr3_reset_n        ),//[ O] ,                               1-bit
     .c0_ddr3_we_n           ( ddr3_we_n_fpga      ),//[ O] ,                               1-bit
     .c0_ddr3_ras_n          ( ddr3_ras_n_fpga     ),//[ O] ,                               1-bit
     .c0_ddr3_cas_n          ( ddr3_cas_n_fpga     ),//[ O] ,                               1-bit
     .c0_ddr3_cke            ( ddr3_cke_fpga       ),//[ O] ,                               1-bit
     .c0_ddr3_ck_p           ( ddr3_ck_p_fpga      ),//[ O] ,                               1-bit
     .c0_ddr3_ck_n           ( ddr3_ck_n_fpga      ),//[ O] ,                               1-bit
     .c0_ddr3_cs_n           (                     ),//[ O] ,                               1-bit
     .c0_ddr3_odt            ( ddr3_odt_fpga       ),//[ O] ,                               1-bit
     .c0_ddr3_ba             ( ddr3_ba_fpga        ),//[ O] ,                               3-bit
     .c0_ddr3_dm             ( ddr3_dm_fpga        ),//[ O] ,                               4-bit
     .c0_ddr3_addr           ( ddr3_addr_fpga      ),//[ O] ,                              15-bit
     .c0_ui_clk              ( s_usr_clk           ),//[ O] ,                               1-bit
     .c0_ui_clk_sync_rst     ( s_ddr_clk_sync_rst  ),//[ O] ,                               1-bit
     .c0_init_calib_complete ( init_calib_complete ),//[ O] ,                               1-bit
     .c0_device_temp         (                     ),//[ O] ,                              12-bit

//--**********************************************************************    
	// user interface signals
// c0
     .c0_user_clk_i          ( w_c0_user_clk_i        ),//[ I] ,                     C0_USER_NUM-bit
     .c0_user_rst_i          ( w_c0_user_rst_i        ),//[ I] ,                     C0_USER_NUM-bit

     .c0_user_cmd_en         ( w_c0_user_cmd_en       ),//[ I] ,                     C0_USER_NUM-bit
     .c0_user_busrt_length   ( w_c0_user_busrt_length ),//[ I] ,         C0_USER_NUM*BURST_LEN_W-bit
     .c0_user_busrt_num      ( w_c0_user_busrt_num    ),//[ I] ,         C0_USER_NUM*BURST_NUM_W-bit
     .c0_user_start_addr     ( w_c0_user_start_addr   ),//[ I] ,        C0_USER_NUM*START_ADDR_W-bit
     .c0_user_skip_addr      ( w_c0_user_skip_addr    ),//[ I] ,         C0_USER_NUM*SKIP_ADDR_W-bit
     .c0_user_done           ( w_c0_user_done         ),//[ O] ,                     C0_USER_NUM-bit
     .c0_user_cmd_tready    ( w_c0_user_cmd_tready  ),//[ O] , C0_USER_NUM-bit
     .c0_user_dat_prog_full ( w_c0_user_dat_prog_full ),//[ O] , C0_USER_NUM-bit

     .c0_user_wr_en          ( w_c0_user_wr_en        ),//[ I] ,                  C0_WR_USER_NUM-bit
     .c0_user_wr_data        ( w_c0_user_wr_data      ),//[ I] , C0_WR_USER_NUM*C0_WR_DATA_WIDTH-bit

     .c0_user_rd_en          ( w_c0_user_rd_en        ),//[ I] ,                  C0_RD_USER_NUM-bit
     .c0_user_rd_empty       ( w_c0_user_rd_empty     ),//[ O] ,                  C0_RD_USER_NUM-bit
     .c0_user_rd_rdy         ( w_c0_user_rd_rdy       ),//[ O] ,                  C0_RD_USER_NUM-bit
     .c0_user_rvld           ( w_c0_user_rvld         ),//[ O] ,                  C0_RD_USER_NUM-bit
     .c0_user_rdata          ( w_c0_user_rdata        ) //[ O] , C0_RD_USER_NUM*C0_RD_DATA_WIDTH-bit
);


  //===========================================================================
  //                         DDR DIVIDE
  //===========================================================================

ddr3_bfm
u_ddr3_bfm
(
     .ddr_sys_rst_n       ( ddr_sys_rst_n       ),//[ I] ,         1-bit
     .ddr3_dq_fpga        ( ddr3_dq_fpga        ),//[IO] ,  DQ_WIDTH-bit
     .ddr3_dqs_p_fpga     ( ddr3_dqs_p_fpga     ),//[IO] , DQS_WIDTH-bit
     .ddr3_dqs_n_fpga     ( ddr3_dqs_n_fpga     ),//[IO] , DQS_WIDTH-bit
     .ddr3_addr_fpga      ( ddr3_addr_fpga      ),//[ I] , ROW_WIDTH-bit
     .ddr3_ba_fpga        ( ddr3_ba_fpga        ),//[ I] ,         4-bit
     .ddr3_ras_n_fpga     ( ddr3_ras_n_fpga     ),//[ I] ,         1-bit
     .ddr3_cas_n_fpga     ( ddr3_cas_n_fpga     ),//[ I] ,         1-bit
     .ddr3_we_n_fpga      ( ddr3_we_n_fpga      ),//[ I] ,         1-bit
     .ddr3_reset_n        ( ddr3_reset_n        ),//[ I] ,         1-bit
     .ddr3_cke_fpga       ( ddr3_cke_fpga       ),//[ I] ,         2-bit
     .ddr3_ck_p_fpga      ( ddr3_ck_p_fpga      ),//[ I] ,         2-bit
     .ddr3_ck_n_fpga      ( ddr3_ck_n_fpga      ),//[ I] ,         2-bit
     .ddr3_dm_fpga        ( ddr3_dm_fpga        ),//[ I] ,  DM_WIDTH-bit
     .ddr3_odt_fpga       ( ddr3_odt_fpga       ),//[ I] , ODT_WIDTH-bit
     .init_calib_complete ( init_calib_complete ) //[ I] ,         1-bit
);

/* GTKWave */
initial
begin            
    $dumpfile("wave.vcd"); //生成的vcd文件名称
    $dumpvars(0, tb_top);    //tb模块名称
end
/* GTKWave */

task gen_dat0(input bit[C0_WR_DATA_WIDTH-1:0] init_dat,input integer data_num);
  wr_en0  <= 'd1;
  wr_dat0 <= init_dat;
  #USR_PRD;
  wr_en0 <= 'd0;
  wr_dat0 <= wr_dat0;
  #(8*USR_PRD);
  repeat(data_num-1) begin
    wr_en0  <= 'd1;
    wr_dat0 <= wr_dat0 + 'd1;
    #USR_PRD;
    wr_en0 <= 'd0;
    wr_dat0 <= wr_dat0;
    #(8*USR_PRD);
  end
endtask

task gen_dat1(input bit[C0_WR_DATA_WIDTH-1:0] init_dat,input integer data_num);
  wr_en1  <= 'd1;
  wr_dat1 <= init_dat;
  #USR_PRD;
  wr_en1 <= 'd0;
  wr_dat1 <= wr_dat1;
  #(8*USR_PRD);
  repeat(data_num-1) begin
    wr_en1  <= 'd1;
    wr_dat1 <= wr_dat1 + 'd1;
    #USR_PRD;
    wr_en1 <= 'd0;
    wr_dat1 <= wr_dat1;
    #(8*USR_PRD);
  end
endtask

endmodule
