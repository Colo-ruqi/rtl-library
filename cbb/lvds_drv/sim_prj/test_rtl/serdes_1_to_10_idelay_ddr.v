//////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2012 Xilinx, Inc.
// This design is confidential and proprietary of Xilinx, All Rights Reserved.
//////////////////////////////////////////////////////////////////////////////
//   ____  ____
//  /   /\/   /
// /___/  \  /   Vendor:                Xilinx
// \   \   \/    Version:               1.0
//  \   \        Filename:              serdes_1_to_10_idelay_ddr.v
//  /   /        Date Last Modified:    Feb 10, 2022
// /___/   /\    Date Created:          Mar 5, 2011
// \   \  /  \
//  \___\/\___\
// 
//Device: 	7 Series
//Purpose:  	1 to 10 DDR data receiver.
//		Data formatting is set by the DATA_FORMAT parameter. Serdes factor by the S parameter
//		PER_CLOCK (default) format receives bits for 0, 1, 2 .. on the same sample edge
//		PER_CHANL format receives bits for 0, 4, 8 ..  (1:4 serdes) on the same sample edge
//
//Reference:	
//    
//Revision History:
//    Rev 1.0 - First created (nicks)
//    Rev 1.1 - CR1107363 (JT)
//
//////////////////////////////////////////////////////////////////////////////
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

module serdes_1_to_10_idelay_ddr (clkin_p, clkin_n, datain_p, datain_n, enable_phase_detector, enable_monitor, rxclk, idelay_rdy, reset, system_clk, inter_clk, slip_bits,  
                                   rx_lckd, rx_data, debug, bit_rate_value, bit_time_value, dcd_correct, eye_info, m_delay_1hot, clock_sweep) ;

parameter integer 		D = 4 ;   							// Parameter to set the number of data lines
parameter real      	REF_FREQ = 200 ;   					// Parameter to set reference frequency (MHz) used by idelay controller
parameter 				HIGH_PERFORMANCE_MODE = "FALSE";	// Parameter to set HIGH_PERFORMANCE_MODE of input delays to reduce jitter
parameter real 	  		CLKIN_PERIOD = 3.367 ;				// clock period (ps) of input clock on clkin_p: 297MHz(MAX)
parameter         		DATA_FORMAT = "PER_CHANL" ;    		// Parameter Used to determine method for mapping input parallel word to output serial words
                                     	
(* keep *) input 					clkin_p ;				// Input from LVDS clock receiver pin
(* keep *) input 					clkin_n ;				// Input from LVDS clock receiver pin
(* keep *) input 		[D-1:0]		datain_p ;				// Input from LVDS clock data pins
(* keep *) input 		[D-1:0]		datain_n ;				// Input from LVDS clock data pins
input 					enable_phase_detector ;	// Enables the phase detector logic when high (always high)
input					enable_monitor ;		// Enables the eye monitoring logic when high (always 0)
input 					reset ;					// Reset line
(* keep *) input 		[3:0]		slip_bits ;				// Bitslip line
input					idelay_rdy ;			// input delays are ready
output 					rxclk ;					// Global/BUFIO rx clock network (Don't care)
(* keep *) output 					system_clk ;			// Regional clock output at parallel data rate (Clock to FPGA logic)
(* keep *) output 					inter_clk ;				// Regional clock output at intermediate data rate, use for monitoring
output 					rx_lckd ; 				// MMCM locked, synchronous to system_clk
output 		[D*10-1:0]	rx_data ;	 			// Received Data
output 		[10*D+18:0]	debug ;	 				// debug info (Don't care)
input 		[15:0]		bit_rate_value ;		// Bit rate in Mbps,  imx287 can support a maximum data rate of 594Mbps.
input					dcd_correct ;			// '0' = square, '1' = assume 10% DCD，we use 0. (always 0)
output		[4:0]		bit_time_value ;		// Calculated bit time value for slave devices (Don't care)
output 		[D*32-1:0]	eye_info ;	 			// eye info (Don't care)
output		[D*32-1:0]	m_delay_1hot ;			// Master delay control value as a one-hot vector (Don't care)
output 	reg 	[31:0]	clock_sweep ;			// clock eye info (Don't care)

reg			rst_iserdes ;	
wire	[D*5-1:0]	m_delay_val_in ;
wire	[D*5-1:0]	m_delay_val_out ;
wire	[D*5-1:0]	s_delay_val_in ;
wire	[D*5-1:0]	s_delay_val_out ;
(* keep *) wire	[3:0]		cdataout ;			
wire			rx_clk_in_p ;			
reg	[1:0]		bsstate ;                 	
reg	[3:0]		bcount ;                 	
reg 	[3:0] 		clk_iserdes_data_d ;    	
reg 	[4:0] 		state2_count ;			
reg			rx_lckd_intd4 ;
reg			not_rx_lckd_intd4 ;
wire 	[D-1:0]		rx_data_in_p ;			
wire 	[D-1:0]		rx_data_in_n ;			
wire 	[D-1:0]		rx_data_in_m ;			
wire 	[D-1:0]		rx_data_in_s ;		
wire 	[D-1:0]		rx_data_in_md ;			
wire 	[D-1:0]		rx_data_in_sd ;				
(* keep *) wire	[(4*D)-1:0] 	mdataout ;						
(* keep *) wire	[(4*D)-1:0] 	mdataoutd ;			
(* keep *) wire	[(4*D)-1:0] 	sdataout ;						
(* keep *) wire	[(10*D)-1:0] 	dataout ;						
(* keep *) wire	[(4*D)-1:0] 	m_serdes ;					
(* keep *) wire	[(4*D)-1:0] 	s_serdes ;					
reg			data_different ;
reg	[4:0]		bt_val ;  
reg			su_locked ;
reg	[5:0]		m_count ;  
reg	[4:0]		c_sweep_delay ;
reg	[31:0]		temp_shift ;
wire	[4:0]		bt_val_d2 ;
reg			zflag ;
reg			del_mech ;
reg	[4:0]		initial_delay ;
wire		system_clk_bufr;
wire		inter_clk_bufr;
parameter [D-1:0] 	RX_SWAP_MASK = 16'h0000 ;	// pinswap mask for input data bits (0 = no swap (default), 1 = swap). Allows inputs to be connected the wrong way round to ease PCB routing.

assign debug = {c_sweep_delay, 4'h0, cdataout, s_delay_val_out, m_delay_val_out, 1'b1, initial_delay} ;
assign rx_lckd = ~not_rx_lckd_intd4 & su_locked ;
assign bit_time_value = bt_val ;
assign bt_val_d2 = {1'b0, bt_val[4:1]} ;

if (REF_FREQ < 210.0) begin
  always @ (bit_rate_value) begin						// Generate tap number to be used for input bit rate (200 MHz ref clock)
  	if      (bit_rate_value > 16'h1984) begin bt_val <= 5'h07 ; end
  	else if (bit_rate_value > 16'h1717) begin bt_val <= 5'h08 ; end
  	else if (bit_rate_value > 16'h1514) begin bt_val <= 5'h09 ; end
  	else if (bit_rate_value > 16'h1353) begin bt_val <= 5'h0A ; end
  	else if (bit_rate_value > 16'h1224) begin bt_val <= 5'h0B ; end
  	else if (bit_rate_value > 16'h1117) begin bt_val <= 5'h0C ; end
  	else if (bit_rate_value > 16'h1027) begin bt_val <= 5'h0D ; end
  	else if (bit_rate_value > 16'h0951) begin bt_val <= 5'h0E ; end
  	else if (bit_rate_value > 16'h0885) begin bt_val <= 5'h0F ; end
  	else if (bit_rate_value > 16'h0828) begin bt_val <= 5'h10 ; end
  	else if (bit_rate_value > 16'h0778) begin bt_val <= 5'h11 ; end
  	else if (bit_rate_value > 16'h0733) begin bt_val <= 5'h12 ; end
  	else if (bit_rate_value > 16'h0694) begin bt_val <= 5'h13 ; end
  	else if (bit_rate_value > 16'h0658) begin bt_val <= 5'h14 ; end
  	else if (bit_rate_value > 16'h0626) begin bt_val <= 5'h15 ; end
  	else if (bit_rate_value > 16'h0597) begin bt_val <= 5'h16 ; end
  	else if (bit_rate_value > 16'h0570) begin bt_val <= 5'h17 ; end //DLCK x 2 = 594 Mbps
  	else if (bit_rate_value > 16'h0546) begin bt_val <= 5'h18 ; end
  	else if (bit_rate_value > 16'h0524) begin bt_val <= 5'h19 ; end
  	else if (bit_rate_value > 16'h0503) begin bt_val <= 5'h1A ; end
  	else if (bit_rate_value > 16'h0484) begin bt_val <= 5'h1B ; end
  	else if (bit_rate_value > 16'h0466) begin bt_val <= 5'h1C ; end
  	else if (bit_rate_value > 16'h0450) begin bt_val <= 5'h1D ; end
  	else if (bit_rate_value > 16'h0435) begin bt_val <= 5'h1E ; end
  	else                                begin bt_val <= 5'h1F ; end		// min bit rate 420 Mbps
  end	
end 
else begin
  always @ (bit_rate_value or dcd_correct) begin						// Generate tap number to be used for input bit rate (300 MHz ref clock)
  	if      (dcd_correct == 1'b0 && (bit_rate_value > 16'h2030) || dcd_correct == 1'b1 && bit_rate_value > 16'h1845) begin bt_val <= 5'h0A ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h1836) || dcd_correct == 1'b1 && bit_rate_value > 16'h1669) begin bt_val <= 5'h0B ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h1675) || dcd_correct == 1'b1 && bit_rate_value > 16'h1523) begin bt_val <= 5'h0C ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h1541) || dcd_correct == 1'b1 && bit_rate_value > 16'h1401) begin bt_val <= 5'h0D ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h1426) || dcd_correct == 1'b1 && bit_rate_value > 16'h1297) begin bt_val <= 5'h0E ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h1328) || dcd_correct == 1'b1 && bit_rate_value > 16'h1207) begin bt_val <= 5'h0F ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h1242) || dcd_correct == 1'b1 && bit_rate_value > 16'h1129) begin bt_val <= 5'h10 ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h1167) || dcd_correct == 1'b1 && bit_rate_value > 16'h1061) begin bt_val <= 5'h11 ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h1100) || dcd_correct == 1'b1 && bit_rate_value > 16'h0999) begin bt_val <= 5'h12 ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h1040) || dcd_correct == 1'b1 && bit_rate_value > 16'h0946) begin bt_val <= 5'h13 ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h0987) || dcd_correct == 1'b1 && bit_rate_value > 16'h0897) begin bt_val <= 5'h14 ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h0939) || dcd_correct == 1'b1 && bit_rate_value > 16'h0853) begin bt_val <= 5'h15 ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h0895) || dcd_correct == 1'b1 && bit_rate_value > 16'h0814) begin bt_val <= 5'h16 ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h0855) || dcd_correct == 1'b1 && bit_rate_value > 16'h0777) begin bt_val <= 5'h17 ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h0819) || dcd_correct == 1'b1 && bit_rate_value > 16'h0744) begin bt_val <= 5'h18 ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h0785) || dcd_correct == 1'b1 && bit_rate_value > 16'h0714) begin bt_val <= 5'h19 ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h0754) || dcd_correct == 1'b1 && bit_rate_value > 16'h0686) begin bt_val <= 5'h1A ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h0726) || dcd_correct == 1'b1 && bit_rate_value > 16'h0660) begin bt_val <= 5'h1B ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h0700) || dcd_correct == 1'b1 && bit_rate_value > 16'h0636) begin bt_val <= 5'h1C ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h0675) || dcd_correct == 1'b1 && bit_rate_value > 16'h0614) begin bt_val <= 5'h1D ; end
  	else if (dcd_correct == 1'b0 && (bit_rate_value > 16'h0652) || dcd_correct == 1'b1 && bit_rate_value > 16'h0593) begin bt_val <= 5'h1E ; end
  	else begin bt_val <= 5'h1F ; end					// min bit rate 631 Mbps
  end
end

always @ (bt_val) begin
	if (bt_val < 5'b10110) begin						// adjust delay mechanism when tap values are low enough
		del_mech <= 1'b1 ;
	end
	else begin
		del_mech <= 1'b0 ;	 //
	end 
end
// Clock input 

IBUFGDS #(
	.IBUF_LOW_PWR		("FALSE"))
iob_clk_in (
	.I    			(clkin_p),
	.IB       		(clkin_n),
	.O         		(rx_clk_in_p));

genvar i ;
genvar j ;

IDELAYE2 #(
	.REFCLK_FREQUENCY	(REF_FREQ),
	.HIGH_PERFORMANCE_MODE 	(HIGH_PERFORMANCE_MODE),
      	.IDELAY_VALUE		(1),
      	.DELAY_SRC		("IDATAIN"),
      	.IDELAY_TYPE		("VAR_LOAD"))
idelay_cm(               	
	.DATAOUT		(rx_clk_in_pd),
	.C			(inter_clk),
	.CE			(1'b0),
	.INC			(1'b0),
	.DATAIN			(1'b0),
	.IDATAIN		(rx_clk_in_p),
	.LD			(1'b1),
	.LDPIPEEN		(1'b0),
	.REGRST			(1'b0),
	.CINVCTRL		(1'b0),
	.CNTVALUEIN		(c_sweep_delay),
	.CNTVALUEOUT		());

ISERDESE2 #(
	.DATA_WIDTH     	(4), 				
	.DATA_RATE      	("DDR"), 			
	.SERDES_MODE    	("MASTER"), 			
	.IOBDELAY	    	("IFD"), 			
	.INTERFACE_TYPE 	("NETWORKING"),
	.NUM_CE				(1))		
iserdes_cm (
	.D       		(rx_clk_in_p),
	.DDLY     		(rx_clk_in_pd),
	.CE1     		(1'b1),
	.CE2     		(1'b1),
	.CLK    		(rxclk),
	.CLKB    		(~rxclk),
	.RST     		(rst_iserdes),
	.CLKDIV  		(inter_clk),
	.CLKDIVP  		(1'b0),
	.OCLK    		(1'b0),
	.OCLKB    		(1'b0),
	.DYNCLKSEL    	(1'b0),
	.DYNCLKDIVSEL  	(1'b0),
	.SHIFTIN1 		(1'b0),
	.SHIFTIN2 		(1'b0),
	.BITSLIP 		(1'b0),
	.O	 			(rx_clk_in_pc),// = D port(rx_clk_in_p)
	.Q8 			(),
	.Q7 			(),
	.Q6 			(),
	.Q5 			(),
	.Q4 			(cdataout[0]),
	.Q3 			(cdataout[1]),
	.Q2 			(cdataout[2]),
	.Q1 			(cdataout[3]),
	.OFB 			(),
	.SHIFTOUT1 		(),
	.SHIFTOUT2 		());  	
      
BUFIO  bufio_mmcm_xn (.I (rx_clk_in_pc), .O(rxclk)) ;/* Clock signal buffer */


//gearbox div_2 & div_5 clk
BUFR #(.BUFR_DIVIDE("2"),.SIM_DEVICE("7SERIES"))bufr_mmcm_x4 (.I(rx_clk_in_pc),.CE(1'b1),.O(inter_clk_bufr),.CLR(1'b0)) ;
BUFR #(.BUFR_DIVIDE("5"),.SIM_DEVICE("7SERIES"))bufr_mmcm_x1 (.I(rx_clk_in_pc),.CE(1'b1),.O(system_clk_bufr),.CLR(1'b0)) ;
BUFG BUFG_Div_2 (
      .O(inter_clk), // 1-bit output: Clock output
      .I(inter_clk_bufr)  // 1-bit input: Clock input
   );
BUFG BUFG_Div_5 (
      .O(system_clk), // 1-bit output: Clock output
      .I(system_clk_bufr)  // 1-bit input: Clock input
   );

always @ (posedge inter_clk) begin							// sweep data
	if (su_locked == 1'b0) begin
		c_sweep_delay <= 5'b00000 ;
		temp_shift <= 32'h00000001 ;
		clock_sweep <= 32'h00000000 ;
		zflag <= 1'b0 ;
		rx_lckd_intd4 <= 1'b0 ;
		not_rx_lckd_intd4 <= 1'b1 ;
		initial_delay <= 5'h00 ;
	end
	else begin
		not_rx_lckd_intd4 <= ~rx_lckd_intd4 ;
		if (state2_count == 5'h1F) begin
			if (c_sweep_delay != bt_val) begin
		 		if (zflag == 1'b0) begin
		 			c_sweep_delay <= c_sweep_delay + 5'h01 ;
					temp_shift <= {temp_shift[30:0], temp_shift[31]} ;
				end
				else begin
					zflag <= 1'b0 ;
				end
			end
			else begin
			 	c_sweep_delay <= 5'h00 ;
			 	zflag <= 1'b1 ;
				temp_shift <= 32'h00000001 ;
			end
			if (zflag == 1'b0) begin
				if (data_different == 1'b1) begin
					clock_sweep <= clock_sweep & ~temp_shift ;
					if (initial_delay == 5'h00) begin
						rx_lckd_intd4 <= 1'b1 ;
				  		if (c_sweep_delay < {1'b0, bt_val[4:1]}) begin		// choose the lowest delay value to minimise jitter
				  		 	initial_delay <= c_sweep_delay + {1'b0, bt_val[4:1]} ;
				  		end
				  		else begin
				  		 	initial_delay <= c_sweep_delay - {1'b0, bt_val[4:1]} ;
				  		end
					end
				end
				else begin
					clock_sweep <= clock_sweep | temp_shift ;
				end
			end
		end
	end
end

always @ (posedge inter_clk or posedge reset or negedge idelay_rdy) begin
if (reset == 1'b1 || idelay_rdy == 1'b0) begin
	su_locked <= 1'b0 ;
	m_count <= 6'h00 ;
	rst_iserdes <= 1'b1 ;
end else begin										// dummy startup delay
	if (m_count == 6'h3C) begin	
		rst_iserdes <= 1'b0 ;
		m_count <= m_count + 6'h01 ;
	end
	else if (m_count == 6'h3F) begin
		su_locked <= 1'b1 ;
	end 
	else begin
		m_count <= m_count + 6'h01 ;
	end
end
end

always @ (posedge inter_clk) begin					
	if (su_locked == 1'b0) begin
		state2_count <= 5'h00 ;	
	end
	else begin
		state2_count <= state2_count + 5'h01 ;
		if (state2_count == 5'h00) begin
			clk_iserdes_data_d <= cdataout ;
		end
		else if (state2_count <= 5'h08) begin
			data_different <= 1'b0 ;
		end
		else if (cdataout != clk_iserdes_data_d) begin
			data_different <= 1'b1 ;
		end
	end
end


	
generate
for (i = 0 ; i <= D-1 ; i = i+1)
begin : loop3

delay_controller_wrap # (
	.S 			(4))
dc_inst (                       
	.m_datain		(mdataout[4*i+3:4*i]),				//input
	.s_datain		(sdataout[4*i+3:4*i]),				//input
	.enable_phase_detector	(enable_phase_detector),	//input
	.enable_monitor		(enable_monitor),				//input
	.reset			(not_rx_lckd_intd4),				//input
	.clk			(inter_clk),						//input
	.c_delay_in		(initial_delay),					//input
	.m_delay_out		(m_delay_val_in[5*i+4:5*i]),	//output
	.s_delay_out		(s_delay_val_in[5*i+4:5*i]),	//output
	.data_out		(mdataoutd[4*i+3:4*i]),				//output
	.bt_val			(bt_val),							//input
	.del_mech		(del_mech),							//input
	.results		(eye_info[32*i+31:32*i]),			//output
	.m_delay_1hot		(m_delay_1hot[32*i+31:32*i])) ;	//output

end
endgenerate 

// Data gearbox

gearbox_4_to_10 # (
	.D 			(D)) 		
gb0 (                           
	.input_clock		(inter_clk),		// high speed clock input div_2
	.output_clock		(system_clk),		// low speed clock input  div_5
	.datain			(mdataoutd),			// data inputs
	.reset			(rst_iserdes),			// Reset line
	.slip_bits		(slip_bits),			// selects the number of bits to slip 0 - 9
	.dataout		(dataout)) ;			// data outputs
	
// Data bit Receivers 

generate
for (i = 0 ; i <= D-1 ; i = i+1) begin : loop0
for (j = 0 ; j <= 9 ; j = j+1) begin : loop1			// Assign data bits to correct serdes according to required format
	if (DATA_FORMAT == "PER_CLOCK") begin
		assign rx_data[D*j+i] = dataout[10*i+j] ;
	end 
	else begin
		assign rx_data[10*i+j] = dataout[10*i+j] ;
	end
end

IBUFDS_DIFF_OUT #(
	.IBUF_LOW_PWR		("FALSE")) 
data_in (
	.I    			(datain_p[i]),
	.IB       		(datain_n[i]),
	.O         		(rx_data_in_p[i]),
	.OB         		(rx_data_in_n[i]));

assign rx_data_in_m[i] = rx_data_in_p[i] ^ RX_SWAP_MASK[i] ;
assign rx_data_in_s[i] = rx_data_in_n[i] ^ RX_SWAP_MASK[i] ;

IDELAYE2 #(
	.REFCLK_FREQUENCY	(REF_FREQ),
	.HIGH_PERFORMANCE_MODE 	(HIGH_PERFORMANCE_MODE),
      	.IDELAY_VALUE		(0),
      	.DELAY_SRC		("IDATAIN"),
      	.IDELAY_TYPE		("VAR_LOAD"))
idelay_m(               	
	.DATAOUT		(rx_data_in_md[i]),
	.C			(inter_clk),
	.CE			(1'b0),
	.INC			(1'b0),
	.DATAIN			(1'b0),
	.IDATAIN		(rx_data_in_m[i]),
	.LD			(1'b1),
	.LDPIPEEN		(1'b0),
	.REGRST			(1'b0),
	.CINVCTRL		(1'b0),
	.CNTVALUEIN		(m_delay_val_in[5*i+4:5*i]),
	.CNTVALUEOUT		(m_delay_val_out[5*i+4:5*i]));
		
ISERDESE2 #(
	.DATA_WIDTH     	(4), 			
	.DATA_RATE      	("DDR"), 		
	.SERDES_MODE    	("MASTER"), 		
	.IOBDELAY	    	("IFD"), 		
	.INTERFACE_TYPE 	("NETWORKING"),
	.NUM_CE			(1)) 	
iserdes_m (
	.D       		(1'b0),
	.DDLY     		(rx_data_in_md[i]),
	.CE1     		(1'b1),
	.CE2     		(1'b1),
	.CLK	   		(rxclk),
	.CLKB    		(~rxclk),
	.RST     		(rst_iserdes),
	.CLKDIV  		(inter_clk),
	.CLKDIVP  		(1'b0),
	.OCLK    		(1'b0),
	.OCLKB    		(1'b0),
	.DYNCLKSEL    		(1'b0),
	.DYNCLKDIVSEL  		(1'b0),
	.SHIFTIN1 		(1'b0),
	.SHIFTIN2 		(1'b0),
	.BITSLIP 		(1'b0),
	.O	 		(),
	.Q8  			(),
	.Q7  			(),
	.Q6  			(),
	.Q5  			(),
	.Q4  			(m_serdes[4*i+0]),
	.Q3  			(m_serdes[4*i+1]),
	.Q2  			(m_serdes[4*i+2]),
	.Q1  			(m_serdes[4*i+3]),
	.OFB 			(),
	.SHIFTOUT1		(),
	.SHIFTOUT2 		());

IDELAYE2 #(
	.REFCLK_FREQUENCY	(REF_FREQ),
	.HIGH_PERFORMANCE_MODE 	(HIGH_PERFORMANCE_MODE),
      	.IDELAY_VALUE		(0),
      	.DELAY_SRC		("IDATAIN"),
      	.IDELAY_TYPE		("VAR_LOAD"))
idelay_s(               	
	.DATAOUT		(rx_data_in_sd[i]),				   // 1-bit output: Delayed data output
	.C			(inter_clk),						   // 1-bit input: Clock input	
	.CE			(1'b0),								   // 1-bit input: Active high enable increment/decrement input
	.INC			(1'b0),							   // 1-bit input: Increment / Decrement tap delay input
	.DATAIN			(1'b0),							   // 1-bit input: Internal delay data input
	.IDATAIN		(rx_data_in_s[i]),				   // 1-bit input: Data input from the I/O
	.LD			(1'b1),								   // 1-bit input: Load IDELAY_VALUE input
	.LDPIPEEN		(1'b0),							   // 1-bit input: Enable PIPELINE register to load data input
	.REGRST			(1'b0),							   // 1-bit input: Active-high reset tap-delay input
	.CINVCTRL		(1'b0),							   // 1-bit input: Dynamic clock inversion input
	.CNTVALUEIN		(s_delay_val_in[5*i+4:5*i]),	   // 5-bit input: Counter value input
	.CNTVALUEOUT		(s_delay_val_out[5*i+4:5*i])); // 5-bit output: Counter value output

/*    IDELAYE2 #(
      .CINVCTRL_SEL("FALSE"),          // Enable dynamic clock inversion (FALSE, TRUE)
      .DELAY_SRC("IDATAIN"),           // Delay input (IDATAIN, DATAIN)
      .HIGH_PERFORMANCE_MODE("FALSE"), // Reduced jitter ("TRUE"), Reduced power ("FALSE")
      .IDELAY_TYPE("FIXED"),           // FIXED, VARIABLE, VAR_LOAD, VAR_LOAD_PIPE
      .IDELAY_VALUE(0),                // Input delay tap setting (0-31)
      .PIPE_SEL("FALSE"),              // Select pipelined mode, FALSE, TRUE
      .REFCLK_FREQUENCY(200.0),        // IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0).
      .SIGNAL_PATTERN("DATA")          // DATA, CLOCK input signal
   )
   IDELAYE2_inst (
      .CNTVALUEOUT(CNTVALUEOUT), // 5-bit output: Counter value output
      .DATAOUT(DATAOUT),         // 1-bit output: Delayed data output
      .C(C),                     // 1-bit input: Clock input
      .CE(CE),                   // 1-bit input: Active high enable increment/decrement input
      .CINVCTRL(CINVCTRL),       // 1-bit input: Dynamic clock inversion input
      .CNTVALUEIN(CNTVALUEIN),   // 5-bit input: Counter value input
      .DATAIN(DATAIN),           // 1-bit input: Internal delay data input
      .IDATAIN(IDATAIN),         // 1-bit input: Data input from the I/O
      .INC(INC),                 // 1-bit input: Increment / Decrement tap delay input
      .LD(LD),                   // 1-bit input: Load IDELAY_VALUE input
      .LDPIPEEN(LDPIPEEN),       // 1-bit input: Enable PIPELINE register to load data input
      .REGRST(REGRST)            // 1-bit input: Active-high reset tap-delay input
   ); */

ISERDESE2 #(
	.DATA_WIDTH     	(4), 			
	.DATA_RATE      	("DDR"), 		
	.SERDES_MODE    	("MASTER"), 		
	.IOBDELAY	    	("IFD"), 		
	.INTERFACE_TYPE 	("NETWORKING"),
	.NUM_CE			(1)) 	
iserdes_s (
	.D       		(1'b0),
	.DDLY     		(rx_data_in_sd[i]),
	.CE1     		(1'b1),
	.CE2     		(1'b1),
	.CLK	   		(rxclk),
	.CLKB    		(~rxclk),
	.RST     		(rst_iserdes),
	.CLKDIV  		(inter_clk),
	.CLKDIVP  		(1'b0),
	.OCLK    		(1'b0),
	.OCLKB    		(1'b0),
	.DYNCLKSEL    		(1'b0),
	.DYNCLKDIVSEL  		(1'b0),
	.SHIFTIN1 		(1'b0),
	.SHIFTIN2 		(1'b0),
	.BITSLIP 		(1'b0),
	.O	 		(),
	.Q8  			(),
	.Q7  			(),
	.Q6  			(),
	.Q5  			(),
	.Q4  			(s_serdes[4*i+0]),
	.Q3  			(s_serdes[4*i+1]),
	.Q2  			(s_serdes[4*i+2]),
	.Q1  			(s_serdes[4*i+3]),
	.OFB 			(),
	.SHIFTOUT1		(),
	.SHIFTOUT2 		());

end
endgenerate

assign mdataout = m_serdes ;	
assign sdataout = ~s_serdes ;

endmodule

///////////////////////////////////////////////////////////////////////////////////////

