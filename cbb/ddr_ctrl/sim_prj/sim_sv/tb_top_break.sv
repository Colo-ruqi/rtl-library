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
//`define SIMULATION 

module tb_top_break;

logic  clk ;
logic  rst_n ;

localparam LP_CLK_PRD = 10;

initial 
begin
    clk = 1;
    forever
        #(LP_CLK_PRD/2) clk = ~clk;
end

initial 
begin
    rst_n = 0;
    #1000ns;
    rst_n = 1;
end

  parameter          C0_WR_USER_NUM = 3      ; 
  parameter          C0_RD_USER_NUM = 2      ; 
  parameter          C0_USER_NUM    = C0_WR_USER_NUM+C0_RD_USER_NUM; 

reg           [C0_USER_NUM    -1:0]          w_usr_cmd_done        ='d0  ; 
//logic           [C0_USER_NUM    -1:0]          w_usr_cmd_busy       ; 
reg           [C0_USER_NUM    -1:0]          w_usr_cmd_busy        ='d0  ; 
reg           [C0_USER_NUM    -1:0]          w_usr_cmd_empty       = -1  ; 
reg           [C0_USER_NUM    -1:0]          w_usr_cmd_prog_full   ='d0  ; 
reg           [C0_WR_USER_NUM -1:0]          w_usr_data_empty      = -1  ; 
reg           [C0_WR_USER_NUM -1:0]          w_usr_data_prog_full  ='d0  ; 
reg           [C0_USER_NUM    -1:0]          w_usr_priority_raise  ='d0  ; 
reg                                          w_ddr_rd_done         ='d0  ; 
wire [C0_USER_NUM-1:0]w_ddr_ch_en ;
wire [C0_USER_NUM-1:0]w_arbit_grant ;
wire  w_rd_grant ;
wire  w_arbit_done ;

initial begin
  w_usr_cmd_empty <= -1;
  w_usr_data_empty <= -1;
  w_usr_data_prog_full <= 0;
  #1;

  @(posedge rst_n);
  #1000;
  w_usr_cmd_empty[4] <= 0;
  //开始读命令
  @(posedge w_arbit_done);
  #1000;
  //1000周期后写命令到来
  w_usr_cmd_empty[0] <= 0;
  w_usr_data_empty[0] <= 0;

  //开始写命令
  @(posedge w_arbit_done);
  #500;
  //写数据中断
  w_usr_data_empty[0] <= 1;
  //跳出执行读
  @(negedge w_arbit_done);
  //马上结束读命令，由done控制结束
  w_usr_cmd_empty[4] <= 1;
  @(negedge w_arbit_done);
  w_usr_cmd_empty[0] <= 1;




//  @(negedge w_arbit_done);
//  w_usr_cmd_empty[4] <= 1;

//  #1000ns;
//  w_usr_cmd_empty[1] <= 0;
//  w_usr_data_prog_full[1] <= 1;
//  w_usr_cmd_empty[0] <= 0;
//  w_usr_data_empty[0] <= 0;
//  w_usr_cmd_empty[4] <= 0;

//  @(negedge w_arbit_done);
//  w_usr_cmd_empty[1] <= 1;
//  w_usr_data_prog_full[1] <= 0;
//  @(negedge w_arbit_done);
//  w_usr_cmd_empty[0] <= 1;
//  w_usr_data_empty[0] <= 1;
//  @(negedge w_arbit_done);
//  w_usr_cmd_empty[4] <= 1;
end

initial begin
  w_usr_cmd_done <= 0;
  #1;

  @(posedge w_arbit_done);
  @(posedge w_arbit_done);
  @(posedge w_arbit_done);
  #1500ns;
  w_usr_cmd_done[4] <= 1;
  #LP_CLK_PRD;
  w_usr_cmd_done[4] <= 0;

  @(posedge w_arbit_done);
  #1500ns;
  w_usr_cmd_done[0] <= 1;
  #LP_CLK_PRD;
  w_usr_cmd_done[0] <= 0;

end

genvar i;
generate
  for(i = 0 ; i < C0_USER_NUM; i = i + 1) begin
  always@(posedge clk)
  begin
    w_usr_cmd_busy[i] <= ((!rst_n) || w_usr_cmd_done[i]) ? 'd0 : (w_arbit_grant[i] && w_arbit_done) ? 'd1 :  w_usr_cmd_busy[i];
  end
  end
endgenerate

ddr_arbiter #(
     .WR_MODE        ( "break" ),//support "block" ,"break" 
     .RD_MODE        ( "break" ),//support "block" ,"break" 
     .WR_TIME_MODE   ( "cycle" ),//support "time",unit:ns
                                               //"cycle" 
     .UI_PRD         ( 10      ),//unit:ns
     .WR_WAIT_TIME   ( 1000    ),//unit:ns or cycle
     .C0_WR_USER_NUM ( C0_WR_USER_NUM       ),
     .C0_RD_USER_NUM ( C0_RD_USER_NUM       ) 
)
u_dut_top
(
//system signals
     .clk                  ( clk                ),//[ I] ,              1-bit
     .rst                  ( ~rst_n                ),//[ I] ,              1-bit

     .i_usr_cmd_done       ( w_usr_cmd_done       ),//[ I] ,    C0_USER_NUM-bit

     .i_usr_cmd_busy       ( w_usr_cmd_busy       ),//[ I] ,    C0_USER_NUM-bit
     .i_usr_cmd_empty      ( w_usr_cmd_empty      ),//[ I] ,    C0_USER_NUM-bit
     .i_usr_cmd_prog_full  ( w_usr_cmd_prog_full  ),//[ I] ,    C0_USER_NUM-bit
     .i_usr_data_empty     ( w_usr_data_empty     ),//[ I] , C0_WR_USER_NUM-bit
     .i_usr_data_prog_full ( w_usr_data_prog_full ),//[ I] , C0_WR_USER_NUM-bit
     .i_usr_priority_raise ( w_usr_priority_raise ),//[ I] ,    C0_USER_NUM-bit

     .i_ddr_rd_done        ( 'd1        ),//[ I] ,              1-bit
     .o_ddr_ch_en          ( w_ddr_ch_en          ),//[ O] ,    C0_USER_NUM-bit
     .o_arbit_grant        ( w_arbit_grant        ),//[ O] ,    C0_USER_NUM-bit
     .o_rd_grant           ( w_rd_grant           ),//[ O] ,              1-bit
     .o_arbit_done         ( w_arbit_done         ) //[ O] ,              1-bit
); 














//======================================================================================================
//======================================================================================================
//======================================================================================================

//  parameter          DATA_WIDTH          = 16              ; 
//  parameter          BURST_LEN_W         = 32               ; 
//  parameter          BURST_NUM_W         = 16               ; 
//  parameter          ADDR_W              = 32               ; 
//  parameter          DATA_FIFO_DEPTH     = 2048             ; 
//  parameter          CMD_FIFO_DEPTH      = 512              ; 
//  parameter          CMD_FIFO_PROG_FULL  = 3                ; 
//  parameter          DATA_FIFO_PROG_FULL = DATA_FIFO_DEPTH/2;

//logic  w_user_cmd_en ;
//logic [BURST_LEN_W-1:0]w_user_burst_length ;
//logic [BURST_NUM_W-1:0]w_user_burst_num ;
//logic [ADDR_W-1:0]w_user_wr_start_addr ;
//logic [ADDR_W-1:0]w_user_wr_skip_addr ;
//wire  w_user_wr_done ;
//wire  w_user_wr_tready ;
//wire  w_user_data_wr_en ;
//wire [DATA_WIDTH-1:0]w_user_data ;
//wire  w_ddr_clk_i ;
//wire  w_ddr_rst_i ;
//wire  w_ddr_en ;
//wire [2:0]w_ddr_cmd ;
//wire [ADDR_W-1:0]w_ddr_addr ;
//wire  w_ddr_wdata_vld ;
//wire [DATA_WIDTH-1:0]w_ddr_wdata ;
//wire [DATA_WIDTH/8-1:0]w_ddr_mask ;
//wire  w_ddr_rdy ;
//wire  w_ddr_wdf_rdy ;
//wire  w_arbiter_done ;
//wire  w_arbiter_grant ;
//wire  w_arbiter_cmd_busy ;
//wire  w_arbiter_cmd_done ;
//wire  w_arbiter_cmd_empty ;
//wire  w_arbiter_cmd_prog_full ;
//wire  w_arbiter_data_empty ;
//wire  w_arbiter_data_prog_full ;
//wire  w_arbiter_priority_raise ;

//initial begin
//  w_user_cmd_en <= 0;
//  w_user_burst_length <= 10;
//  w_user_burst_num <= 2;
//  w_user_wr_start_addr <= 0;
//  w_user_wr_skip_addr <= 0;

//  #2000;
//  w_user_cmd_en <= 1;
//  #LP_CLK_PRD;
//  w_user_cmd_en <= 0;

//end

//ddr_user_wr_if#(
//     .DATA_WIDTH          ( DATA_WIDTH          ),
//     .CMD_FIFO_PROG_FULL ( 20 ),
//     .BURST_LEN_W ( 16 ),
//     .BURST_NUM_W ( 16 ),
//     .ADDR_W      ( 16 )
//)
//u_dut_top
//(
//    // user interface
//     .user_clk_i             ( clk           ),//[ I] ,            1-bit
//     .user_rst_i             ( ~rst_n           ),//[ I] ,            1-bit

//     .user_cmd_en            ( w_user_cmd_en          ),//[ I] ,            1-bit
//     .user_burst_length      ( w_user_burst_length    ),//[ I] ,  BURST_LEN_W-bit
//     .user_burst_num         ( w_user_burst_num       ),//[ I] ,  BURST_NUM_W-bit
//     .user_wr_start_addr     ( w_user_wr_start_addr   ),//[ I] ,       ADDR_W-bit
//     .user_wr_skip_addr      ( w_user_wr_skip_addr    ),//[ I] ,       ADDR_W-bit
//     .user_wr_done           ( w_user_wr_done         ),//[ O] ,            1-bit
//     .user_wr_tready         ( w_user_wr_tready       ),//[ O] ,            1-bit
//     .user_data_wr_en        ( w_user_data_wr_en      ),//[ I] ,            1-bit
//     .user_data              ( w_user_data            ),//[ I] ,   DATA_WIDTH-bit
//	
//    // arbiter interface
//     .ddr_clk_i              ( clk            ),//[ I] ,            1-bit
//     .ddr_rst_i              ( ~rst_n           ),//[ I] ,            1-bit
//     .ddr_en                 ( w_ddr_en               ),//[ O] ,            1-bit
//     .ddr_cmd                ( w_ddr_cmd              ),//[ O] ,            3-bit
//     .ddr_addr               ( w_ddr_addr             ),//[ O] ,       ADDR_W-bit: addr  8
//     .ddr_wdata_vld          ( w_ddr_wdata_vld        ),//[ O] ,            1-bit
//     .ddr_wdata              ( w_ddr_wdata            ),//[ O] ,   DATA_WIDTH-bit
//     .ddr_mask               ( w_ddr_mask             ),//[ O] , DATA_WIDTH/8-bit
//     .ddr_rdy                ( w_ddr_rdy              ),//[ I] ,            1-bit
//     .ddr_wdf_rdy            ( w_ddr_wdf_rdy          ),//[ I] ,            1-bit

//     .arbiter_done           ( w_arbiter_done         ),//[ I] ,            1-bit
//     .arbiter_grant          ( w_arbiter_grant        ),//[ I] ,            1-bit
//     .arbiter_cmd_busy       ( w_arbiter_cmd_busy     ),//[ O] ,            1-bit
//     .arbiter_cmd_done       ( w_arbiter_cmd_done     ),//[ O] ,            1-bit
//     .arbiter_cmd_empty      ( w_arbiter_cmd_empty    ),//[ O] ,            1-bit
//     .arbiter_cmd_prog_full  ( w_arbiter_cmd_prog_full ),//[ O] ,            1-bit
//     .arbiter_data_empty     ( w_arbiter_data_empty   ),//[ O] ,            1-bit
//     .arbiter_data_prog_full ( w_arbiter_data_prog_full ),//[ O] ,            1-bit
//     .arbiter_priority_raise ( w_arbiter_priority_raise ) //[ O] ,            1-bit
//);


endmodule
