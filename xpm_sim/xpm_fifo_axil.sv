(* XPM_MODULE = "TRUE",  KEEP_HIERARCHY = "SOFT" *)
module xpm_fifo_axil
  #(
    //-----------------------------------------------------------------------
    // Generic Declarations
    //-----------------------------------------------------------------------
  parameter integer  AXI_ADDR_WIDTH          = 32,
  parameter integer  AXI_DATA_WIDTH          = 32,
  parameter          CLOCKING_MODE             = "common",
  parameter integer  SIM_ASSERT_CHK            = 0,
  parameter integer  CASCADE_HEIGHT            = 0,
  parameter integer  CDC_SYNC_STAGES           = 2,
  parameter integer  EN_RESET_SYNCHRONIZER     = 0,
  parameter          FIFO_MEMORY_TYPE_WACH     = "lutram",
  parameter          FIFO_MEMORY_TYPE_WDCH     = "bram",
  parameter          FIFO_MEMORY_TYPE_WRCH     = "lutram",
  parameter          FIFO_MEMORY_TYPE_RACH     = "lutram",
  parameter          FIFO_MEMORY_TYPE_RDCH     = "bram",
  parameter integer  FIFO_DEPTH_WACH           = 16,
  parameter integer  FIFO_DEPTH_WDCH           = 16,
  parameter integer  FIFO_DEPTH_WRCH           = 2048,
  parameter integer  FIFO_DEPTH_RACH           = 16,
  parameter integer  FIFO_DEPTH_RDCH           = 2048,
  parameter          ECC_MODE_WDCH             = "no_ecc",
  parameter          ECC_MODE_RDCH             = "no_ecc",
  parameter          USE_ADV_FEATURES_WDCH     = "1000",
  parameter          USE_ADV_FEATURES_RDCH     = "1000",
  parameter integer  WR_DATA_COUNT_WIDTH_WDCH  = 10,
  parameter integer  WR_DATA_COUNT_WIDTH_RDCH  = 10,
  parameter integer  RD_DATA_COUNT_WIDTH_WDCH  = 10,
  parameter integer  RD_DATA_COUNT_WIDTH_RDCH  = 10,
  parameter integer  PROG_FULL_THRESH_WDCH     = 10,
  parameter integer  PROG_FULL_THRESH_RDCH     = 10,
  parameter integer  PROG_EMPTY_THRESH_WDCH    = 10,
  parameter integer  PROG_EMPTY_THRESH_RDCH    = 10


    )

   (
    // AXI Global Signal
    input wire                               m_aclk,
    input wire                               s_aclk,
    input wire                               s_aresetn,

    // AXI Full/Lite Slave Write Channel (write side)
    input wire [AXI_ADDR_WIDTH-1:0]        s_axi_awaddr,
    input wire [3-1:0]                       s_axi_awprot,
    input wire                               s_axi_awvalid,
    output wire                              s_axi_awready,
    input wire [AXI_DATA_WIDTH-1:0]        s_axi_wdata,
    input wire [AXI_DATA_WIDTH/8-1:0]      s_axi_wstrb,
    input wire                               s_axi_wvalid,
    output wire                              s_axi_wready,
    output wire  [2-1:0]                     s_axi_bresp,
    output wire                              s_axi_bvalid,
    input wire                               s_axi_bready,

    // AXI Full/Lite Master Write Channel (read side)
    output wire [AXI_ADDR_WIDTH-1:0]       m_axi_awaddr,
    output wire [3-1:0]                      m_axi_awprot,
    output wire                              m_axi_awvalid,
    input  wire                              m_axi_awready,
    output wire [AXI_DATA_WIDTH-1:0]       m_axi_wdata,
    output wire [AXI_DATA_WIDTH/8-1:0]     m_axi_wstrb,
    output wire                              m_axi_wvalid,
    input  wire                              m_axi_wready,
    input wire [2-1:0]                       m_axi_bresp,
    input wire                               m_axi_bvalid,
    output wire                              m_axi_bready,

    // AXI Full/Lite Slave Read Channel (write side)
    input wire [AXI_ADDR_WIDTH-1:0]        s_axi_araddr, 
    input wire [3-1:0]                       s_axi_arprot,
    input wire                               s_axi_arvalid,
    output wire                              s_axi_arready,
    output wire  [AXI_DATA_WIDTH-1:0]      s_axi_rdata, 
    output wire  [2-1:0]                     s_axi_rresp,
    output wire                              s_axi_rvalid,
    input wire                               s_axi_rready,

    // AXI Full/Lite Master Read Channel (read side)
    output wire [AXI_ADDR_WIDTH-1:0]       m_axi_araddr,  
    output wire [3-1:0]                      m_axi_arprot,
    output wire                              m_axi_arvalid,
    input  wire                              m_axi_arready,
    input wire [AXI_DATA_WIDTH-1:0]        m_axi_rdata,  
    input wire [2-1:0]                       m_axi_rresp,
    input wire                               m_axi_rvalid,
    output wire                              m_axi_rready,

    // AXI4-Full Sideband Signals
    output wire                           prog_full_wdch,
    output wire                           prog_empty_wdch,
    output wire [WR_DATA_COUNT_WIDTH_WDCH-1:0] wr_data_count_wdch,
    output wire [RD_DATA_COUNT_WIDTH_WDCH-1:0] rd_data_count_wdch,
    output wire                           prog_full_rdch,
    output wire                           prog_empty_rdch,
    output wire [WR_DATA_COUNT_WIDTH_RDCH-1:0] wr_data_count_rdch,
    output wire [RD_DATA_COUNT_WIDTH_RDCH-1:0] rd_data_count_rdch,
  
    // ECC Related ports
    input  wire                           injectsbiterr_wdch,
    input  wire                           injectdbiterr_wdch,
    output wire                           sbiterr_wdch,
    output wire                           dbiterr_wdch,
    input  wire                           injectsbiterr_rdch,
    input  wire                           injectdbiterr_rdch,
    output wire                           sbiterr_rdch,
    output wire                           dbiterr_rdch

    );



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

//WDCH advanced features parameter conversion
  localparam [15:0] EN_ADV_FEATURE_WDCH       = hstr2bin(USE_ADV_FEATURES_WDCH);
  localparam        EN_DATA_VALID_INT         = 1'b1;
  localparam [15:0] EN_ADV_FEATURE_WDCH_INT   = {EN_ADV_FEATURE_WDCH[15:13], EN_DATA_VALID_INT, EN_ADV_FEATURE_WDCH[11:0]};
  localparam        USE_ADV_FEATURES_WDCH_INT = bin2hstr(EN_ADV_FEATURE_WDCH_INT);


//RDCH advanced features parameter conversion
  localparam [15:0] EN_ADV_FEATURE_RDCH       = hstr2bin(USE_ADV_FEATURES_RDCH);
  localparam [15:0] EN_ADV_FEATURE_RDCH_INT   = {EN_ADV_FEATURE_RDCH[15:13], EN_DATA_VALID_INT, EN_ADV_FEATURE_RDCH[11:0]};
  localparam        USE_ADV_FEATURES_RDCH_INT = bin2hstr(EN_ADV_FEATURE_RDCH_INT);


    localparam C_WACH_TYPE                    = 0; // 0 = FIFO, 1 = Register Slice, 2 = Pass Through Logic
    localparam C_WDCH_TYPE                    = 0; // 0 = FIFO, 1 = Register Slice, 2 = Pass Through Logie
    localparam C_WRCH_TYPE                    = 0; // 0 = FIFO, 1 = Register Slice, 2 = Pass Through Logie
    localparam C_RACH_TYPE                    = 0; // 0 = FIFO, 1 = Register Slice, 2 = Pass Through Logie
    localparam C_RDCH_TYPE                    = 0; // 0 = FIFO, 1 = Register Slice, 2 = Pass Through Logie

    // Input Data Width
    // Accumulation of all AXI input signal's width
    localparam C_DIN_WIDTH_WACH               = AXI_ADDR_WIDTH+3;
    localparam C_DIN_WIDTH_WDCH               = AXI_DATA_WIDTH/8+AXI_DATA_WIDTH;
    localparam C_DIN_WIDTH_WRCH               = 2;
    localparam C_DIN_WIDTH_RACH               = AXI_ADDR_WIDTH+3;
    localparam C_DIN_WIDTH_RDCH               = AXI_DATA_WIDTH+2;


  // Define local parameters for mapping with base file
  localparam integer P_COMMON_CLOCK          = ( (CLOCKING_MODE == "common_clock"      || CLOCKING_MODE == "COMMON_CLOCK"      || CLOCKING_MODE == "COMMON" || CLOCKING_MODE == "common") ? 1 :
                                               ( (CLOCKING_MODE == "independent_clock" || CLOCKING_MODE == "INDEPENDENT_CLOCK" || CLOCKING_MODE == "INDEPENDENT" || CLOCKING_MODE == "independent") ? 0 : 2));

  localparam integer P_ECC_MODE_WDCH         = ( (ECC_MODE_WDCH == "no_ecc" || ECC_MODE_WDCH == "NO_ECC" ) ? 0 : 1);
  localparam integer P_ECC_MODE_RDCH         = ( (ECC_MODE_RDCH == "no_ecc" || ECC_MODE_RDCH == "NO_ECC" ) ? 0 : 1);
  localparam integer P_FIFO_MEMORY_TYPE_WACH = ( (FIFO_MEMORY_TYPE_WACH == "lutram"   || FIFO_MEMORY_TYPE_WACH == "LUTRAM"   || FIFO_MEMORY_TYPE_WACH == "distributed"   || FIFO_MEMORY_TYPE_WACH == "DISTRIBUTED") ? 1 :
                                               ( (FIFO_MEMORY_TYPE_WACH == "blockram" || FIFO_MEMORY_TYPE_WACH == "BLOCKRAM" || FIFO_MEMORY_TYPE_WACH == "bram" || FIFO_MEMORY_TYPE_WACH == "BRAM") ? 2 :
                                               ( (FIFO_MEMORY_TYPE_WACH == "ultraram" || FIFO_MEMORY_TYPE_WACH == "ULTRARAM" || FIFO_MEMORY_TYPE_WACH == "uram" || FIFO_MEMORY_TYPE_WACH == "URAM") ? 3 :
                                               ( (FIFO_MEMORY_TYPE_WACH == "builtin"  || FIFO_MEMORY_TYPE_WACH == "BUILTIN") ? 4 : 0))));
  localparam integer P_FIFO_MEMORY_TYPE_WDCH = ( (FIFO_MEMORY_TYPE_WDCH == "lutram"   || FIFO_MEMORY_TYPE_WDCH == "LUTRAM"   || FIFO_MEMORY_TYPE_WDCH == "distributed"   || FIFO_MEMORY_TYPE_WDCH == "DISTRIBUTED") ? 1 :
                                               ( (FIFO_MEMORY_TYPE_WDCH == "blockram" || FIFO_MEMORY_TYPE_WDCH == "BLOCKRAM" || FIFO_MEMORY_TYPE_WDCH == "bram" || FIFO_MEMORY_TYPE_WDCH == "BRAM") ? 2 :
                                               ( (FIFO_MEMORY_TYPE_WDCH == "ultraram" || FIFO_MEMORY_TYPE_WDCH == "ULTRARAM" || FIFO_MEMORY_TYPE_WDCH == "uram" || FIFO_MEMORY_TYPE_WDCH == "URAM") ? 3 :
                                               ( (FIFO_MEMORY_TYPE_WDCH == "builtin"  || FIFO_MEMORY_TYPE_WDCH == "BUILTIN") ? 4 : 0))));
  localparam integer P_FIFO_MEMORY_TYPE_WRCH = ( (FIFO_MEMORY_TYPE_WRCH == "lutram"   || FIFO_MEMORY_TYPE_WRCH == "LUTRAM"   || FIFO_MEMORY_TYPE_WRCH == "distributed"   || FIFO_MEMORY_TYPE_WRCH == "DISTRIBUTED") ? 1 :
                                               ( (FIFO_MEMORY_TYPE_WRCH == "blockram" || FIFO_MEMORY_TYPE_WRCH == "BLOCKRAM" || FIFO_MEMORY_TYPE_WRCH == "bram" || FIFO_MEMORY_TYPE_WRCH == "BRAM") ? 2 :
                                               ( (FIFO_MEMORY_TYPE_WRCH == "ultraram" || FIFO_MEMORY_TYPE_WRCH == "ULTRARAM" || FIFO_MEMORY_TYPE_WRCH == "uram" || FIFO_MEMORY_TYPE_WRCH == "URAM") ? 3 :
                                               ( (FIFO_MEMORY_TYPE_WRCH == "builtin"  || FIFO_MEMORY_TYPE_WRCH == "BUILTIN") ? 4 : 0))));
  localparam integer P_FIFO_MEMORY_TYPE_RACH = ( (FIFO_MEMORY_TYPE_RACH == "lutram"   || FIFO_MEMORY_TYPE_RACH == "LUTRAM"   || FIFO_MEMORY_TYPE_RACH == "distributed"   || FIFO_MEMORY_TYPE_RACH == "DISTRIBUTED") ? 1 :
                                               ( (FIFO_MEMORY_TYPE_RACH == "blockram" || FIFO_MEMORY_TYPE_RACH == "BLOCKRAM" || FIFO_MEMORY_TYPE_RACH == "bram" || FIFO_MEMORY_TYPE_RACH == "BRAM") ? 2 :
                                               ( (FIFO_MEMORY_TYPE_RACH == "ultraram" || FIFO_MEMORY_TYPE_RACH == "ULTRARAM" || FIFO_MEMORY_TYPE_RACH == "uram" || FIFO_MEMORY_TYPE_RACH == "URAM") ? 3 :
                                               ( (FIFO_MEMORY_TYPE_RACH == "builtin"  || FIFO_MEMORY_TYPE_RACH == "BUILTIN") ? 4 : 0))));
  localparam integer P_FIFO_MEMORY_TYPE_RDCH = ( (FIFO_MEMORY_TYPE_RDCH == "lutram"   || FIFO_MEMORY_TYPE_RDCH == "LUTRAM"   || FIFO_MEMORY_TYPE_RDCH == "distributed"   || FIFO_MEMORY_TYPE_RDCH == "DISTRIBUTED") ? 1 :
                                               ( (FIFO_MEMORY_TYPE_RDCH == "blockram" || FIFO_MEMORY_TYPE_RDCH == "BLOCKRAM" || FIFO_MEMORY_TYPE_RDCH == "bram" || FIFO_MEMORY_TYPE_RDCH == "BRAM") ? 2 :
                                               ( (FIFO_MEMORY_TYPE_RDCH == "ultraram" || FIFO_MEMORY_TYPE_RDCH == "ULTRARAM" || FIFO_MEMORY_TYPE_RDCH == "uram" || FIFO_MEMORY_TYPE_RDCH == "URAM") ? 3 :
                                               ( (FIFO_MEMORY_TYPE_RDCH == "builtin"  || FIFO_MEMORY_TYPE_RDCH == "BUILTIN") ? 4 : 0))));

    localparam C_DIN_WIDTH_WDCH_ECC           = (P_ECC_MODE_WDCH == 0) ? C_DIN_WIDTH_WDCH : ((C_DIN_WIDTH_WDCH%64 == 0) ? C_DIN_WIDTH_WDCH : (64*(C_DIN_WIDTH_WDCH/64+1)));
    localparam C_DIN_WIDTH_RDCH_ECC           = (P_ECC_MODE_RDCH == 0) ? C_DIN_WIDTH_RDCH : ((C_DIN_WIDTH_RDCH%64 == 0) ? C_DIN_WIDTH_RDCH : (64*(C_DIN_WIDTH_RDCH/64+1)));



    wire                              wr_rst_busy_wach;
    wire                              wr_rst_busy_wdch;
    wire                              wr_rst_busy_wrch;
    wire                              wr_rst_busy_rach;
    wire                              wr_rst_busy_rdch;



  localparam C_AXI_PROT_WIDTH   = 3;
  localparam C_AXI_BRESP_WIDTH  = 2;
  localparam C_AXI_RRESP_WIDTH  = 2;


  wire     inverted_reset = ~s_aresetn;
  wire     rst_axil_sclk;
  wire     rst_axil_mclk;
  wire     m_aclk_int;
  assign   m_aclk_int = P_COMMON_CLOCK ? s_aclk : m_aclk;

  generate 
  if (EN_RESET_SYNCHRONIZER == 1) begin : gen_sync_reset
//Reset Synchronizer
      xpm_cdc_sync_rst #(
        .DEST_SYNC_FF   (P_COMMON_CLOCK ? 4 : CDC_SYNC_STAGES),
        .INIT           (0),
        .INIT_SYNC_FF   (1),
        .SIM_ASSERT_CHK (0)
      ) xpm_cdc_sync_rst_sclk_inst (
        .src_rst  (~s_aresetn),
        .dest_clk (s_aclk),
        .dest_rst (rst_axil_sclk)
      );
      xpm_cdc_sync_rst #(
        .DEST_SYNC_FF   (P_COMMON_CLOCK ? 4 : CDC_SYNC_STAGES),
        .INIT           (0),
        .INIT_SYNC_FF   (1),
        .SIM_ASSERT_CHK (0)
      ) xpm_cdc_sync_rst_mclk_inst (
        .src_rst  (~s_aresetn),
        .dest_clk (m_aclk_int),
        .dest_rst (rst_axil_mclk)
      );
  end // gen_sync_reset
  if (EN_RESET_SYNCHRONIZER == 0) begin : gen_async_reset
  assign rst_axil_sclk = inverted_reset;
  assign rst_axil_mclk = inverted_reset;
  
  end // gen_async_reset
  endgenerate 

  //###########################################################################
  //  AXI FULL Write Channel (axi_write_channel)
  //###########################################################################



  localparam IS_AXI_LITE_WACH  = ((C_WACH_TYPE == 0)) ? 1 : 0;
  localparam IS_AXI_LITE_WDCH  = ((C_WDCH_TYPE == 0)) ? 1 : 0;
  localparam IS_AXI_LITE_WRCH  = ((C_WRCH_TYPE == 0)) ? 1 : 0;
  localparam IS_AXI_LITE_RACH  = ((C_RACH_TYPE == 0)) ? 1 : 0;
  localparam IS_AXI_LITE_RDCH  = ((C_RDCH_TYPE == 0)) ? 1 : 0;

  localparam IS_WR_ADDR_CH     = ((IS_AXI_LITE_WACH == 1)) ? 1 : 0;
  localparam IS_WR_DATA_CH     = ((IS_AXI_LITE_WDCH == 1)) ? 1 : 0;
  localparam IS_WR_RESP_CH     = ((IS_AXI_LITE_WRCH == 1)) ? 1 : 0;
  localparam IS_RD_ADDR_CH     = ((IS_AXI_LITE_RACH == 1)) ? 1 : 0;
  localparam IS_RD_DATA_CH     = ((IS_AXI_LITE_RDCH == 1)) ? 1 : 0;

  localparam AWADDR_OFFSET     = C_DIN_WIDTH_WACH - AXI_ADDR_WIDTH;
  localparam AWPROT_OFFSET     = AWADDR_OFFSET - C_AXI_PROT_WIDTH;

  localparam WDATA_OFFSET      = C_DIN_WIDTH_WDCH - AXI_DATA_WIDTH;
  localparam WSTRB_OFFSET      = WDATA_OFFSET - AXI_DATA_WIDTH/8;

  localparam BRESP_OFFSET      = C_DIN_WIDTH_WRCH - C_AXI_BRESP_WIDTH;


  wire  [C_DIN_WIDTH_WACH-1:0]  wach_din          ;
  wire  [C_DIN_WIDTH_WACH-1:0]  wach_dout         ;
  wire  [C_DIN_WIDTH_WACH-1:0]  wach_dout_pkt     ;
  wire                          wach_full         ;
  wire                          wach_almost_full  ;
  wire                          wach_prog_full    ;
  wire                          wach_empty        ;
  wire                          wach_almost_empty ;
  wire                          wach_prog_empty   ;
  wire  [C_DIN_WIDTH_WDCH_ECC-1:0]  wdch_din          ;
  wire  [C_DIN_WIDTH_WDCH_ECC-1:0]  wdch_dout         ;
  wire                          wdch_full         ;
  wire                          wdch_almost_full  ;
  wire                          wdch_prog_full    ;
  wire                          wdch_empty        ;
  wire                          wdch_almost_empty ;
  wire                          wdch_prog_empty   ;
  wire  [C_DIN_WIDTH_WRCH-1:0]  wrch_din          ;
  wire  [C_DIN_WIDTH_WRCH-1:0]  wrch_dout         ;
  wire                          wrch_full         ;
  wire                          wrch_almost_full  ;
  wire                          wrch_prog_full    ;
  wire                          wrch_empty        ;
  wire                          wrch_almost_empty ;
  wire                          wrch_prog_empty   ;
  wire                          axi_aw_underflow_i;
  wire                          axi_w_underflow_i ;
  wire                          axi_b_underflow_i ;
  wire                          axi_aw_overflow_i ;
  wire                          axi_w_overflow_i  ;
  wire                          axi_b_overflow_i  ;
  wire                          wach_s_axi_awready;
  wire                          wach_m_axi_awvalid;
  wire                          wach_rd_en        ;
  wire                          wdch_s_axi_wready ;
  wire                          wdch_m_axi_wvalid ;
  wire                          wdch_wr_en        ;
  wire                          wdch_rd_en        ;
  wire                          wrch_s_axi_bvalid ;
  wire                          wrch_m_axi_bready ;
  wire                          txn_count_up      ;
  wire                          txn_count_down    ;
  wire                          awvalid_en        ;
  wire                          awvalid_pkt       ;
  wire                          awready_pkt       ;
  integer                       wr_pkt_count      ;
  wire                          wach_re           ;
  wire                          wdch_we           ;
  wire                          wdch_re           ;

  generate if (IS_WR_ADDR_CH == 1) begin : axi_write_address_channel
    // Write protection when almost full or prog_full is high

    // Read protection when almost empty or prog_empty is high
    assign wach_re    = m_axi_awready;
    assign wach_rd_en = wach_re;


xpm_fifo_base # (
        .COMMON_CLOCK               (P_COMMON_CLOCK      ),
        .RELATED_CLOCKS             (0                   ),
        .FIFO_MEMORY_TYPE           (P_FIFO_MEMORY_TYPE_WACH),
        .ECC_MODE                   (0),
        .SIM_ASSERT_CHK             (SIM_ASSERT_CHK      ),
        .CASCADE_HEIGHT             (CASCADE_HEIGHT      ),
        .FIFO_WRITE_DEPTH           (FIFO_DEPTH_WACH     ),
        .WRITE_DATA_WIDTH           (C_DIN_WIDTH_WACH    ),
        .FULL_RESET_VALUE           (1                   ),
        .USE_ADV_FEATURES           ("0101"),
        .READ_MODE                  (1                   ),
        .FIFO_READ_LATENCY          (0                   ),
        .READ_DATA_WIDTH            (C_DIN_WIDTH_WACH    ),
        .DOUT_RESET_VALUE           (""                  ),
        .CDC_DEST_SYNC_FF           (CDC_SYNC_STAGES     ),
        .REMOVE_WR_RD_PROT_LOGIC    (0                   ),
        .WAKEUP_TIME                (0                   ),
        .VERSION                    (0                   )
      ) xpm_fifo_base_wach_dut (
        .sleep            (1'b0),
        .rst              (rst_axil_sclk),
        .wr_clk           (s_aclk),
        .wr_en            (s_axi_awvalid),
        .din              (wach_din),
        .full             (wach_full),
        .full_n           (),
        .prog_full        (),
        .wr_data_count    (),
        .overflow         (axi_aw_overflow_i),
        .wr_rst_busy      (wr_rst_busy_wach),
        .almost_full      (),
        .wr_ack           (),
        .rd_clk           (m_aclk_int),
        .rd_en            (wach_rd_en),
        .dout             (wach_dout_pkt),
        .empty            (wach_empty),
        .prog_empty       (),
        .rd_data_count    (),
        .underflow        (axi_aw_underflow_i),
        .rd_rst_busy      (),
        .almost_empty     (),
        .data_valid       (),
        .injectsbiterr    (1'b0),
        .injectdbiterr    (1'b0),
        .sbiterr          (),
        .dbiterr          ()
      );

    assign wach_s_axi_awready    = (FIFO_MEMORY_TYPE_WACH == "lutram") ? ~(wach_full | wr_rst_busy_wach) : ~wach_full;
    assign wach_m_axi_awvalid   = ~wach_empty;
    assign s_axi_awready        = wach_s_axi_awready;


  end endgenerate // axi_write_address_channel

    assign awvalid_en    = 1;    
    assign wach_dout     = wach_dout_pkt;
    assign m_axi_awvalid = wach_m_axi_awvalid;

  generate if (IS_WR_DATA_CH == 1) begin : axi_write_data_channel
    // Write protection when almost full or prog_full is high
    assign wdch_we    = wdch_s_axi_wready & s_axi_wvalid ;

    // Read protection when almost empty or prog_empty is high
    assign wdch_re    = wdch_m_axi_wvalid & m_axi_wready ;
    assign wdch_wr_en = wdch_we;
    assign wdch_rd_en = wdch_re;

xpm_fifo_base # (
        .COMMON_CLOCK               (P_COMMON_CLOCK ),
        .RELATED_CLOCKS             (0      ),
        .FIFO_MEMORY_TYPE           (P_FIFO_MEMORY_TYPE_WDCH),
        .ECC_MODE                   (P_ECC_MODE_WDCH),
        .SIM_ASSERT_CHK             (SIM_ASSERT_CHK      ),
        .CASCADE_HEIGHT             (CASCADE_HEIGHT      ),
        .FIFO_WRITE_DEPTH           (FIFO_DEPTH_WDCH),
        .WRITE_DATA_WIDTH           (C_DIN_WIDTH_WDCH_ECC),
        .WR_DATA_COUNT_WIDTH        (WR_DATA_COUNT_WIDTH_WDCH),
        .PROG_FULL_THRESH           (PROG_FULL_THRESH_WDCH),
        .FULL_RESET_VALUE           (1                   ),
        .USE_ADV_FEATURES           (USE_ADV_FEATURES_WDCH_INT),
        .READ_MODE                  (1                   ),
        .FIFO_READ_LATENCY          (0                   ),
        .READ_DATA_WIDTH            (C_DIN_WIDTH_WDCH_ECC),
        .RD_DATA_COUNT_WIDTH        (RD_DATA_COUNT_WIDTH_WDCH),
        .PROG_EMPTY_THRESH          (PROG_EMPTY_THRESH_WDCH),
        .DOUT_RESET_VALUE           (""                  ),
        .CDC_DEST_SYNC_FF           (CDC_SYNC_STAGES     ),
        .REMOVE_WR_RD_PROT_LOGIC    (0                   ),
        .WAKEUP_TIME                (0                   ),
        .VERSION                    (0                   )
      ) xpm_fifo_base_wdch_dut (
        .sleep            (1'b0),
        .rst              (rst_axil_sclk),
        .wr_clk           (s_aclk),
        .wr_en            (wdch_wr_en),
        .din              (wdch_din),
        .full             (wdch_full),
        .full_n           (),
        .prog_full        (prog_full_wdch),
        .wr_data_count    (wr_data_count_wdch),
        .overflow         (axi_w_overflow_i),
        .wr_rst_busy      (wr_rst_busy_wdch),
        .almost_full      (),
        .wr_ack           (),
        .rd_clk           (m_aclk_int),
        .rd_en            (wdch_rd_en),
        .dout             (wdch_dout),
        .empty            (wdch_empty),
        .prog_empty       (prog_empty_wdch),
        .rd_data_count    (rd_data_count_wdch),
        .underflow        (axi_w_underflow_i),
        .rd_rst_busy      (),
        .almost_empty     (),
        .data_valid       (),
        .injectsbiterr    (injectsbiterr_wdch),
        .injectdbiterr    (injectdbiterr_wdch),
        .sbiterr          (sbiterr_wdch),
        .dbiterr          (dbiterr_wdch)
      );


    assign wdch_s_axi_wready     = (FIFO_MEMORY_TYPE_WDCH == "lutram") ? ~(wdch_full | wr_rst_busy_wdch) : ~wdch_full;
    assign wdch_m_axi_wvalid = ~wdch_empty;
    assign s_axi_wready      = wdch_s_axi_wready;
    assign m_axi_wvalid      = wdch_m_axi_wvalid;

  end endgenerate // axi_write_data_channel


  generate if (IS_WR_RESP_CH == 1) begin : axi_write_resp_channel

xpm_fifo_base # (
        .COMMON_CLOCK               (P_COMMON_CLOCK      ),
        .RELATED_CLOCKS             (0                   ),
        .FIFO_MEMORY_TYPE           (P_FIFO_MEMORY_TYPE_WRCH),
        .ECC_MODE                   (0),
        .SIM_ASSERT_CHK             (SIM_ASSERT_CHK      ),
        .CASCADE_HEIGHT             (CASCADE_HEIGHT      ),
        .FIFO_WRITE_DEPTH           (FIFO_DEPTH_WRCH     ),
        .WRITE_DATA_WIDTH           (C_DIN_WIDTH_WRCH),
        .FULL_RESET_VALUE           (1                   ),
        .USE_ADV_FEATURES           ("0101"),
        .READ_MODE                  (1                   ),
        .FIFO_READ_LATENCY          (0                   ),
        .READ_DATA_WIDTH            (C_DIN_WIDTH_WRCH),
        .DOUT_RESET_VALUE           (""                  ),
        .CDC_DEST_SYNC_FF           (CDC_SYNC_STAGES     ),
        .REMOVE_WR_RD_PROT_LOGIC    (0                   ),
        .WAKEUP_TIME                (0                   ),
        .VERSION                    (0                   )
      ) xpm_fifo_base_wrch_dut (
        .sleep            (1'b0),
        .rst              (rst_axil_mclk),
        .wr_clk           (m_aclk_int),
        .wr_en            (m_axi_bvalid),
        .din              (wrch_din),
        .full             (wrch_full),
        .full_n           (),
        .prog_full        (),
        .wr_data_count    (),
        .overflow         (axi_b_overflow_i),
        .wr_rst_busy      (wr_rst_busy_wrch),
        .almost_full      (),
        .wr_ack           (),
        .rd_clk           (s_aclk),
        .rd_en            (s_axi_bready),
        .dout             (wrch_dout),
        .empty            (wrch_empty),
        .prog_empty       (),
        .rd_data_count    (),
        .underflow        (axi_b_underflow_i),
        .rd_rst_busy      (),
        .almost_empty     (),
        .data_valid       (),
        .injectsbiterr    (1'b0),
        .injectdbiterr    (1'b0),
        .sbiterr          (),
        .dbiterr          ()
      );

    assign wrch_s_axi_bvalid = ~wrch_empty;
    assign wrch_m_axi_bready     = (FIFO_MEMORY_TYPE_WRCH == "lutram") ? ~(wrch_full | wr_rst_busy_wrch) : ~wrch_full;
    assign s_axi_bvalid      = wrch_s_axi_bvalid;
    assign m_axi_bready      = wrch_m_axi_bready;

  end endgenerate // axi_write_resp_channel



  generate if (IS_AXI_LITE_WACH == 1 || (C_WACH_TYPE == 1)) begin : axi_wach_output1
    assign wach_din        = {s_axi_awaddr, s_axi_awprot};
    assign m_axi_awaddr    = wach_dout[C_DIN_WIDTH_WACH-1:AWADDR_OFFSET];    
    assign m_axi_awprot    = wach_dout[AWADDR_OFFSET-1:AWPROT_OFFSET];    
  end endgenerate // axi_wach_output1

  generate if (IS_AXI_LITE_WDCH == 1 || (C_WDCH_TYPE == 1)) begin : axi_wdch_output1
    assign wdch_din        = {s_axi_wdata, s_axi_wstrb};
    assign m_axi_wdata     = wdch_dout[C_DIN_WIDTH_WDCH-1:WDATA_OFFSET];
    assign m_axi_wstrb     = wdch_dout[WDATA_OFFSET-1:WSTRB_OFFSET];
  end endgenerate // axi_wdch_output1

  generate if (IS_AXI_LITE_WRCH == 1 || (C_WRCH_TYPE == 1)) begin : axi_wrch_output1
    assign wrch_din        = m_axi_bresp;
    assign s_axi_bresp     = wrch_dout[C_DIN_WIDTH_WRCH-1:BRESP_OFFSET]; 
  end endgenerate // axi_wrch_output1


  //end of  axi_write_channel

  //###########################################################################
  //  AXI FULL Read Channel (axi_read_channel)
  //###########################################################################
  wire [C_DIN_WIDTH_RACH-1:0]        rach_din            ;
  wire [C_DIN_WIDTH_RACH-1:0]        rach_dout           ;
  wire [C_DIN_WIDTH_RACH-1:0]        rach_dout_pkt       ;
  wire                               rach_full           ;
  wire                               rach_almost_full    ;
  wire                               rach_prog_full      ;
  wire                               rach_empty          ;
  wire                               rach_almost_empty   ;
  wire                               rach_prog_empty     ;
  wire [C_DIN_WIDTH_RDCH_ECC-1:0]        rdch_din            ;
  wire [C_DIN_WIDTH_RDCH_ECC-1:0]        rdch_dout           ;
  wire                               rdch_full           ;
  wire                               rdch_almost_full    ;
  wire                               rdch_prog_full      ;
  wire                               rdch_empty          ;
  wire                               rdch_almost_empty   ;
  wire                               rdch_prog_empty     ;
  wire                               axi_ar_underflow_i  ;
  wire                               axi_r_underflow_i   ;
  wire                               axi_ar_overflow_i   ;
  wire                               axi_r_overflow_i    ;
  wire                               rach_s_axi_arready  ;
  wire                               rach_m_axi_arvalid  ;
  wire                               rach_rd_en          ;
  wire                               rdch_m_axi_rready   ;
  wire                               rdch_s_axi_rvalid   ;
  wire                               rdch_wr_en          ;
  wire                               rdch_rd_en          ;
  wire                               arvalid_pkt         ;
  wire                               arready_pkt         ;
  wire                               arvalid_en          ;
  wire                               rdch_rd_ok          ;
  wire                               accept_next_pkt     ;
  integer                            rdch_free_space     ;
  integer                            rdch_commited_space ;
  wire                               rach_re             ;
  wire                               rdch_we             ;
  wire                               rdch_re             ;

  localparam ARADDR_OFFSET     = C_DIN_WIDTH_RACH - AXI_ADDR_WIDTH;
  localparam ARPROT_OFFSET     = ARADDR_OFFSET - C_AXI_PROT_WIDTH;

  localparam RDATA_OFFSET      = C_DIN_WIDTH_RDCH - AXI_DATA_WIDTH;
  localparam RRESP_OFFSET      = RDATA_OFFSET - C_AXI_RRESP_WIDTH;


  generate if (IS_RD_ADDR_CH == 1) begin : axi_read_addr_channel

    // Write protection when almost full or prog_full is high

    // Read protection when almost empty or prog_empty is high
    assign rach_re    = m_axi_arready;
    assign rach_rd_en = rach_re;


xpm_fifo_base # (
        .COMMON_CLOCK               (P_COMMON_CLOCK      ),
        .RELATED_CLOCKS             (0                   ),
        .FIFO_MEMORY_TYPE           (P_FIFO_MEMORY_TYPE_RACH),
        .ECC_MODE                   (0),
        .SIM_ASSERT_CHK             (SIM_ASSERT_CHK      ),
        .CASCADE_HEIGHT             (CASCADE_HEIGHT      ),
        .FIFO_WRITE_DEPTH           (FIFO_DEPTH_RACH     ),
        .WRITE_DATA_WIDTH           (C_DIN_WIDTH_RACH),
        .FULL_RESET_VALUE           (1                   ),
        .USE_ADV_FEATURES           ("0101"),
        .READ_MODE                  (1                   ),
        .FIFO_READ_LATENCY          (0                   ),
        .READ_DATA_WIDTH            (C_DIN_WIDTH_RACH),
        .DOUT_RESET_VALUE           (""                  ),
        .CDC_DEST_SYNC_FF           (CDC_SYNC_STAGES     ),
        .REMOVE_WR_RD_PROT_LOGIC    (0                   ),
        .WAKEUP_TIME                (0                   ),
        .VERSION                    (0                   )
      ) xpm_fifo_base_rach_dut (
        .sleep            (1'b0),
        .rst              (rst_axil_sclk),
        .wr_clk           (s_aclk),
        .wr_en            (s_axi_arvalid),
        .din              (rach_din),
        .full             (rach_full),
        .full_n           (),
        .prog_full        (),
        .wr_data_count    (),
        .overflow         (axi_ar_overflow_i),
        .wr_rst_busy      (wr_rst_busy_rach),
        .almost_full      (),
        .wr_ack           (),
        .rd_clk           (m_aclk_int),
        .rd_en            (rach_rd_en),
        .dout             (rach_dout_pkt),
        .empty            (rach_empty),
        .prog_empty       (),
        .rd_data_count    (),
        .underflow        (axi_ar_underflow_i),
        .rd_rst_busy      (),
        .almost_empty     (),
        .data_valid       (),
        .injectsbiterr    (1'b0),
        .injectdbiterr    (1'b0),
        .sbiterr          (),
        .dbiterr          ()
      );

    assign rach_s_axi_arready    = (FIFO_MEMORY_TYPE_RACH == "lutram") ? ~(rach_full | wr_rst_busy_rach) : ~rach_full;
    assign rach_m_axi_arvalid = ~rach_empty;
    assign s_axi_arready      = rach_s_axi_arready;

  end endgenerate // axi_read_addr_channel


  generate if (C_RACH_TYPE == 0) begin : grach_m_axi_arvalid
    assign m_axi_arvalid      = rach_m_axi_arvalid;
    assign rach_dout          = rach_dout_pkt;
  end endgenerate // grach_m_axi_arvalid
  
  assign arvalid_en = 1;    

  generate if (IS_RD_DATA_CH == 1) begin : axi_read_data_channel

    // Write protection when almost full or prog_full is high
    assign rdch_we    = rdch_m_axi_rready  & m_axi_rvalid ;

    // Read protection when almost empty or prog_empty is high
    assign rdch_re    = rdch_s_axi_rvalid  & s_axi_rready;
    assign rdch_wr_en = rdch_we;
    assign rdch_rd_en = rdch_re;


xpm_fifo_base # (
        .COMMON_CLOCK               (P_COMMON_CLOCK      ),
        .RELATED_CLOCKS             (0                   ),
        .FIFO_MEMORY_TYPE           (P_FIFO_MEMORY_TYPE_RDCH),
        .ECC_MODE                   (P_ECC_MODE_RDCH     ),
        .SIM_ASSERT_CHK             (SIM_ASSERT_CHK      ),
        .CASCADE_HEIGHT             (CASCADE_HEIGHT      ),
        .FIFO_WRITE_DEPTH           (FIFO_DEPTH_RDCH     ),
        .WRITE_DATA_WIDTH           (C_DIN_WIDTH_RDCH_ECC),
        .WR_DATA_COUNT_WIDTH        (WR_DATA_COUNT_WIDTH_RDCH),
        .PROG_FULL_THRESH           (PROG_FULL_THRESH_RDCH ),
        .FULL_RESET_VALUE           (1                   ),
        .USE_ADV_FEATURES           (USE_ADV_FEATURES_RDCH_INT),
        .READ_MODE                  (1                   ),
        .FIFO_READ_LATENCY          (0                   ),
        .READ_DATA_WIDTH            (C_DIN_WIDTH_RDCH_ECC),
        .RD_DATA_COUNT_WIDTH        (RD_DATA_COUNT_WIDTH_RDCH),
        .PROG_EMPTY_THRESH          (PROG_EMPTY_THRESH_RDCH),
        .DOUT_RESET_VALUE           (""                  ),
        .CDC_DEST_SYNC_FF           (CDC_SYNC_STAGES     ),
        .REMOVE_WR_RD_PROT_LOGIC    (0                   ),
        .WAKEUP_TIME                (0                   ),
        .VERSION                    (0                   )
      ) xpm_fifo_base_rdch_dut (
        .sleep            (1'b0),
        .rst              (rst_axil_mclk),
        .wr_clk           (m_aclk_int),
        .wr_en            (rdch_wr_en),
        .din              (rdch_din),
        .full             (rdch_full),
        .full_n           (),
        .prog_full        (prog_full_rdch),
        .wr_data_count    (wr_data_count_rdch),
        .overflow         (axi_r_overflow_i),
        .wr_rst_busy      (wr_rst_busy_rdch),
        .almost_full      (),
        .wr_ack           (),
        .rd_clk           (s_aclk),
        .rd_en            (rdch_rd_en),
        .dout             (rdch_dout),
        .empty            (rdch_empty),
        .prog_empty       (prog_empty_rdch),
        .rd_data_count    (rd_data_count_rdch),
        .underflow        (axi_r_underflow_i),
        .rd_rst_busy      (),
        .almost_empty     (),
        .data_valid       (),
        .injectsbiterr    (injectsbiterr_rdch),
        .injectdbiterr    (injectdbiterr_rdch),
        .sbiterr          (sbiterr_rdch),
        .dbiterr          (dbiterr_rdch)
      );

    assign rdch_s_axi_rvalid = ~rdch_empty;
    assign rdch_m_axi_rready     = (FIFO_MEMORY_TYPE_RDCH == "lutram") ? ~(rdch_full | wr_rst_busy_rdch) : ~rdch_full;
    assign s_axi_rvalid      = rdch_s_axi_rvalid;
    assign m_axi_rready      = rdch_m_axi_rready;


  end endgenerate //axi_read_data_channel




  generate if (IS_AXI_LITE_RACH == 1 || (C_RACH_TYPE == 1)) begin : axi_lite_rach_output1
    assign rach_din      = {s_axi_araddr, s_axi_arprot};
    assign m_axi_araddr  = rach_dout[C_DIN_WIDTH_RACH-1:ARADDR_OFFSET];
    assign m_axi_arprot  = rach_dout[ARADDR_OFFSET-1:ARPROT_OFFSET];
  end endgenerate // axi_lite_rach_output

  generate if (IS_AXI_LITE_RDCH == 1 || (C_RDCH_TYPE == 1)) begin : axi_lite_rdch_output1
    assign rdch_din      = {m_axi_rdata, m_axi_rresp};
    assign s_axi_rdata   = rdch_dout[C_DIN_WIDTH_RDCH-1:RDATA_OFFSET];
    assign s_axi_rresp   = rdch_dout[RDATA_OFFSET-1:RRESP_OFFSET];
  end endgenerate // axi_lite_rdch_output


  //end of axi_read_channel

  
  //-------------------------------------------------------------------------
  //-------------------------------------------------------------------------
  //-------------------------------------------------------------------------
  // Pass Through Logic or Wiring Logic
  //-------------------------------------------------------------------------
  //-------------------------------------------------------------------------
  //-------------------------------------------------------------------------
  
  //-------------------------------------------------------------------------
  // Pass Through Logic for Read Channel
  //-------------------------------------------------------------------------

  // Wiring logic for Write Address Channel
  generate if (C_WACH_TYPE == 2) begin : gwach_pass_through
    assign m_axi_awaddr    = s_axi_awaddr;
    assign m_axi_awprot    = s_axi_awprot;
    assign s_axi_awready   = m_axi_awready;
    assign m_axi_awvalid   = s_axi_awvalid;
  end endgenerate // gwach_pass_through;

  // Wiring logic for Write Data Channel
  generate if (C_WDCH_TYPE == 2) begin : gwdch_pass_through
    assign m_axi_wdata     = s_axi_wdata;
    assign m_axi_wstrb     = s_axi_wstrb;
    assign s_axi_wready    = m_axi_wready;
    assign m_axi_wvalid    = s_axi_wvalid;
  end endgenerate // gwdch_pass_through;

  // Wiring logic for Write Response Channel
  generate if (C_WRCH_TYPE == 2) begin : gwrch_pass_through
    assign s_axi_bresp     = m_axi_bresp;
    assign m_axi_bready    = s_axi_bready;
    assign s_axi_bvalid    = m_axi_bvalid;
  end endgenerate // gwrch_pass_through;

  //-------------------------------------------------------------------------
  // Pass Through Logic for Read Channel
  //-------------------------------------------------------------------------

  // Wiring logic for Read Address Channel
  generate if (C_RACH_TYPE == 2) begin : grach_pass_through
    assign m_axi_araddr    = s_axi_araddr;
    assign m_axi_arprot    = s_axi_arprot;
    assign s_axi_arready   = m_axi_arready;
    assign m_axi_arvalid   = s_axi_arvalid;
  end endgenerate // grach_pass_through;

  // Wiring logic for Read Data Channel 
  generate if (C_RDCH_TYPE == 2) begin : grdch_pass_through
    assign s_axi_rdata    = m_axi_rdata;
    assign s_axi_rresp    = m_axi_rresp;
    assign s_axi_rvalid   = m_axi_rvalid;
    assign m_axi_rready   = s_axi_rready;
  end endgenerate // grdch_pass_through;


endmodule //xpm_fifo_axil
