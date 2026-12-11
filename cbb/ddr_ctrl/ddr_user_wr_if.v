module ddr_user_wr_if
#(
  parameter          CMD_MODE            = "SINGLE"         , //support "SINGLE","STORE"
  parameter          ADDR_STEP           = 8                , 
  parameter          DATA_END_TYPE       = 1                , 
  parameter          DATA_WIDTH          = 256              , 
  parameter          DDR_DATA_WIDTH      = 256              , 
  parameter          BURST_LEN_W         = 32               , 
  parameter          BURST_NUM_W         = 16               , 
  parameter          ADDR_W              = 32               , 
  parameter          START_ADDR_W        = 16               , 
  parameter          SKIP_ADDR_W         = 16               , 
  parameter          DATA_FIFO_DEPTH     = 2048             , //usr write port depth
  parameter          CMD_FIFO_DEPTH      = 512              , 
  parameter          CMD_FIFO_PROG_FULL  = 3                , //cmd accumulate number
  parameter          DATA_FIFO_PROG_FULL = DATA_FIFO_DEPTH/2 
)
(
  // user interface
  input                                                 user_clk_i               , 
  input                                                 user_rst_i               , 

  input                                                 user_cmd_en              , 
  input                [BURST_LEN_W      -1:0]          user_burst_length        , 
  input                [BURST_NUM_W      -1:0]          user_burst_num           , 
  input                [START_ADDR_W     -1:0]          user_start_addr          , 
  input                [SKIP_ADDR_W      -1:0]          user_skip_addr           , 
  output                                                user_cmd_tready          , 
  output                                                user_done                , 
  input                                                 user_data_wr_en          , 
  input                [DATA_WIDTH       -1:0]          user_wr_data             , 
  output                                                user_dat_prog_full       , 
	
  // arbiter interface
  input                                                 ddr_clk_i                , 
  input                                                 ddr_rst_i                , 
  output                                                ddr_en                   , 
  output               [2                  :0]          ddr_cmd                  , 
  output               [ADDR_W           -1:0]          ddr_addr                 , 
  output                                                ddr_wdata_vld            , 
  output               [DDR_DATA_WIDTH   -1:0]          ddr_wdata                , 
  output                                                ddr_wdata_end            , 
  output               [DDR_DATA_WIDTH/8 -1:0]          ddr_mask                 , 
  input                                                 ddr_rdy                  , 
  input                                                 ddr_wdf_rdy              , 

  input                                                 arbiter_done             , 
  input                                                 arbiter_grant            , 
  output reg                                            arbiter_cmd_busy         , 
  output reg                                            arbiter_cmd_done         , 
  output                                                arbiter_cmd_empty        , 
  output                                                arbiter_cmd_prog_full    , 
  output                                                arbiter_data_empty       , 
  output                                                arbiter_data_prog_full   , 
  output                                                arbiter_priority_raise
);

//-----------------------------------------------------------------------------------//
//Parameter definitions
//-----------------------------------------------------------------------------------//
localparam          LP_DAT_FIFO_RD_DATA_WIDTH = DDR_DATA_WIDTH                                        ; 

localparam          LP_DAT_FIFO_READ_DEPTH    = DATA_FIFO_DEPTH*DATA_WIDTH/LP_DAT_FIFO_RD_DATA_WIDTH  ; 
localparam          LP_DAT_FIFO_RD_COUNT      = $clog2(LP_DAT_FIFO_READ_DEPTH)+1                      ; 
localparam          LP_DAT_FIFO_WR_COUNT      = $clog2(DATA_FIFO_DEPTH)+1                             ; 

localparam          LP_CMD_ALL_LEN            = BURST_LEN_W + BURST_NUM_W + START_ADDR_W + SKIP_ADDR_W; 
localparam          LP_CMD_FIFO_WIDTH         = (LP_CMD_ALL_LEN > 72) ? 72 : LP_CMD_ALL_LEN           ; 
localparam          LP_CMD_EXTRA_FIFO_WIDTH   = (LP_CMD_ALL_LEN > 72) ? (LP_CMD_ALL_LEN-72) : 1       ; 
localparam          LP_CMD_EXTRA_FIFO_TYPE    = (LP_CMD_ALL_LEN > 88) ? "block" : "distributed"       ; 
localparam          LP_CMD_FIFO_COUNT         = $clog2(CMD_FIFO_DEPTH)+1                              ; 
localparam          LP_CMD_FIFO_PROG          = CMD_FIFO_DEPTH/2                                      ; 

localparam          IDLE                      = 0                                                     ; 
localparam          FSM_FIFO_RD               = 1                                                     ; 
localparam          FSM_APP_PAUSE             = 2                                                     ; 
localparam          FSM_RESERVE_RD            = 3                                                     ; 
localparam          FSM_RESERVE_APP_EN        = 4                                                     ; 
localparam          FSM_RESERVE_WAIT_RDY      = 5                                                     ; 
localparam          LP_FSM_NUM                = 6                                                     ; 
localparam          LP_FSM_DW                 = $clog2(LP_FSM_NUM)                                    ; 
localparam          LP_END_BIT_NUM            = $clog2(DATA_END_TYPE)                                 ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                          s_usr_cmd_en        = 'd0 ; 
reg           [LP_CMD_ALL_LEN -1:0]          s_usr_cmd           = 'd0 ; 
reg                                          s_cmd_rdy_n         = 'd1 ; 
reg                                          s_usr_cmd_busy_n    = 'd1 ; 
reg                                          s_cmd_rd_en_d1      = 'd0 ; 
reg                                          s_cmd_cdc_ack       = 'd0 ; 
reg                                          s_src_send          = 'd0 ; 
reg                                          s_usr_cmd_req_d1    = 'd0 ; 
reg                                          s_cmd_prog_full     = 'd0 ; 
reg           [LP_FSM_DW      -1:0]          s_fsm_cur           = 'd0 ; 
reg           [LP_FSM_DW      -1:0]          s_fsm_nxt           = 'd0 ; 
reg                                          s_wdat_rd_en_pass   = 'd0 ; 
reg                                          s_dat_reserve_vld   = 'd0 ; 
reg                                          s_dat_reserve_vld_d1= 'd0 ; 
reg                                          s_pause_lock        = 'd0 ; 
reg                                          s_cmd_rd_en         = 'd0 ; 
reg           [ADDR_W         -1:0]          s_cmd_nxt_addr      = 'd0 ; 
reg           [ADDR_W         -1:0]          s_addr_reserve      = 'd0 ; 
reg           [ADDR_W         -1:0]          s_cur_addr          = 'd0 ; 
reg           [DDR_DATA_WIDTH -1:0]          s_wdata_reserve     = 'd0 ; 
reg           [BURST_LEN_W    -1:0]          s_burst_cnt         = 'd0 ; 
reg           [BURST_NUM_W    -1:0]          s_line_cnt          = 'd0 ; 
reg                                          s_last_burst        = 'd0 ; 
reg                                          s_wdata_done_detect = 'd0 ; 
reg                                          s_wdata_done_d1     = 'd0 ; 
reg                                          s_rd_cnt_reserve    = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
//wire   s_cmd_almost_empty    ;
//wire   s_cmd_almost_full     ;
//wire   s_cmd_dbiterr         ;
//wire   s_cmd_prog_empty      ;
//wire   s_cmd_rd_rst_busy     ;
//wire   s_cmd_sbiterr         ;
//wire   s_cmd_underflow       ;
//wire   s_cmd_wr_ack          ;
//wire   s_cmd_wr_rst_busy     ;
wire                                            s_usr_cmd_rcv        ; 
wire                                            s_usr_cmd_req        ; 

wire                                            s_cmd_data_valid     ; 
wire          [LP_CMD_ALL_LEN    -1:0]          s_cmd_dout           ; 
wire          [LP_CMD_FIFO_COUNT -1:0]          s_cmd_rd_data_count  ; 
wire                                            s_usr_cmd_prog_full  ; 
wire                                            s_ddr_prog_full      ; 

wire                                            s_wdata_overflow     ; 
wire                                            s_wdata_underflow    ; 
wire                                            s_wdata_rd_en        ; 
wire                                            s_wdat_fifo_empty    ; 
wire          [DDR_DATA_WIDTH    -1:0]          s_wfifo_dout         ; 
wire          [START_ADDR_W      -1:0]          s_start_addr         ; 
wire          [SKIP_ADDR_W       -1:0]          s_skip_addr          ; 
wire          [BURST_NUM_W       -1:0]          s_burst_num          ; 
wire          [BURST_LEN_W       -1:0]          s_burst_len          ; 
wire                                            s_line_end           ; 
wire                                            s_wdata_done         ; 

//-----------------------------------------------------------------------------------//
//Logic Function
//-----------------------------------------------------------------------------------//
//[1]
always@(posedge user_clk_i)
begin
  s_usr_cmd_en <= (user_rst_i || (user_burst_length == 'd0) || (user_burst_num == 'd0)) ? 'd0 : user_cmd_en;
end

//[LP_CMD_ALL_LEN]
always@(posedge user_clk_i)
begin
  s_usr_cmd <= {(user_burst_length-'d1), user_burst_num, user_skip_addr, user_start_addr};
end

generate
  if(CMD_MODE == "SINGLE")
  begin : u_cmd_none

    //[1,0,0,0,1]
    always@(posedge ddr_clk_i)
    begin
      if(ddr_rst_i)
      begin
        s_cmd_rdy_n <= 'd1;
      end
      else 
      begin
        s_cmd_rdy_n <= s_cmd_rd_en ? 'd1 : (s_usr_cmd_req && (!s_usr_cmd_req_d1)) ? 'd0 : s_cmd_rdy_n;
      end
    end

    always@(posedge user_clk_i)
    begin
      if(user_rst_i)
      begin
        s_usr_cmd_busy_n <= 'd1;
      end
      else 
      begin
        s_usr_cmd_busy_n <= user_done ? 'd1 : s_usr_cmd_en ? 'd0 : s_usr_cmd_busy_n;
      end
    end

    assign  user_cmd_tready = s_usr_cmd_busy_n;

    //[1]
    assign  arbiter_cmd_empty = s_cmd_rdy_n;

    always@(posedge ddr_clk_i)
    begin
      s_cmd_rd_en_d1 <= s_cmd_rd_en;
    end

    always@(posedge ddr_clk_i)
    begin
      s_cmd_cdc_ack <= (ddr_rst_i || (!s_usr_cmd_req)) ? 'd0 : s_cmd_rd_en ? 'd1 : s_cmd_cdc_ack;
    end

    assign  s_cmd_data_valid      = s_cmd_rd_en_d1;
    assign  arbiter_cmd_prog_full = 'd0;

    //if DEST_EXT_HSK=1,interal logic is:
    //src_send->ff->xpm_cdc_single(from src_clk to dest_clk with DEST_SYNC_FF)->ff->dest_req
    //dest_ack->xpm_cdc_single(from dest_clk to src_clk with SRC_SYNC_FF)->src_rcv
    //src_in->ff(src_clk and clk_en)->ff(dest_clk and clk_en)->dest_out
    xpm_cdc_handshake #(
      .DEST_EXT_HSK   ( 1              ),// DECIMAL; 0=internal handshake, 1=external handshake
      .DEST_SYNC_FF   ( 4              ),// DECIMAL; range: 2-10
      .INIT_SYNC_FF   ( 0              ),// DECIMAL; 0=disable simulation init values, 1=enable simulation init values
      .SIM_ASSERT_CHK ( 0              ),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
      .SRC_SYNC_FF    ( 4              ),// DECIMAL; range: 2-10
      .WIDTH          ( LP_CMD_ALL_LEN ) // DECIMAL; range: 1-1024
    )
    xpm_cdc_handshake_inst (
      .dest_out ( s_cmd_dout    ),// WIDTH-bit output: Input bus (src_in) synchronized to destination clock domain.
      .dest_req ( s_usr_cmd_req ),// 1-bit output
      .dest_ack ( s_cmd_cdc_ack ),// 1-bit input: optional; required when DEST_EXT_HSK = 1
      .dest_clk ( ddr_clk_i     ),// 1-bit input: Destination clock.
    
      .src_clk  ( user_clk_i    ),// 1-bit input: Source clock.
      .src_in   ( s_usr_cmd     ),// WIDTH-bit input: Input bus that will be synchronized to the destination clock domain.
      .src_rcv  ( s_usr_cmd_rcv ),// 1-bit output: Acknowledgement from destination logic that src_in has been received.
      .src_send ( s_src_send    ) // 1-bit input
    );

    always@(posedge user_clk_i)
    begin
      s_src_send <= (user_rst_i || s_usr_cmd_rcv) ? 'd0 : s_usr_cmd_en ? 'd1 : s_src_send;
    end

    always@(posedge ddr_clk_i)
    begin
      s_usr_cmd_req_d1 <= s_usr_cmd_req;
    end

  end
  else if(CMD_MODE == "STORE")
  begin :u_cmd_use_fifo

    xpm_fifo_async #(
         .CDC_SYNC_STAGES     ( 2                  ),// DECIMAL
         .DOUT_RESET_VALUE    ( "0"                ),// String
         .ECC_MODE            ( "no_ecc"           ),// String
         .FIFO_MEMORY_TYPE    ( "block"            ),// String
         .FIFO_READ_LATENCY   ( 1                  ),// DECIMAL
         .FIFO_WRITE_DEPTH    ( CMD_FIFO_DEPTH     ),// DECIMAL
         .FULL_RESET_VALUE    ( 0                  ),// DECIMAL
         .PROG_EMPTY_THRESH   ( 10                 ),// DECIMAL
         .PROG_FULL_THRESH    ( LP_CMD_FIFO_PROG   ),// DECIMAL
         .RD_DATA_COUNT_WIDTH ( LP_CMD_FIFO_COUNT  ),// DECIMAL
         .READ_DATA_WIDTH     ( LP_CMD_FIFO_WIDTH  ),// DECIMAL
         .READ_MODE           ( "std"              ),// String
         .RELATED_CLOCKS      ( 0                  ),// DECIMAL
         .SIM_ASSERT_CHK      ( 0                  ),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
         .USE_ADV_FEATURES    ( "1503"             ),// String, all:"1f1f",now "1003" is enough
         .WAKEUP_TIME         ( 0                  ),// DECIMAL
         .WRITE_DATA_WIDTH    ( LP_CMD_FIFO_WIDTH  ),// DECIMAL
         .WR_DATA_COUNT_WIDTH ( LP_CMD_FIFO_COUNT  ) // DECIMAL
       )
       ddr_wcmd_fifo 
       (
         .almost_empty  (                     ),// 1-bit output: Almost Empty : When asserted, this signal indicates that
         .almost_full   (                     ),// 1-bit output: Almost Full: When asserted, this signal indicates that
         .data_valid    ( s_cmd_data_valid    ),// 1-bit output: Read Data Valid: When asserted, this signal indicates
         .dbiterr       (                     ),// 1-bit output: Double Bit Error: Indicates that the ECC decoder detected
         .dout          ( s_cmd_dout[LP_CMD_FIFO_WIDTH-1:0] ),// READ_DATA_WIDTH-bit output: Read Data: The output data bus is driven
         .empty         ( arbiter_cmd_empty         ),// 1-bit output: Empty Flag: When asserted, this signal indicates that the
//         .full          ( s_cmd_full          ),// 1-bit output: Full Flag: When asserted, this signal indicates that the
//         .overflow      ( s_cmd_overflow      ),// 1-bit output: Overflow: This signal indicates that a write request
         .prog_empty    (                     ),// 1-bit output: Programmable Empty: This signal is asserted when the
         .prog_full     ( s_usr_cmd_prog_full ),// 1-bit output: Programmable Full: This signal is asserted when the
         .rd_data_count ( s_cmd_rd_data_count ),// RD_DATA_COUNT_WIDTH-bit output: Read Data Count: This bus indicates the
         .rd_rst_busy   (                     ),// 1-bit output: Read Reset Busy: Active-High indicator that the FIFO read
         .sbiterr       (                     ),// 1-bit output: Single Bit Error: Indicates that the ECC decoder detected
         .underflow     (                     ),// 1-bit output: Underflow: Indicates that the read request (rd_en) during
         .wr_ack        (                     ),// 1-bit output: Write Acknowledge: This signal indicates that a write
//         .wr_data_count ( s_cmd_wr_data_count ),// WR_DATA_COUNT_WIDTH-bit output: Write Data Count: This bus indicates
         .wr_rst_busy   (                     ),// 1-bit output: Write Reset Busy: Active-High indicator that the FIFO
    
         .din           ( s_usr_cmd [LP_CMD_FIFO_WIDTH-1:0] ),// WRITE_DATA_WIDTH-bit input: Write Data: The input data bus used when
         .injectdbiterr ( 'd0                 ),// 1-bit input: Double Bit Error Injection: Injects a double bit error if
         .injectsbiterr ( 'd0                 ),// 1-bit input: Single Bit Error Injection: Injects a single bit error if
         .rd_clk        ( ddr_clk_i           ),// 1-bit input: Read clock: Used for read operation. rd_clk must be a free
         .rd_en         ( s_cmd_rd_en         ),// 1-bit input: Read Enable: If the FIFO is not empty, asserting this
         .rst           ( user_rst_i          ),// 1-bit input: Reset: Must be synchronous to wr_clk. The clock(s) can be
         .sleep         ( 'd0                 ),// 1-bit input: Dynamic power saving: If sleep is High, the memory/fifo
         .wr_clk        ( user_clk_i          ),// 1-bit input: Write clock: Used for write operation. wr_clk must be a
         .wr_en         ( s_usr_cmd_en        ) // 1-bit input: Write Enable: If the FIFO is not full, asserting this
       );

    if(LP_CMD_ALL_LEN > 72)
    begin : u_cmd_extra
      xpm_fifo_async #(
        .CDC_SYNC_STAGES     ( 2                       ),// DECIMAL
        .DOUT_RESET_VALUE    ( "0"                     ),// String
        .ECC_MODE            ( "no_ecc"                ),// String
        .FIFO_MEMORY_TYPE    ( LP_CMD_EXTRA_FIFO_TYPE  ),// String
        .FIFO_READ_LATENCY   ( 1                       ),// DECIMAL
        .FIFO_WRITE_DEPTH    ( CMD_FIFO_DEPTH          ),// DECIMAL
        .FULL_RESET_VALUE    ( 0                       ),// DECIMAL
        .PROG_EMPTY_THRESH   ( 10                      ),// DECIMAL
        .PROG_FULL_THRESH    ( LP_CMD_FIFO_PROG        ),// DECIMAL
        .RD_DATA_COUNT_WIDTH ( LP_CMD_FIFO_COUNT       ),// DECIMAL
        .READ_DATA_WIDTH     ( LP_CMD_EXTRA_FIFO_WIDTH ),// DECIMAL
        .READ_MODE           ( "std"                   ),// String
        .RELATED_CLOCKS      ( 0                       ),// DECIMAL
        .SIM_ASSERT_CHK      ( 0                       ),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
        .USE_ADV_FEATURES    ( "1003"                  ),// String, all:"1f1f",now "1003" is enough
        .WAKEUP_TIME         ( 0                       ),// DECIMAL
        .WRITE_DATA_WIDTH    ( LP_CMD_EXTRA_FIFO_WIDTH ),// DECIMAL
        .WR_DATA_COUNT_WIDTH ( LP_CMD_FIFO_COUNT       ) // DECIMAL
      )
      ddr_wcmd_extra_fifo 
      (
        .dout          ( s_cmd_dout[LP_CMD_ALL_LEN-1:LP_CMD_FIFO_WIDTH] ),// READ_DATA_WIDTH-bit output: Read Data: The output data bus is driven
        .din           ( s_usr_cmd [LP_CMD_ALL_LEN-1:LP_CMD_FIFO_WIDTH] ),// WRITE_DATA_WIDTH-bit input: Write Data: The input data bus used when
        .injectdbiterr ( 'd0          ),// 1-bit input: Double Bit Error Injection: Injects a double bit error if
        .injectsbiterr ( 'd0          ),// 1-bit input: Single Bit Error Injection: Injects a single bit error if
        .rd_clk        ( ddr_clk_i    ),// 1-bit input: Read clock: Used for read operation. rd_clk must be a free
        .rd_en         ( s_cmd_rd_en  ),// 1-bit input: Read Enable: If the FIFO is not empty, asserting this
        .rst           ( user_rst_i   ),// 1-bit input: Reset: Must be synchronous to wr_clk. The clock(s) can be
        .sleep         ( 'd0          ),// 1-bit input: Dynamic power saving: If sleep is High, the memory/fifo
        .wr_clk        ( user_clk_i   ),// 1-bit input: Write clock: Used for write operation. wr_clk must be a
        .wr_en         ( s_usr_cmd_en ) // 1-bit input: Write Enable: If the FIFO is not full, asserting this
      );
    end

    always@(posedge ddr_clk_i)
    begin
      s_cmd_prog_full <= (s_cmd_rd_data_count >= CMD_FIFO_PROG_FULL);
    end

    assign  arbiter_cmd_prog_full = s_cmd_prog_full;
    assign  user_cmd_tready = (~s_usr_cmd_prog_full);

  end
endgenerate

xpm_fifo_async #(
     .CDC_SYNC_STAGES     ( 2                         ),// DECIMAL
     .DOUT_RESET_VALUE    ( "0"                       ),// String
     .ECC_MODE            ( "no_ecc"                  ),// String
     .FIFO_MEMORY_TYPE    ( "block"                   ),// String
     .FIFO_READ_LATENCY   ( 1                         ),// DECIMAL
     .FIFO_WRITE_DEPTH    ( DATA_FIFO_DEPTH           ),// DECIMAL
     .FULL_RESET_VALUE    ( 0                         ),// DECIMAL
     .PROG_EMPTY_THRESH   ( 10                        ),// DECIMAL
     .PROG_FULL_THRESH    ( DATA_FIFO_PROG_FULL       ),// DECIMAL
     .RD_DATA_COUNT_WIDTH ( LP_DAT_FIFO_RD_COUNT      ),// DECIMAL
     .READ_DATA_WIDTH     ( LP_DAT_FIFO_RD_DATA_WIDTH ),// DECIMAL
     .READ_MODE           ( "fwft"                    ),// String
     .RELATED_CLOCKS      ( 0                         ),// DECIMAL
     .SIM_ASSERT_CHK      ( 0                         ),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
     .USE_ADV_FEATURES    ( "0103"                    ),// String, all:"1f1f",now "0003" is enough
     .WAKEUP_TIME         ( 0                         ),// DECIMAL
     .WRITE_DATA_WIDTH    ( DATA_WIDTH                ),// DECIMAL
     .WR_DATA_COUNT_WIDTH ( LP_DAT_FIFO_WR_COUNT      ) // DECIMAL
   )
   ddr_wdata_fifo 
   (
     .almost_empty  (                   ),// 1-bit output: Almost Empty : When asserted, this signal indicates that
     .almost_full   (                   ),// 1-bit output: Almost Full: When asserted, this signal indicates that
     .data_valid    (                   ),// 1-bit output: Read Data Valid: When asserted, this signal indicates
     .dbiterr       (                   ),// 1-bit output: Double Bit Error: Indicates that the ECC decoder detected
     .dout          ( s_wfifo_dout      ),// READ_DATA_WIDTH-bit output: Read Data: The output data bus is driven
     .empty         ( s_wdat_fifo_empty ),// 1-bit output: Empty Flag: When asserted, this signal indicates that the
     .full          (                   ),// 1-bit output: Full Flag: When asserted, this signal indicates that the
     .overflow      ( s_wdata_overflow  ),// 1-bit output: Overflow: This signal indicates that a write request
     .prog_empty    (                   ),// 1-bit output: Programmable Empty: This signal is asserted when the
     .prog_full     ( s_ddr_prog_full   ),// 1-bit output: Programmable Full: This signal is asserted when the
     .rd_data_count (                   ),// RD_DATA_COUNT_WIDTH-bit output: Read Data Count: This bus indicates the
     .rd_rst_busy   (                   ),// 1-bit output: Read Reset Busy: Active-High indicator that the FIFO read
     .sbiterr       (                   ),// 1-bit output: Single Bit Error: Indicates that the ECC decoder detected
     .underflow     ( s_wdata_underflow ),// 1-bit output: Underflow: Indicates that the read request (rd_en) during
     .wr_ack        (                   ),// 1-bit output: Write Acknowledge: This signal indicates that a write
     .wr_data_count (                   ),// WR_DATA_COUNT_WIDTH-bit output: Write Data Count: This bus indicates
     .wr_rst_busy   (                   ),// 1-bit output: Write Reset Busy: Active-High indicator that the FIFO
     .din           ( user_wr_data      ),// WRITE_DATA_WIDTH-bit input: Write Data: The input data bus used when
     .injectdbiterr ( 'd0               ),// 1-bit input: Double Bit Error Injection: Injects a double bit error if
     .injectsbiterr ( 'd0               ),// 1-bit input: Single Bit Error Injection: Injects a single bit error if
     .rd_clk        ( ddr_clk_i         ),// 1-bit input: Read clock: Used for read operation. rd_clk must be a free
     .rd_en         ( s_wdata_rd_en     ),// 1-bit input: Read Enable: If the FIFO is not empty, asserting this
     .rst           ( user_rst_i        ),// 1-bit input: Reset: Must be synchronous to wr_clk. The clock(s) can be
     .sleep         ( 'd0               ),// 1-bit input: Dynamic power saving: If sleep is High, the memory/fifo
     .wr_clk        ( user_clk_i        ),// 1-bit input: Write clock: Used for write operation. wr_clk must be a
     .wr_en         ( user_data_wr_en   ) // 1-bit input: Write Enable: If the FIFO is not full, asserting this
   );
//-----------------------------------------------------------------------------------//
//Logic code
//-----------------------------------------------------------------------------------//
//[LP_FSM_DW]
always@(posedge ddr_clk_i)
begin
  if(ddr_rst_i)
  begin
    s_fsm_cur <= IDLE;
  end
  else
  begin
    s_fsm_cur <= s_fsm_nxt;
  end
end

always @(*) 
begin
  case(s_fsm_cur)

    IDLE:
    begin
      if(s_cmd_data_valid)
      begin
        s_fsm_nxt = FSM_FIFO_RD;
      end
      else begin
        s_fsm_nxt = IDLE;
      end      
    end

    FSM_FIFO_RD:
    begin
      if((!ddr_rdy) && (!s_pause_lock))
      begin
        s_fsm_nxt = FSM_APP_PAUSE;
      end
      else if(!arbiter_cmd_busy)
      begin
        s_fsm_nxt = IDLE;
      end
      else begin
        s_fsm_nxt = FSM_FIFO_RD;
      end
    end

    FSM_APP_PAUSE:
    begin
      if(ddr_rdy && arbiter_grant)
      begin
        s_fsm_nxt = FSM_RESERVE_RD;
      end
      else begin
        s_fsm_nxt = FSM_APP_PAUSE;
      end      
    end
    
    FSM_RESERVE_RD:
    begin
      s_fsm_nxt = FSM_RESERVE_APP_EN;
    end

    FSM_RESERVE_APP_EN:
    begin
      if(!ddr_rdy)
      begin
        s_fsm_nxt = FSM_APP_PAUSE;
      end
      else
      begin
        s_fsm_nxt = FSM_RESERVE_WAIT_RDY;
      end
    end

    FSM_RESERVE_WAIT_RDY:
    begin
      if(!arbiter_cmd_busy)
      begin
        s_fsm_nxt = IDLE;
      end
      else begin
        s_fsm_nxt = FSM_FIFO_RD;
      end      
    end

    default :
    begin
      s_fsm_nxt = IDLE;
    end
  endcase
end

//[1]
always@(posedge ddr_clk_i)
begin
  if(ddr_rst_i)
  begin
    s_wdat_rd_en_pass <= 'd0;
  end
  else 
  begin
    s_wdat_rd_en_pass <= ((s_fsm_cur == FSM_FIFO_RD) && (((!ddr_rdy) && (!s_pause_lock)) || (!arbiter_cmd_busy))) ? 'd0 :
                         (((s_fsm_cur == IDLE) && s_cmd_data_valid) || ((s_fsm_cur == FSM_RESERVE_WAIT_RDY) && arbiter_cmd_busy)) ? 'd1 : s_wdat_rd_en_pass;
  end
end

always@(posedge ddr_clk_i)
begin
  s_dat_reserve_vld    <= ((s_fsm_cur == FSM_APP_PAUSE) && ddr_rdy && arbiter_grant);
  s_dat_reserve_vld_d1 <= s_dat_reserve_vld;
end

always@(posedge ddr_clk_i)
begin
  if(ddr_rst_i)
  begin
    s_pause_lock <= 'd0;
  end
  else 
  begin
    s_pause_lock <= ((s_fsm_cur == FSM_FIFO_RD) && s_wdata_rd_en) ? 'd0 : (((s_fsm_cur == IDLE) && s_cmd_data_valid) || (s_fsm_cur == FSM_RESERVE_WAIT_RDY)) ? 'd1 : s_pause_lock;
  end
end

//[3]
assign  ddr_cmd = 'd0;

//[1]
always@(posedge ddr_clk_i)
begin
  s_cmd_rd_en <= (~arbiter_cmd_empty) & arbiter_done & arbiter_grant & (~arbiter_cmd_busy);
end

//assign  s_wdata_rd_en = (arbiter_grant & arbiter_cmd_busy & (~s_wdat_fifo_empty) & ddr_wdf_rdy & ddr_rdy & s_wdat_rd_en_pass) | s_dat_reserve_vld;
assign  s_wdata_rd_en = arbiter_grant & arbiter_cmd_busy & (~s_wdat_fifo_empty) & ddr_wdf_rdy & ddr_rdy & s_wdat_rd_en_pass;
assign  ddr_en        = s_wdata_rd_en | s_dat_reserve_vld;
assign  ddr_wdata_vld = s_wdata_rd_en | s_dat_reserve_vld;

assign  arbiter_data_empty = (s_fsm_cur == FSM_APP_PAUSE) ? 'd0 : s_wdat_fifo_empty;

always@(posedge ddr_clk_i)
begin
  if(ddr_rst_i)
  begin
    arbiter_cmd_busy <= 'd0;
  end
  else 
  begin
    arbiter_cmd_busy <= s_wdata_done ? 'd0 : s_cmd_data_valid ? 'd1 : arbiter_cmd_busy;
  end
end

//[START_ADDR_W]
assign  s_start_addr = s_cmd_dout[0      +: START_ADDR_W];
//[SKIP_ADDR_W]
assign  s_skip_addr  = s_cmd_dout[START_ADDR_W +: SKIP_ADDR_W];
//[BURST_NUM_W]
assign  s_burst_num  = s_cmd_dout[(START_ADDR_W+SKIP_ADDR_W) +: BURST_NUM_W];
//[BURST_LEN_W]
assign  s_burst_len  = s_cmd_dout[(START_ADDR_W+SKIP_ADDR_W+BURST_NUM_W) +: BURST_LEN_W];

//[ADDR_W]
always@(posedge ddr_clk_i)
begin
  if(ddr_rst_i)
  begin
    s_cmd_nxt_addr <= 'd0;
  end
  else if(s_cmd_data_valid)
  begin
    s_cmd_nxt_addr <= s_start_addr + s_skip_addr;
  end
  else if(s_line_end)
  begin
    s_cmd_nxt_addr <= s_cmd_nxt_addr + s_skip_addr;
  end
  else
  begin
    s_cmd_nxt_addr <= s_cmd_nxt_addr;
  end
end

always@(posedge ddr_clk_i)
begin
  if(ddr_rst_i)
  begin
    s_addr_reserve <= 'd0;
  end
  else if(s_wdata_rd_en)
  begin
    s_addr_reserve <= s_cur_addr;
  end
  else
  begin
    s_addr_reserve <= s_addr_reserve;
  end
end

always@(posedge ddr_clk_i)
begin
  if(ddr_rst_i)
  begin
    s_cur_addr <= 'd0;
  end
  else if(s_cmd_data_valid)
  begin
    s_cur_addr <= s_start_addr;
  end
  else if(s_line_end)
  begin
    s_cur_addr <= s_cmd_nxt_addr;
  end
  else if(s_wdata_rd_en)
  begin
    s_cur_addr <= s_cur_addr + ADDR_STEP;
  end
  else
  begin
    s_cur_addr <= s_cur_addr;
  end
end

assign ddr_addr = s_dat_reserve_vld ? s_addr_reserve : s_cur_addr;

//[DDR_DATA_WIDTH]
always@(posedge ddr_clk_i)
begin
  if(ddr_rst_i)
  begin
    s_wdata_reserve <= 'd0;
  end
  else if(s_wdata_rd_en)
  begin
    s_wdata_reserve <= s_wfifo_dout;
  end
  else
  begin
    s_wdata_reserve <= s_wdata_reserve;
  end
end

assign ddr_wdata = s_dat_reserve_vld ? s_wdata_reserve : s_wfifo_dout;

//[BURST_LEN_W]
always@(posedge ddr_clk_i)
begin
  if(ddr_rst_i)
  begin
    s_burst_cnt <= 'd0;
  end
  else if(s_line_end || s_cmd_rd_en)
  begin
    s_burst_cnt <= 'd0;
  end
  else if(s_wdata_rd_en)
  begin
    s_burst_cnt <= s_burst_cnt + 'd1;
  end
  else
  begin
    s_burst_cnt <= s_burst_cnt;
  end
end

//[BURST_NUM_W]
always@(posedge ddr_clk_i)
begin
  if(ddr_rst_i)
  begin
    s_line_cnt <= 'd0;
  end
  else if(s_cmd_rd_en)
  begin
    s_line_cnt <= 'd0;
  end
  else if(s_line_end)
  begin
    s_line_cnt <= s_line_cnt + 'd1;
  end
  else
  begin
    s_line_cnt <= s_line_cnt;
  end
end

//[1]
assign  s_line_end = s_wdata_rd_en && (s_burst_cnt == s_burst_len);

always@(posedge ddr_clk_i)
begin
  if(ddr_rst_i)
  begin
    s_last_burst <= 'd0;
  end
  else if(s_cmd_rd_en)
  begin
    s_last_burst <= 'd0;
  end
  else if((s_cmd_data_valid && (s_burst_num == 'd1)) || (s_line_end && (s_line_cnt == (s_burst_num - 'd2))))
  begin
    s_last_burst <= 'd1;
  end
  else
  begin
    s_last_burst <= s_last_burst;
  end
end

assign  s_wdata_done = s_last_burst & s_line_end;

always@(posedge ddr_clk_i)
begin
  s_wdata_done_detect <= ddr_rst_i ? 'd0 : arbiter_cmd_done ? 'd0 : s_wdata_done ? 'd1 : s_wdata_done_detect;
end

always@(posedge ddr_clk_i)
begin
  s_wdata_done_d1 <= s_wdata_done;
end

//防止最后1个数据是reserve data误报cmd_done
always@(posedge ddr_clk_i)
begin
  arbiter_cmd_done <= (s_wdata_done_d1 & ddr_rdy) | (s_wdata_done_detect & s_dat_reserve_vld_d1 & ddr_rdy);
end

xpm_cdc_pulse #(
 .DEST_SYNC_FF   ( 2 ),// DECIMAL; range: 2-10
 .INIT_SYNC_FF   ( 0 ),// DECIMAL; 0=disable simulation init values, 1=enable simulation init values
 .REG_OUTPUT     ( 1 ),// DECIMAL; 0=disable registered output, 1=enable registered output
 .RST_USED       ( 0 ),// DECIMAL; 0=no reset, 1=implement reset
 .SIM_ASSERT_CHK ( 0 ) // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
)
wr_done_cdc_pulse(
  .dest_pulse ( user_done    ),
  .dest_clk   ( user_clk_i      ),
  .dest_rst   ( 'd0             ),
  .src_clk    ( ddr_clk_i       ),
  .src_pulse  ( s_wdata_done_d1 ),
  .src_rst    ( 'd0             ) 
);

xpm_cdc_single #(
   .DEST_SYNC_FF(4),   // DECIMAL; range: 2-10
   .INIT_SYNC_FF(0),   // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
   .SIM_ASSERT_CHK(1), // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
   .SRC_INPUT_REG(0)   // DECIMAL; 0=do not register input, 1=register input
)
xpm_cdc_single_inst (
     .dest_out ( arbiter_data_prog_full ),// 1-bit output: src_in synchronized to the destination clock domain. This output is
     .dest_clk ( ddr_clk_i              ),// 1-bit input: Clock signal for the destination clock domain.
     .src_clk  ( user_clk_i             ),// 1-bit input: optional; required when SRC_INPUT_REG = 1
     .src_in   ( s_ddr_prog_full        ) // 1-bit input: Input signal to be synchronized to dest_clk domain.
);

//assign  user_tready = (~s_usr_cmd_prog_full) & (~s_ddr_prog_full);
assign  user_dat_prog_full = s_ddr_prog_full;
assign  ddr_mask = 'd0;
assign  arbiter_priority_raise = 0;

generate
  if(DATA_END_TYPE == 1)
  begin
    //[1]
//    assign  ddr_wdata_end = 'd1;  
    assign  ddr_wdata_end = ddr_wdata_vld;  
  end
//  else if(DATA_END_TYPE == 2)
  else begin //DATA_END_TYPE>=2

    always@(posedge ddr_clk_i)
    begin
      if(s_wdata_rd_en)
      begin
//        s_rd_cnt_reserve <= s_burst_cnt[0];
        s_rd_cnt_reserve <= &s_burst_cnt[0 +: LP_END_BIT_NUM];
      end
      else
      begin
        s_rd_cnt_reserve <= s_rd_cnt_reserve;
      end
    end

//    assign  ddr_wdata_end = s_burst_cnt[0] | (s_rd_cnt_reserve & s_dat_reserve_vld); 
    assign  ddr_wdata_end = (&s_burst_cnt[0 +: LP_END_BIT_NUM]) | (s_rd_cnt_reserve & s_dat_reserve_vld); 
  end
endgenerate

endmodule 
