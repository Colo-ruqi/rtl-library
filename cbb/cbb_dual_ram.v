//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/11/12 21:22
//File Name:    cbb_dual_ram.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:When RAM_DUAL_TYPE="simple",porta only write,portb only read;
//              When RAM_DUAL_TYPE="ture",both porta and portb write and read
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module cbb_dual_ram
#(
  parameter          PLATFORM         = "amd"   , //support "amd" or "gowin"
  parameter          RAM_DUAL_TYPE    = "simple", //support "ture" or "simple"
  parameter          CLK_TYPE         = "async" , //support "async" or "sync"
  parameter          MEMORY_INIT_FILE = "none"  , //support "none" or "xxx.mem" without path
  parameter          RAM_TYPE         = "auto"  , //support "auto" or "distributed" or "block" or "ultra"
  parameter          ADDR_WIDTH_A     = 8       , 
  parameter          ADDR_WIDTH_B     = 8       , 
  parameter          DATA_WITDH_A     = 8       , 
  parameter          DATA_WITDH_B     = 8       , 
  parameter          RAM_DEPTH_MST    = "A"     , //specify "A" or "B" depth to this ram,A and B share this ram
  parameter          RAM_DEPTH        = 1024    , 
  parameter          READ_DLY_A       = 1       , //0-100,ONLY RAM_DUAL_TYPE set "true"
  parameter          READ_DLY_B       = 1         //0-100
)
(
  input                                             clk_a      , 
  input                                             rst_a      , //ONLY RAM_DUAL_TYPE set "true"
  input                                             ena        , //Must be high when in read or write operations
  input                                             wea        , //high in write operation
  input                [ADDR_WIDTH_A -1:0]          addra      , 
  input                [DATA_WITDH_A -1:0]          wr_dat_a   , 
  output                                            rd_vld_a   , 
  output               [DATA_WITDH_A -1:0]          rd_dat_a   , //ONLY RAM_DUAL_TYPE set "true"

  input                                             clk_b      , 
  input                                             rst_b      , 
  input                                             enb        , //Must be high when in read or write operations
  input                                             web        , //high in write operation,ONLY RAM_DUAL_TYPE set "true"
  input                [ADDR_WIDTH_B -1:0]          addrb      , 
  input                [DATA_WITDH_B -1:0]          wr_dat_b   , //ONLY RAM_DUAL_TYPE set "true"
  output                                            rd_vld_b   , 
  output               [DATA_WITDH_B -1:0]          rd_dat_b
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam     CLOCKING_MODE = (CLK_TYPE == "async") ? "independent_clock" :
                               (CLK_TYPE == "sync" ) ? "common_clock" : "error" ; 
localparam     MEMORY_SIZE   = (RAM_DEPTH_MST == "A") ? DATA_WITDH_A*RAM_DEPTH :
                               (RAM_DEPTH_MST == "B") ? DATA_WITDH_B*RAM_DEPTH : 0;

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg [READ_DLY_A-1:0]  s_rd_vld_dly_a ='d0;
reg [READ_DLY_B-1:0]  s_rd_vld_dly_b ='d0;

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire rd_en_a;
wire rd_en_b;

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

generate
  if((PLATFORM == "amd") && (RAM_DUAL_TYPE == "simple")) begin
   xpm_memory_sdpram #(
     .ADDR_WIDTH_A            ( ADDR_WIDTH_A     ),// DECIMAL
     .ADDR_WIDTH_B            ( ADDR_WIDTH_B     ),// DECIMAL
     .AUTO_SLEEP_TIME         ( 0                ),// DECIMAL
     .BYTE_WRITE_WIDTH_A      ( DATA_WITDH_A     ),// DECIMAL
     .CASCADE_HEIGHT          ( 0                ),// DECIMAL
     .CLOCKING_MODE           ( CLOCKING_MODE    ),// String
     .ECC_MODE                ( "no_ecc"         ),// String
     .MEMORY_INIT_FILE        ( MEMORY_INIT_FILE ),// String
     .MEMORY_INIT_PARAM       ( "0"              ),// String
     .MEMORY_OPTIMIZATION     ( "true"           ),// String
     .MEMORY_PRIMITIVE        ( RAM_TYPE         ),// String
     .MEMORY_SIZE             ( MEMORY_SIZE      ),// DECIMAL
     .MESSAGE_CONTROL         ( 0                ),// DECIMAL
     .READ_DATA_WIDTH_B       ( DATA_WITDH_B     ),// DECIMAL
     .READ_LATENCY_B          ( READ_DLY_B       ),// DECIMAL
     .READ_RESET_VALUE_B      ( "0"              ),// String
     .RST_MODE_A              ( "SYNC"           ),// String
     .RST_MODE_B              ( "SYNC"           ),// String
     .SIM_ASSERT_CHK          ( 0                ),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
     .USE_EMBEDDED_CONSTRAINT ( 1                ),// DECIMAL
     .USE_MEM_INIT            ( 1                ),// DECIMAL
     .WAKEUP_TIME             ( "disable_sleep"  ),// String
     .WRITE_DATA_WIDTH_A      ( DATA_WITDH_A     ),// DECIMAL
     .WRITE_MODE_B            ( "no_change"      ) // String
   )
   xpm_memory_sdpram_inst (
      .dbiterrb(),             // 1-bit output: Status signal to indicate double bit error occurrence
                                       // on the data output of port B.

      .doutb(rd_dat_b),                   // READ_DATA_WIDTH_B-bit output: Data output for port B read operations.
      .sbiterrb(),             // 1-bit output: Status signal to indicate single bit error occurrence
                                       // on the data output of port B.

      .addra(addra),                   // ADDR_WIDTH_A-bit input: Address for port A write operations.
      .addrb(addrb),                   // ADDR_WIDTH_B-bit input: Address for port B read operations.
      .clka(clk_a),                     // 1-bit input: Clock signal for port A. Also clocks port B when
                                       // parameter CLOCKING_MODE is "common_clock".

      .clkb(clk_b),                     // 1-bit input: Clock signal for port B when parameter CLOCKING_MODE is
                                       // "independent_clock". Unused when parameter CLOCKING_MODE is
                                       // "common_clock".

      .dina(wr_dat_a),                     // WRITE_DATA_WIDTH_A-bit input: Data input for port A write operations.
      .ena(ena),                       // 1-bit input: Memory enable signal for port A. Must be high on clock
                                       // cycles when write operations are initiated. Pipelined internally.

      .enb(enb),                       // 1-bit input: Memory enable signal for port B. Must be high on clock
                                       // cycles when read operations are initiated. Pipelined internally.

      .injectdbiterra('d0), // 1-bit input: Controls double bit error injection on input data when
                                       // ECC enabled (Error injection capability is not available in
                                       // "decode_only" mode).

      .injectsbiterra('d0), // 1-bit input: Controls single bit error injection on input data when
                                       // ECC enabled (Error injection capability is not available in
                                       // "decode_only" mode).

      .regceb('d1),                 // 1-bit input: Clock Enable for the last register stage on the output
                                       // data path.

      .rstb(rst_b),                     // 1-bit input: Reset signal for the final port B output register stage.
                                       // Synchronously resets output port doutb to the value specified by
                                       // parameter READ_RESET_VALUE_B.

      .sleep(sleep),                   // 1-bit input: sleep signal to enable the dynamic power saving feature.
      .wea(wea)                        // WRITE_DATA_WIDTH_A/BYTE_WRITE_WIDTH_A-bit input: Write enable vector
                                       // for port A input data port dina. 1 bit wide when word-wide writes are
                                       // used. In byte-wide write configurations, each bit controls the
                                       // writing one byte of dina to address addra. For example, to
                                       // synchronously write only bits [15-8] of dina when WRITE_DATA_WIDTH_A
                                       // is 32, wea would be 4'b0010.

   );

  end
  else if((PLATFORM == "amd") && (RAM_DUAL_TYPE == "ture")) begin

   xpm_memory_tdpram #(
     .ADDR_WIDTH_A            ( ADDR_WIDTH_A     ),// DECIMAL
     .ADDR_WIDTH_B            ( ADDR_WIDTH_B     ),// DECIMAL
     .AUTO_SLEEP_TIME         ( 0                ),// DECIMAL
     .BYTE_WRITE_WIDTH_A      ( DATA_WITDH_A     ),// DECIMAL
     .BYTE_WRITE_WIDTH_B      ( DATA_WITDH_B     ),// DECIMAL
     .CASCADE_HEIGHT          ( 0                ),// DECIMAL
     .CLOCKING_MODE           ( CLOCKING_MODE    ),// String
     .ECC_MODE                ( "no_ecc"         ),// String
     .MEMORY_INIT_FILE        ( MEMORY_INIT_FILE ),// String
     .MEMORY_INIT_PARAM       ( "0"              ),// String
     .MEMORY_OPTIMIZATION     ( "true"           ),// String
     .MEMORY_PRIMITIVE        ( RAM_TYPE         ),// String
     .MEMORY_SIZE             ( MEMORY_SIZE      ),// DECIMAL
     .MESSAGE_CONTROL         ( 0                ),// DECIMAL
     .READ_DATA_WIDTH_A       ( DATA_WITDH_A     ),// DECIMAL
     .READ_DATA_WIDTH_B       ( DATA_WITDH_B     ),// DECIMAL
     .READ_LATENCY_A          ( READ_DLY_A       ),// DECIMAL
     .READ_LATENCY_B          ( READ_DLY_B       ),// DECIMAL
     .READ_RESET_VALUE_A      ( "0"              ),// String
     .READ_RESET_VALUE_B      ( "0"              ),// String
     .RST_MODE_A              ( "SYNC"           ),// String
     .RST_MODE_B              ( "SYNC"           ),// String
     .SIM_ASSERT_CHK          ( 0                ),// DECIMAL; 0=disable simulation messages, 1=enable simulation messages
     .USE_EMBEDDED_CONSTRAINT ( 1                ),// DECIMAL
     .USE_MEM_INIT            ( 1                ),// DECIMAL
     .WAKEUP_TIME             ( "disable_sleep"  ),// String
     .WRITE_DATA_WIDTH_A      ( DATA_WITDH_A     ),// DECIMAL
     .WRITE_DATA_WIDTH_B      ( DATA_WITDH_B     ),// DECIMAL
     .WRITE_MODE_A            ( "no_change"      ),// String
     .WRITE_MODE_B            ( "no_change"      ) // String
   )
   xpm_memory_tdpram_inst (
      .dbiterra(),             // 1-bit output: Status signal to indicate double bit error occurrence
                                       // on the data output of port A.

      .dbiterrb(),             // 1-bit output: Status signal to indicate double bit error occurrence
                                       // on the data output of port A.

      .douta(rd_dat_a),                   // READ_DATA_WIDTH_A-bit output: Data output for port A read operations.
      .doutb(rd_dat_b),                   // READ_DATA_WIDTH_B-bit output: Data output for port B read operations.
      .sbiterra(),             // 1-bit output: Status signal to indicate single bit error occurrence
                                       // on the data output of port A.

      .sbiterrb(),             // 1-bit output: Status signal to indicate single bit error occurrence
                                       // on the data output of port B.

      .addra(addra),                   // ADDR_WIDTH_A-bit input: Address for port A write and read operations.
      .addrb(addrb),                   // ADDR_WIDTH_B-bit input: Address for port B write and read operations.
      .clka(clk_a),                     // 1-bit input: Clock signal for port A. Also clocks port B when
                                       // parameter CLOCKING_MODE is "common_clock".

      .clkb(clk_b),                     // 1-bit input: Clock signal for port B when parameter CLOCKING_MODE is
                                       // "independent_clock". Unused when parameter CLOCKING_MODE is
                                       // "common_clock".

      .dina(wr_dat_a),                     // WRITE_DATA_WIDTH_A-bit input: Data input for port A write operations.
      .dinb(wr_dat_b),                     // WRITE_DATA_WIDTH_B-bit input: Data input for port B write operations.
      .ena(ena),                       // 1-bit input: Memory enable signal for port A. Must be high on clock
                                       // cycles when read or write operations are initiated. Pipelined
                                       // internally.

      .enb(enb),                       // 1-bit input: Memory enable signal for port B. Must be high on clock
                                       // cycles when read or write operations are initiated. Pipelined
                                       // internally.

      .injectdbiterra('d0), // 1-bit input: Controls double bit error injection on input data when
                                       // ECC enabled (Error injection capability is not available in
                                       // "decode_only" mode).

      .injectdbiterrb('d0), // 1-bit input: Controls double bit error injection on input data when
                                       // ECC enabled (Error injection capability is not available in
                                       // "decode_only" mode).

      .injectsbiterra('d0), // 1-bit input: Controls single bit error injection on input data when
                                       // ECC enabled (Error injection capability is not available in
                                       // "decode_only" mode).

      .injectsbiterrb('d0), // 1-bit input: Controls single bit error injection on input data when
                                       // ECC enabled (Error injection capability is not available in
                                       // "decode_only" mode).

      .regcea('d1),                 // 1-bit input: Clock Enable for the last register stage on the output
                                       // data path.

      .regceb('d1),                 // 1-bit input: Clock Enable for the last register stage on the output
                                       // data path.

      .rsta(rst_a),                     // 1-bit input: Reset signal for the final port A output register stage.
                                       // Synchronously resets output port douta to the value specified by
                                       // parameter READ_RESET_VALUE_A.

      .rstb(rst_b),                     // 1-bit input: Reset signal for the final port B output register stage.
                                       // Synchronously resets output port doutb to the value specified by
                                       // parameter READ_RESET_VALUE_B.

      .sleep('d0),                   // 1-bit input: sleep signal to enable the dynamic power saving feature.
      .wea(wea),                       // WRITE_DATA_WIDTH_A/BYTE_WRITE_WIDTH_A-bit input: Write enable vector
                                       // for port A input data port dina. 1 bit wide when word-wide writes are
                                       // used. In byte-wide write configurations, each bit controls the
                                       // writing one byte of dina to address addra. For example, to
                                       // synchronously write only bits [15-8] of dina when WRITE_DATA_WIDTH_A
                                       // is 32, wea would be 4'b0010.

      .web(web)                        // WRITE_DATA_WIDTH_B/BYTE_WRITE_WIDTH_B-bit input: Write enable vector
                                       // for port B input data port dinb. 1 bit wide when word-wide writes are
                                       // used. In byte-wide write configurations, each bit controls the
                                       // writing one byte of dinb to address addrb. For example, to
                                       // synchronously write only bits [15-8] of dinb when WRITE_DATA_WIDTH_B
                                       // is 32, web would be 4'b0010.

   );
  end
  else if(PLATFORM == "gowin") begin
  end
endgenerate


//[1]
assign  rd_en_a = ena & (~wea);

generate
  if((RAM_DUAL_TYPE=="ture") && (READ_DLY_A==0)) begin
    assign  rd_vld_a = rd_en_a;
  end
  else if(RAM_DUAL_TYPE=="ture") begin

    //[READ_DLY_A]
    always@(posedge clk_a)
    begin
      if(rst_a)
      begin
        s_rd_vld_dly_a <= 'd0;
      end
      else 
      begin
        s_rd_vld_dly_a <= {s_rd_vld_dly_a[0 +: READ_DLY_A-1] ,rd_en_a};
      end
    end
    
    assign  rd_vld_a = s_rd_vld_dly_a[READ_DLY_A-1];

  end
  else begin
  end
endgenerate

//[1]
assign  rd_en_b = enb & (~web);

generate
  if(READ_DLY_B==0) begin
    assign  rd_vld_b = rd_en_b;
  end
  else begin

    //[READ_DLY_B]
    always@(posedge clk_b)
    begin
      if(rst_b)
      begin
        s_rd_vld_dly_b <= 'd0;
      end
      else 
      begin
        s_rd_vld_dly_b <= {s_rd_vld_dly_b[0 +: READ_DLY_B-1] ,rd_en_b};
      end
    end
    
    assign  rd_vld_b = s_rd_vld_dly_b[READ_DLY_B-1];

  end
endgenerate

endmodule 
