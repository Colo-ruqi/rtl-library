module encode_8b_10b (
	input            i_sys_clk      ,
	input            i_rst_n        ,
	input            i_clr_status_en,
	input            i_8b_stream_en ,
	input      [7:0] i_8b_stream    ,
	input            i_stream_type  ,
	output reg [9:0] o_10b_stream   ,
	output           o_10b_stream_en
	// output     [7:0] o_stream_decode
);

	localparam Polar_Neg = 0;
	localparam Polar_Pos = 1;

	localparam Type_Data = 0;
	localparam Type_Cmd = 1;

	reg [7:0]s_stream_sub;
	reg [5:0]s_stream_low;
	reg s_rd;
	reg s_rd_sub_low;

	reg s_stream_type;
	reg s_A7_select;
	reg s_rd_polar_convert_low;
	reg s_rd_polar_convert_high;
	wire s_rd_polar_convert_en;
	reg s_valid_r1;
	reg s_valid_r2;
	wire s_valid_neg;
	wire [4:0]dout_l;
	wire [2:0]dout_h;



	always @(posedge i_sys_clk or negedge i_rst_n)
	begin
		if(~i_rst_n) begin
			s_rd <= Polar_Neg;
		end else begin
			if(i_clr_status_en)  // Reset Polarity: may be need adjust 
				s_rd <= Polar_Neg;
			else if(s_rd_polar_convert_en && i_8b_stream_en)
				s_rd <= ~s_rd;
			else
				s_rd <= s_rd;
		end
	end



	always @(posedge i_sys_clk or negedge i_rst_n)
	begin
		if(~i_rst_n) begin
			s_valid_r1 <= 1'b0;
			s_valid_r2 <= 1'b0;
		end else begin
			s_valid_r1 <= i_8b_stream_en;
			s_valid_r2 <= s_valid_r1;
		end
	end



	assign s_valid_neg = !s_valid_r1 && s_valid_r2;
	assign o_10b_stream_en = s_valid_r2;



	always @(posedge i_sys_clk or negedge i_rst_n)
	begin
		if(~i_rst_n) begin
			s_stream_sub <= 8'b0;
		end else begin
			s_stream_sub <= i_8b_stream;
		end
	end



	always @(posedge i_sys_clk or negedge i_rst_n)
	begin
		if(~i_rst_n) begin
			s_stream_type <= Type_Data;
		end else begin
			if(i_stream_type == Type_Cmd && i_8b_stream[4:0] == 5'b11100) // K.28.Y
				s_stream_type <= Type_Cmd;
			else
				s_stream_type <= Type_Data;				
		end
	end



	always @(posedge i_sys_clk or negedge i_rst_n)
	begin
		if(~i_rst_n) begin
			s_stream_low <= 6'b0;
		end else begin
			case(i_8b_stream[4:0])
			5'b00000 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b000110;
				else
					s_stream_low <= 6'b111001;
			5'b00001 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b010001;
				else
					s_stream_low <= 6'b101110;
			5'b00010 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b010010;
				else
					s_stream_low <= 6'b101101;
			5'b00011 :
				s_stream_low <= 6'b100011;
			5'b00100 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b010100;
				else
					s_stream_low <= 6'b101011;
			5'b00101 :
				s_stream_low <= 6'b100101;
			5'b00110 :
				s_stream_low <= 6'b100110;
			5'b00111 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b111000;
				else
					s_stream_low <= 6'b000111;
			5'b01000 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b011000;
				else
					s_stream_low <= 6'b100111;
			5'b01001 :
				s_stream_low <= 6'b101001;
			5'b01010 :
				s_stream_low <= 6'b101010;
			5'b01011 :
				s_stream_low <= 6'b001011;
			5'b01100 :
				s_stream_low <= 6'b101100;
			5'b01101 :
				s_stream_low <= 6'b001101;
			5'b01110 :
				s_stream_low <= 6'b001110;
			5'b01111 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b000101;
				else
					s_stream_low <= 6'b111010;
			5'b10000 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b001001;
				else
					s_stream_low <= 6'b110110;
			5'b10001 :
				s_stream_low <= 6'b110001;
			5'b10010 :
				s_stream_low <= 6'b110010;
			5'b10011 :
				s_stream_low <= 6'b010011;
			5'b10100 :
				s_stream_low <= 6'b110100;
			5'b10101 :
				s_stream_low <= 6'b010101;
			5'b10110 :
				s_stream_low <= 6'b010110;
			5'b10111 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b101000;
				else
					s_stream_low <= 6'b010111;
			5'b11000 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b001100;
				else
					s_stream_low <= 6'b110011;
			5'b11001 :
				s_stream_low <= 6'b011001;
			5'b11010 :
				s_stream_low <= 6'b011010;
			5'b11011 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b100100;
				else
					s_stream_low <= 6'b011011;
			5'b11100 :
				if(i_stream_type==Type_Cmd)
					begin
						if(s_rd==Polar_Pos)
							s_stream_low <= 6'b000011;
						else
							s_stream_low <= 6'b111100;
					end
				else
					s_stream_low <= 6'b011100;
			5'b11101 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b100010;
				else
					s_stream_low <= 6'b011101;
			5'b11110 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b100001;
				else
					s_stream_low <= 6'b011110;
			5'b11111 :
				if(s_rd==Polar_Pos)
					s_stream_low <= 6'b001010;
				else
					s_stream_low <= 6'b110101;
			default :
				s_stream_low <= 6'b0;
			endcase
		end
	end



	always @(posedge i_sys_clk or negedge i_rst_n)
	begin
		if(~i_rst_n) begin
			o_10b_stream <= 10'b0;
		end else begin
			case(s_stream_sub[7:5])
			3'b000 :
				if(s_rd_sub_low==Polar_Neg)
					o_10b_stream <= {4'b1101,s_stream_low};
				else
					o_10b_stream <= {4'b0010,s_stream_low};
			3'b001 :
				if(s_stream_type==Type_Cmd && s_rd_sub_low==Polar_Neg)
					o_10b_stream <= {4'b0110,s_stream_low};
				else
					o_10b_stream <= {4'b1001,s_stream_low};
			3'b010 :
				if(s_stream_type==Type_Cmd && s_rd_sub_low==Polar_Neg)
					o_10b_stream <= {4'b0101,s_stream_low};
				else
					o_10b_stream <= {4'b1010,s_stream_low};
			3'b011 :
				if(s_rd_sub_low==Polar_Neg)
					o_10b_stream <= {4'b0011,s_stream_low};
				else
					o_10b_stream <= {4'b1100,s_stream_low};
			3'b100 :
				if(s_rd_sub_low==Polar_Neg)
					o_10b_stream <= {4'b1011,s_stream_low};
				else
					o_10b_stream <= {4'b0100,s_stream_low};
			3'b101 :
				if(s_stream_type==Type_Cmd && s_rd_sub_low==Polar_Neg)
					o_10b_stream <= {4'b1010,s_stream_low};
				else
					o_10b_stream <= {4'b0101,s_stream_low};
			3'b110 :
				if(s_stream_type==Type_Cmd && s_rd_sub_low==Polar_Neg)
					o_10b_stream <= {4'b1001,s_stream_low};
				else
					o_10b_stream <= {4'b0110,s_stream_low};
			3'b111 :
				if(s_stream_type==Type_Cmd || s_A7_select)
					if(s_rd_sub_low==Polar_Neg)
						o_10b_stream <= {4'b1110,s_stream_low};
					else
						o_10b_stream <= {4'b0001,s_stream_low};
				else
					if(s_rd_sub_low==Polar_Neg)
						o_10b_stream <= {4'b0111,s_stream_low};
					else
						o_10b_stream <= {4'b1000,s_stream_low};
			default :
				o_10b_stream <= 10'b0;
			endcase
		end
	end



	always @(posedge i_sys_clk or negedge i_rst_n)
	begin
		if(~i_rst_n) begin
			s_rd_sub_low <= Polar_Neg;
		end else begin
			case(i_8b_stream[4:0])
			5'b00000,
			5'b00001,
			5'b00010,
			5'b00100,
			5'b01000,
			5'b01111,
			5'b10000,
			5'b10111,
			5'b11000,
			5'b11011,
			5'b11101,
			5'b11110,
			5'b11111:
				begin
					s_rd_sub_low <= ~s_rd;
				end
			5'b11100:
				begin
					if(i_stream_type == Type_Cmd)
						s_rd_sub_low <= ~s_rd;
					else 
						s_rd_sub_low <= s_rd;
				end
			default :
				s_rd_sub_low <= s_rd;
      endcase
		end
	end



	always @(posedge i_sys_clk or negedge i_rst_n)
	begin
		if(~i_rst_n) begin
			s_A7_select <= 1'b0;
		end else begin
			case(i_8b_stream[4:0])
			5'b01011,
			5'b01101,
			5'b01110:
				begin
					if(s_rd == Polar_Pos)
						s_A7_select <= 1'b1;
					else
						s_A7_select <= 1'b0;
				end
			5'b10001,
			5'b10010,
			5'b10100:
				begin
					if(s_rd == Polar_Neg)
						s_A7_select <= 1'b1;
					else
						s_A7_select <= 1'b0;
				end
			5'b10111,
			5'b11011,
			5'b11101,
			5'b11110:	
				begin
					if(i_stream_type == Type_Cmd) // while K.23.7 K.27.7 K.29.7 K.30.7       cmd code select D.X.A7(actualy K.x.7.    The value is same)
						begin
							s_A7_select <= 1'b1;							
						end
					else 
						begin
							s_A7_select <= 1'b0;							
						end
				end
			default :
				s_A7_select <= 1'b0;
			endcase
		end
	end



	always @(*)
	begin
		case(i_8b_stream[4:0])
		5'b00000,
		5'b00001,
		5'b00010,
		5'b00100,
		5'b01000,
		5'b01111,
		5'b10000,
		5'b10111,
		5'b11000,
		5'b11011,
		5'b11101,
		5'b11110,
		5'b11111:
				begin
					s_rd_polar_convert_low = 1'b1;
				end
		5'b11100:
				begin
					if(i_stream_type == Type_Cmd)
						s_rd_polar_convert_low = 1'b1;
					else 
						s_rd_polar_convert_low = 1'b0;				
				end				
		default :
				begin
					s_rd_polar_convert_low = 1'b0;
				end
		endcase
	end



	always @(*)
	begin
		case(i_8b_stream[7:5])
		3'b000,
		3'b100,
		3'b111:
			begin
				s_rd_polar_convert_high = 1'b1;
			end
		default :
			begin
				s_rd_polar_convert_high = 1'b0;
			end
		endcase
	end



	assign s_rd_polar_convert_en = s_rd_polar_convert_low^s_rd_polar_convert_high;



endmodule // encode_8b_10b
