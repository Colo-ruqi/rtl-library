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
//`include "D:\install\vivado2020_1\Vivado\2020.1\data\ip\xpm\xpm_VCOMP.vhd"
//`include "D:\install\vivado2020_1\Vivado\2020.1\data\ip\xpm\xpm_fifo\hdl\xpm_fifo.sv"
//`include "D:\install\vivado2020_1\Vivado\2020.1\data\ip\xpm\xpm_memory\hdl\xpm_memory.sv"
//`include "D:\install\vivado2020_1\Vivado\2020.1\data\ip\xpm\xpm_cdc\hdl\xpm_cdc.sv"
//`include "xpm_fifo.sv"
//`include "xpm_memory.sv"
//`include "xpm_cdc.sv"
`define ONESPIN
module tb_top_xpm_async_fifo;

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
  din <= 14;
  #LP_CLK_PRD;
  din <= 15;
  #LP_CLK_PRD;
  wr_en <= 0;
  din <= 0;

  #50;
  wr_en <= 1;
  din <= 16;
  #LP_CLK_PRD;
  wr_en <= 0;
  din <= 0;
end

//assign  rd_en = ~empty;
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
initial begin
  rd_en <= 0;

  @(posedge wr_en);
  #1003;
  @(posedge clk);
  rd_en <= 1;
  #LP_CLK_PRD;
  rd_en <= 1;
  #LP_CLK_PRD;
  rd_en <= 0;
  #55;
  @(posedge clk);
  rd_en <= 1;
  #LP_CLK_PRD;
  rd_en <= 0;
  #55;
  @(posedge clk);
  rd_en <= 1;
  #LP_CLK_PRD;
  rd_en <= 0;

end


xpm_fifo_async #(
     .CDC_SYNC_STAGES     ( 2        ),// DECIMAL
     .DOUT_RESET_VALUE    ( "0"      ),// String
     .ECC_MODE            ( "no_ecc" ),// String
     .FIFO_MEMORY_TYPE    ( "block"  ),// String
     .FIFO_READ_LATENCY   ( 4        ),// DECIMAL
     .FIFO_WRITE_DEPTH    ( 1024     ),// DECIMAL
     .FULL_RESET_VALUE    ( 0        ),// DECIMAL
     .PROG_EMPTY_THRESH   ( 10       ),// DECIMAL
     .PROG_FULL_THRESH    ( 10       ),// DECIMAL
     .RD_DATA_COUNT_WIDTH ( 16       ),// DECIMAL
     .READ_DATA_WIDTH     ( 16       ),// DECIMAL
     .READ_MODE           ( "fwft"   ),// String
//     .READ_MODE           ( "std"                    ),// String
     .RELATED_CLOCKS      ( 0        ),// DECIMAL
     .SIM_ASSERT_CHK      ( 0        ),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
     .USE_ADV_FEATURES    ( "1003"   ),// String, all:"1f1f",now "0003" is enough
     .WAKEUP_TIME         ( 0        ),// DECIMAL
     .WRITE_DATA_WIDTH    ( 16       ),// DECIMAL
     .WR_DATA_COUNT_WIDTH ( 16       ) // DECIMAL
   )
   ddr_wdata_fifo 
   (
     .almost_empty  (               ),// 1-bit output: Almost Empty : When asserted, this signal indicates that
     .almost_full   (               ),// 1-bit output: Almost Full: When asserted, this signal indicates that
     .data_valid    ( data_valid    ),// 1-bit output: Read Data Valid: When asserted, this signal indicates
     .dbiterr       (               ),// 1-bit output: Double Bit Error: Indicates that the ECC decoder detected
     .dout          ( dout          ),// READ_DATA_WIDTH-bit output: Read Data: The output data bus is driven
     .empty         ( empty         ),// 1-bit output: Empty Flag: When asserted, this signal indicates that the
     .full          ( full          ),// 1-bit output: Full Flag: When asserted, this signal indicates that the
     .overflow      (               ),// 1-bit output: Overflow: This signal indicates that a write request
     .prog_empty    (               ),// 1-bit output: Programmable Empty: This signal is asserted when the
     .prog_full     (               ),// 1-bit output: Programmable Full: This signal is asserted when the
     .rd_data_count ( rd_data_count ),// RD_DATA_COUNT_WIDTH-bit output: Read Data Count: This bus indicates the
     .rd_rst_busy   (               ),// 1-bit output: Read Reset Busy: Active-High indicator that the FIFO read
     .sbiterr       (               ),// 1-bit output: Single Bit Error: Indicates that the ECC decoder detected
     .underflow     (               ),// 1-bit output: Underflow: Indicates that the read request (rd_en) during
     .wr_ack        (               ),// 1-bit output: Write Acknowledge: This signal indicates that a write
     .wr_data_count ( wr_data_count ),// WR_DATA_COUNT_WIDTH-bit output: Write Data Count: This bus indicates
     .wr_rst_busy   (               ),// 1-bit output: Write Reset Busy: Active-High indicator that the FIFO

     .din           ( din           ),// WRITE_DATA_WIDTH-bit input: Write Data: The input data bus used when
     .injectdbiterr ( 'd0           ),// 1-bit input: Double Bit Error Injection: Injects a double bit error if
     .injectsbiterr ( 'd0           ),// 1-bit input: Single Bit Error Injection: Injects a single bit error if
     .rd_clk        ( clk           ),// 1-bit input: Read clock: Used for read operation. rd_clk must be a free
     .rd_en         ( rd_en         ),// 1-bit input: Read Enable: If the FIFO is not empty, asserting this
     .rst           ( ~rst_n        ),// 1-bit input: Reset: Must be synchronous to wr_clk. The clock(s) can be
     .sleep         ( 'd0           ),// 1-bit input: Dynamic power saving: If sleep is High, the memory/fifo
     .wr_clk        ( clk           ),// 1-bit input: Write clock: Used for write operation. wr_clk must be a
     .wr_en         ( wr_en         ) // 1-bit input: Write Enable: If the FIFO is not full, asserting this
   );

   xpm_fifo_sync #(
     .DOUT_RESET_VALUE    ( "0"      ),// String
     .ECC_MODE            ( "no_ecc" ),// String
     .FIFO_MEMORY_TYPE    ( "auto"   ),// String
     .FIFO_READ_LATENCY   ( 1        ),// DECIMAL
     .FIFO_WRITE_DEPTH    ( 1024     ),// DECIMAL
     .FULL_RESET_VALUE    ( 0        ),// DECIMAL
     .PROG_EMPTY_THRESH   ( 10       ),// DECIMAL
     .PROG_FULL_THRESH    ( 10       ),// DECIMAL
     .RD_DATA_COUNT_WIDTH ( 16       ),// DECIMAL
     .READ_DATA_WIDTH     ( 16       ),// DECIMAL
     .READ_MODE           ( "std"    ),// String
     .SIM_ASSERT_CHK      ( 0        ),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
     .USE_ADV_FEATURES    ( "1003"   ),// String
     .WAKEUP_TIME         ( 0        ),// DECIMAL
     .WRITE_DATA_WIDTH    ( 16       ),// DECIMAL
     .WR_DATA_COUNT_WIDTH ( 16       ) // DECIMAL
   )
   xpm_fifo_sync_inst (
     .almost_empty  (               ),// 1-bit output: Almost Empty : When asserted, this signal indicates that
     .almost_full   (               ),// 1-bit output: Almost Full: When asserted, this signal indicates that
     .data_valid    ( data_valid    ),// 1-bit output: Read Data Valid: When asserted, this signal indicates
     .dbiterr       (               ),// 1-bit output: Double Bit Error: Indicates that the ECC decoder detected
     .dout          ( dout          ),// READ_DATA_WIDTH-bit output: Read Data: The output data bus is driven
     .empty         ( empty         ),// 1-bit output: Empty Flag: When asserted, this signal indicates that the
     .full          ( full          ),// 1-bit output: Full Flag: When asserted, this signal indicates that the
     .overflow      (               ),// 1-bit output: Overflow: This signal indicates that a write request
     .prog_empty    (               ),// 1-bit output: Programmable Empty: This signal is asserted when the
     .prog_full     (               ),// 1-bit output: Programmable Full: This signal is asserted when the
     .rd_data_count ( rd_data_count ),// RD_DATA_COUNT_WIDTH-bit output: Read Data Count: This bus indicates the
     .rd_rst_busy   (               ),// 1-bit output: Read Reset Busy: Active-High indicator that the FIFO read
     .sbiterr       (               ),// 1-bit output: Single Bit Error: Indicates that the ECC decoder detected
     .underflow     (               ),// 1-bit output: Underflow: Indicates that the read request (rd_en) during
     .wr_ack        (               ),// 1-bit output: Write Acknowledge: This signal indicates that a write
     .wr_data_count ( wr_data_count ),// WR_DATA_COUNT_WIDTH-bit output: Write Data Count: This bus indicates
     .wr_rst_busy   (               ),// 1-bit output: Write Reset Busy: Active-High indicator that the FIFO
     .din           ( din           ),// WRITE_DATA_WIDTH-bit input: Write Data: The input data bus used when
     .injectdbiterr ( 'd0           ),// 1-bit input: Double Bit Error Injection: Injects a double bit error if
     .injectsbiterr ( 'd0           ),// 1-bit input: Single Bit Error Injection: Injects a single bit error if
     .rd_en         ( rd_en         ),// 1-bit input: Read Enable: If the FIFO is not empty, asserting this
     .rst           ( ~rst_n        ),// 1-bit input: Reset: Must be synchronous to wr_clk. The clock(s) can be
     .sleep         ( 'd0           ),// 1-bit input: Dynamic power saving- If sleep is High, the memory/fifo
     .wr_clk        ( clk           ),// 1-bit input: Write clock: Used for write operation. wr_clk must be a
     .wr_en         ( wr_en         ) // 1-bit input: Write Enable: If the FIFO is not full, asserting this
   );


initial begin            
    $dumpfile("tb_top_test.vcd");       
    $dumpvars(0, tb_top_xpm_async_fifo);    
end

//dfx_extre_value
//#(
//     .P_EXTRE_CNT_DW ( 24 ) 
//)
//u_dfx_extre_value
//(
//     .i_sys_clk    ( clk    ),//[ I] , 1-bit
//     .i_target_en  ( rd_en  ),//[ I] , 1-bit
//     .i_target_vld ( rst_n ) //[ I] , 1-bit
//);

endmodule
