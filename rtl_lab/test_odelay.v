//////////////////////////////////////////////////////////////
//Company:      hikvision
//Engineer:     yanruqi
// 
//Created Time: 2024/12/07 00:44
//File Name:    test_add.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.5 , Initial Version
//Additional Comments
////////////////////////////////////////////////////////////
module test_odelay
#(
  parameter          P_DW = 16 

)
(
  input  wire                         clk   , 
  input  wire                         rst   , 

  input  wire                         a     , 
  input  wire                         b     , 

output odelay

);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                          r_logic = 'd0 ; 


//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire dly1;

//************************************ inst port ************************************//

//************************************ inst port ************************************//

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//##[1]
always@(posedge clk) begin
  if(rst) begin
    r_logic <= 'd0;
  end
  else begin
    r_logic <= ((~a) | b) & ((~b) | a);
  end
end

   (* IODELAY_GROUP = "grop1" *) // Specifies group name for associated IDELAYs/ODELAYs and IDELAYCTRL

   IDELAYCTRL IDELAYCTRL_inst (
      .RDY(),       // 1-bit output: Ready output
      .REFCLK(clk), // 1-bit input: Reference clock input
      .RST(rst)        // 1-bit input: Active high reset input
   );




   (* IODELAY_GROUP = "grop1" *) // Specifies group name for associated IDELAYs/ODELAYs and IDELAYCTRL

   ODELAYE2 #(
      .CINVCTRL_SEL("FALSE"),          // Enable dynamic clock inversion (FALSE, TRUE)
      .DELAY_SRC("ODATAIN"),           // Delay input (ODATAIN, CLKIN)
      .HIGH_PERFORMANCE_MODE("FALSE"), // Reduced jitter ("TRUE"), Reduced power ("FALSE")
      .ODELAY_TYPE("FIXED"),           // FIXED, VARIABLE, VAR_LOAD, VAR_LOAD_PIPE
      .ODELAY_VALUE(21),                // Output delay tap setting (0-31)
      .PIPE_SEL("FALSE"),              // Select pipelined mode, FALSE, TRUE
      .REFCLK_FREQUENCY(200.0),        // IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0).
      .SIGNAL_PATTERN("DATA")          // DATA, CLOCK input signal
   )
   ODELAYE2_inst (
      .CNTVALUEOUT(), // 5-bit output: Counter value output
      .DATAOUT(dly1),         // 1-bit output: Delayed data/clock output
      .C(clk),                     // 1-bit input: Clock input
      .CE(1'd0),                   // 1-bit input: Active high enable increment/decrement input
      .CINVCTRL(1'd0),       // 1-bit input: Dynamic clock inversion input
      .CLKIN(1'd0),             // 1-bit input: Clock delay input
      .CNTVALUEIN('d0),   // 5-bit input: Counter value input
      .INC('d0),                 // 1-bit input: Increment / Decrement tap delay input
      .LD('d0),                   // 1-bit input: Loads ODELAY_VALUE tap delay in VARIABLE mode, in VAR_LOAD or
                                 // VAR_LOAD_PIPE mode, loads the value of CNTVALUEIN

      .LDPIPEEN('d0),       // 1-bit input: Enables the pipeline register to load data
      .ODATAIN(r_logic),         // 1-bit input: Output delay data input
      .REGRST(rst)            // 1-bit input: Active-high reset tap-delay input
   );

   ODELAYE2 #(
      .CINVCTRL_SEL("FALSE"),          // Enable dynamic clock inversion (FALSE, TRUE)
      .DELAY_SRC("ODATAIN"),           // Delay input (ODATAIN, CLKIN)
      .HIGH_PERFORMANCE_MODE("FALSE"), // Reduced jitter ("TRUE"), Reduced power ("FALSE")
      .ODELAY_TYPE("FIXED"),           // FIXED, VARIABLE, VAR_LOAD, VAR_LOAD_PIPE
      .ODELAY_VALUE(21),                // Output delay tap setting (0-31)
      .PIPE_SEL("FALSE"),              // Select pipelined mode, FALSE, TRUE
      .REFCLK_FREQUENCY(200.0),        // IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0).
      .SIGNAL_PATTERN("DATA")          // DATA, CLOCK input signal
   )
   ODELAYE2_2 (
      .CNTVALUEOUT(), // 5-bit output: Counter value output
      .DATAOUT(odelay),         // 1-bit output: Delayed data/clock output
      .C(clk),                     // 1-bit input: Clock input
      .CE(1'd0),                   // 1-bit input: Active high enable increment/decrement input
      .CINVCTRL(1'd0),       // 1-bit input: Dynamic clock inversion input
      .CLKIN(1'd0),             // 1-bit input: Clock delay input
      .CNTVALUEIN('d0),   // 5-bit input: Counter value input
      .INC('d0),                 // 1-bit input: Increment / Decrement tap delay input
      .LD('d0),                   // 1-bit input: Loads ODELAY_VALUE tap delay in VARIABLE mode, in VAR_LOAD or
                                 // VAR_LOAD_PIPE mode, loads the value of CNTVALUEIN

      .LDPIPEEN('d0),       // 1-bit input: Enables the pipeline register to load data
      .ODATAIN(dly1),         // 1-bit input: Output delay data input
      .REGRST(rst)            // 1-bit input: Active-high reset tap-delay input
   );

endmodule 
