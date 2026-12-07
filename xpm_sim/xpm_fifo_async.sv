(* XPM_MODULE = "TRUE",  DONT_TOUCH = "TRUE" *)
module xpm_fifo_async # (

  // Common module parameters
  parameter                         FIFO_MEMORY_TYPE     = "auto",
  parameter                         ECC_MODE             = "no_ecc",
  parameter integer                 RELATED_CLOCKS       = 0,
  parameter integer                 SIM_ASSERT_CHK       = 0,
  parameter integer                 CASCADE_HEIGHT       = 0,

  parameter integer                 FIFO_WRITE_DEPTH     = 2048,
  parameter integer                 WRITE_DATA_WIDTH     = 32,
  parameter integer                 WR_DATA_COUNT_WIDTH  = 1,
  parameter integer                 PROG_FULL_THRESH     = 10,
  parameter integer                 FULL_RESET_VALUE     = 0,
  parameter                         USE_ADV_FEATURES     = "0707",

  parameter                         READ_MODE            = "std",
  parameter integer                 FIFO_READ_LATENCY    = 1,
  parameter integer                 READ_DATA_WIDTH      = WRITE_DATA_WIDTH,
  parameter integer                 RD_DATA_COUNT_WIDTH  = 1,
  parameter integer                 PROG_EMPTY_THRESH    = 10,
  parameter                         DOUT_RESET_VALUE     = "0",
  parameter integer                 CDC_SYNC_STAGES      = 2,

  parameter                         WAKEUP_TIME          = 0
) (

  // Common module ports
  input  wire                                         sleep,
  input  wire                                         rst,

  // Write Domain ports
  input  wire                                         wr_clk,
  input  wire                                         wr_en,
  input  wire [WRITE_DATA_WIDTH-1:0]                  din,
  output wire                                         full,
  output wire                                         prog_full,
  output wire [WR_DATA_COUNT_WIDTH-1:0]               wr_data_count,
  output wire                                         overflow,
  output wire                                         wr_rst_busy,
  output wire                                         almost_full,
  output wire                                         wr_ack,

  // Read Domain ports
  input  wire                                         rd_clk,
  input  wire                                         rd_en,
  output wire [READ_DATA_WIDTH-1:0]                   dout,
  output wire                                         empty,
  output wire                                         prog_empty,
  output wire [RD_DATA_COUNT_WIDTH-1:0]               rd_data_count,
  output wire                                         underflow,
  output wire                                         rd_rst_busy,
  output wire                                         almost_empty,
  output wire                                         data_valid,

  // ECC Related ports
  input  wire                                         injectsbiterr,
  input  wire                                         injectdbiterr,
  output wire                                         sbiterr,
  output wire                                         dbiterr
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

  localparam [15:0] EN_ADV_FEATURE_ASYNC = hstr2bin(USE_ADV_FEATURES);

  // Define local parameters for mapping with base file
  localparam integer P_FIFO_MEMORY_TYPE      = ( (FIFO_MEMORY_TYPE == "lutram"   || FIFO_MEMORY_TYPE == "LUTRAM"   || FIFO_MEMORY_TYPE == "distributed"   || FIFO_MEMORY_TYPE == "DISTRIBUTED"  ) ? 1 :
                                               ( (FIFO_MEMORY_TYPE == "bram" || FIFO_MEMORY_TYPE == "BRAM" || FIFO_MEMORY_TYPE == "block" || FIFO_MEMORY_TYPE == "BLOCK") ? 2 :
                                               ( (FIFO_MEMORY_TYPE == "uram" || FIFO_MEMORY_TYPE == "URAM" || FIFO_MEMORY_TYPE == "ultra" || FIFO_MEMORY_TYPE == "ULTRA") ? 3 :
                                               ( (FIFO_MEMORY_TYPE == "builtin"  || FIFO_MEMORY_TYPE == "BUILTIN" ) ? 4 : 0))));
  
  localparam integer P_COMMON_CLOCK          = 0;

  localparam integer P_ECC_MODE              = ( (ECC_MODE  == "no_ecc" || ECC_MODE  == "NO_ECC" ) ? 0 : 1);

  localparam integer P_READ_MODE             = ( (READ_MODE == "std"  || READ_MODE == "STD" ) ? 0 :
                                               ( (READ_MODE == "fwft" || READ_MODE == "FWFT") ? 1 : 2));

  localparam integer P_WAKEUP_TIME           = ( (WAKEUP_TIME == "disable_sleep"    || WAKEUP_TIME == "DISABLE_SLEEP"   ) ? 0 : 2);
  
  initial begin : config_drc_async
    reg drc_err_flag_async;
    drc_err_flag_async = 0;
    #1;
    if (EN_ADV_FEATURE_ASYNC[13] != 1'b0) begin
      $error("[%s %0d-%0d] USE_ADV_FEATURES[13] = %0b. This is a reserved field and must be set to 0. %m", "XPM_FIFO_ASYNC", 1, 1, EN_ADV_FEATURE_ASYNC[13]);
      drc_err_flag_async = 1;
    end
  
    if (drc_err_flag_async == 1)
      #1 $finish;
  end : config_drc_async

  // -------------------------------------------------------------------------------------------------------------------
  // Generate the instantiation of the appropriate XPM module
  // -------------------------------------------------------------------------------------------------------------------
      generate if (P_FIFO_MEMORY_TYPE != 3) begin : gnuram_async_fifo
        xpm_fifo_base # (
          .COMMON_CLOCK               (P_COMMON_CLOCK      ),
          .RELATED_CLOCKS             (RELATED_CLOCKS      ),
          .FIFO_MEMORY_TYPE           (P_FIFO_MEMORY_TYPE  ),
          .ECC_MODE                   (P_ECC_MODE          ),
          .SIM_ASSERT_CHK             (SIM_ASSERT_CHK      ),
          .CASCADE_HEIGHT             (CASCADE_HEIGHT      ),
          .FIFO_WRITE_DEPTH           (FIFO_WRITE_DEPTH    ),
          .WRITE_DATA_WIDTH           (WRITE_DATA_WIDTH    ),
          .WR_DATA_COUNT_WIDTH        (WR_DATA_COUNT_WIDTH ),
          .PROG_FULL_THRESH           (PROG_FULL_THRESH    ),
          .FULL_RESET_VALUE           (FULL_RESET_VALUE    ),
          .USE_ADV_FEATURES           (USE_ADV_FEATURES    ),
          .READ_MODE                  (P_READ_MODE         ),
          .FIFO_READ_LATENCY          (FIFO_READ_LATENCY   ),
          .READ_DATA_WIDTH            (READ_DATA_WIDTH     ),
          .RD_DATA_COUNT_WIDTH        (RD_DATA_COUNT_WIDTH ),
          .PROG_EMPTY_THRESH          (PROG_EMPTY_THRESH   ),
          .DOUT_RESET_VALUE           (DOUT_RESET_VALUE    ),
          .CDC_DEST_SYNC_FF           (CDC_SYNC_STAGES     ),
          .REMOVE_WR_RD_PROT_LOGIC    (0                   ),
          .WAKEUP_TIME                (WAKEUP_TIME         ),
          .VERSION                    (0                   )
        
        ) xpm_fifo_base_inst (
          .sleep            (sleep),
          .rst              (rst),
          .wr_clk           (wr_clk),
          .wr_en            (wr_en),
          .din              (din),
          .full             (full),
          .full_n           (),
          .prog_full        (prog_full),
          .wr_data_count    (wr_data_count),
          .overflow         (overflow),
          .wr_rst_busy      (wr_rst_busy),
          .almost_full      (almost_full),
          .wr_ack           (wr_ack),
          .rd_clk           (rd_clk),
          .rd_en            (rd_en),
          .dout             (dout),
          .empty            (empty),
          .prog_empty       (prog_empty),
          .rd_data_count    (rd_data_count),
          .underflow        (underflow),
          .rd_rst_busy      (rd_rst_busy),
          .almost_empty     (almost_empty),
          .data_valid       (data_valid),
          .injectsbiterr    (injectsbiterr),
          .injectdbiterr    (injectdbiterr),
          .sbiterr          (sbiterr),
          .dbiterr          (dbiterr)
        );
      end endgenerate // gnuram_async_fifo
endmodule : xpm_fifo_async
