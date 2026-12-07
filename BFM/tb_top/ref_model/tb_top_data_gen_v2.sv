`timescale 1ns / 1ps
//`timescale 1ns / 100fs
`define SIM_EN
module tb_top_data_gen_v2;

parameter RST_ACT_LOW = 1;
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

 assign sys_rst = RST_ACT_LOW ? sys_rst_n : ~sys_rst_n;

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
localparam Type_Data = 1'b0;
localparam Type_Cmd  = 1'b1;
localparam K_Character_28_1 = {3'b001,5'b11100};
localparam K_Character_28_5 = {3'b101,5'b11100};
localparam K_Character_28_7 = {3'b111,5'b11100};

reg         s_stream_type               ;
reg         s_encode_data_en            ;
reg  [ 7:0] s_encode_data               ;
reg         data_16b_vld            ;
reg  [ 15:0] data_16b               ;
wire        s_oserdese_datain_en        ;
wire [ 9:0] s_oserdese_datain           ;
reg  [ 23:0] s_dat_cnt            ;
wire [ 4:0] s_rom_dout_l          ;
wire [ 2:0] s_rom_dout_h          ;
reg         s_decode_data_vld     ;
wire [ 7:0] s_decode_data         ;

reg  [ 15:0] data_16b_cnt='d0           ;
reg verify_vld = 'd0;
reg [ 127:0] verify_data  ='d0       ;

integer      file_h;

localparam LINK0_NUM = 4;
localparam LINK1_NUM = 5;
localparam LINK2_NUM = 5;
localparam LINK3_NUM = 6;
localparam LINK4_NUM = 6;
localparam LINK5_NUM = 5;
localparam LINK6_NUM = 4;
localparam LINK7_NUM = 0;

//localparam LINK0_NUM = 0;
//localparam LINK1_NUM = 2;
//localparam LINK2_NUM = 2;
//localparam LINK3_NUM = 0;
//localparam LINK4_NUM = 0;
//localparam LINK5_NUM = 0;
//localparam LINK6_NUM = 0;
//localparam LINK7_NUM = 0;
localparam TOTAL_NUM = LINK0_NUM+LINK1_NUM+LINK2_NUM+LINK3_NUM+LINK4_NUM+LINK5_NUM+LINK6_NUM+LINK7_NUM;

reg [15:0] slave_p0_num = LINK0_NUM;
reg [15:0] slave_p1_num = LINK1_NUM;
reg [15:0] slave_p2_num = LINK2_NUM;
reg [15:0] slave_p3_num = LINK3_NUM;
reg [15:0] slave_p4_num = LINK4_NUM;
reg [15:0] slave_p5_num = LINK5_NUM;
reg [15:0] slave_p6_num = LINK6_NUM;
reg [15:0] slave_p7_num = LINK7_NUM;
wire [15:0] totla_num = slave_p0_num + slave_p1_num + slave_p2_num + slave_p3_num + slave_p4_num + slave_p5_num + slave_p6_num + slave_p7_num;

localparam FRAME_BYTE_NUM  = 1024;
//localparam FRAME_BYTE_NUM  = 32;

reg read_dat_vld;
reg [7:0] read_dat;
reg [7:0] read_cur_num;

    // 关联数组：以 num 为键，存储文件句柄
    integer file_handles [TOTAL_NUM];
    string filename;

    initial begin
      foreach (file_handles[i]) begin
        $sformat(filename, "D:/work/satu163f/prj/sim_prj/tb/data_num%0d.txt", i);
        file_handles[i] = $fopen(filename, "w");
        if (file_handles[i] == 0) begin
            $error("cannot open file output_data.txt");
            $finish;
        end
        $display("file is open sucesess");
      end

      forever @(posedge sys_clk) begin
        if (s_oserdese_datain_en) begin
            $fwrite(file_handles[read_cur_num], "%h\n", s_oserdese_datain);
//            $fdisplay(file_handles[num], "%h", data);
        end
      end

    end

    // 仿真结束时关闭所有打开的文件
    final begin
        foreach (file_handles[i]) begin
            $fclose(file_handles[i]);
        end
    end

initial begin
//  integer seed = 12345;
//  $srandom(seed);

  read_dat_vld = 0;
  read_dat = 0;
  read_cur_num = 0;

  s_stream_type <= 0;
  s_encode_data_en <= 0;
  s_encode_data <= 0;
  s_dat_cnt <= 1;
  #1;
  @(posedge sys_rst);
  #1000;

  repeat(TOTAL_NUM) begin
    gen_frame_head;
    #(4*CLKIN_PERIOD);
    read_cur_num = read_cur_num + 1;
  end
  #CLKIN_PERIOD;
  read_cur_num = 0;

  repeat(TOTAL_NUM*FRAME_BYTE_NUM) begin
    read_dat_vld = 1;
    read_dat = $urandom_range(0, 255);
    s_stream_type <= Type_Data;
    s_encode_data_en <= 1;
    s_encode_data <= read_dat;
    #CLKIN_PERIOD;
    if(s_dat_cnt == 32) begin
      s_encode_data_en <= 0;
      s_encode_data <= 'd0;
      s_dat_cnt <= 1;

      #(4*CLKIN_PERIOD);
      if(read_cur_num == TOTAL_NUM-1) begin
        read_cur_num = 0;
      end
      else begin
        read_cur_num = read_cur_num + 1;
      end
    end
    else begin
      s_dat_cnt <= s_dat_cnt + 1;
    end
  end
  #CLKIN_PERIOD;
  read_cur_num = 0;

  repeat(TOTAL_NUM) begin
    gen_end;
    #(4*CLKIN_PERIOD);
    read_cur_num = read_cur_num + 1;
  end

  #1us
  $fclose(file_h);
  $display("simulation finish,close file");
  $finish;
  
end

always@(posedge sys_clk)
begin
  if(s_encode_data_en)
  begin
    data_16b <= {data_16b[7:0], s_encode_data};
  end
  else begin
    data_16b <= data_16b;
  end
end

always@(posedge sys_clk)
begin
  data_16b_vld <= ~s_dat_cnt[0];
end

always@(posedge sys_clk)
begin
  if(data_16b_vld && (data_16b_cnt == 'd7))
  begin
    data_16b_cnt <= 'd0;
  end
  else if(data_16b_vld)
  begin
    data_16b_cnt <= data_16b_cnt + 'd1;
  end
  else
  begin
    data_16b_cnt <= data_16b_cnt;
  end
end

always@(posedge sys_clk)
begin
  if(data_16b_vld)
  begin
    verify_data <= {verify_data[111:0], data_16b};
  end
  else begin
    verify_data <= verify_data;
  end
end

always@(posedge sys_clk)
begin
  verify_vld <= (data_16b_vld && (data_16b_cnt == 'd7));
end


   encode_8b_10b u_encode_8b_10b (
      .i_sys_clk      (sys_clk          ),
      .i_rst_n        (sys_rst        ),
      .i_stream_type  (s_stream_type       ),
      .i_clr_status_en(1'b0                ),
      .i_8b_stream_en (s_encode_data_en    ),
      .i_8b_stream    (s_encode_data       ),
      .o_10b_stream_en(s_oserdese_datain_en),
      .o_10b_stream   (s_oserdese_datain   )
   );

rom_adjust_l u_rom_adjust_l (
    .clka (sys_clk                                                                                              ), // input wire i_sys_clka
    .ena  (s_oserdese_datain_en                                                                                   ), // input wire ena
    .addra({s_oserdese_datain[0],s_oserdese_datain[1],s_oserdese_datain[2],s_oserdese_datain[3],s_oserdese_datain[4],s_oserdese_datain[5]}), // input wire [5 : 0] addra
    .douta(s_rom_dout_l                                                                                           )  // output wire [4 : 0] douta
);

rom_adjust_h u_rom_adjust_h (
    .clka (sys_clk                                                            ), // input wire i_sys_clka
    .ena  (s_oserdese_datain_en                                                 ), // input wire ena
    .addra({s_oserdese_datain[6],s_oserdese_datain[7],s_oserdese_datain[8],s_oserdese_datain[9]}), // input wire [3 : 0] addra
    .douta(s_rom_dout_h                                                         )  // output wire [2 : 0] douta
);

always@(posedge sys_clk)
begin
  s_decode_data_vld <= s_oserdese_datain_en;
end

assign  s_decode_data = {s_rom_dout_h,s_rom_dout_l};



    initial begin
//        file_h = $fopen("output_data.txt", "w");
        file_h = $fopen("D:/work/satu163f/prj/sim_prj/tb/verify_data_new.txt", "w");
        if (file_h == 0) begin
            $error("cannot open file output_data.txt");
            $finish;
        end
        $display("file is open sucesess");
    end

    always @(posedge sys_clk) begin
        if (verify_vld) begin
            $fwrite(file_h, "%h\n", verify_data);
        end
    end

task gen_frame_head;

  //start
  s_stream_type <= Type_Cmd;
  s_encode_data_en <= 1;
  s_encode_data <= K_Character_28_5;
  #CLKIN_PERIOD;
  s_stream_type <= Type_Cmd;
  s_encode_data_en <= 1;
  s_encode_data <= K_Character_28_5;
  #CLKIN_PERIOD;

  //
  s_stream_type <= Type_Data;
  s_encode_data_en <= 1;
  s_encode_data <= 'h5a;
  #CLKIN_PERIOD;

  s_stream_type <= Type_Data;
  s_encode_data_en <= 1;
  s_encode_data <= 'h5a;
  #CLKIN_PERIOD;

  //temp_h
  s_stream_type <= Type_Data;
  s_encode_data_en <= 1;
  s_encode_data <= 'h21;
  #CLKIN_PERIOD;

  //temp_l
  s_stream_type <= Type_Data;
  s_encode_data_en <= 1;
  s_encode_data <= 'hc3;
  #CLKIN_PERIOD;

  //
  s_stream_type <= Type_Data;
  s_encode_data_en <= 1;
  s_encode_data <= 'h5b;
  #CLKIN_PERIOD;

  s_stream_type <= Type_Data;
  s_encode_data_en <= 1;
  s_encode_data <= 'h5b;
  #CLKIN_PERIOD;
  s_encode_data_en <= 0;
  s_encode_data <= 'd0;

endtask

task gen_frame_data;

  //data
  s_dat_cnt <= 0;
  repeat(FRAME_BYTE_NUM) begin
    read_dat_vld = 1;
    read_dat = $urandom_range(0, 255);

    s_dat_cnt <= s_dat_cnt + 1;
    s_stream_type <= Type_Data;
    s_encode_data_en <= 1;
//    s_encode_data <= 'd1;
//    s_encode_data <= s_dat_cnt;
//    s_encode_data <= $urandom_range(0, 255);
    s_encode_data <= read_dat;
    #CLKIN_PERIOD; 
  end

    s_encode_data_en <= 0;
    s_encode_data <= 'd0;
//  read_cur_num = read_cur_num + 1;

endtask

task gen_end;

  //
  s_stream_type <= Type_Data;
  s_encode_data_en <= 1;
  s_encode_data <= 'h5c;
  #CLKIN_PERIOD;

  s_stream_type <= Type_Data;
  s_encode_data_en <= 1;
  s_encode_data <= 'h5c;
  #CLKIN_PERIOD;

  //crc data
  s_stream_type <= Type_Data;
  s_encode_data_en <= 1;
  s_encode_data <= 'ha0;
  #CLKIN_PERIOD;
  s_stream_type <= Type_Data;
  s_encode_data_en <= 1;
  s_encode_data <= 'hb9;
  #CLKIN_PERIOD;
  s_stream_type <= Type_Data;
  s_encode_data_en <= 1;
  s_encode_data <= 'h72;
  #CLKIN_PERIOD;
  s_stream_type <= Type_Data;
  s_encode_data_en <= 1;
  s_encode_data <= 'hc9;
  #CLKIN_PERIOD;

  //stop
  s_stream_type <= Type_Cmd;
  s_encode_data_en <= 1;
  s_encode_data <= K_Character_28_7;
  #CLKIN_PERIOD;
  s_stream_type <= Type_Cmd;
  s_encode_data_en <= 1;
  s_encode_data <= K_Character_28_7;
  #CLKIN_PERIOD;
  s_encode_data_en <= 0;
  s_encode_data <= 'd0;

endtask


/* GTKWave */
initial
begin            
    $dumpfile("wave.vcd"); //鐢熸垚鐨剉cd鏂囦欢鍚嶇О
    $dumpvars(0, tb_top_data_gen_v2);    //tb妯″潡鍚嶇О
end
/* GTKWave */


logic empty,full,rd_en,wr_en;
logic [15:0] dout,din,rd_data_count,wr_data_count;

assign  rd_en = ~empty;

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
     .READ_DATA_WIDTH     ( 128       ),// DECIMAL
//     .READ_MODE           ( "fwft"   ),// String
     .READ_MODE           ( "std"                    ),// String
     .RELATED_CLOCKS      ( 0        ),// DECIMAL
     .SIM_ASSERT_CHK      ( 0        ),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
     .USE_ADV_FEATURES    ( "1000"   ),// String, all:"1f1f"
     .WAKEUP_TIME         ( 0        ),// DECIMAL
     .WRITE_DATA_WIDTH    ( 16       ),// DECIMAL
     .WR_DATA_COUNT_WIDTH ( 16       ) // DECIMAL
   )
   ddr_wdata_fifo 
   (
     .almost_empty  (               ),// 1-bit output: Almost Empty : When asserted, this signal indicates that
     .almost_full   (               ),// 1-bit output: Almost Full: When asserted, this signal indicates that
     .data_valid    (     ),// 1-bit output: Read Data Valid: When asserted, this signal indicates
     .dbiterr       (               ),// 1-bit output: Double Bit Error: Indicates that the ECC decoder detected
     .dout          (    ),// READ_DATA_WIDTH-bit output: Read Data: The output data bus is driven
     .empty         ( empty         ),// 1-bit output: Empty Flag: When asserted, this signal indicates that the
     .full          ( full          ),// 1-bit output: Full Flag: When asserted, this signal indicates that the
     .overflow      (               ),// 1-bit output: Overflow: This signal indicates that a write request
     .prog_empty    (               ),// 1-bit output: Programmable Empty: This signal is asserted when the
     .prog_full     (               ),// 1-bit output: Programmable Full: This signal is asserted when the
     .rd_data_count (  ),// RD_DATA_COUNT_WIDTH-bit output: Read Data Count: This bus indicates the
     .rd_rst_busy   (               ),// 1-bit output: Read Reset Busy: Active-High indicator that the FIFO read
     .sbiterr       (               ),// 1-bit output: Single Bit Error: Indicates that the ECC decoder detected
     .underflow     (               ),// 1-bit output: Underflow: Indicates that the read request (rd_en) during
     .wr_ack        (               ),// 1-bit output: Write Acknowledge: This signal indicates that a write
     .wr_data_count (  ),// WR_DATA_COUNT_WIDTH-bit output: Write Data Count: This bus indicates
     .wr_rst_busy   (               ),// 1-bit output: Write Reset Busy: Active-High indicator that the FIFO

     .din           ( data_16b           ),// WRITE_DATA_WIDTH-bit input: Write Data: The input data bus used when
     .injectdbiterr ( 'd0           ),// 1-bit input: Double Bit Error Injection: Injects a double bit error if
     .injectsbiterr ( 'd0           ),// 1-bit input: Single Bit Error Injection: Injects a single bit error if
     .rd_clk        ( sys_clk           ),// 1-bit input: Read clock: Used for read operation. rd_clk must be a free
     .rd_en         ( rd_en         ),// 1-bit input: Read Enable: If the FIFO is not empty, asserting this
     .rst           ( ~sys_rst        ),// 1-bit input: Reset: Must be synchronous to wr_clk. The clock(s) can be
     .sleep         ( 'd0           ),// 1-bit input: Dynamic power saving: If sleep is High, the memory/fifo
     .wr_clk        ( sys_clk           ),// 1-bit input: Write clock: Used for write operation. wr_clk must be a
     .wr_en         ( data_16b_vld         ) // 1-bit input: Write Enable: If the FIFO is not full, asserting this
   );


endmodule
