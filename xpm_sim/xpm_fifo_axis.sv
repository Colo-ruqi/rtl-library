(* XPM_MODULE = "TRUE", DONT_TOUCH = "TRUE"  *)
module xpm_fifo_axis # (

  // Common module parameters
  parameter                         CLOCKING_MODE        = "common_clock",
  parameter                         FIFO_MEMORY_TYPE     = "auto",
  parameter                         PACKET_FIFO          = "false",
  parameter integer                 FIFO_DEPTH           = 2048,
  parameter integer                 TDATA_WIDTH          = 32,
  parameter integer                 TID_WIDTH            = 1,
  parameter integer                 TDEST_WIDTH          = 1,
  parameter integer                 TUSER_WIDTH          = 1,
  parameter integer                 SIM_ASSERT_CHK       = 0,
  parameter integer                 CASCADE_HEIGHT       = 0,

  parameter                         ECC_MODE             = "no_ecc",
  parameter integer                 RELATED_CLOCKS       = 0,
  parameter                         USE_ADV_FEATURES     = "1000",
  parameter integer                 WR_DATA_COUNT_WIDTH  = 1,
  parameter integer                 RD_DATA_COUNT_WIDTH  = 1,
  parameter integer                 PROG_FULL_THRESH     = 10,
  parameter integer                 PROG_EMPTY_THRESH    = 10,
  parameter integer                 CDC_SYNC_STAGES      = 2


) (

  // Common module ports
  input  wire                           s_aresetn,
  input  wire                           s_aclk,
  input  wire                           m_aclk,
    
  // AXI Streaming Slave Signals (Write side)
  input  wire                           s_axis_tvalid,
  output wire                           s_axis_tready,
  input  wire [TDATA_WIDTH-1:0]         s_axis_tdata,
  input  wire [TDATA_WIDTH/8-1:0]       s_axis_tstrb,
  input  wire [TDATA_WIDTH/8-1:0]       s_axis_tkeep,
  input  wire                           s_axis_tlast,
  input  wire [TID_WIDTH-1:0]           s_axis_tid,
  input  wire [TDEST_WIDTH-1:0]         s_axis_tdest,
  input  wire [TUSER_WIDTH-1:0]         s_axis_tuser,
  
  // AXI Streaming Master Signals (Read side)
  output wire                           m_axis_tvalid,
  input  wire                           m_axis_tready,
  output wire [TDATA_WIDTH-1:0]         m_axis_tdata,
  output wire [TDATA_WIDTH/8-1:0]       m_axis_tstrb,
  output wire [TDATA_WIDTH/8-1:0]       m_axis_tkeep,
  output wire                           m_axis_tlast,
  output wire [TID_WIDTH-1:0]           m_axis_tid,
  output wire [TDEST_WIDTH-1:0]         m_axis_tdest,
  output wire [TUSER_WIDTH-1:0]         m_axis_tuser,
  
  // AXI Streaming Sideband Signals
  output wire                           prog_full_axis,
  output wire [WR_DATA_COUNT_WIDTH-1:0] wr_data_count_axis,
  output wire                           almost_full_axis,
  output wire                           prog_empty_axis,
  output wire [RD_DATA_COUNT_WIDTH-1:0] rd_data_count_axis,
  output wire                           almost_empty_axis,

  // ECC Related ports
  input  wire                           injectsbiterr_axis,
  input  wire                           injectdbiterr_axis,
  output wire                           sbiterr_axis,
  output wire                           dbiterr_axis
);

  function integer clog2;
    input integer value;
  begin 
    value = value-1;
    for (clog2=0; value>0; clog2=clog2+1)
      value = value>>1;
    end 
  endfunction
  // Function to convert ASCII value to binary 
  function [3:0] str2bin;
    input [7:0] str_val_ascii;
      if((str_val_ascii == 8'h30) || (str_val_ascii == 8'h31) || 
         (str_val_ascii == 8'h32) || (str_val_ascii == 8'h33) || 
         (str_val_ascii == 8'h34) || (str_val_ascii == 8'h35) || 
         (str_val_ascii == 8'h36) || (str_val_ascii == 8'h37) || 
         (str_val_ascii == 8'h38) || (str_val_ascii == 8'h39) || 
         (str_val_ascii == 8'h41) || (str_val_ascii == 8'h42) || 
         (str_val_ascii == 8'h43) || (str_val_ascii == 8'h44) || 
         (str_val_ascii == 8'h45) || (str_val_ascii == 8'h46) || 
         (str_val_ascii == 8'h61) || (str_val_ascii == 8'h62) || 
         (str_val_ascii == 8'h63) || (str_val_ascii == 8'h64) || 
         (str_val_ascii == 8'h65) || (str_val_ascii == 8'h66) || 
         (str_val_ascii == 8'h00)) begin
         if (!str_val_ascii[6])
            str2bin = str_val_ascii[3:0];
         else begin
           str2bin [3] = 1'b1;
           str2bin [2] = str_val_ascii[2] | (str_val_ascii[1] & str_val_ascii[0]);
           str2bin [1] = str_val_ascii[0] ^ str_val_ascii[1];
           str2bin [0] = !str_val_ascii[0];
         end
      end
      else
        $error("Found Invalid character while parsing the string, please cross check the value specified for either READ_RESET_VALUE_A|B or MEMORY_INIT_PARAM (if initialization of memory through parameter is used). XPM_MEMORY supports strings (hex) that contains characters 0-9, A-F and a-f.");
  endfunction
  // Function that parses the complete reset value string
  function logic [15:0] hstr2bin;
    input [16*8-1 : 0] hstr_val;
    integer rst_loop_a;
    localparam integer  rsta_loop_iter  =  16;
    logic [rsta_loop_iter-1 : 0] rst_val_conv_a_i;
    for (rst_loop_a=1; rst_loop_a <= rsta_loop_iter/4; rst_loop_a = rst_loop_a+1) begin
      rst_val_conv_a_i[(rst_loop_a*4)-1 -: 4] =  str2bin(hstr_val[(rst_loop_a*8)-1 -: 8]);
    end
    return rst_val_conv_a_i[15:0];
  endfunction

//Function to convert binary to ASCII value
  function [7:0] bin2str;
    input [3:0] bin_val;
      if( bin_val > 4'h9) begin
           bin2str [7:4] = 4'h4;
           bin2str [3]   = 1'b0;
           bin2str [2:0] = bin_val[2:0]-1'b1;
           end
         else begin
           bin2str [7:4] = 4'h3;
           bin2str [3:0] = bin_val;
         end
  endfunction

  // Function that parses the complete binary value to string
  function [31:0] bin2hstr;
    input [15 : 0] bin_val;
    integer str_pos;
    localparam integer  str_max_bits  =  32;
    for (str_pos=1; str_pos <= str_max_bits/8; str_pos = str_pos+1) begin
      bin2hstr[(str_pos*8)-1 -: 8] =  bin2str(bin_val[(str_pos*4)-1 -: 4]);
    end
  endfunction


  localparam [15:0] EN_ADV_FEATURE_AXIS = hstr2bin(USE_ADV_FEATURES);
  localparam        EN_ALMOST_FULL_INT  = (PACKET_FIFO == "true") ? 1'b1 : EN_ADV_FEATURE_AXIS[3]; 
  localparam        EN_ALMOST_EMPTY_INT = (PACKET_FIFO == "true") ? 1'b1 : EN_ADV_FEATURE_AXIS[11]; 
  localparam        EN_DATA_VALID_INT   = 1'b1;
  localparam [15:0] EN_ADV_FEATURE_AXIS_INT = {EN_ADV_FEATURE_AXIS[15:13], EN_DATA_VALID_INT, EN_ALMOST_EMPTY_INT, EN_ADV_FEATURE_AXIS[10:4], EN_ALMOST_FULL_INT, EN_ADV_FEATURE_AXIS[2:0]};
  localparam        USE_ADV_FEATURES_INT = bin2hstr(EN_ADV_FEATURE_AXIS_INT);


  localparam PKT_SIZE_LT8      = EN_ADV_FEATURE_AXIS[13];

  localparam LOG_DEPTH_AXIS    = clog2(FIFO_DEPTH);
  localparam TDATA_OFFSET      = TDATA_WIDTH;
  localparam TSTRB_OFFSET      = TDATA_OFFSET+(TDATA_WIDTH/8);
  localparam TKEEP_OFFSET      = TSTRB_OFFSET+(TDATA_WIDTH/8);
  localparam TID_OFFSET        = TID_WIDTH > 0 ? TKEEP_OFFSET+TID_WIDTH : TKEEP_OFFSET;
  localparam TDEST_OFFSET      = TDEST_WIDTH > 0 ? TID_OFFSET+TDEST_WIDTH : TID_OFFSET;
  localparam TUSER_OFFSET      = TUSER_WIDTH > 0 ? TDEST_OFFSET+TUSER_WIDTH : TDEST_OFFSET;
  localparam AXIS_DATA_WIDTH   = TUSER_OFFSET+1;

  // Define local parameters for mapping with base file
  
  localparam integer P_COMMON_CLOCK          = ( (CLOCKING_MODE == "common_clock"      || CLOCKING_MODE == "COMMON_CLOCK"      || CLOCKING_MODE == "COMMON" || CLOCKING_MODE == "common") ? 1 :
                                               ( (CLOCKING_MODE == "independent_clock" || CLOCKING_MODE == "INDEPENDENT_CLOCK" || CLOCKING_MODE == "INDEPENDENT" || CLOCKING_MODE == "independent") ? 0 : 1));
  localparam integer P_FIFO_MEMORY_TYPE      = ( (FIFO_MEMORY_TYPE == "lutram"   || FIFO_MEMORY_TYPE == "LUTRAM"   || FIFO_MEMORY_TYPE == "distributed"   || FIFO_MEMORY_TYPE == "DISTRIBUTED"  ) ? 1 :
                                               ( (FIFO_MEMORY_TYPE == "bram" || FIFO_MEMORY_TYPE == "BRAM" || FIFO_MEMORY_TYPE == "block" || FIFO_MEMORY_TYPE == "BLOCK") ? 2 :
                                               ( (FIFO_MEMORY_TYPE == "uram" || FIFO_MEMORY_TYPE == "URAM" || FIFO_MEMORY_TYPE == "ultra" || FIFO_MEMORY_TYPE == "ULTRA") ? 3 : 0)));

  localparam integer P_ECC_MODE              = ( (ECC_MODE  == "no_ecc" || ECC_MODE  == "NO_ECC" ) ? 0 : 1);
  localparam integer P_PKT_MODE              = PACKET_FIFO  == "true" ? 1 : 0;
  localparam AXIS_FINAL_DATA_WIDTH           = P_ECC_MODE == 0 ? AXIS_DATA_WIDTH : (((AXIS_DATA_WIDTH/64)*64) + ((AXIS_DATA_WIDTH%64 == 0) ? 0 : 64));
  localparam TUSER_MAX_WIDTH                 = 4096 - (TDEST_OFFSET+1);

  wire rst_axis;
  wire data_valid_axis;
  wire rd_rst_busy_axis;
  wire [AXIS_FINAL_DATA_WIDTH-1:0] axis_din;
  wire [AXIS_FINAL_DATA_WIDTH-1:0] axis_dout;
  
  initial begin : config_drc_axis
    reg drc_err_flag_axis;
    drc_err_flag_axis = 0;
    #1;

    if (AXIS_FINAL_DATA_WIDTH > 4096) begin
      $error("[%s %0d-%0d] Total width (sum of TDATA, TID, TDEST, TKEEP, TSTRB, TUSER and TLAST) of AXI Stream FIFO (%0d) exceeds the maximum supported width (%0d). Please reduce the width of TDATA or TID or TDEST or TUSER %m", "XPM_FIFO_AXIS", 20, 2, AXIS_FINAL_DATA_WIDTH, 4096);
      drc_err_flag_axis = 1;
    end

    if ((TDATA_WIDTH%8 != 0) || TDATA_WIDTH < 8 || TDATA_WIDTH > 2048) begin
      $error("[%s %0d-%0d] TDATA_WIDTH (%0d) value is outside of legal range. TDATA_WIDTH value must be between %0d and %0d, and it must be multiples of 8. %m", "XPM_FIFO_AXIS", 20, 3, TDATA_WIDTH, 8, 2048);
      drc_err_flag_axis = 1;
    end

    if (TID_WIDTH < 1 || TID_WIDTH > 32) begin
      $error("[%s %0d-%0d] TID_WIDTH (%0d) value is outside of legal range. TID_WIDTH value must be between %0d and %0d, and it must be multiples of 8. %m", "XPM_FIFO_AXIS", 20, 4, TID_WIDTH, 1, 32);
      drc_err_flag_axis = 1;
    end

    if (TDEST_WIDTH < 1 || TDEST_WIDTH > 32) begin
      $error("[%s %0d-%0d] TDEST_WIDTH (%0d) value is outside of legal range. TDEST_WIDTH value must be between %0d and %0d, and it must be multiples of 8. %m", "XPM_FIFO_AXIS", 20, 5, TDEST_WIDTH, 1, 32);
      drc_err_flag_axis = 1;
    end

    if (TUSER_WIDTH < 1 || TUSER_WIDTH > TUSER_MAX_WIDTH) begin
      $error("[%s %0d-%0d] TUSER_WIDTH (%0d) value is outside of legal range. TUSER_WIDTH value must be between %0d and %0d, and it must be multiples of 8. %m", "XPM_FIFO_AXIS", 20, 6, TUSER_WIDTH, 1, TUSER_MAX_WIDTH);
      drc_err_flag_axis = 1;
    end

    if (RELATED_CLOCKS == 1 && P_PKT_MODE != 1'b0) begin
      $error("[%s %0d-%0d] RELATED_CLOCKS (%0d) value is outside of legal range. RELATED_CLOCKS value must be 0 when PACKET_FIFO is set to %s. %m", "XPM_FIFO_AXIS", 20, 7, RELATED_CLOCKS, RELATED_CLOCKS);
      drc_err_flag_axis = 1;
    end

    if (EN_ADV_FEATURE_AXIS[13] == 1'b1 && (P_PKT_MODE != 1'b1 || P_COMMON_CLOCK != 1'b0)) begin
      $error("[%s %0d-%0d] USE_ADV_FEATURES[13] (%0b) value is outside of legal range. USE_ADV_FEATURES[13] can be set to 1 only for packet mode in asynchronous AXI-Stream FIFO. %m", "XPM_FIFO_AXIS", 20, 8, EN_ADV_FEATURE_AXIS[13]);
      drc_err_flag_axis = 1;
    end
 
    // Infos
    if (P_PKT_MODE == 1'b1 && EN_ADV_FEATURE_AXIS[3] != 1'b1)
      $info("[%s %0d-%0d] Almost full flag option is not enabled (USE_ADV_FEATURES[3] = %0b) but Packet FIFO mode requires almost_full to be enabled. XPM_FIFO_AXIS enables the Almost full flag automatically. You may ignore almost_full port if not required %m", "XPM_FIFO_AXIS", 21, 1, EN_ADV_FEATURE_AXIS[3]);

    if (P_PKT_MODE == 1'b1 && EN_ADV_FEATURE_AXIS[11] != 1'b1)
      $info("[%s %0d-%0d] Almost empty flag option is not enabled (USE_ADV_FEATURES[11] = %0b) but Packet FIFO mode requires almost_empty to be enabled. XPM_FIFO_AXIS enables the Almost empty flag automatically. You may ignore almost_empty port if not required %m", "XPM_FIFO_AXIS", 21, 1, EN_ADV_FEATURE_AXIS[11]);
 
    if (drc_err_flag_axis == 1)
      #1 $finish;
  end : config_drc_axis

  generate 
    if (P_ECC_MODE == 0) begin : axis_necc
      assign axis_din = ({s_axis_tlast, s_axis_tuser, s_axis_tdest, s_axis_tid, s_axis_tkeep, s_axis_tstrb, s_axis_tdata});
    end // axis_necc

   if (P_ECC_MODE == 1) begin : axis_ecc
    assign axis_din = ({{(AXIS_FINAL_DATA_WIDTH - AXIS_DATA_WIDTH){1'b0}},s_axis_tlast, s_axis_tuser, s_axis_tdest, s_axis_tid, s_axis_tkeep, s_axis_tstrb, s_axis_tdata});
   end // axis_ecc

   assign m_axis_tlast = axis_dout[AXIS_DATA_WIDTH-1];
   assign m_axis_tuser = axis_dout[TUSER_OFFSET-1:TDEST_OFFSET];
   assign m_axis_tdest = axis_dout[TDEST_OFFSET-1:TID_OFFSET];
   assign m_axis_tid   = axis_dout[TID_OFFSET-1:TKEEP_OFFSET];
   assign m_axis_tkeep = axis_dout[TKEEP_OFFSET-1:TSTRB_OFFSET];
   assign m_axis_tstrb = axis_dout[TSTRB_OFFSET-1:TDATA_OFFSET];
   assign m_axis_tdata = axis_dout[TDATA_OFFSET-1:0];
 
   // -------------------------------------------------------------------------------------------------------------------
   // Generate the instantiation of the appropriate XPM module
   // -------------------------------------------------------------------------------------------------------------------
   if (EN_ADV_FEATURE_AXIS[15] == 1'b0) begin : gaxis_rst_sync
      xpm_cdc_sync_rst #(
        .DEST_SYNC_FF   (P_COMMON_CLOCK?4:CDC_SYNC_STAGES),
        .INIT           (0),
        .INIT_SYNC_FF   (1),
        .SIM_ASSERT_CHK (0)
      ) xpm_cdc_sync_rst_inst (
        .src_rst  (~s_aresetn),
        .dest_clk (s_aclk),
        .dest_rst (rst_axis)
      );
   end // gaxis_rst_sync
   if (EN_ADV_FEATURE_AXIS[15] == 1'b1) begin : gnaxis_rst_sync
     assign rst_axis = s_aresetn;
   end // gnaxis_rst_sync

      xpm_fifo_base # (
        .COMMON_CLOCK               (P_COMMON_CLOCK        ),
        .RELATED_CLOCKS             (RELATED_CLOCKS        ),
        .FIFO_MEMORY_TYPE           (P_FIFO_MEMORY_TYPE    ),
        .ECC_MODE                   (P_ECC_MODE            ),
        .SIM_ASSERT_CHK             (SIM_ASSERT_CHK      ),
        .CASCADE_HEIGHT             (CASCADE_HEIGHT      ),
        .FIFO_WRITE_DEPTH           (FIFO_DEPTH            ),
        .WRITE_DATA_WIDTH           (AXIS_FINAL_DATA_WIDTH ),
        .WR_DATA_COUNT_WIDTH        (WR_DATA_COUNT_WIDTH   ),
        .PROG_FULL_THRESH           (PROG_FULL_THRESH      ),
        .FULL_RESET_VALUE           (1                     ),
        .USE_ADV_FEATURES           (USE_ADV_FEATURES_INT  ),
        .READ_MODE                  (1                     ),
        .FIFO_READ_LATENCY          (0                     ),
        .READ_DATA_WIDTH            (AXIS_FINAL_DATA_WIDTH ),
        .RD_DATA_COUNT_WIDTH        (RD_DATA_COUNT_WIDTH   ),
        .PROG_EMPTY_THRESH          (PROG_EMPTY_THRESH     ),
        .DOUT_RESET_VALUE           (""                    ),
        .CDC_DEST_SYNC_FF           (CDC_SYNC_STAGES       ),
        .REMOVE_WR_RD_PROT_LOGIC    (0                     ),
        .WAKEUP_TIME                (0                     ),
        .VERSION                    (0                     )
      ) xpm_fifo_base_inst (
        .sleep            (1'b0),
        .rst              (rst_axis),
        .wr_clk           (s_aclk),
        .wr_en            (s_axis_tvalid),
        .din              (axis_din),
        .full             (),
        .full_n           (s_axis_tready),
        .prog_full        (prog_full_axis),
        .wr_data_count    (wr_data_count_axis),
        .overflow         (),
        .wr_rst_busy      (),
        .almost_full      (almost_full_axis),
        .wr_ack           (),
        .rd_clk           (P_COMMON_CLOCK?s_aclk:m_aclk),
        .rd_en            (m_axis_tvalid&m_axis_tready),
        .dout             (axis_dout),
        .empty            (),
        .prog_empty       (prog_empty_axis),
        .rd_data_count    (rd_data_count_axis),
        .underflow        (),
        .rd_rst_busy      (rd_rst_busy_axis),
        .almost_empty     (almost_empty_axis),
        .data_valid       (data_valid_axis),
        .injectsbiterr    (injectsbiterr_axis),
        .injectdbiterr    (injectdbiterr_axis),
        .sbiterr          (sbiterr_axis),
        .dbiterr          (dbiterr_axis)
      );
  reg      axis_pkt_read  = 1'b0;
  reg      axis_wr_eop_d1 = 1'b0;
  wire     axis_wr_eop;
  wire     axis_rd_eop;
  integer  axis_pkt_cnt;

  if (P_PKT_MODE == 0) begin : gaxis_npkt_fifo
    assign m_axis_tvalid = data_valid_axis;
  end // gaxis_npkt_fifo

  if (P_PKT_MODE == 1 && P_COMMON_CLOCK == 1) begin : gaxis_pkt_fifo_cc
    assign axis_wr_eop = s_axis_tvalid & s_axis_tready & s_axis_tlast;
    assign axis_rd_eop = m_axis_tvalid & m_axis_tready & m_axis_tlast & axis_pkt_read;
    assign m_axis_tvalid = data_valid_axis & axis_pkt_read;

    always @ (posedge s_aclk) begin
      if (rst_axis)
        axis_pkt_read    <= 1'b0;
      else if (axis_rd_eop && (axis_pkt_cnt == 1) && ~axis_wr_eop_d1)
        axis_pkt_read    <= 1'b0;
      else if ((axis_pkt_cnt > 0) || (almost_full_axis && data_valid_axis))
        axis_pkt_read    <= 1'b1;
    end

    always @ (posedge s_aclk) begin
      if (rst_axis)
        axis_wr_eop_d1    <= 1'b0;
      else
        axis_wr_eop_d1   <= axis_wr_eop;
    end

    always @ (posedge s_aclk) begin
      if (rst_axis)
        axis_pkt_cnt    <= 0;
      else if (axis_wr_eop_d1 && ~axis_rd_eop)
        axis_pkt_cnt    <= axis_pkt_cnt + 1;
      else if (axis_rd_eop && ~axis_wr_eop_d1)
        axis_pkt_cnt    <= axis_pkt_cnt - 1;
    end
  end // gaxis_pkt_fifo_cc

  if (P_PKT_MODE == 1 && P_COMMON_CLOCK == 0) begin : gaxis_pkt_fifo_ic
    wire [LOG_DEPTH_AXIS-1 : 0] axis_wpkt_cnt_rd_lt8_0;
    wire [LOG_DEPTH_AXIS-1 : 0] axis_wpkt_cnt_rd_lt8_1;
    wire [LOG_DEPTH_AXIS-1 : 0] axis_wpkt_cnt_rd_lt8_2;
    wire [LOG_DEPTH_AXIS-1 : 0] axis_wpkt_cnt_rd;
    reg  [LOG_DEPTH_AXIS-1 : 0] axis_wpkt_cnt = 0;
    reg  [LOG_DEPTH_AXIS-1 : 0] axis_rpkt_cnt = 0;
    wire [LOG_DEPTH_AXIS : 0]   adj_axis_wpkt_cnt_rd_pad;
    wire [LOG_DEPTH_AXIS : 0]   rpkt_inv_pad;
    wire [LOG_DEPTH_AXIS-1 : 0] diff_pkt_cnt;
    reg  [LOG_DEPTH_AXIS : 0]   diff_pkt_cnt_pad = 0;
    reg  adj_axis_wpkt_cnt_rd_pad_0 = 0;
    reg  rpkt_inv_pad_0 = 0;
    wire axis_af_rd ;

    assign axis_wr_eop = s_axis_tvalid & s_axis_tready & s_axis_tlast;
    assign axis_rd_eop = m_axis_tvalid & m_axis_tready & m_axis_tlast & axis_pkt_read;
    assign m_axis_tvalid = data_valid_axis & axis_pkt_read;

    always @ (posedge m_aclk) begin
      if (rd_rst_busy_axis)
        axis_pkt_read    <= 1'b0;
      else if (axis_rd_eop && (diff_pkt_cnt == 1))
        axis_pkt_read    <= 1'b0;
      else if ((diff_pkt_cnt > 0) || (axis_af_rd && data_valid_axis))
        axis_pkt_read    <= 1'b1;
    end

    always @ (posedge s_aclk) begin
      if (rst_axis)
        axis_wpkt_cnt    <= 1'b0;
      else if (axis_wr_eop)
        axis_wpkt_cnt    <= axis_wpkt_cnt + 1;
    end

    xpm_cdc_gray #(
      .DEST_SYNC_FF          (CDC_SYNC_STAGES),
      .INIT_SYNC_FF          (1),
      .REG_OUTPUT            (1),
      .WIDTH                 (LOG_DEPTH_AXIS))
      
      wpkt_cnt_cdc_inst (
        .src_clk             (s_aclk),
        .src_in_bin          (axis_wpkt_cnt),
        .dest_clk            (m_aclk),
        .dest_out_bin        (axis_wpkt_cnt_rd_lt8_0));

    if (PKT_SIZE_LT8 == 1) begin : pkt_lt8
      xpm_fifo_reg_vec #(LOG_DEPTH_AXIS)
        wpkt_cnt_rd_dly_inst1 (rd_rst_busy_axis, m_aclk, axis_wpkt_cnt_rd_lt8_0, axis_wpkt_cnt_rd_lt8_1);
      xpm_fifo_reg_vec #(LOG_DEPTH_AXIS)
        wpkt_cnt_rd_dly_inst2 (rd_rst_busy_axis, m_aclk, axis_wpkt_cnt_rd_lt8_1, axis_wpkt_cnt_rd_lt8_2);
      xpm_fifo_reg_vec #(LOG_DEPTH_AXIS)
        wpkt_cnt_rd_dly_inst3 (rd_rst_busy_axis, m_aclk, axis_wpkt_cnt_rd_lt8_2, axis_wpkt_cnt_rd);
    end else begin : pkt_nlt8
      assign axis_wpkt_cnt_rd = axis_wpkt_cnt_rd_lt8_0;
    end

    xpm_cdc_single #(
      .DEST_SYNC_FF          (CDC_SYNC_STAGES),
      .SRC_INPUT_REG         (0),
      .INIT_SYNC_FF          (1))
      
      af_axis_cdc_inst (
        .src_clk             (s_aclk),
        .src_in              (almost_full_axis),
        .dest_clk            (m_aclk),
        .dest_out            (axis_af_rd));

    always @ (posedge m_aclk) begin
      if (rd_rst_busy_axis)
        axis_rpkt_cnt    <= 1'b0;
      else if (axis_rd_eop)
        axis_rpkt_cnt    <= axis_rpkt_cnt + 1;
    end

    // Take the difference of write and read packet count using 1's complement
    assign adj_axis_wpkt_cnt_rd_pad[LOG_DEPTH_AXIS : 1] = axis_wpkt_cnt_rd;
    assign rpkt_inv_pad[LOG_DEPTH_AXIS : 1]             = ~axis_rpkt_cnt;
    assign adj_axis_wpkt_cnt_rd_pad[0]                  = adj_axis_wpkt_cnt_rd_pad_0;
    assign rpkt_inv_pad[0]                              = rpkt_inv_pad_0;


    always @ ( axis_rd_eop ) begin
      if (!axis_rd_eop) begin
        adj_axis_wpkt_cnt_rd_pad_0    <= 1'b1;
        rpkt_inv_pad_0                <= 1'b1;
      end else begin 
        adj_axis_wpkt_cnt_rd_pad_0    <= 1'b0;
        rpkt_inv_pad_0                <= 1'b0;
      end	
    end
  
    always @ (posedge m_aclk) begin
      if (rd_rst_busy_axis)
        diff_pkt_cnt_pad    <= 1'b0;
      else 
        diff_pkt_cnt_pad    <= adj_axis_wpkt_cnt_rd_pad + rpkt_inv_pad ;
    end

    assign  diff_pkt_cnt = diff_pkt_cnt_pad [LOG_DEPTH_AXIS : 1] ;

  end // gaxis_pkt_fifo_ic
  endgenerate

endmodule : xpm_fifo_axis 
