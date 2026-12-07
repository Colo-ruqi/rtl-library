//////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2012 Xilinx, Inc.
// This design is confidential and proprietary of Xilinx, All Rights Reserved.
//////////////////////////////////////////////////////////////////////////////
//   ____  ____
//  /   /\/   /
// /___/  \  /   Vendor:                Xilinx
// \   \   \/    Version:               1.1
//  \   \        Filename:              top16_ddr_rx.v
//  /   /        Date Last Modified:    Mar 30, 2016
// /___/   /\    Date Created:          Sep 2, 2011
// \   \  /  \
//  \___\/\___\
// 
//Device: 	7-Series
//Purpose:  	DDR top level receiver example - 1 channel1 of 3-bits
//
//Reference:	XAPP1017.pdf
//    
//Revision History:
//    Rev 1.0 - First created (nicks)
//
////////////////////////////////////////////////////////////////////////////////
//
//  Disclaimer: 
//
//		This disclaimer is not a license and does not grant any rights to the materials 
//              distributed herewith. Except as otherwise provided in a valid license issued to you 
//              by Xilinx, and to the maximum extent permitted by applicable law: 
//              (1) THESE MATERIALS ARE MADE AVAILABLE "AS IS" AND WITH ALL FAULTS, 
//              AND XILINX HEREBY DISCLAIMS ALL WARRANTIES AND CONDITIONS, EXPRESS, IMPLIED, OR STATUTORY, 
//              INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY, NON-INFRINGEMENT, OR 
//              FITNESS FOR ANY PARTICULAR PURPOSE; and (2) Xilinx shall not be liable (whether in contract 
//              or tort, including negligence, or under any other theory of liability) for any loss or damage 
//              of any kind or nature related to, arising under or in connection with these materials, 
//              including for any direct, or any indirect, special, incidental, or consequential loss 
//              or damage (including loss of data, profits, goodwill, or any type of loss or damage suffered 
//              as a result of any action brought by a third party) even if such damage or loss was 
//              reasonably foreseeable or Xilinx had been advised of the possibility of the same.
//
//  Critical Applications:
//
//		Xilinx products are not designed or intended to be fail-safe, or for use in any application 
//		requiring fail-safe performance, such as life-support or safety devices or systems, 
//		Class III medical devices, nuclear facilities, applications related to the deployment of airbags,
//		or any other applications that could lead to death, personal injury, or severe property or 
//		environmental damage (individually and collectively, "Critical Applications"). Customer assumes 
//		the sole risk and liability of any use of Xilinx products in Critical Applications, subject only 
//		to applicable laws and regulations governing limitations on product liability.
//
//  THIS COPYRIGHT NOTICE AND DISCLAIMER MUST BE RETAINED AS PART OF THIS FILE AT ALL TIMES.
//
//////////////////////////////////////////////////////////////////////////////

`timescale 1ps/1ps

module top16_ddr_rx_8_lines (
input			i_ref_clk,
input			i_ref_clk_rst,
input			reset,			// reset (active high)
input			delay_ready,		// Reference clock for input delay control
input			clkin_p, 		// lvds clock input
input			clkin_n,		// lvds clock input
input	[7:0]	datain_p,     	// lvds data inputs
input	[7:0]	datain_n,		// lvds data inputs
input   [3:0]   bit_slip,
output  [9:0]   data_out_0,
output  [9:0]   data_out_1,
output  [9:0]   data_out_2,
output  [9:0]   data_out_3,
output  [9:0]   data_out_4,
output  [9:0]   data_out_5,
output  [9:0]   data_out_6,
output  [9:0]   data_out_7,
output          pixel_clk
) ; 			// Dummy output for test

  IDELAYCTRL u_idly_ctrl (
       .RDY    (  ),// 1-bit output: Ready output
       .REFCLK ( i_ref_clk       ),// 1-bit input: Reference clock input
       .RST    ( i_ref_clk_rst   ) // 1-bit input: Active high reset input
  );
// Parameters

parameter integer     	D = 8 ;			// Set the number of inputs to be 3 in this example
parameter integer     	S = 10 ;				// Set the serdes factor to be 6 in this example
				
wire   [79:0]   data_out;
wire			rx_lckd ;			
wire            inter_clk;

// 200 or 300 Mhz Reference Clock Input, 300 MHz receomended for bit rates > 1 Gbps

// Input clock and data
	
serdes_1_to_10_idelay_ddr #(
 		.HIGH_PERFORMANCE_MODE 	("TRUE"),
      	.D						(D),				// Number of data lines
      	.REF_FREQ				(200.0),			// Set idelay control reference frequency, 300 MHz shown
      	.CLKIN_PERIOD			(3.367),			// Set input clock period, 600 MHz shown
		.DATA_FORMAT 			("PER_CHANL"))  		// PER_CLOCK or PER_CHANL data formatting
rx0 (                      
	.clkin_p   				(clkin_p),
	.clkin_n   				(clkin_n),
	.datain_p     			(datain_p),
	.datain_n     			(datain_n),
	.enable_phase_detector	(1'b1),				// enable phase detector (active alignment) operation
	.enable_monitor			(1'b0),				// enables data eye monitoring
	.reset     				(reset),
	.slip_bits  			(bit_slip),
	.idelay_rdy				(delay_ready),
	.rxclk    				(),
	.system_clk				(pixel_clk),
	.inter_clk      		(inter_clk),
	.rx_lckd				(rx_lckd),
	.rx_data				(data_out),
	.debug					(),					// debug bus
	.bit_rate_value			(16'h594),			// required bit rate value in BCD (594 Mbps shown)
	.dcd_correct			(1'b0),				// enables clock duty cycle correction
	.bit_time_value			(),					// bit time value
	.eye_info				(),					// data eye monitor per line
	.m_delay_1hot			(),					// sample point monitor per line
	.clock_sweep        	()) ;

assign data_out_0 = {data_out[0],data_out[1],data_out[2],data_out[3],data_out[4],data_out[5],data_out[6],data_out[7],data_out[8],data_out[9]};
assign data_out_1 = {data_out[10],data_out[11],data_out[12],data_out[13],data_out[14],data_out[15],data_out[16],data_out[17],data_out[18],data_out[19]};
assign data_out_2 = {data_out[20],data_out[21],data_out[22],data_out[23],data_out[24],data_out[25],data_out[26],data_out[27],data_out[28],data_out[29]};
assign data_out_3 = {data_out[30],data_out[31],data_out[32],data_out[33],data_out[34],data_out[35],data_out[36],data_out[37],data_out[38],data_out[39]};
assign data_out_4 = {data_out[40],data_out[41],data_out[42],data_out[43],data_out[44],data_out[45],data_out[46],data_out[47],data_out[48],data_out[49]};
assign data_out_5 = {data_out[50],data_out[51],data_out[52],data_out[53],data_out[54],data_out[55],data_out[56],data_out[57],data_out[58],data_out[59]};
assign data_out_6 = {data_out[60],data_out[61],data_out[62],data_out[63],data_out[64],data_out[65],data_out[66],data_out[67],data_out[68],data_out[69]};
assign data_out_7 = {data_out[70],data_out[71],data_out[72],data_out[73],data_out[74],data_out[75],data_out[76],data_out[77],data_out[78],data_out[79]};
      	
endmodule