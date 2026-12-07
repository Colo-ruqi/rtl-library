`timescale 1ns / 1ps
//`timescale 1ns / 100fs
`define SIM_EN
module tb_top;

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



//   encode_8b_10b u_encode_8b_10b (
//      .i_sys_clk      (i_clk_div5          ),
//      .i_rst_n        (i_rst_lvds_n        ),
//      .i_stream_type  (s_stream_type       ),
//      .i_clr_status_en(1'b0                ),
//      .i_8b_stream_en (s_encode_data_en    ),
//      .i_8b_stream    (s_encode_data       ),
//      .o_10b_stream_en(s_oserdese_datain_en),
//      .o_10b_stream   (s_oserdese_datain   )
//   );


/* GTKWave */
initial
begin            
    $dumpfile("wave.vcd"); //生成的vcd文件名称
    $dumpvars(0, tb_top);    //tb模块名称
end
/* GTKWave */

endmodule
