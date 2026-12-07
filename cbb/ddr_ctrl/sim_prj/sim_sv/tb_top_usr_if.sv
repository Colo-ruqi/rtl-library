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

module tb_top_usr_if;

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

logic data_valid,empty,full,rd_en,wr_en;
logic [15:0] dout,din,rd_data_count,wr_data_count;

initial begin
  wr_en <= 0;
  din <= 0;
  #1;

  @(posedge rst_n);
  #1003;

  wr_en <= 1;
  din <= 13;
  #LP_CLK_PRD;
  din <= 131;
  #LP_CLK_PRD;
  din <= 42;
  #LP_CLK_PRD;
  wr_en <= 0;
  din <= 0;

  #50;
  wr_en <= 1;
  din <= 122;
  #LP_CLK_PRD;
  wr_en <= 0;
  din <= 0;
end

assign  rd_en = ~empty;
//always@(posedge clk or negedge rst_n)
//begin
//  if(!rst_n)
//  begin
//    rd_en <= 'd0;
//  end
//  else 
//  begin
//    rd_en <= ~empty;
//  end
//end
//initial begin
//  rd_en <= 0;

//  @(posedge wr_en);
//  #1003;

//  rd_en <= 1;
//  #LP_CLK_PRD;
//  rd_en <= 0;
//  #55;
//  rd_en <= 1;
//  #LP_CLK_PRD;
//  rd_en <= 0;
//  #55;
//  rd_en <= 1;
//  #LP_CLK_PRD;
//  rd_en <= 0;
//  #55;
//  rd_en <= 1;
//  #LP_CLK_PRD;
//  rd_en <= 0;

//end


xpm_fifo_async #(
     .CDC_SYNC_STAGES     ( 2                         ),// DECIMAL
     .DOUT_RESET_VALUE    ( "0"                       ),// String
     .ECC_MODE            ( "no_ecc"                  ),// String
     .FIFO_MEMORY_TYPE    ( "block"                   ),// String
     .FIFO_READ_LATENCY   ( 8                         ),// DECIMAL
     .FIFO_WRITE_DEPTH    ( 1024           ),// DECIMAL
     .FULL_RESET_VALUE    ( 0                         ),// DECIMAL
     .PROG_EMPTY_THRESH   ( 10                        ),// DECIMAL
     .PROG_FULL_THRESH    ( 10                        ),// DECIMAL
     .RD_DATA_COUNT_WIDTH ( 16      ),// DECIMAL
     .READ_DATA_WIDTH     ( 16 ),// DECIMAL
     .READ_MODE           ( "fwft"                    ),// String
//     .READ_MODE           ( "std"                    ),// String
     .RELATED_CLOCKS      ( 0                         ),// DECIMAL
     .SIM_ASSERT_CHK      ( 0                         ),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
     .USE_ADV_FEATURES    ( "1003"                    ),// String, all:"1f1f",now "0003" is enough
     .WAKEUP_TIME         ( 0                         ),// DECIMAL
     .WRITE_DATA_WIDTH    ( 16                ),// DECIMAL
     .WR_DATA_COUNT_WIDTH ( 16      ) // DECIMAL
   )
   ddr_wdata_fifo 
   (
     .almost_empty  (   ),// 1-bit output: Almost Empty : When asserted, this signal indicates that
     .almost_full   (    ),// 1-bit output: Almost Full: When asserted, this signal indicates that
     .data_valid    ( data_valid    ),// 1-bit output: Read Data Valid: When asserted, this signal indicates
     .dbiterr       (        ),// 1-bit output: Double Bit Error: Indicates that the ECC decoder detected
     .dout          ( dout          ),// READ_DATA_WIDTH-bit output: Read Data: The output data bus is driven
     .empty         ( empty         ),// 1-bit output: Empty Flag: When asserted, this signal indicates that the
     .full          ( full          ),// 1-bit output: Full Flag: When asserted, this signal indicates that the
     .overflow      (       ),// 1-bit output: Overflow: This signal indicates that a write request
     .prog_empty    (     ),// 1-bit output: Programmable Empty: This signal is asserted when the
     .prog_full     (      ),// 1-bit output: Programmable Full: This signal is asserted when the
     .rd_data_count ( rd_data_count ),// RD_DATA_COUNT_WIDTH-bit output: Read Data Count: This bus indicates the
     .rd_rst_busy   (    ),// 1-bit output: Read Reset Busy: Active-High indicator that the FIFO read
     .sbiterr       (        ),// 1-bit output: Single Bit Error: Indicates that the ECC decoder detected
     .underflow     (      ),// 1-bit output: Underflow: Indicates that the read request (rd_en) during
     .wr_ack        (         ),// 1-bit output: Write Acknowledge: This signal indicates that a write
     .wr_data_count ( wr_data_count ),// WR_DATA_COUNT_WIDTH-bit output: Write Data Count: This bus indicates
     .wr_rst_busy   (    ),// 1-bit output: Write Reset Busy: Active-High indicator that the FIFO
     .din           ( din           ),// WRITE_DATA_WIDTH-bit input: Write Data: The input data bus used when
     .injectdbiterr ( 'd0 ),// 1-bit input: Double Bit Error Injection: Injects a double bit error if
     .injectsbiterr ( 'd0 ),// 1-bit input: Single Bit Error Injection: Injects a single bit error if
     .rd_clk        ( clk        ),// 1-bit input: Read clock: Used for read operation. rd_clk must be a free
     .rd_en         ( rd_en         ),// 1-bit input: Read Enable: If the FIFO is not empty, asserting this
     .rst           ( ~rst_n           ),// 1-bit input: Reset: Must be synchronous to wr_clk. The clock(s) can be
     .sleep         ( 'd0 ),// 1-bit input: Dynamic power saving: If sleep is High, the memory/fifo
     .wr_clk        ( clk        ),// 1-bit input: Write clock: Used for write operation. wr_clk must be a
     .wr_en         ( wr_en         ) // 1-bit input: Write Enable: If the FIFO is not full, asserting this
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
