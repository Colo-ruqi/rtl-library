
//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
// Company:
// Engineer:
// Create Date:    16:58 6/26/2019 
// Design Name: 
// Module Name:    cbb_dsp_func
// Project Name:   
// Target Devices: 7series, UltraScale, UltraScale+
// Tool versions:  VIVADO 2018.2
// Description:    
//    Basic signed math function unit based on 1 or several DSP slices. 
//    Coding based on primitives for better portability.
//
//    FUNC_MODE:
//    0.Multiplier based on 1 DSP, valid bit width info: 25x18->48 (E1) 27x18->48 (E2)
//      Latency: A:B->P support 3 options: 1, 2, 3 cycles.
//    1.Multiplier based on 2 DSP, valid bit width info: 42x18->60 (E1) 44x18->62 (E2)
//      Latency: A:B->P support 3 options: 2, 3, 4 cycles.
//    2.Multiplier based on 2 DSP, valid bit width info: 25x35->60 (E1) 27x35->62 (E2)
//      Latency: A:B->P support 3 options: 2, 3, 4 cycles. 
//    3.Multiply-adder based on 1 DSP, valid bit-width info: 25x18+47->48 (E1) 27x18+47->48 (E2)
//      Latency: A:B->P 3cycles, C->P 2cycles
//    4.Multiply-adder based on 2 DSP, valid bit-width info: 42x18+47->60 (E1) 44x18+47->62 (E2)
//      Latency: A:B->P 4cycles, C->P 3cycles
//    5.Multiply-adder based on 2 DSP, valid bit-width info: 25x35+47->60 (E1) 27x35+47->62 (E2)
//      Latency: A:B->P 4cycles, C->P 3cycles
//    6.Preadd-multiply-adder based on 1 DSP, valid bit-width info: (24+24)x18+47->48 (E1) (26+26)x18+47->48 (E2)
//      Latency: A:B:D->P 3cycles, C->P 2cycles
//    7.Four 12bit-adder based on 1 DSP, valid bit-width info: {30,18}+48->52
//      Latency: A:B:C->P support 2 options: 1, 2 cycles.
//    8.To be updated...
//
//    DSP48E2 only exist on Ultrascale or UltraScale+ devices.
//
// Dependencies: 
//    
// Revision: 
// Revision 1.00 - File Created
// Additional Comments: 
//
//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

module cbb_dsp_func
#(
  parameter FUNC_MODE     = 0         , // support 0~7
  parameter DSP_TYPE      = "E1"      , // support "E1","E2"
  parameter LATENCY       = 1         , // calc_latency can be modified in some FUNC_MODE. See comments above.
  parameter A_WIDTH       = (FUNC_MODE == 0) ? (25 + 2*(DSP_TYPE == "E2")) :
                            (FUNC_MODE == 1) ? (42 + 2*(DSP_TYPE == "E2")) :
                            (FUNC_MODE == 2) ? (25 + 2*(DSP_TYPE == "E2")) :
                            (FUNC_MODE == 3) ? (25 + 2*(DSP_TYPE == "E2")) :
                            (FUNC_MODE == 4) ? (42 + 2*(DSP_TYPE == "E2")) :
                            (FUNC_MODE == 5) ? (25 + 2*(DSP_TYPE == "E2")) :
                            (FUNC_MODE == 6) ? (24 + 2*(DSP_TYPE == "E2")) :             
                            (FUNC_MODE == 7) ? (30) : 30,
  parameter B_WIDTH       = (FUNC_MODE == 0) ? 18 :                             
                            (FUNC_MODE == 1) ? 18 :
                            (FUNC_MODE == 2) ? 35 :
                            (FUNC_MODE == 3) ? 18 :
                            (FUNC_MODE == 4) ? 18 :
                            (FUNC_MODE == 5) ? 35 :
                            (FUNC_MODE == 6) ? 18 : 
                            (FUNC_MODE == 7) ? 18 : 18,
  parameter C_WIDTH       = (FUNC_MODE == 0) ? 48 :    
                            (FUNC_MODE == 1) ? 48 :
                            (FUNC_MODE == 2) ? 48 :
                            (FUNC_MODE == 3) ? 47 :
                            (FUNC_MODE == 4) ? 47 :
                            (FUNC_MODE == 5) ? 47 :
                            (FUNC_MODE == 6) ? 47 : 
                            (FUNC_MODE == 7) ? 48 : 48,
  parameter D_WIDTH       = (24 + 2*(DSP_TYPE == "E2")),
  parameter P_WIDTH       = (FUNC_MODE == 0) ? (48) :    
                            (FUNC_MODE == 1) ? (60 + 2*(DSP_TYPE == "E2")) :
                            (FUNC_MODE == 2) ? (60 + 2*(DSP_TYPE == "E2")) :
                            (FUNC_MODE == 3) ? (48) :
                            (FUNC_MODE == 4) ? (60 + 2*(DSP_TYPE == "E2")) :
                            (FUNC_MODE == 5) ? (60 + 2*(DSP_TYPE == "E2")) :
                            (FUNC_MODE == 6) ? (48) : 
                            (FUNC_MODE == 7) ? (52) : 48
)  
(
  input  			          clk ,
  input  [A_WIDTH-1:0] 	a   ,
  input  [B_WIDTH-1:0] 	b   ,
  input  [C_WIDTH-1:0]	c   ,
  input  [D_WIDTH-1:0]	d   ,
  output [P_WIDTH-1:0]	p		
);

localparam DSP_A_WIDTH = 30;
localparam DSP_B_WIDTH = 18;
localparam DSP_C_WIDTH = 48;
localparam DSP_D_WIDTH = 25 + 2*(DSP_TYPE == "E2");
localparam DSP_P_WIDTH = 48;
localparam DSP_SHIFT   = 17;

generate
  if(DSP_TYPE == "E1")
  begin : dsp_e1

    case(FUNC_MODE)
    0: // Multiplier based on 1 DSP, valid bit width info: 25x18->48 
    begin : mode0
        
      localparam OPTIONAL_REG0 = (LATENCY >= 2);
      localparam OPTIONAL_REG1 = (LATENCY == 3);
      localparam OPTIONAL_CE0  = (LATENCY >= 2);
      localparam OPTIONAL_CE1  = (LATENCY == 3);

      localparam A_SIGN_EXPAND = DSP_A_WIDTH - A_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a;
      wire [DSP_B_WIDTH-1:0] dsp_in_b;
      wire [DSP_P_WIDTH-1:0] dsp_out_p;  

      assign dsp_in_a = {{(A_SIGN_EXPAND){a[A_WIDTH-1]}},a};
      assign dsp_in_b = b;
      assign p = dsp_out_p;

      DSP48E1
      #(
        // Feature Control Attributes: Data Path Selection
        .A_INPUT               ("DIRECT"         ),     // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .B_INPUT               ("DIRECT"         ),     // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .USE_DPORT             ("FALSE"          ),     // Select D port usage (TRUE or FALSE)
        .USE_MULT              ("MULTIPLY"       ),     // Select multiplier usage ("MULTIPLY", "DYNAMIC", or "NONE")
        .USE_SIMD              ("ONE48"          ),     // SIMD selection ("ONE48", "TWO24", "FOUR12")
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET      ("NO_RESET"       ),     // "NO_RESET", "RESET_MATCH", "RESET_NOT_MATCH" 
        .MASK                  (48'h3fffffffffff ),     // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN               (48'h000000000000 ),     // 48-bit pattern match for pattern detect
        .SEL_MASK              ("MASK"           ),     // "C", "MASK", "ROUNDING_MODE1", "ROUNDING_MODE2" 
        .SEL_PATTERN           ("PATTERN"        ),     // Select pattern value ("PATTERN" or "C")
        .USE_PATTERN_DETECT    ("NO_PATDET"      ),     // Enable pattern detect ("PATDET" or "NO_PATDET")
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG              (OPTIONAL_REG1    ),     // Number of pipeline stages between A/ACIN and ACOUT (0, 1 or 2)
        .ADREG                 ('d0              ),     // Number of pipeline stages for pre-adder (0 or 1)
        .ALUMODEREG            ('d1              ),     // Number of pipeline stages for ALUMODE (0 or 1)
        .AREG                  (OPTIONAL_REG1    ),     // Number of pipeline stages for A (0, 1 or 2)
        .BCASCREG              (OPTIONAL_REG1    ),     // Number of pipeline stages between B/BCIN and BCOUT (0, 1 or 2)
        .BREG                  (OPTIONAL_REG1    ),     // Number of pipeline stages for B (0, 1 or 2)
        .CARRYINREG            ('d0              ),     // Number of pipeline stages for CARRYIN (0 or 1)
        .CARRYINSELREG         ('d0              ),     // Number of pipeline stages for CARRYINSEL (0 or 1)
        .CREG                  ('d0              ),     // Number of pipeline stages for C (0 or 1)
        .DREG                  ('d0              ),     // Number of pipeline stages for D (0 or 1)
        .INMODEREG             ('d1              ),     // Number of pipeline stages for INMODE (0 or 1)
        .MREG                  ('d1              ),     // Number of multiplier pipeline stages (0 or 1)
        .OPMODEREG             ('d1              ),     // Number of pipeline stages for OPMODE (0 or 1)
        .PREG                  (OPTIONAL_REG0    )      // Number of pipeline stages for P (0 or 1)
      )
      u_DSP48_E1 
      (
        // Cascade: 30-bit (each) output: Cascade Ports
        .ACOUT                 (                ),      // 30-bit output: A port cascade output
        .BCOUT                 (                ),      // 18-bit output: B port cascade output
        .CARRYCASCOUT          (                ),      // 1-bit output: Cascade carry output
        .MULTSIGNOUT           (                ),      // 1-bit output: Multiplier sign cascade output
        .PCOUT                 (                ),      // 48-bit output: Cascade output
        // Control: 1-bit (each) output: Control Inputs/Status Bits
        .OVERFLOW              (                ),      // 1-bit output: Overflow in add/acc output
        .PATTERNBDETECT        (                ),      // 1-bit output: Pattern bar detect output
        .PATTERNDETECT         (                ),      // 1-bit output: Pattern detect output
        .UNDERFLOW             (                ),      // 1-bit output: Underflow in add/acc output
        // Data: 4-bit (each) output: Data Ports
        .CARRYOUT              (                ),      // 4-bit output: Carry output
        .P                     (dsp_out_p       ),      // 48-bit output: Primary data output
        // Cascade: 30-bit (each) input: Cascade Ports
        .ACIN                  ('d0             ),      // 30-bit input: A cascade data input
        .BCIN                  ('d0             ),      // 18-bit input: B cascade input
        .CARRYCASCIN           ('d0             ),      // 1-bit input: Cascade carry input
        .MULTSIGNIN            ('d0             ),      // 1-bit input: Multiplier sign input
        .PCIN                  ('d0             ),      // 48-bit input: P cascade input
        // Control: 4-bit (each) input: Control Inputs/Status Bits
        .ALUMODE               ('d0             ),      // 4-bit input: ALU control input
        .CARRYINSEL            ('d0             ),      // 3-bit input: Carry select input
        .CLK                   (clk             ),      // 1-bit input: Clock input
        .INMODE                ('d0             ),      // 5-bit input: INMODE control input
        .OPMODE                ('h05        		),      // 7-bit input: Operation mode input
        // Data: 30-bit (each) input: Data Ports
        .A                     (dsp_in_a        ),      // 30-bit input: A data input
        .B                     (dsp_in_b        ),      // 18-bit input: B data input
        .C                     ('d0             ),      // 48-bit input: C data input
        .CARRYIN               ('d0             ),      // 1-bit input: Carry input signal
        .D                     ('d0             ),      // 25-bit input: D data input
        // Reset/Clock Enable: 1-bit (each) input: Reset/Clock Enable Inputs
        .CEA1                  ('d0             ),      // 1-bit input: Clock enable input for 1st stage AREG
        .CEA2                  (OPTIONAL_CE1    ),      // 1-bit input: Clock enable input for 2nd stage AREG
        .CEAD                  ('d0             ),      // 1-bit input: Clock enable input for ADREG
        .CEALUMODE             ('d1             ),      // 1-bit input: Clock enable input for ALUMODE
        .CEB1                  ('d0             ),      // 1-bit input: Clock enable input for 1st stage BREG
        .CEB2                  (OPTIONAL_CE1    ),      // 1-bit input: Clock enable input for 2nd stage BREG
        .CEC                   ('d0             ),      // 1-bit input: Clock enable input for CREG
        .CECARRYIN             ('d0             ),      // 1-bit input: Clock enable input for CARRYINREG
        .CECTRL                ('d1             ),      // 1-bit input: Clock enable input for OPMODEREG and CARRYINSELREG
        .CED                   ('d0             ),      // 1-bit input: Clock enable input for DREG
        .CEINMODE              ('d1             ),      // 1-bit input: Clock enable input for INMODEREG
        .CEM                   ('d1             ),      // 1-bit input: Clock enable input for MREG
        .CEP                   (OPTIONAL_CE0    ),      // 1-bit input: Clock enable input for PREG
        .RSTA                  ('d0             ),      // 1-bit input: Reset input for AREG
        .RSTALLCARRYIN         ('d0             ),      // 1-bit input: Reset input for CARRYINREG
        .RSTALUMODE            ('d0             ),      // 1-bit input: Reset input for ALUMODEREG
        .RSTB                  ('d0             ),      // 1-bit input: Reset input for BREG
        .RSTC                  ('d0             ),      // 1-bit input: Reset input for CREG
        .RSTCTRL               ('d0             ),      // 1-bit input: Reset input for OPMODEREG and CARRYINSELREG
        .RSTD                  ('d0             ),      // 1-bit input: Reset input for DREG and ADREG
        .RSTINMODE             ('d0             ),      // 1-bit input: Reset input for INMODEREG
        .RSTM                  ('d0             ),      // 1-bit input: Reset input for MREG
        .RSTP                  ('d0             )       // 1-bit input: Reset input for PREG
      ); 

    end
    1: // Multiplier based on 2 DSP, valid bit width info: 42x18->60 
    begin : mode1 
        
      localparam OPTIONAL_REG0_P0 = (LATENCY >= 3);
      localparam OPTIONAL_REG1_P0 = (LATENCY == 4);
      localparam OPTIONAL_REG_P1  = (LATENCY - 2);
      localparam OPTIONAL_CE0  = (LATENCY >= 3);
      localparam OPTIONAL_CE1  = (LATENCY == 4);

      localparam A_SIGN_EXPAND_P0 = DSP_A_WIDTH - DSP_SHIFT;
      localparam A_SIGN_EXPAND_P1 = DSP_A_WIDTH - (A_WIDTH-DSP_SHIFT);
      localparam P_PART0_WIDTH = DSP_SHIFT;
      localparam P_PART1_WIDTH = P_WIDTH - P_PART0_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a_p0;
      wire [DSP_A_WIDTH-1:0] dsp_in_a_p1;
      wire [DSP_B_WIDTH-1:0] dsp_in_b;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p0;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p1;
      wire [DSP_P_WIDTH-1:0] dsp_out_pcout_p0;

      reg  [P_PART0_WIDTH-1:0] p_part0 = 'd0;
      wire [P_PART1_WIDTH-1:0] p_part1      ;

      assign dsp_in_a_p0 = {{(A_SIGN_EXPAND_P0){1'b0}},a[DSP_SHIFT-1:0]};
      assign dsp_in_a_p1 = {{(A_SIGN_EXPAND_P1){a[A_WIDTH-1]}},a[A_WIDTH-1:DSP_SHIFT]};
      assign dsp_in_b    = b;
    
      always@(posedge clk)
      begin
        p_part0 <= dsp_out_p_p0[P_PART0_WIDTH-1:0];
      end
     
      assign p_part1 = dsp_out_p_p1[P_PART1_WIDTH-1:0];

      assign p = {p_part1,p_part0};  

      DSP48E1
      #(
        // Feature Control Attributes: Data Path Selection
        .A_INPUT               ("DIRECT"         ),     // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .B_INPUT               ("DIRECT"         ),     // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .USE_DPORT             ("FALSE"          ),     // Select D port usage (TRUE or FALSE)
        .USE_MULT              ("MULTIPLY"       ),     // Select multiplier usage ("MULTIPLY", "DYNAMIC", or "NONE")
        .USE_SIMD              ("ONE48"          ),     // SIMD selection ("ONE48", "TWO24", "FOUR12")
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET      ("NO_RESET"       ),     // "NO_RESET", "RESET_MATCH", "RESET_NOT_MATCH" 
        .MASK                  (48'h3fffffffffff ),     // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN               (48'h000000000000 ),     // 48-bit pattern match for pattern detect
        .SEL_MASK              ("MASK"           ),     // "C", "MASK", "ROUNDING_MODE1", "ROUNDING_MODE2" 
        .SEL_PATTERN           ("PATTERN"        ),     // Select pattern value ("PATTERN" or "C")
        .USE_PATTERN_DETECT    ("NO_PATDET"      ),     // Enable pattern detect ("PATDET" or "NO_PATDET")
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG              (OPTIONAL_REG0_P0 ),     // Number of pipeline stages between A/ACIN and ACOUT (0, 1 or 2)
        .ADREG                 ('d0              ),     // Number of pipeline stages for pre-adder (0 or 1)
        .ALUMODEREG            ('d1              ),     // Number of pipeline stages for ALUMODE (0 or 1)
        .AREG                  (OPTIONAL_REG0_P0 ),     // Number of pipeline stages for A (0, 1 or 2)
        .BCASCREG              (OPTIONAL_REG0_P0 ),     // Number of pipeline stages between B/BCIN and BCOUT (0, 1 or 2)
        .BREG                  (OPTIONAL_REG0_P0 ),     // Number of pipeline stages for B (0, 1 or 2)
        .CARRYINREG            ('d0              ),     // Number of pipeline stages for CARRYIN (0 or 1)
        .CARRYINSELREG         ('d0              ),     // Number of pipeline stages for CARRYINSEL (0 or 1)
        .CREG                  ('d0              ),     // Number of pipeline stages for C (0 or 1)
        .DREG                  ('d0              ),     // Number of pipeline stages for D (0 or 1)
        .INMODEREG             ('d1              ),     // Number of pipeline stages for INMODE (0 or 1)
        .MREG                  ('d1              ),     // Number of multiplier pipeline stages (0 or 1)
        .OPMODEREG             ('d1              ),     // Number of pipeline stages for OPMODE (0 or 1)
        .PREG                  (OPTIONAL_REG1_P0 )      // Number of pipeline stages for P (0 or 1)
      )
      u_DSP48_E1_p0 
      (
        // Cascade: 30-bit (each) output: Cascade Ports
        .ACOUT                 (                 ),      // 30-bit output: A port cascade output
        .BCOUT                 (                 ),      // 18-bit output: B port cascade output
        .CARRYCASCOUT          (                 ),      // 1-bit output: Cascade carry output
        .MULTSIGNOUT           (                 ),      // 1-bit output: Multiplier sign cascade output
        .PCOUT                 (dsp_out_pcout_p0 ),      // 48-bit output: Cascade output
        // Control: 1-bit (each) output: Control Inputs/Status Bits
        .OVERFLOW              (                 ),      // 1-bit output: Overflow in add/acc output
        .PATTERNBDETECT        (                 ),      // 1-bit output: Pattern bar detect output
        .PATTERNDETECT         (                 ),      // 1-bit output: Pattern detect output
        .UNDERFLOW             (                 ),      // 1-bit output: Underflow in add/acc output
        // Data: 4-bit (each) output: Data Ports
        .CARRYOUT              (                 ),      // 4-bit output: Carry output
        .P                     (dsp_out_p_p0     ),      // 48-bit output: Primary data output
        // Cascade: 30-bit (each) input: Cascade Ports
        .ACIN                  ('d0              ),      // 30-bit input: A cascade data input
        .BCIN                  ('d0              ),      // 18-bit input: B cascade input
        .CARRYCASCIN           ('d0              ),      // 1-bit input: Cascade carry input
        .MULTSIGNIN            ('d0              ),      // 1-bit input: Multiplier sign input
        .PCIN                  ('d0              ),      // 48-bit input: P cascade input
        // Control: 4-bit (each) input: Control Inputs/Status Bits
        .ALUMODE               ('d0              ),      // 4-bit input: ALU control input
        .CARRYINSEL            ('d0              ),      // 3-bit input: Carry select input
        .CLK                   (clk              ),      // 1-bit input: Clock input
        .INMODE                ('d0              ),      // 5-bit input: INMODE control input
        .OPMODE                ('h05        	   ),      // 7-bit input: Operation mode input
        // Data: 30-bit (each) input: Data Ports
        .A                     (dsp_in_a_p0      ),      // 30-bit input: A data input
        .B                     (dsp_in_b         ),      // 18-bit input: B data input
        .C                     ('d0              ),      // 48-bit input: C data input
        .CARRYIN               ('d0              ),      // 1-bit input: Carry input signal
        .D                     ('d0              ),      // 25-bit input: D data input
        // Reset/Clock Enable: 1-bit (each) input: Reset/Clock Enable Inputs
        .CEA1                  ('d0              ),      // 1-bit input: Clock enable input for 1st stage AREG
        .CEA2                  (OPTIONAL_CE0     ),      // 1-bit input: Clock enable input for 2nd stage AREG
        .CEAD                  ('d0              ),      // 1-bit input: Clock enable input for ADREG
        .CEALUMODE             ('d1              ),      // 1-bit input: Clock enable input for ALUMODE
        .CEB1                  ('d0              ),      // 1-bit input: Clock enable input for 1st stage BREG
        .CEB2                  (OPTIONAL_CE0     ),      // 1-bit input: Clock enable input for 2nd stage BREG
        .CEC                   ('d0              ),      // 1-bit input: Clock enable input for CREG
        .CECARRYIN             ('d0              ),      // 1-bit input: Clock enable input for CARRYINREG
        .CECTRL                ('d1              ),      // 1-bit input: Clock enable input for OPMODEREG and CARRYINSELREG
        .CED                   ('d0              ),      // 1-bit input: Clock enable input for DREG
        .CEINMODE              ('d1              ),      // 1-bit input: Clock enable input for INMODEREG
        .CEM                   ('d1              ),      // 1-bit input: Clock enable input for MREG
        .CEP                   (OPTIONAL_CE1     ),      // 1-bit input: Clock enable input for PREG
        .RSTA                  ('d0              ),      // 1-bit input: Reset input for AREG
        .RSTALLCARRYIN         ('d0              ),      // 1-bit input: Reset input for CARRYINREG
        .RSTALUMODE            ('d0              ),      // 1-bit input: Reset input for ALUMODEREG
        .RSTB                  ('d0              ),      // 1-bit input: Reset input for BREG
        .RSTC                  ('d0              ),      // 1-bit input: Reset input for CREG
        .RSTCTRL               ('d0              ),      // 1-bit input: Reset input for OPMODEREG and CARRYINSELREG
        .RSTD                  ('d0              ),      // 1-bit input: Reset input for DREG and ADREG
        .RSTINMODE             ('d0              ),      // 1-bit input: Reset input for INMODEREG
        .RSTM                  ('d0              ),      // 1-bit input: Reset input for MREG
        .RSTP                  ('d0              )       // 1-bit input: Reset input for PREG
      ); 

      DSP48E1
      #(
        // Feature Control Attributes: Data Path Selection
        .A_INPUT               ("DIRECT"         ),     // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .B_INPUT               ("DIRECT"         ),     // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .USE_DPORT             ("FALSE"          ),     // Select D port usage (TRUE or FALSE)
        .USE_MULT              ("MULTIPLY"       ),     // Select multiplier usage ("MULTIPLY", "DYNAMIC", or "NONE")
        .USE_SIMD              ("ONE48"          ),     // SIMD selection ("ONE48", "TWO24", "FOUR12")
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET      ("NO_RESET"       ),     // "NO_RESET", "RESET_MATCH", "RESET_NOT_MATCH" 
        .MASK                  (48'h3fffffffffff ),     // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN               (48'h000000000000 ),     // 48-bit pattern match for pattern detect
        .SEL_MASK              ("MASK"           ),     // "C", "MASK", "ROUNDING_MODE1", "ROUNDING_MODE2" 
        .SEL_PATTERN           ("PATTERN"        ),     // Select pattern value ("PATTERN" or "C")
        .USE_PATTERN_DETECT    ("NO_PATDET"      ),     // Enable pattern detect ("PATDET" or "NO_PATDET")
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG              (OPTIONAL_REG_P1  ),     // Number of pipeline stages between A/ACIN and ACOUT (0, 1 or 2)
        .ADREG                 ('d0              ),     // Number of pipeline stages for pre-adder (0 or 1)
        .ALUMODEREG            ('d1              ),     // Number of pipeline stages for ALUMODE (0 or 1)
        .AREG                  (OPTIONAL_REG_P1  ),     // Number of pipeline stages for A (0, 1 or 2)
        .BCASCREG              (OPTIONAL_REG_P1  ),     // Number of pipeline stages between B/BCIN and BCOUT (0, 1 or 2)
        .BREG                  (OPTIONAL_REG_P1  ),     // Number of pipeline stages for B (0, 1 or 2)
        .CARRYINREG            ('d0              ),     // Number of pipeline stages for CARRYIN (0 or 1)
        .CARRYINSELREG         ('d0              ),     // Number of pipeline stages for CARRYINSEL (0 or 1)
        .CREG                  ('d0              ),     // Number of pipeline stages for C (0 or 1)
        .DREG                  ('d0              ),     // Number of pipeline stages for D (0 or 1)
        .INMODEREG             ('d1              ),     // Number of pipeline stages for INMODE (0 or 1)
        .MREG                  ('d1              ),     // Number of multiplier pipeline stages (0 or 1)
        .OPMODEREG             ('d1              ),     // Number of pipeline stages for OPMODE (0 or 1)
        .PREG                  ('d1              )      // Number of pipeline stages for P (0 or 1)
      )
      u_DSP48_E1_p1 
      (
        // Cascade: 30-bit (each) output: Cascade Ports
        .ACOUT                 (                 ),      // 30-bit output: A port cascade output
        .BCOUT                 (                 ),      // 18-bit output: B port cascade output
        .CARRYCASCOUT          (                 ),      // 1-bit output: Cascade carry output
        .MULTSIGNOUT           (                 ),      // 1-bit output: Multiplier sign cascade output
        .PCOUT                 (                 ),      // 48-bit output: Cascade output
        // Control: 1-bit (each) output: Control Inputs/Status Bits
        .OVERFLOW              (                 ),      // 1-bit output: Overflow in add/acc output
        .PATTERNBDETECT        (                 ),      // 1-bit output: Pattern bar detect output
        .PATTERNDETECT         (                 ),      // 1-bit output: Pattern detect output
        .UNDERFLOW             (                 ),      // 1-bit output: Underflow in add/acc output
        // Data: 4-bit (each) output: Data Ports
        .CARRYOUT              (                 ),      // 4-bit output: Carry output
        .P                     (dsp_out_p_p1     ),      // 48-bit output: Primary data output
        // Cascade: 30-bit (each) input: Cascade Ports
        .ACIN                  ('d0              ),      // 30-bit input: A cascade data input
        .BCIN                  ('d0              ),      // 18-bit input: B cascade input
        .CARRYCASCIN           ('d0              ),      // 1-bit input: Cascade carry input
        .MULTSIGNIN            ('d0              ),      // 1-bit input: Multiplier sign input
        .PCIN                  (dsp_out_pcout_p0 ),      // 48-bit input: P cascade input
        // Control: 4-bit (each) input: Control Inputs/Status Bits
        .ALUMODE               ('d0              ),      // 4-bit input: ALU control input
        .CARRYINSEL            ('d0              ),      // 3-bit input: Carry select input
        .CLK                   (clk              ),      // 1-bit input: Clock input
        .INMODE                ('d0              ),      // 5-bit input: INMODE control input
        .OPMODE                ('h55        	   ),      // 7-bit input: Operation mode input
        // Data: 30-bit (each) input: Data Ports
        .A                     (dsp_in_a_p1      ),      // 30-bit input: A data input
        .B                     (dsp_in_b         ),      // 18-bit input: B data input
        .C                     ('d0              ),      // 48-bit input: C data input
        .CARRYIN               ('d0              ),      // 1-bit input: Carry input signal
        .D                     ('d0              ),      // 25-bit input: D data input
        // Reset/Clock Enable: 1-bit (each) input: Reset/Clock Enable Inputs
        .CEA1                  (OPTIONAL_CE1     ),      // 1-bit input: Clock enable input for 1st stage AREG
        .CEA2                  (OPTIONAL_CE0     ),      // 1-bit input: Clock enable input for 2nd stage AREG
        .CEAD                  ('d0              ),      // 1-bit input: Clock enable input for ADREG
        .CEALUMODE             ('d1              ),      // 1-bit input: Clock enable input for ALUMODE
        .CEB1                  (OPTIONAL_CE1     ),      // 1-bit input: Clock enable input for 1st stage BREG
        .CEB2                  (OPTIONAL_CE0     ),      // 1-bit input: Clock enable input for 2nd stage BREG
        .CEC                   ('d0              ),      // 1-bit input: Clock enable input for CREG
        .CECARRYIN             ('d0              ),      // 1-bit input: Clock enable input for CARRYINREG
        .CECTRL                ('d1              ),      // 1-bit input: Clock enable input for OPMODEREG and CARRYINSELREG
        .CED                   ('d0              ),      // 1-bit input: Clock enable input for DREG
        .CEINMODE              ('d1              ),      // 1-bit input: Clock enable input for INMODEREG
        .CEM                   ('d1              ),      // 1-bit input: Clock enable input for MREG
        .CEP                   ('d1              ),      // 1-bit input: Clock enable input for PREG
        .RSTA                  ('d0              ),      // 1-bit input: Reset input for AREG
        .RSTALLCARRYIN         ('d0              ),      // 1-bit input: Reset input for CARRYINREG
        .RSTALUMODE            ('d0              ),      // 1-bit input: Reset input for ALUMODEREG
        .RSTB                  ('d0              ),      // 1-bit input: Reset input for BREG
        .RSTC                  ('d0              ),      // 1-bit input: Reset input for CREG
        .RSTCTRL               ('d0              ),      // 1-bit input: Reset input for OPMODEREG and CARRYINSELREG
        .RSTD                  ('d0              ),      // 1-bit input: Reset input for DREG and ADREG
        .RSTINMODE             ('d0              ),      // 1-bit input: Reset input for INMODEREG
        .RSTM                  ('d0              ),      // 1-bit input: Reset input for MREG
        .RSTP                  ('d0              )       // 1-bit input: Reset input for PREG
      ); 

    end
    2: // Multiplier based on 2 DSP, valid bit width info: 25x35->60 
    begin : mode2
        
      localparam OPTIONAL_REG0_P0 = (LATENCY >= 3);
      localparam OPTIONAL_REG1_P0 = (LATENCY == 4);
      localparam OPTIONAL_REG_P1  = (LATENCY - 2);
      localparam OPTIONAL_CE0  = (LATENCY >= 3);
      localparam OPTIONAL_CE1  = (LATENCY == 4);

      localparam A_SIGN_EXPAND = DSP_A_WIDTH - A_WIDTH;
      localparam P_PART0_WIDTH = DSP_SHIFT;
      localparam P_PART1_WIDTH = P_WIDTH - P_PART0_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a;
      wire [DSP_B_WIDTH-1:0] dsp_in_b_p0;
      wire [DSP_B_WIDTH-1:0] dsp_in_b_p1;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p0;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p1;
      wire [DSP_P_WIDTH-1:0] dsp_out_pcout_p0;

      reg  [P_PART0_WIDTH-1:0] p_part0 = 'd0;
      wire [P_PART1_WIDTH-1:0] p_part1      ;     

      assign dsp_in_a    = {{(A_SIGN_EXPAND){a[A_WIDTH-1]}},a};
      assign dsp_in_b_p0 = {1'b0,b[DSP_SHIFT-1:0]};
      assign dsp_in_b_p1 = b[B_WIDTH-1:DSP_SHIFT];
   
      always@(posedge clk)
      begin
        p_part0 <= dsp_out_p_p0[P_PART0_WIDTH-1:0];
      end
     
      assign p_part1 = dsp_out_p_p1[P_PART1_WIDTH-1:0];

      assign p = {p_part1,p_part0};  

      DSP48E1
      #(
        // Feature Control Attributes: Data Path Selection
        .A_INPUT               ("DIRECT"         ),     // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .B_INPUT               ("DIRECT"         ),     // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .USE_DPORT             ("FALSE"          ),     // Select D port usage (TRUE or FALSE)
        .USE_MULT              ("MULTIPLY"       ),     // Select multiplier usage ("MULTIPLY", "DYNAMIC", or "NONE")
        .USE_SIMD              ("ONE48"          ),     // SIMD selection ("ONE48", "TWO24", "FOUR12")
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET      ("NO_RESET"       ),     // "NO_RESET", "RESET_MATCH", "RESET_NOT_MATCH" 
        .MASK                  (48'h3fffffffffff ),     // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN               (48'h000000000000 ),     // 48-bit pattern match for pattern detect
        .SEL_MASK              ("MASK"           ),     // "C", "MASK", "ROUNDING_MODE1", "ROUNDING_MODE2" 
        .SEL_PATTERN           ("PATTERN"        ),     // Select pattern value ("PATTERN" or "C")
        .USE_PATTERN_DETECT    ("NO_PATDET"      ),     // Enable pattern detect ("PATDET" or "NO_PATDET")
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG              (OPTIONAL_REG0_P0 ),     // Number of pipeline stages between A/ACIN and ACOUT (0, 1 or 2)
        .ADREG                 ('d0              ),     // Number of pipeline stages for pre-adder (0 or 1)
        .ALUMODEREG            ('d1              ),     // Number of pipeline stages for ALUMODE (0 or 1)
        .AREG                  (OPTIONAL_REG0_P0 ),     // Number of pipeline stages for A (0, 1 or 2)
        .BCASCREG              (OPTIONAL_REG0_P0 ),     // Number of pipeline stages between B/BCIN and BCOUT (0, 1 or 2)
        .BREG                  (OPTIONAL_REG0_P0 ),     // Number of pipeline stages for B (0, 1 or 2)
        .CARRYINREG            ('d0              ),     // Number of pipeline stages for CARRYIN (0 or 1)
        .CARRYINSELREG         ('d0              ),     // Number of pipeline stages for CARRYINSEL (0 or 1)
        .CREG                  ('d0              ),     // Number of pipeline stages for C (0 or 1)
        .DREG                  ('d0              ),     // Number of pipeline stages for D (0 or 1)
        .INMODEREG             ('d1              ),     // Number of pipeline stages for INMODE (0 or 1)
        .MREG                  ('d1              ),     // Number of multiplier pipeline stages (0 or 1)
        .OPMODEREG             ('d1              ),     // Number of pipeline stages for OPMODE (0 or 1)
        .PREG                  (OPTIONAL_REG1_P0 )      // Number of pipeline stages for P (0 or 1)
      )
      u_DSP48_E1_p0 
      (
        // Cascade: 30-bit (each) output: Cascade Ports
        .ACOUT                 (                 ),      // 30-bit output: A port cascade output
        .BCOUT                 (                 ),      // 18-bit output: B port cascade output
        .CARRYCASCOUT          (                 ),      // 1-bit output: Cascade carry output
        .MULTSIGNOUT           (                 ),      // 1-bit output: Multiplier sign cascade output
        .PCOUT                 (dsp_out_pcout_p0 ),      // 48-bit output: Cascade output
        // Control: 1-bit (each) output: Control Inputs/Status Bits
        .OVERFLOW              (                 ),      // 1-bit output: Overflow in add/acc output
        .PATTERNBDETECT        (                 ),      // 1-bit output: Pattern bar detect output
        .PATTERNDETECT         (                 ),      // 1-bit output: Pattern detect output
        .UNDERFLOW             (                 ),      // 1-bit output: Underflow in add/acc output
        // Data: 4-bit (each) output: Data Ports
        .CARRYOUT              (                 ),      // 4-bit output: Carry output
        .P                     (dsp_out_p_p0     ),      // 48-bit output: Primary data output
        // Cascade: 30-bit (each) input: Cascade Ports
        .ACIN                  ('d0              ),      // 30-bit input: A cascade data input
        .BCIN                  ('d0              ),      // 18-bit input: B cascade input
        .CARRYCASCIN           ('d0              ),      // 1-bit input: Cascade carry input
        .MULTSIGNIN            ('d0              ),      // 1-bit input: Multiplier sign input
        .PCIN                  ('d0              ),      // 48-bit input: P cascade input
        // Control: 4-bit (each) input: Control Inputs/Status Bits
        .ALUMODE               ('d0              ),      // 4-bit input: ALU control input
        .CARRYINSEL            ('d0              ),      // 3-bit input: Carry select input
        .CLK                   (clk              ),      // 1-bit input: Clock input
        .INMODE                ('d0              ),      // 5-bit input: INMODE control input
        .OPMODE                ('h05        	   ),      // 7-bit input: Operation mode input
        // Data: 30-bit (each) input: Data Ports
        .A                     (dsp_in_a         ),      // 30-bit input: A data input
        .B                     (dsp_in_b_p0      ),      // 18-bit input: B data input
        .C                     ('d0              ),      // 48-bit input: C data input
        .CARRYIN               ('d0              ),      // 1-bit input: Carry input signal
        .D                     ('d0              ),      // 25-bit input: D data input
        // Reset/Clock Enable: 1-bit (each) input: Reset/Clock Enable Inputs
        .CEA1                  ('d0              ),      // 1-bit input: Clock enable input for 1st stage AREG
        .CEA2                  (OPTIONAL_CE0     ),      // 1-bit input: Clock enable input for 2nd stage AREG
        .CEAD                  ('d0              ),      // 1-bit input: Clock enable input for ADREG
        .CEALUMODE             ('d1              ),      // 1-bit input: Clock enable input for ALUMODE
        .CEB1                  ('d0              ),      // 1-bit input: Clock enable input for 1st stage BREG
        .CEB2                  (OPTIONAL_CE0     ),      // 1-bit input: Clock enable input for 2nd stage BREG
        .CEC                   ('d0              ),      // 1-bit input: Clock enable input for CREG
        .CECARRYIN             ('d0              ),      // 1-bit input: Clock enable input for CARRYINREG
        .CECTRL                ('d1              ),      // 1-bit input: Clock enable input for OPMODEREG and CARRYINSELREG
        .CED                   ('d0              ),      // 1-bit input: Clock enable input for DREG
        .CEINMODE              ('d1              ),      // 1-bit input: Clock enable input for INMODEREG
        .CEM                   ('d1              ),      // 1-bit input: Clock enable input for MREG
        .CEP                   (OPTIONAL_CE1     ),      // 1-bit input: Clock enable input for PREG
        .RSTA                  ('d0              ),      // 1-bit input: Reset input for AREG
        .RSTALLCARRYIN         ('d0              ),      // 1-bit input: Reset input for CARRYINREG
        .RSTALUMODE            ('d0              ),      // 1-bit input: Reset input for ALUMODEREG
        .RSTB                  ('d0              ),      // 1-bit input: Reset input for BREG
        .RSTC                  ('d0              ),      // 1-bit input: Reset input for CREG
        .RSTCTRL               ('d0              ),      // 1-bit input: Reset input for OPMODEREG and CARRYINSELREG
        .RSTD                  ('d0              ),      // 1-bit input: Reset input for DREG and ADREG
        .RSTINMODE             ('d0              ),      // 1-bit input: Reset input for INMODEREG
        .RSTM                  ('d0              ),      // 1-bit input: Reset input for MREG
        .RSTP                  ('d0              )       // 1-bit input: Reset input for PREG
      ); 

      DSP48E1
      #(
        // Feature Control Attributes: Data Path Selection
        .A_INPUT               ("DIRECT"         ),     // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .B_INPUT               ("DIRECT"         ),     // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .USE_DPORT             ("FALSE"          ),     // Select D port usage (TRUE or FALSE)
        .USE_MULT              ("MULTIPLY"       ),     // Select multiplier usage ("MULTIPLY", "DYNAMIC", or "NONE")
        .USE_SIMD              ("ONE48"          ),     // SIMD selection ("ONE48", "TWO24", "FOUR12")
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET      ("NO_RESET"       ),     // "NO_RESET", "RESET_MATCH", "RESET_NOT_MATCH" 
        .MASK                  (48'h3fffffffffff ),     // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN               (48'h000000000000 ),     // 48-bit pattern match for pattern detect
        .SEL_MASK              ("MASK"           ),     // "C", "MASK", "ROUNDING_MODE1", "ROUNDING_MODE2" 
        .SEL_PATTERN           ("PATTERN"        ),     // Select pattern value ("PATTERN" or "C")
        .USE_PATTERN_DETECT    ("NO_PATDET"      ),     // Enable pattern detect ("PATDET" or "NO_PATDET")
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG              (OPTIONAL_REG_P1  ),     // Number of pipeline stages between A/ACIN and ACOUT (0, 1 or 2)
        .ADREG                 ('d0              ),     // Number of pipeline stages for pre-adder (0 or 1)
        .ALUMODEREG            ('d1              ),     // Number of pipeline stages for ALUMODE (0 or 1)
        .AREG                  (OPTIONAL_REG_P1  ),     // Number of pipeline stages for A (0, 1 or 2)
        .BCASCREG              (OPTIONAL_REG_P1  ),     // Number of pipeline stages between B/BCIN and BCOUT (0, 1 or 2)
        .BREG                  (OPTIONAL_REG_P1  ),     // Number of pipeline stages for B (0, 1 or 2)
        .CARRYINREG            ('d0              ),     // Number of pipeline stages for CARRYIN (0 or 1)
        .CARRYINSELREG         ('d0              ),     // Number of pipeline stages for CARRYINSEL (0 or 1)
        .CREG                  ('d0              ),     // Number of pipeline stages for C (0 or 1)
        .DREG                  ('d0              ),     // Number of pipeline stages for D (0 or 1)
        .INMODEREG             ('d1              ),     // Number of pipeline stages for INMODE (0 or 1)
        .MREG                  ('d1              ),     // Number of multiplier pipeline stages (0 or 1)
        .OPMODEREG             ('d1              ),     // Number of pipeline stages for OPMODE (0 or 1)
        .PREG                  ('d1              )      // Number of pipeline stages for P (0 or 1)
      )
      u_DSP48_E1_p1 
      (
        // Cascade: 30-bit (each) output: Cascade Ports
        .ACOUT                 (                 ),      // 30-bit output: A port cascade output
        .BCOUT                 (                 ),      // 18-bit output: B port cascade output
        .CARRYCASCOUT          (                 ),      // 1-bit output: Cascade carry output
        .MULTSIGNOUT           (                 ),      // 1-bit output: Multiplier sign cascade output
        .PCOUT                 (                 ),      // 48-bit output: Cascade output
        // Control: 1-bit (each) output: Control Inputs/Status Bits
        .OVERFLOW              (                 ),      // 1-bit output: Overflow in add/acc output
        .PATTERNBDETECT        (                 ),      // 1-bit output: Pattern bar detect output
        .PATTERNDETECT         (                 ),      // 1-bit output: Pattern detect output
        .UNDERFLOW             (                 ),      // 1-bit output: Underflow in add/acc output
        // Data: 4-bit (each) output: Data Ports
        .CARRYOUT              (                 ),      // 4-bit output: Carry output
        .P                     (dsp_out_p_p1     ),      // 48-bit output: Primary data output
        // Cascade: 30-bit (each) input: Cascade Ports
        .ACIN                  ('d0              ),      // 30-bit input: A cascade data input
        .BCIN                  ('d0              ),      // 18-bit input: B cascade input
        .CARRYCASCIN           ('d0              ),      // 1-bit input: Cascade carry input
        .MULTSIGNIN            ('d0              ),      // 1-bit input: Multiplier sign input
        .PCIN                  (dsp_out_pcout_p0 ),      // 48-bit input: P cascade input
        // Control: 4-bit (each) input: Control Inputs/Status Bits
        .ALUMODE               ('d0              ),      // 4-bit input: ALU control input
        .CARRYINSEL            ('d0              ),      // 3-bit input: Carry select input
        .CLK                   (clk              ),      // 1-bit input: Clock input
        .INMODE                ('d0              ),      // 5-bit input: INMODE control input
        .OPMODE                ('h55        	   ),      // 7-bit input: Operation mode input
        // Data: 30-bit (each) input: Data Ports
        .A                     (dsp_in_a         ),      // 30-bit input: A data input
        .B                     (dsp_in_b_p1      ),      // 18-bit input: B data input
        .C                     ('d0              ),      // 48-bit input: C data input
        .CARRYIN               ('d0              ),      // 1-bit input: Carry input signal
        .D                     ('d0              ),      // 25-bit input: D data input
        // Reset/Clock Enable: 1-bit (each) input: Reset/Clock Enable Inputs
        .CEA1                  (OPTIONAL_CE1     ),      // 1-bit input: Clock enable input for 1st stage AREG
        .CEA2                  (OPTIONAL_CE0     ),      // 1-bit input: Clock enable input for 2nd stage AREG
        .CEAD                  ('d0              ),      // 1-bit input: Clock enable input for ADREG
        .CEALUMODE             ('d1              ),      // 1-bit input: Clock enable input for ALUMODE
        .CEB1                  (OPTIONAL_CE1     ),      // 1-bit input: Clock enable input for 1st stage BREG
        .CEB2                  (OPTIONAL_CE0     ),      // 1-bit input: Clock enable input for 2nd stage BREG
        .CEC                   ('d0              ),      // 1-bit input: Clock enable input for CREG
        .CECARRYIN             ('d0              ),      // 1-bit input: Clock enable input for CARRYINREG
        .CECTRL                ('d1              ),      // 1-bit input: Clock enable input for OPMODEREG and CARRYINSELREG
        .CED                   ('d0              ),      // 1-bit input: Clock enable input for DREG
        .CEINMODE              ('d1              ),      // 1-bit input: Clock enable input for INMODEREG
        .CEM                   ('d1              ),      // 1-bit input: Clock enable input for MREG
        .CEP                   ('d1              ),      // 1-bit input: Clock enable input for PREG
        .RSTA                  ('d0              ),      // 1-bit input: Reset input for AREG
        .RSTALLCARRYIN         ('d0              ),      // 1-bit input: Reset input for CARRYINREG
        .RSTALUMODE            ('d0              ),      // 1-bit input: Reset input for ALUMODEREG
        .RSTB                  ('d0              ),      // 1-bit input: Reset input for BREG
        .RSTC                  ('d0              ),      // 1-bit input: Reset input for CREG
        .RSTCTRL               ('d0              ),      // 1-bit input: Reset input for OPMODEREG and CARRYINSELREG
        .RSTD                  ('d0              ),      // 1-bit input: Reset input for DREG and ADREG
        .RSTINMODE             ('d0              ),      // 1-bit input: Reset input for INMODEREG
        .RSTM                  ('d0              ),      // 1-bit input: Reset input for MREG
        .RSTP                  ('d0              )       // 1-bit input: Reset input for PREG
      ); 

    end
    3: // Multiply-adder based on 1 DSP, valid bit-width info: 25x18+47->48 
    begin : mode3
        
      localparam A_SIGN_EXPAND = DSP_A_WIDTH - A_WIDTH;
      localparam P_PART0_WIDTH = DSP_SHIFT;
      localparam P_PART1_WIDTH = P_WIDTH - P_PART0_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a;
      wire [DSP_B_WIDTH-1:0] dsp_in_b;
      wire [DSP_C_WIDTH-1:0] dsp_in_c;
      wire [DSP_P_WIDTH-1:0] dsp_out_p;

      assign dsp_in_a = {{(A_SIGN_EXPAND){a[A_WIDTH-1]}},a};
      assign dsp_in_b = b;
      assign dsp_in_c = {c[C_WIDTH-1],c};
      assign p = dsp_out_p;

      DSP48E1
      #(
        // Feature Control Attributes: Data Path Selection
        .A_INPUT               ("DIRECT"         ),     // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .B_INPUT               ("DIRECT"         ),     // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .USE_DPORT             ("FALSE"          ),     // Select D port usage (TRUE or FALSE)
        .USE_MULT              ("MULTIPLY"       ),     // Select multiplier usage ("MULTIPLY", "DYNAMIC", or "NONE")
        .USE_SIMD              ("ONE48"          ),     // SIMD selection ("ONE48", "TWO24", "FOUR12")
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET      ("NO_RESET"       ),     // "NO_RESET", "RESET_MATCH", "RESET_NOT_MATCH" 
        .MASK                  (48'h3fffffffffff ),     // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN               (48'h000000000000 ),     // 48-bit pattern match for pattern detect
        .SEL_MASK              ("MASK"           ),     // "C", "MASK", "ROUNDING_MODE1", "ROUNDING_MODE2" 
        .SEL_PATTERN           ("PATTERN"        ),     // Select pattern value ("PATTERN" or "C")
        .USE_PATTERN_DETECT    ("NO_PATDET"      ),     // Enable pattern detect ("PATDET" or "NO_PATDET")
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG              ('d1              ),     // Number of pipeline stages between A/ACIN and ACOUT (0, 1 or 2)
        .ADREG                 ('d0              ),     // Number of pipeline stages for pre-adder (0 or 1)
        .ALUMODEREG            ('d1              ),     // Number of pipeline stages for ALUMODE (0 or 1)
        .AREG                  ('d1              ),     // Number of pipeline stages for A (0, 1 or 2)
        .BCASCREG              ('d1              ),     // Number of pipeline stages between B/BCIN and BCOUT (0, 1 or 2)
        .BREG                  ('d1              ),     // Number of pipeline stages for B (0, 1 or 2)
        .CARRYINREG            ('d0              ),     // Number of pipeline stages for CARRYIN (0 or 1)
        .CARRYINSELREG         ('d0              ),     // Number of pipeline stages for CARRYINSEL (0 or 1)
        .CREG                  ('d1              ),     // Number of pipeline stages for C (0 or 1)
        .DREG                  ('d0              ),     // Number of pipeline stages for D (0 or 1)
        .INMODEREG             ('d1              ),     // Number of pipeline stages for INMODE (0 or 1)
        .MREG                  ('d1              ),     // Number of multiplier pipeline stages (0 or 1)
        .OPMODEREG             ('d1              ),     // Number of pipeline stages for OPMODE (0 or 1)
        .PREG                  ('d1              )      // Number of pipeline stages for P (0 or 1)
      )
      u_DSP48_E1 
      (
        // Cascade: 30-bit (each) output: Cascade Ports
        .ACOUT                 (                ),      // 30-bit output: A port cascade output
        .BCOUT                 (                ),      // 18-bit output: B port cascade output
        .CARRYCASCOUT          (                ),      // 1-bit output: Cascade carry output
        .MULTSIGNOUT           (                ),      // 1-bit output: Multiplier sign cascade output
        .PCOUT                 (                ),      // 48-bit output: Cascade output
        // Control: 1-bit (each) output: Control Inputs/Status Bits
        .OVERFLOW              (                ),      // 1-bit output: Overflow in add/acc output
        .PATTERNBDETECT        (                ),      // 1-bit output: Pattern bar detect output
        .PATTERNDETECT         (                ),      // 1-bit output: Pattern detect output
        .UNDERFLOW             (                ),      // 1-bit output: Underflow in add/acc output
        // Data: 4-bit (each) output: Data Ports
        .CARRYOUT              (                ),      // 4-bit output: Carry output
        .P                     (dsp_out_p       ),      // 48-bit output: Primary data output
        // Cascade: 30-bit (each) input: Cascade Ports
        .ACIN                  ('d0             ),      // 30-bit input: A cascade data input
        .BCIN                  ('d0             ),      // 18-bit input: B cascade input
        .CARRYCASCIN           ('d0             ),      // 1-bit input: Cascade carry input
        .MULTSIGNIN            ('d0             ),      // 1-bit input: Multiplier sign input
        .PCIN                  ('d0             ),      // 48-bit input: P cascade input
        // Control: 4-bit (each) input: Control Inputs/Status Bits
        .ALUMODE               ('d0             ),      // 4-bit input: ALU control input
        .CARRYINSEL            ('d0             ),      // 3-bit input: Carry select input
        .CLK                   (clk             ),      // 1-bit input: Clock input
        .INMODE                ('d0             ),      // 5-bit input: INMODE control input
        .OPMODE                ('h35        		),      // 7-bit input: Operation mode input
        // Data: 30-bit (each) input: Data Ports
        .A                     (dsp_in_a        ),      // 30-bit input: A data input
        .B                     (dsp_in_b        ),      // 18-bit input: B data input
        .C                     (dsp_in_c        ),      // 48-bit input: C data input
        .CARRYIN               ('d0             ),      // 1-bit input: Carry input signal
        .D                     ('d0             ),      // 25-bit input: D data input
        // Reset/Clock Enable: 1-bit (each) input: Reset/Clock Enable Inputs
        .CEA1                  ('d0             ),      // 1-bit input: Clock enable input for 1st stage AREG
        .CEA2                  ('d1             ),      // 1-bit input: Clock enable input for 2nd stage AREG
        .CEAD                  ('d0             ),      // 1-bit input: Clock enable input for ADREG
        .CEALUMODE             ('d1             ),      // 1-bit input: Clock enable input for ALUMODE
        .CEB1                  ('d0             ),      // 1-bit input: Clock enable input for 1st stage BREG
        .CEB2                  ('d1             ),      // 1-bit input: Clock enable input for 2nd stage BREG
        .CEC                   ('d1             ),      // 1-bit input: Clock enable input for CREG
        .CECARRYIN             ('d0             ),      // 1-bit input: Clock enable input for CARRYINREG
        .CECTRL                ('d1             ),      // 1-bit input: Clock enable input for OPMODEREG and CARRYINSELREG
        .CED                   ('d0             ),      // 1-bit input: Clock enable input for DREG
        .CEINMODE              ('d1             ),      // 1-bit input: Clock enable input for INMODEREG
        .CEM                   ('d1             ),      // 1-bit input: Clock enable input for MREG
        .CEP                   ('d1             ),      // 1-bit input: Clock enable input for PREG
        .RSTA                  ('d0             ),      // 1-bit input: Reset input for AREG
        .RSTALLCARRYIN         ('d0             ),      // 1-bit input: Reset input for CARRYINREG
        .RSTALUMODE            ('d0             ),      // 1-bit input: Reset input for ALUMODEREG
        .RSTB                  ('d0             ),      // 1-bit input: Reset input for BREG
        .RSTC                  ('d0             ),      // 1-bit input: Reset input for CREG
        .RSTCTRL               ('d0             ),      // 1-bit input: Reset input for OPMODEREG and CARRYINSELREG
        .RSTD                  ('d0             ),      // 1-bit input: Reset input for DREG and ADREG
        .RSTINMODE             ('d0             ),      // 1-bit input: Reset input for INMODEREG
        .RSTM                  ('d0             ),      // 1-bit input: Reset input for MREG
        .RSTP                  ('d0             )       // 1-bit input: Reset input for PREG
      ); 

    end
    4: // Multiply-adder based on 2 DSP, valid bit-width info: 42x18+47->60
    begin : mode4

      localparam A_SIGN_EXPAND_P0 = DSP_A_WIDTH - DSP_SHIFT;
      localparam A_SIGN_EXPAND_P1 = DSP_A_WIDTH - (A_WIDTH-DSP_SHIFT);
      localparam P_PART0_WIDTH = DSP_SHIFT;
      localparam P_PART1_WIDTH = P_WIDTH - P_PART0_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a_p0;
      wire [DSP_A_WIDTH-1:0] dsp_in_a_p1;
      wire [DSP_B_WIDTH-1:0] dsp_in_b;
      wire [DSP_C_WIDTH-1:0] dsp_in_c;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p0;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p1;
      wire [DSP_P_WIDTH-1:0] dsp_out_pcout_p0;

      reg  [P_PART0_WIDTH-1:0] p_part0 = 'd0;
      wire [P_PART1_WIDTH-1:0] p_part1      ;

      assign dsp_in_a_p0 = {{(A_SIGN_EXPAND_P0){1'b0}},a[DSP_SHIFT-1:0]};
      assign dsp_in_a_p1 = {{(A_SIGN_EXPAND_P1){a[A_WIDTH-1]}},a[A_WIDTH-1:DSP_SHIFT]};
      assign dsp_in_b    = b;
      assign dsp_in_c    = {c[C_WIDTH-1],c};
    
      always@(posedge clk)
      begin
        p_part0 <= dsp_out_p_p0[P_PART0_WIDTH-1:0];
      end
     
      assign p_part1 = dsp_out_p_p1[P_PART1_WIDTH-1:0];

      assign p = {p_part1,p_part0};  

      DSP48E1
      #(
        // Feature Control Attributes: Data Path Selection
        .A_INPUT               ("DIRECT"         ),     // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .B_INPUT               ("DIRECT"         ),     // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .USE_DPORT             ("FALSE"          ),     // Select D port usage (TRUE or FALSE)
        .USE_MULT              ("MULTIPLY"       ),     // Select multiplier usage ("MULTIPLY", "DYNAMIC", or "NONE")
        .USE_SIMD              ("ONE48"          ),     // SIMD selection ("ONE48", "TWO24", "FOUR12")
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET      ("NO_RESET"       ),     // "NO_RESET", "RESET_MATCH", "RESET_NOT_MATCH" 
        .MASK                  (48'h3fffffffffff ),     // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN               (48'h000000000000 ),     // 48-bit pattern match for pattern detect
        .SEL_MASK              ("MASK"           ),     // "C", "MASK", "ROUNDING_MODE1", "ROUNDING_MODE2" 
        .SEL_PATTERN           ("PATTERN"        ),     // Select pattern value ("PATTERN" or "C")
        .USE_PATTERN_DETECT    ("NO_PATDET"      ),     // Enable pattern detect ("PATDET" or "NO_PATDET")
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG              ('d1              ),     // Number of pipeline stages between A/ACIN and ACOUT (0, 1 or 2)
        .ADREG                 ('d0              ),     // Number of pipeline stages for pre-adder (0 or 1)
        .ALUMODEREG            ('d1              ),     // Number of pipeline stages for ALUMODE (0 or 1)
        .AREG                  ('d1              ),     // Number of pipeline stages for A (0, 1 or 2)
        .BCASCREG              ('d1              ),     // Number of pipeline stages between B/BCIN and BCOUT (0, 1 or 2)
        .BREG                  ('d1              ),     // Number of pipeline stages for B (0, 1 or 2)
        .CARRYINREG            ('d0              ),     // Number of pipeline stages for CARRYIN (0 or 1)
        .CARRYINSELREG         ('d0              ),     // Number of pipeline stages for CARRYINSEL (0 or 1)
        .CREG                  ('d1              ),     // Number of pipeline stages for C (0 or 1)
        .DREG                  ('d0              ),     // Number of pipeline stages for D (0 or 1)
        .INMODEREG             ('d1              ),     // Number of pipeline stages for INMODE (0 or 1)
        .MREG                  ('d1              ),     // Number of multiplier pipeline stages (0 or 1)
        .OPMODEREG             ('d1              ),     // Number of pipeline stages for OPMODE (0 or 1)
        .PREG                  ('d1              )      // Number of pipeline stages for P (0 or 1)
      )
      u_DSP48_E1_p0 
      (
        // Cascade: 30-bit (each) output: Cascade Ports
        .ACOUT                 (                 ),      // 30-bit output: A port cascade output
        .BCOUT                 (                 ),      // 18-bit output: B port cascade output
        .CARRYCASCOUT          (                 ),      // 1-bit output: Cascade carry output
        .MULTSIGNOUT           (                 ),      // 1-bit output: Multiplier sign cascade output
        .PCOUT                 (dsp_out_pcout_p0 ),      // 48-bit output: Cascade output
        // Control: 1-bit (each) output: Control Inputs/Status Bits
        .OVERFLOW              (                 ),      // 1-bit output: Overflow in add/acc output
        .PATTERNBDETECT        (                 ),      // 1-bit output: Pattern bar detect output
        .PATTERNDETECT         (                 ),      // 1-bit output: Pattern detect output
        .UNDERFLOW             (                 ),      // 1-bit output: Underflow in add/acc output
        // Data: 4-bit (each) output: Data Ports
        .CARRYOUT              (                 ),      // 4-bit output: Carry output
        .P                     (dsp_out_p_p0     ),      // 48-bit output: Primary data output
        // Cascade: 30-bit (each) input: Cascade Ports
        .ACIN                  ('d0              ),      // 30-bit input: A cascade data input
        .BCIN                  ('d0              ),      // 18-bit input: B cascade input
        .CARRYCASCIN           ('d0              ),      // 1-bit input: Cascade carry input
        .MULTSIGNIN            ('d0              ),      // 1-bit input: Multiplier sign input
        .PCIN                  ('d0              ),      // 48-bit input: P cascade input
        // Control: 4-bit (each) input: Control Inputs/Status Bits
        .ALUMODE               ('d0              ),      // 4-bit input: ALU control input
        .CARRYINSEL            ('d0              ),      // 3-bit input: Carry select input
        .CLK                   (clk              ),      // 1-bit input: Clock input
        .INMODE                ('d0              ),      // 5-bit input: INMODE control input
        .OPMODE                ('h35        	   ),      // 7-bit input: Operation mode input
        // Data: 30-bit (each) input: Data Ports
        .A                     (dsp_in_a_p0      ),      // 30-bit input: A data input
        .B                     (dsp_in_b         ),      // 18-bit input: B data input
        .C                     (dsp_in_c         ),      // 48-bit input: C data input
        .CARRYIN               ('d0              ),      // 1-bit input: Carry input signal
        .D                     ('d0              ),      // 25-bit input: D data input
        // Reset/Clock Enable: 1-bit (each) input: Reset/Clock Enable Inputs
        .CEA1                  ('d0              ),      // 1-bit input: Clock enable input for 1st stage AREG
        .CEA2                  ('d1              ),      // 1-bit input: Clock enable input for 2nd stage AREG
        .CEAD                  ('d0              ),      // 1-bit input: Clock enable input for ADREG
        .CEALUMODE             ('d1              ),      // 1-bit input: Clock enable input for ALUMODE
        .CEB1                  ('d0              ),      // 1-bit input: Clock enable input for 1st stage BREG
        .CEB2                  ('d1              ),      // 1-bit input: Clock enable input for 2nd stage BREG
        .CEC                   ('d1              ),      // 1-bit input: Clock enable input for CREG
        .CECARRYIN             ('d0              ),      // 1-bit input: Clock enable input for CARRYINREG
        .CECTRL                ('d1              ),      // 1-bit input: Clock enable input for OPMODEREG and CARRYINSELREG
        .CED                   ('d0              ),      // 1-bit input: Clock enable input for DREG
        .CEINMODE              ('d1              ),      // 1-bit input: Clock enable input for INMODEREG
        .CEM                   ('d1              ),      // 1-bit input: Clock enable input for MREG
        .CEP                   ('d1              ),      // 1-bit input: Clock enable input for PREG
        .RSTA                  ('d0              ),      // 1-bit input: Reset input for AREG
        .RSTALLCARRYIN         ('d0              ),      // 1-bit input: Reset input for CARRYINREG
        .RSTALUMODE            ('d0              ),      // 1-bit input: Reset input for ALUMODEREG
        .RSTB                  ('d0              ),      // 1-bit input: Reset input for BREG
        .RSTC                  ('d0              ),      // 1-bit input: Reset input for CREG
        .RSTCTRL               ('d0              ),      // 1-bit input: Reset input for OPMODEREG and CARRYINSELREG
        .RSTD                  ('d0              ),      // 1-bit input: Reset input for DREG and ADREG
        .RSTINMODE             ('d0              ),      // 1-bit input: Reset input for INMODEREG
        .RSTM                  ('d0              ),      // 1-bit input: Reset input for MREG
        .RSTP                  ('d0              )       // 1-bit input: Reset input for PREG
      ); 

      DSP48E1
      #(
        // Feature Control Attributes: Data Path Selection
        .A_INPUT               ("DIRECT"         ),     // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .B_INPUT               ("DIRECT"         ),     // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .USE_DPORT             ("FALSE"          ),     // Select D port usage (TRUE or FALSE)
        .USE_MULT              ("MULTIPLY"       ),     // Select multiplier usage ("MULTIPLY", "DYNAMIC", or "NONE")
        .USE_SIMD              ("ONE48"          ),     // SIMD selection ("ONE48", "TWO24", "FOUR12")
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET      ("NO_RESET"       ),     // "NO_RESET", "RESET_MATCH", "RESET_NOT_MATCH" 
        .MASK                  (48'h3fffffffffff ),     // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN               (48'h000000000000 ),     // 48-bit pattern match for pattern detect
        .SEL_MASK              ("MASK"           ),     // "C", "MASK", "ROUNDING_MODE1", "ROUNDING_MODE2" 
        .SEL_PATTERN           ("PATTERN"        ),     // Select pattern value ("PATTERN" or "C")
        .USE_PATTERN_DETECT    ("NO_PATDET"      ),     // Enable pattern detect ("PATDET" or "NO_PATDET")
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG              ('d2              ),     // Number of pipeline stages between A/ACIN and ACOUT (0, 1 or 2)
        .ADREG                 ('d0              ),     // Number of pipeline stages for pre-adder (0 or 1)
        .ALUMODEREG            ('d1              ),     // Number of pipeline stages for ALUMODE (0 or 1)
        .AREG                  ('d2              ),     // Number of pipeline stages for A (0, 1 or 2)
        .BCASCREG              ('d2              ),     // Number of pipeline stages between B/BCIN and BCOUT (0, 1 or 2)
        .BREG                  ('d2              ),     // Number of pipeline stages for B (0, 1 or 2)
        .CARRYINREG            ('d0              ),     // Number of pipeline stages for CARRYIN (0 or 1)
        .CARRYINSELREG         ('d0              ),     // Number of pipeline stages for CARRYINSEL (0 or 1)
        .CREG                  ('d0              ),     // Number of pipeline stages for C (0 or 1)
        .DREG                  ('d0              ),     // Number of pipeline stages for D (0 or 1)
        .INMODEREG             ('d1              ),     // Number of pipeline stages for INMODE (0 or 1)
        .MREG                  ('d1              ),     // Number of multiplier pipeline stages (0 or 1)
        .OPMODEREG             ('d1              ),     // Number of pipeline stages for OPMODE (0 or 1)
        .PREG                  ('d1              )      // Number of pipeline stages for P (0 or 1)
      )
      u_DSP48_E1_p1 
      (
        // Cascade: 30-bit (each) output: Cascade Ports
        .ACOUT                 (                 ),      // 30-bit output: A port cascade output
        .BCOUT                 (                 ),      // 18-bit output: B port cascade output
        .CARRYCASCOUT          (                 ),      // 1-bit output: Cascade carry output
        .MULTSIGNOUT           (                 ),      // 1-bit output: Multiplier sign cascade output
        .PCOUT                 (                 ),      // 48-bit output: Cascade output
        // Control: 1-bit (each) output: Control Inputs/Status Bits
        .OVERFLOW              (                 ),      // 1-bit output: Overflow in add/acc output
        .PATTERNBDETECT        (                 ),      // 1-bit output: Pattern bar detect output
        .PATTERNDETECT         (                 ),      // 1-bit output: Pattern detect output
        .UNDERFLOW             (                 ),      // 1-bit output: Underflow in add/acc output
        // Data: 4-bit (each) output: Data Ports
        .CARRYOUT              (                 ),      // 4-bit output: Carry output
        .P                     (dsp_out_p_p1     ),      // 48-bit output: Primary data output
        // Cascade: 30-bit (each) input: Cascade Ports
        .ACIN                  ('d0              ),      // 30-bit input: A cascade data input
        .BCIN                  ('d0              ),      // 18-bit input: B cascade input
        .CARRYCASCIN           ('d0              ),      // 1-bit input: Cascade carry input
        .MULTSIGNIN            ('d0              ),      // 1-bit input: Multiplier sign input
        .PCIN                  (dsp_out_pcout_p0 ),      // 48-bit input: P cascade input
        // Control: 4-bit (each) input: Control Inputs/Status Bits
        .ALUMODE               ('d0              ),      // 4-bit input: ALU control input
        .CARRYINSEL            ('d0              ),      // 3-bit input: Carry select input
        .CLK                   (clk              ),      // 1-bit input: Clock input
        .INMODE                ('d0              ),      // 5-bit input: INMODE control input
        .OPMODE                ('h55        	   ),      // 7-bit input: Operation mode input
        // Data: 30-bit (each) input: Data Ports
        .A                     (dsp_in_a_p1      ),      // 30-bit input: A data input
        .B                     (dsp_in_b         ),      // 18-bit input: B data input
        .C                     ('d0              ),      // 48-bit input: C data input
        .CARRYIN               ('d0              ),      // 1-bit input: Carry input signal
        .D                     ('d0              ),      // 25-bit input: D data input
        // Reset/Clock Enable: 1-bit (each) input: Reset/Clock Enable Inputs
        .CEA1                  ('d1              ),      // 1-bit input: Clock enable input for 1st stage AREG
        .CEA2                  ('d1              ),      // 1-bit input: Clock enable input for 2nd stage AREG
        .CEAD                  ('d0              ),      // 1-bit input: Clock enable input for ADREG
        .CEALUMODE             ('d1              ),      // 1-bit input: Clock enable input for ALUMODE
        .CEB1                  ('d1              ),      // 1-bit input: Clock enable input for 1st stage BREG
        .CEB2                  ('d1              ),      // 1-bit input: Clock enable input for 2nd stage BREG
        .CEC                   ('d0              ),      // 1-bit input: Clock enable input for CREG
        .CECARRYIN             ('d0              ),      // 1-bit input: Clock enable input for CARRYINREG
        .CECTRL                ('d1              ),      // 1-bit input: Clock enable input for OPMODEREG and CARRYINSELREG
        .CED                   ('d0              ),      // 1-bit input: Clock enable input for DREG
        .CEINMODE              ('d1              ),      // 1-bit input: Clock enable input for INMODEREG
        .CEM                   ('d1              ),      // 1-bit input: Clock enable input for MREG
        .CEP                   ('d1              ),      // 1-bit input: Clock enable input for PREG
        .RSTA                  ('d0              ),      // 1-bit input: Reset input for AREG
        .RSTALLCARRYIN         ('d0              ),      // 1-bit input: Reset input for CARRYINREG
        .RSTALUMODE            ('d0              ),      // 1-bit input: Reset input for ALUMODEREG
        .RSTB                  ('d0              ),      // 1-bit input: Reset input for BREG
        .RSTC                  ('d0              ),      // 1-bit input: Reset input for CREG
        .RSTCTRL               ('d0              ),      // 1-bit input: Reset input for OPMODEREG and CARRYINSELREG
        .RSTD                  ('d0              ),      // 1-bit input: Reset input for DREG and ADREG
        .RSTINMODE             ('d0              ),      // 1-bit input: Reset input for INMODEREG
        .RSTM                  ('d0              ),      // 1-bit input: Reset input for MREG
        .RSTP                  ('d0              )       // 1-bit input: Reset input for PREG
      ); 
    
    end
    5: // Multiply-adder based on 2 DSP, valid bit-width info: 25x35+47->60
    begin : mode5

      localparam A_SIGN_EXPAND = DSP_A_WIDTH - A_WIDTH;
      localparam P_PART0_WIDTH = DSP_SHIFT;
      localparam P_PART1_WIDTH = P_WIDTH - P_PART0_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a;
      wire [DSP_B_WIDTH-1:0] dsp_in_b_p0;
      wire [DSP_B_WIDTH-1:0] dsp_in_b_p1;
      wire [DSP_C_WIDTH-1:0] dsp_in_c;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p0;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p1;
      wire [DSP_P_WIDTH-1:0] dsp_out_pcout_p0;

      reg  [P_PART0_WIDTH-1:0] p_part0 = 'd0;
      wire [P_PART1_WIDTH-1:0] p_part1      ;     

      assign dsp_in_a    = {{(A_SIGN_EXPAND){a[A_WIDTH-1]}},a};
      assign dsp_in_b_p0 = {1'b0,b[DSP_SHIFT-1:0]};
      assign dsp_in_b_p1 = b[B_WIDTH-1:DSP_SHIFT];
      assign dsp_in_c    = {c[C_WIDTH-1],c};
   
      always@(posedge clk)
      begin
        p_part0 <= dsp_out_p_p0[P_PART0_WIDTH-1:0];
      end
     
      assign p_part1 = dsp_out_p_p1[P_PART1_WIDTH-1:0];

      assign p = {p_part1,p_part0};  

      DSP48E1
      #(
        // Feature Control Attributes: Data Path Selection
        .A_INPUT               ("DIRECT"         ),     // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .B_INPUT               ("DIRECT"         ),     // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .USE_DPORT             ("FALSE"          ),     // Select D port usage (TRUE or FALSE)
        .USE_MULT              ("MULTIPLY"       ),     // Select multiplier usage ("MULTIPLY", "DYNAMIC", or "NONE")
        .USE_SIMD              ("ONE48"          ),     // SIMD selection ("ONE48", "TWO24", "FOUR12")
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET      ("NO_RESET"       ),     // "NO_RESET", "RESET_MATCH", "RESET_NOT_MATCH" 
        .MASK                  (48'h3fffffffffff ),     // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN               (48'h000000000000 ),     // 48-bit pattern match for pattern detect
        .SEL_MASK              ("MASK"           ),     // "C", "MASK", "ROUNDING_MODE1", "ROUNDING_MODE2" 
        .SEL_PATTERN           ("PATTERN"        ),     // Select pattern value ("PATTERN" or "C")
        .USE_PATTERN_DETECT    ("NO_PATDET"      ),     // Enable pattern detect ("PATDET" or "NO_PATDET")
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG              ('d1              ),     // Number of pipeline stages between A/ACIN and ACOUT (0, 1 or 2)
        .ADREG                 ('d0              ),     // Number of pipeline stages for pre-adder (0 or 1)
        .ALUMODEREG            ('d1              ),     // Number of pipeline stages for ALUMODE (0 or 1)
        .AREG                  ('d1              ),     // Number of pipeline stages for A (0, 1 or 2)
        .BCASCREG              ('d1              ),     // Number of pipeline stages between B/BCIN and BCOUT (0, 1 or 2)
        .BREG                  ('d1              ),     // Number of pipeline stages for B (0, 1 or 2)
        .CARRYINREG            ('d0              ),     // Number of pipeline stages for CARRYIN (0 or 1)
        .CARRYINSELREG         ('d0              ),     // Number of pipeline stages for CARRYINSEL (0 or 1)
        .CREG                  ('d1              ),     // Number of pipeline stages for C (0 or 1)
        .DREG                  ('d0              ),     // Number of pipeline stages for D (0 or 1)
        .INMODEREG             ('d1              ),     // Number of pipeline stages for INMODE (0 or 1)
        .MREG                  ('d1              ),     // Number of multiplier pipeline stages (0 or 1)
        .OPMODEREG             ('d1              ),     // Number of pipeline stages for OPMODE (0 or 1)
        .PREG                  ('d1              )      // Number of pipeline stages for P (0 or 1)
      )
      u_DSP48_E1_p0 
      (
        // Cascade: 30-bit (each) output: Cascade Ports
        .ACOUT                 (                 ),      // 30-bit output: A port cascade output
        .BCOUT                 (                 ),      // 18-bit output: B port cascade output
        .CARRYCASCOUT          (                 ),      // 1-bit output: Cascade carry output
        .MULTSIGNOUT           (                 ),      // 1-bit output: Multiplier sign cascade output
        .PCOUT                 (dsp_out_pcout_p0 ),      // 48-bit output: Cascade output
        // Control: 1-bit (each) output: Control Inputs/Status Bits
        .OVERFLOW              (                 ),      // 1-bit output: Overflow in add/acc output
        .PATTERNBDETECT        (                 ),      // 1-bit output: Pattern bar detect output
        .PATTERNDETECT         (                 ),      // 1-bit output: Pattern detect output
        .UNDERFLOW             (                 ),      // 1-bit output: Underflow in add/acc output
        // Data: 4-bit (each) output: Data Ports
        .CARRYOUT              (                 ),      // 4-bit output: Carry output
        .P                     (dsp_out_p_p0     ),      // 48-bit output: Primary data output
        // Cascade: 30-bit (each) input: Cascade Ports
        .ACIN                  ('d0              ),      // 30-bit input: A cascade data input
        .BCIN                  ('d0              ),      // 18-bit input: B cascade input
        .CARRYCASCIN           ('d0              ),      // 1-bit input: Cascade carry input
        .MULTSIGNIN            ('d0              ),      // 1-bit input: Multiplier sign input
        .PCIN                  ('d0              ),      // 48-bit input: P cascade input
        // Control: 4-bit (each) input: Control Inputs/Status Bits
        .ALUMODE               ('d0              ),      // 4-bit input: ALU control input
        .CARRYINSEL            ('d0              ),      // 3-bit input: Carry select input
        .CLK                   (clk              ),      // 1-bit input: Clock input
        .INMODE                ('d0              ),      // 5-bit input: INMODE control input
        .OPMODE                ('h35        	   ),      // 7-bit input: Operation mode input
        // Data: 30-bit (each) input: Data Ports
        .A                     (dsp_in_a         ),      // 30-bit input: A data input
        .B                     (dsp_in_b_p0      ),      // 18-bit input: B data input
        .C                     (dsp_in_c         ),      // 48-bit input: C data input
        .CARRYIN               ('d0              ),      // 1-bit input: Carry input signal
        .D                     ('d0              ),      // 25-bit input: D data input
        // Reset/Clock Enable: 1-bit (each) input: Reset/Clock Enable Inputs
        .CEA1                  ('d0              ),      // 1-bit input: Clock enable input for 1st stage AREG
        .CEA2                  ('d1              ),      // 1-bit input: Clock enable input for 2nd stage AREG
        .CEAD                  ('d0              ),      // 1-bit input: Clock enable input for ADREG
        .CEALUMODE             ('d1              ),      // 1-bit input: Clock enable input for ALUMODE
        .CEB1                  ('d0              ),      // 1-bit input: Clock enable input for 1st stage BREG
        .CEB2                  ('d1              ),      // 1-bit input: Clock enable input for 2nd stage BREG
        .CEC                   ('d1              ),      // 1-bit input: Clock enable input for CREG
        .CECARRYIN             ('d0              ),      // 1-bit input: Clock enable input for CARRYINREG
        .CECTRL                ('d1              ),      // 1-bit input: Clock enable input for OPMODEREG and CARRYINSELREG
        .CED                   ('d0              ),      // 1-bit input: Clock enable input for DREG
        .CEINMODE              ('d1              ),      // 1-bit input: Clock enable input for INMODEREG
        .CEM                   ('d1              ),      // 1-bit input: Clock enable input for MREG
        .CEP                   ('d1              ),      // 1-bit input: Clock enable input for PREG
        .RSTA                  ('d0              ),      // 1-bit input: Reset input for AREG
        .RSTALLCARRYIN         ('d0              ),      // 1-bit input: Reset input for CARRYINREG
        .RSTALUMODE            ('d0              ),      // 1-bit input: Reset input for ALUMODEREG
        .RSTB                  ('d0              ),      // 1-bit input: Reset input for BREG
        .RSTC                  ('d0              ),      // 1-bit input: Reset input for CREG
        .RSTCTRL               ('d0              ),      // 1-bit input: Reset input for OPMODEREG and CARRYINSELREG
        .RSTD                  ('d0              ),      // 1-bit input: Reset input for DREG and ADREG
        .RSTINMODE             ('d0              ),      // 1-bit input: Reset input for INMODEREG
        .RSTM                  ('d0              ),      // 1-bit input: Reset input for MREG
        .RSTP                  ('d0              )       // 1-bit input: Reset input for PREG
      ); 

      DSP48E1
      #(
        // Feature Control Attributes: Data Path Selection
        .A_INPUT               ("DIRECT"         ),     // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .B_INPUT               ("DIRECT"         ),     // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .USE_DPORT             ("FALSE"          ),     // Select D port usage (TRUE or FALSE)
        .USE_MULT              ("MULTIPLY"       ),     // Select multiplier usage ("MULTIPLY", "DYNAMIC", or "NONE")
        .USE_SIMD              ("ONE48"          ),     // SIMD selection ("ONE48", "TWO24", "FOUR12")
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET      ("NO_RESET"       ),     // "NO_RESET", "RESET_MATCH", "RESET_NOT_MATCH" 
        .MASK                  (48'h3fffffffffff ),     // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN               (48'h000000000000 ),     // 48-bit pattern match for pattern detect
        .SEL_MASK              ("MASK"           ),     // "C", "MASK", "ROUNDING_MODE1", "ROUNDING_MODE2" 
        .SEL_PATTERN           ("PATTERN"        ),     // Select pattern value ("PATTERN" or "C")
        .USE_PATTERN_DETECT    ("NO_PATDET"      ),     // Enable pattern detect ("PATDET" or "NO_PATDET")
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG              ('d2              ),     // Number of pipeline stages between A/ACIN and ACOUT (0, 1 or 2)
        .ADREG                 ('d0              ),     // Number of pipeline stages for pre-adder (0 or 1)
        .ALUMODEREG            ('d1              ),     // Number of pipeline stages for ALUMODE (0 or 1)
        .AREG                  ('d2              ),     // Number of pipeline stages for A (0, 1 or 2)
        .BCASCREG              ('d2              ),     // Number of pipeline stages between B/BCIN and BCOUT (0, 1 or 2)
        .BREG                  ('d2              ),     // Number of pipeline stages for B (0, 1 or 2)
        .CARRYINREG            ('d0              ),     // Number of pipeline stages for CARRYIN (0 or 1)
        .CARRYINSELREG         ('d0              ),     // Number of pipeline stages for CARRYINSEL (0 or 1)
        .CREG                  ('d0              ),     // Number of pipeline stages for C (0 or 1)
        .DREG                  ('d0              ),     // Number of pipeline stages for D (0 or 1)
        .INMODEREG             ('d1              ),     // Number of pipeline stages for INMODE (0 or 1)
        .MREG                  ('d1              ),     // Number of multiplier pipeline stages (0 or 1)
        .OPMODEREG             ('d1              ),     // Number of pipeline stages for OPMODE (0 or 1)
        .PREG                  ('d1              )      // Number of pipeline stages for P (0 or 1)
      )
      u_DSP48_E1_p1 
      (
        // Cascade: 30-bit (each) output: Cascade Ports
        .ACOUT                 (                 ),      // 30-bit output: A port cascade output
        .BCOUT                 (                 ),      // 18-bit output: B port cascade output
        .CARRYCASCOUT          (                 ),      // 1-bit output: Cascade carry output
        .MULTSIGNOUT           (                 ),      // 1-bit output: Multiplier sign cascade output
        .PCOUT                 (                 ),      // 48-bit output: Cascade output
        // Control: 1-bit (each) output: Control Inputs/Status Bits
        .OVERFLOW              (                 ),      // 1-bit output: Overflow in add/acc output
        .PATTERNBDETECT        (                 ),      // 1-bit output: Pattern bar detect output
        .PATTERNDETECT         (                 ),      // 1-bit output: Pattern detect output
        .UNDERFLOW             (                 ),      // 1-bit output: Underflow in add/acc output
        // Data: 4-bit (each) output: Data Ports
        .CARRYOUT              (                 ),      // 4-bit output: Carry output
        .P                     (dsp_out_p_p1     ),      // 48-bit output: Primary data output
        // Cascade: 30-bit (each) input: Cascade Ports
        .ACIN                  ('d0              ),      // 30-bit input: A cascade data input
        .BCIN                  ('d0              ),      // 18-bit input: B cascade input
        .CARRYCASCIN           ('d0              ),      // 1-bit input: Cascade carry input
        .MULTSIGNIN            ('d0              ),      // 1-bit input: Multiplier sign input
        .PCIN                  (dsp_out_pcout_p0 ),      // 48-bit input: P cascade input
        // Control: 4-bit (each) input: Control Inputs/Status Bits
        .ALUMODE               ('d0              ),      // 4-bit input: ALU control input
        .CARRYINSEL            ('d0              ),      // 3-bit input: Carry select input
        .CLK                   (clk              ),      // 1-bit input: Clock input
        .INMODE                ('d0              ),      // 5-bit input: INMODE control input
        .OPMODE                ('h55        	   ),      // 7-bit input: Operation mode input
        // Data: 30-bit (each) input: Data Ports
        .A                     (dsp_in_a         ),      // 30-bit input: A data input
        .B                     (dsp_in_b_p1      ),      // 18-bit input: B data input
        .C                     ('d0              ),      // 48-bit input: C data input
        .CARRYIN               ('d0              ),      // 1-bit input: Carry input signal
        .D                     ('d0              ),      // 25-bit input: D data input
        // Reset/Clock Enable: 1-bit (each) input: Reset/Clock Enable Inputs
        .CEA1                  ('d1              ),      // 1-bit input: Clock enable input for 1st stage AREG
        .CEA2                  ('d1              ),      // 1-bit input: Clock enable input for 2nd stage AREG
        .CEAD                  ('d0              ),      // 1-bit input: Clock enable input for ADREG
        .CEALUMODE             ('d1              ),      // 1-bit input: Clock enable input for ALUMODE
        .CEB1                  ('d1              ),      // 1-bit input: Clock enable input for 1st stage BREG
        .CEB2                  ('d1              ),      // 1-bit input: Clock enable input for 2nd stage BREG
        .CEC                   ('d0              ),      // 1-bit input: Clock enable input for CREG
        .CECARRYIN             ('d0              ),      // 1-bit input: Clock enable input for CARRYINREG
        .CECTRL                ('d1              ),      // 1-bit input: Clock enable input for OPMODEREG and CARRYINSELREG
        .CED                   ('d0              ),      // 1-bit input: Clock enable input for DREG
        .CEINMODE              ('d1              ),      // 1-bit input: Clock enable input for INMODEREG
        .CEM                   ('d1              ),      // 1-bit input: Clock enable input for MREG
        .CEP                   ('d1              ),      // 1-bit input: Clock enable input for PREG
        .RSTA                  ('d0              ),      // 1-bit input: Reset input for AREG
        .RSTALLCARRYIN         ('d0              ),      // 1-bit input: Reset input for CARRYINREG
        .RSTALUMODE            ('d0              ),      // 1-bit input: Reset input for ALUMODEREG
        .RSTB                  ('d0              ),      // 1-bit input: Reset input for BREG
        .RSTC                  ('d0              ),      // 1-bit input: Reset input for CREG
        .RSTCTRL               ('d0              ),      // 1-bit input: Reset input for OPMODEREG and CARRYINSELREG
        .RSTD                  ('d0              ),      // 1-bit input: Reset input for DREG and ADREG
        .RSTINMODE             ('d0              ),      // 1-bit input: Reset input for INMODEREG
        .RSTM                  ('d0              ),      // 1-bit input: Reset input for MREG
        .RSTP                  ('d0              )       // 1-bit input: Reset input for PREG
      ); 
    
    end
    6: // Preadd-multiply-adder based on 1 DSP, valid bit-width info: (25+25)x18+47->48
    begin : mode6
    
      localparam A_SIGN_EXPAND = DSP_A_WIDTH - A_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a;
      wire [DSP_B_WIDTH-1:0] dsp_in_b;
      wire [DSP_C_WIDTH-1:0] dsp_in_c;
      wire [DSP_D_WIDTH-1:0] dsp_in_d;
      wire [DSP_P_WIDTH-1:0] dsp_out_p;

      assign dsp_in_a = {{(A_SIGN_EXPAND){a[A_WIDTH-1]}},a};
      assign dsp_in_b = b;
      assign dsp_in_c = {c[C_WIDTH-1],c};
      assign dsp_in_d = {d[D_WIDTH-1],d};
      assign p = dsp_out_p;  

      DSP48E1
      #(
        // Feature Control Attributes: Data Path Selection
        .A_INPUT               ("DIRECT"         ),     // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .B_INPUT               ("DIRECT"         ),     // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .USE_DPORT             ("TRUE"           ),     // Select D port usage (TRUE or FALSE)
        .USE_MULT              ("MULTIPLY"       ),     // Select multiplier usage ("MULTIPLY", "DYNAMIC", or "NONE")
        .USE_SIMD              ("ONE48"          ),     // SIMD selection ("ONE48", "TWO24", "FOUR12")
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET      ("NO_RESET"       ),     // "NO_RESET", "RESET_MATCH", "RESET_NOT_MATCH" 
        .MASK                  (48'h3fffffffffff ),     // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN               (48'h000000000000 ),     // 48-bit pattern match for pattern detect
        .SEL_MASK              ("MASK"           ),     // "C", "MASK", "ROUNDING_MODE1", "ROUNDING_MODE2" 
        .SEL_PATTERN           ("PATTERN"        ),     // Select pattern value ("PATTERN" or "C")
        .USE_PATTERN_DETECT    ("NO_PATDET"      ),     // Enable pattern detect ("PATDET" or "NO_PATDET")
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG              ('d0              ),     // Number of pipeline stages between A/ACIN and ACOUT (0, 1 or 2)
        .ADREG                 ('d1              ),     // Number of pipeline stages for pre-adder (0 or 1)
        .ALUMODEREG            ('d1              ),     // Number of pipeline stages for ALUMODE (0 or 1)
        .AREG                  ('d0              ),     // Number of pipeline stages for A (0, 1 or 2)
        .BCASCREG              ('d1              ),     // Number of pipeline stages between B/BCIN and BCOUT (0, 1 or 2)
        .BREG                  ('d1              ),     // Number of pipeline stages for B (0, 1 or 2)
        .CARRYINREG            ('d0              ),     // Number of pipeline stages for CARRYIN (0 or 1)
        .CARRYINSELREG         ('d0              ),     // Number of pipeline stages for CARRYINSEL (0 or 1)
        .CREG                  ('d1              ),     // Number of pipeline stages for C (0 or 1)
        .DREG                  ('d0              ),     // Number of pipeline stages for D (0 or 1)
        .INMODEREG             ('d1              ),     // Number of pipeline stages for INMODE (0 or 1)
        .MREG                  ('d1              ),     // Number of multiplier pipeline stages (0 or 1)
        .OPMODEREG             ('d1              ),     // Number of pipeline stages for OPMODE (0 or 1)
        .PREG                  ('d1              )      // Number of pipeline stages for P (0 or 1)
      )
      u_DSP48_E1 
      (
        // Cascade: 30-bit (each) output: Cascade Ports
        .ACOUT                 (                ),      // 30-bit output: A port cascade output
        .BCOUT                 (                ),      // 18-bit output: B port cascade output
        .CARRYCASCOUT          (                ),      // 1-bit output: Cascade carry output
        .MULTSIGNOUT           (                ),      // 1-bit output: Multiplier sign cascade output
        .PCOUT                 (                ),      // 48-bit output: Cascade output
        // Control: 1-bit (each) output: Control Inputs/Status Bits
        .OVERFLOW              (                ),      // 1-bit output: Overflow in add/acc output
        .PATTERNBDETECT        (                ),      // 1-bit output: Pattern bar detect output
        .PATTERNDETECT         (                ),      // 1-bit output: Pattern detect output
        .UNDERFLOW             (                ),      // 1-bit output: Underflow in add/acc output
        // Data: 4-bit (each) output: Data Ports
        .CARRYOUT              (                ),      // 4-bit output: Carry output
        .P                     (dsp_out_p       ),      // 48-bit output: Primary data output
        // Cascade: 30-bit (each) input: Cascade Ports
        .ACIN                  ('d0             ),      // 30-bit input: A cascade data input
        .BCIN                  ('d0             ),      // 18-bit input: B cascade input
        .CARRYCASCIN           ('d0             ),      // 1-bit input: Cascade carry input
        .MULTSIGNIN            ('d0             ),      // 1-bit input: Multiplier sign input
        .PCIN                  ('d0             ),      // 48-bit input: P cascade input
        // Control: 4-bit (each) input: Control Inputs/Status Bits
        .ALUMODE               ('d0             ),      // 4-bit input: ALU control input
        .CARRYINSEL            ('d0             ),      // 3-bit input: Carry select input
        .CLK                   (clk             ),      // 1-bit input: Clock input
        .INMODE                ('d4             ),      // 5-bit input: INMODE control input
        .OPMODE                ('h35        		),      // 7-bit input: Operation mode input
        // Data: 30-bit (each) input: Data Ports
        .A                     (dsp_in_a        ),      // 30-bit input: A data input
        .B                     (dsp_in_b        ),      // 18-bit input: B data input
        .C                     (dsp_in_c        ),      // 48-bit input: C data input
        .CARRYIN               ('d0             ),      // 1-bit input: Carry input signal
        .D                     (dsp_in_d        ),      // 25-bit input: D data input
        // Reset/Clock Enable: 1-bit (each) input: Reset/Clock Enable Inputs
        .CEA1                  ('d0             ),      // 1-bit input: Clock enable input for 1st stage AREG
        .CEA2                  ('d0             ),      // 1-bit input: Clock enable input for 2nd stage AREG
        .CEAD                  ('d1             ),      // 1-bit input: Clock enable input for ADREG
        .CEALUMODE             ('d1             ),      // 1-bit input: Clock enable input for ALUMODE
        .CEB1                  ('d0             ),      // 1-bit input: Clock enable input for 1st stage BREG
        .CEB2                  ('d1             ),      // 1-bit input: Clock enable input for 2nd stage BREG
        .CEC                   ('d1             ),      // 1-bit input: Clock enable input for CREG
        .CECARRYIN             ('d0             ),      // 1-bit input: Clock enable input for CARRYINREG
        .CECTRL                ('d1             ),      // 1-bit input: Clock enable input for OPMODEREG and CARRYINSELREG
        .CED                   ('d0             ),      // 1-bit input: Clock enable input for DREG
        .CEINMODE              ('d1             ),      // 1-bit input: Clock enable input for INMODEREG
        .CEM                   ('d1             ),      // 1-bit input: Clock enable input for MREG
        .CEP                   ('d1             ),      // 1-bit input: Clock enable input for PREG
        .RSTA                  ('d0             ),      // 1-bit input: Reset input for AREG
        .RSTALLCARRYIN         ('d0             ),      // 1-bit input: Reset input for CARRYINREG
        .RSTALUMODE            ('d0             ),      // 1-bit input: Reset input for ALUMODEREG
        .RSTB                  ('d0             ),      // 1-bit input: Reset input for BREG
        .RSTC                  ('d0             ),      // 1-bit input: Reset input for CREG
        .RSTCTRL               ('d0             ),      // 1-bit input: Reset input for OPMODEREG and CARRYINSELREG
        .RSTD                  ('d0             ),      // 1-bit input: Reset input for DREG and ADREG
        .RSTINMODE             ('d0             ),      // 1-bit input: Reset input for INMODEREG
        .RSTM                  ('d0             ),      // 1-bit input: Reset input for MREG
        .RSTP                  ('d0             )       // 1-bit input: Reset input for PREG
      ); 
    
    end
    7: // Four 12bit-adder based on 1 DSP, valid bit-width info: {30,18}+48->52
    begin : mode7
       
      localparam OPTIONAL_REG       = (LATENCY == 2);
      localparam OPTIONAL_CE        = (LATENCY == 2);
      localparam DSP_CARRYOUT_WIDTH = 4;

      wire [DSP_A_WIDTH-1:0]        dsp_in_a;
      wire [DSP_B_WIDTH-1:0]        dsp_in_b;
      wire [DSP_C_WIDTH-1:0]        dsp_in_c;
      wire [DSP_P_WIDTH-1:0]        dsp_out_p;
      wire [DSP_CARRYOUT_WIDTH-1:0] dsp_carryout;

      assign dsp_in_a = a;
      assign dsp_in_b = b;
      assign dsp_in_c = c;
      assign p = {dsp_carryout[3],dsp_out_p[36+:12],
                  dsp_carryout[2],dsp_out_p[24+:12],    
                  dsp_carryout[1],dsp_out_p[12+:12],
                  dsp_carryout[0],dsp_out_p[0 +:12]};
      
      DSP48E1
      #(
        // Feature Control Attributes: Data Path Selection
        .A_INPUT               ("DIRECT"         ),     // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .B_INPUT               ("DIRECT"         ),     // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .USE_DPORT             ("FALSE"          ),     // Select D port usage (TRUE or FALSE)
        .USE_MULT              ("NONE"           ),     // Select multiplier usage ("MULTIPLY", "DYNAMIC", or "NONE")
        .USE_SIMD              ("FOUR12"         ),     // SIMD selection ("ONE48", "TWO24", "FOUR12")
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET      ("NO_RESET"       ),     // "NO_RESET", "RESET_MATCH", "RESET_NOT_MATCH" 
        .MASK                  (48'h3fffffffffff ),     // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN               (48'h000000000000 ),     // 48-bit pattern match for pattern detect
        .SEL_MASK              ("MASK"           ),     // "C", "MASK", "ROUNDING_MODE1", "ROUNDING_MODE2" 
        .SEL_PATTERN           ("PATTERN"        ),     // Select pattern value ("PATTERN" or "C")
        .USE_PATTERN_DETECT    ("NO_PATDET"      ),     // Enable pattern detect ("PATDET" or "NO_PATDET")
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG              (OPTIONAL_REG     ),     // Number of pipeline stages between A/ACIN and ACOUT (0, 1 or 2)
        .ADREG                 ('d0              ),     // Number of pipeline stages for pre-adder (0 or 1)
        .ALUMODEREG            ('d1              ),     // Number of pipeline stages for ALUMODE (0 or 1)
        .AREG                  (OPTIONAL_REG     ),     // Number of pipeline stages for A (0, 1 or 2)
        .BCASCREG              (OPTIONAL_REG     ),     // Number of pipeline stages between B/BCIN and BCOUT (0, 1 or 2)
        .BREG                  (OPTIONAL_REG     ),     // Number of pipeline stages for B (0, 1 or 2)
        .CARRYINREG            ('d0              ),     // Number of pipeline stages for CARRYIN (0 or 1)
        .CARRYINSELREG         ('d0              ),     // Number of pipeline stages for CARRYINSEL (0 or 1)
        .CREG                  (OPTIONAL_REG     ),     // Number of pipeline stages for C (0 or 1)
        .DREG                  ('d0              ),     // Number of pipeline stages for D (0 or 1)
        .INMODEREG             ('d1              ),     // Number of pipeline stages for INMODE (0 or 1)
        .MREG                  ('d0              ),     // Number of multiplier pipeline stages (0 or 1)
        .OPMODEREG             ('d1              ),     // Number of pipeline stages for OPMODE (0 or 1)
        .PREG                  ('d1              )      // Number of pipeline stages for P (0 or 1)
      )
      u_DSP48_E1
      (
        // Cascade: 30-bit (each) output: Cascade Ports
        .ACOUT                 (                ),      // 30-bit output: A port cascade output
        .BCOUT                 (                ),      // 18-bit output: B port cascade output
        .CARRYCASCOUT          (                ),      // 1-bit output: Cascade carry output
        .MULTSIGNOUT           (                ),      // 1-bit output: Multiplier sign cascade output
        .PCOUT                 (                ),      // 48-bit output: Cascade output
        // Control: 1-bit (each) output: Control Inputs/Status Bits
        .OVERFLOW              (                ),      // 1-bit output: Overflow in add/acc output
        .PATTERNBDETECT        (                ),      // 1-bit output: Pattern bar detect output
        .PATTERNDETECT         (                ),      // 1-bit output: Pattern detect output
        .UNDERFLOW             (                ),      // 1-bit output: Underflow in add/acc output
        // Data: 4-bit (each) output: Data Ports
        .CARRYOUT              (dsp_carryout    ),      // 4-bit output: Carry output
        .P                     (dsp_out_p       ),      // 48-bit output: Primary data output
        // Cascade: 30-bit (each) input: Cascade Ports
        .ACIN                  ('d0             ),      // 30-bit input: A cascade data input
        .BCIN                  ('d0             ),      // 18-bit input: B cascade input
        .CARRYCASCIN           ('d0             ),      // 1-bit input: Cascade carry input
        .MULTSIGNIN            ('d0             ),      // 1-bit input: Multiplier sign input
        .PCIN                  ('d0             ),      // 48-bit input: P cascade input
        // Control: 4-bit (each) input: Control Inputs/Status Bits
        .ALUMODE               ('d0             ),      // 4-bit input: ALU control input
        .CARRYINSEL            ('d0             ),      // 3-bit input: Carry select input
        .CLK                   (clk             ),      // 1-bit input: Clock input
        .INMODE                ('d0             ),      // 5-bit input: INMODE control input
        .OPMODE                ('hf             ),      // 7-bit input: Operation mode input
        // Data: 30-bit (each) input: Data Ports
        .A                     (dsp_in_a        ),      // 30-bit input: A data input
        .B                     (dsp_in_b        ),      // 18-bit input: B data input
        .C                     (dsp_in_c        ),      // 48-bit input: C data input
        .CARRYIN               ('d0             ),      // 1-bit input: Carry input signal
        .D                     ('d0             ),      // 25-bit input: D data input
        // Reset/Clock Enable: 1-bit (each) input: Reset/Clock Enable Inputs
        .CEA1                  ('d0             ),      // 1-bit input: Clock enable input for 1st stage AREG
        .CEA2                  (OPTIONAL_CE     ),      // 1-bit input: Clock enable input for 2nd stage AREG
        .CEAD                  ('d0             ),      // 1-bit input: Clock enable input for ADREG
        .CEALUMODE             ('d1             ),      // 1-bit input: Clock enable input for ALUMODE
        .CEB1                  ('d0             ),      // 1-bit input: Clock enable input for 1st stage BREG
        .CEB2                  (OPTIONAL_CE     ),      // 1-bit input: Clock enable input for 2nd stage BREG
        .CEC                   (OPTIONAL_CE     ),      // 1-bit input: Clock enable input for CREG
        .CECARRYIN             ('d0             ),      // 1-bit input: Clock enable input for CARRYINREG
        .CECTRL                ('d1             ),      // 1-bit input: Clock enable input for OPMODEREG and CARRYINSELREG
        .CED                   ('d0             ),      // 1-bit input: Clock enable input for DREG
        .CEINMODE              ('d1             ),      // 1-bit input: Clock enable input for INMODEREG
        .CEM                   ('d0             ),      // 1-bit input: Clock enable input for MREG
        .CEP                   ('d1             ),      // 1-bit input: Clock enable input for PREG
        .RSTA                  ('d0             ),      // 1-bit input: Reset input for AREG
        .RSTALLCARRYIN         ('d0             ),      // 1-bit input: Reset input for CARRYINREG
        .RSTALUMODE            ('d0             ),      // 1-bit input: Reset input for ALUMODEREG
        .RSTB                  ('d0             ),      // 1-bit input: Reset input for BREG
        .RSTC                  ('d0             ),      // 1-bit input: Reset input for CREG
        .RSTCTRL               ('d0             ),      // 1-bit input: Reset input for OPMODEREG and CARRYINSELREG
        .RSTD                  ('d0             ),      // 1-bit input: Reset input for DREG and ADREG
        .RSTINMODE             ('d0             ),      // 1-bit input: Reset input for INMODEREG
        .RSTM                  ('d0             ),      // 1-bit input: Reset input for MREG
        .RSTP                  ('d0             )       // 1-bit input: Reset input for PREG
      ); 
    
    end
    endcase
  
  end
  else 
  begin : dsp_e2

    case(FUNC_MODE)
    0: // Multiplier based on 1 DSP, valid bit width info: 27x18->48 
    begin : mode0
        
      localparam OPTIONAL_REG0 = (LATENCY >= 2);
      localparam OPTIONAL_REG1 = (LATENCY == 3);
      localparam OPTIONAL_CE0  = (LATENCY >= 2);
      localparam OPTIONAL_CE1  = (LATENCY == 3);

      localparam A_SIGN_EXPAND = DSP_A_WIDTH - A_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a;
      wire [DSP_B_WIDTH-1:0] dsp_in_b;
      wire [DSP_P_WIDTH-1:0] dsp_out_p;  

      assign dsp_in_a = {{(A_SIGN_EXPAND){a[A_WIDTH-1]}},a};
      assign dsp_in_b = b;
      assign p = dsp_out_p;

      DSP48E2
      #(
        // Feature Control Attributes: Data Path Selection
        .AMULTSEL					          ("A"			        ), 	// Selects A input to multiplier (A, AD)
        .A_INPUT						        ("DIRECT"	        ),  // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .BMULTSEL					          ("B"			        ),  // Selects B input to multiplier (AD, B)
        .B_INPUT					          ("DIRECT"	        ),  // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .PREADDINSEL				        ("A"			        ),  // Selects input to pre-adder (A, B)
        .RND						            (48'h000000000000	),  // Rounding Constant
        .USE_MULT					          ("MULTIPLY"	      ),  // Select multiplier usage (DYNAMIC, MULTIPLY, NONE)
        .USE_SIMD					          ("ONE48"		      ),  // SIMD selection (FOUR12, ONE48, TWO24)
        .USE_WIDEXOR				        ("FALSE"		      ),  // Use the Wide XOR function (FALSE, TRUE)
        .XORSIMD					          ("XOR24_48_96"		),  // Mode of operation for the Wide XOR (XOR12, XOR24_48_96)
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET	          ("NO_RESET"			  ),  // NO_RESET, RESET_MATCH, RESET_NOT_MATCH
        .AUTORESET_PRIORITY         ("RESET"		      ),  // Priority of AUTORESET vs. CEP (CEP, RESET).
        .MASK						            (48'h3fffffffffff	),  // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN					          (48'h000000000000	),  // 48-bit pattern match for pattern detect
        .SEL_MASK				            ("MASK"			    	),  // C, MASK, ROUNDING_MODE1, ROUNDING_MODE2
        .SEL_PATTERN				        ("PATTERN"		    ),  // Select pattern value (C, PATTERN)
        .USE_PATTERN_DETECT		      ("NO_PATDET"	    ),  // Enable pattern detect (NO_PATDET, PATDET)
        // Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
        .IS_ALUMODE_INVERTED		    (4'b0000		      ),  // Optional inversion for ALUMODE
        .IS_CARRYIN_INVERTED		    (1'b0				      ),  // Optional inversion for CARRYIN
        .IS_CLK_INVERTED			      (1'b0				      ),  // Optional inversion for CLK
        .IS_INMODE_INVERTED		      (5'b00000		      ),  // Optional inversion for INMODE
        .IS_OPMODE_INVERTED		      (9'b000000000	    ),  // Optional inversion for OPMODE
        .IS_RSTALLCARRYIN_INVERTED  (1'b0			        ),  // Optional inversion for RSTALLCARRYIN
        .IS_RSTALUMODE_INVERTED		  (1'b0			        ),  // Optional inversion for RSTALUMODE
        .IS_RSTA_INVERTED			      (1'b0			        ),  // Optional inversion for RSTA
        .IS_RSTB_INVERTED			      (1'b0			        ),  // Optional inversion for RSTB
        .IS_RSTCTRL_INVERTED		    (1'b0			        ),  // Optional inversion for RSTCTRL
        .IS_RSTC_INVERTED			      (1'b0			        ),  // Optional inversion for RSTC
        .IS_RSTD_INVERTED			      (1'b0			        ),  // Optional inversion for RSTD
        .IS_RSTINMODE_INVERTED	    (1'b0			        ),  // Optional inversion for RSTINMODE
        .IS_RSTM_INVERTED			      (1'b0			        ),  // Optional inversion for RSTM
        .IS_RSTP_INVERTED			      (1'b0			        ),  // Optional inversion for RSTP
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG					          (OPTIONAL_REG1    ),  // Number of pipeline stages between A/ACIN and ACOUT (0-2)
        .ADREG						          ('d0				      ),  // Pipeline stages for pre-adder (0-1)
        .ALUMODEREG				          ('d1				      ),  // Pipeline stages for ALUMODE (0-1)
        .AREG						            (OPTIONAL_REG1	  ),  // Pipeline stages for A (0-2)
        .BCASCREG					          (OPTIONAL_REG1	  ),  // Number of pipeline stages between B/BCIN and BCOUT (0-2)
        .BREG							          (OPTIONAL_REG1	  ),  // Pipeline stages for B (0-2)
        .CARRYINREG				          ('d0				      ),  // Pipeline stages for CARRYIN (0-1)
        .CARRYINSELREG			        ('d0				      ),  // Pipeline stages for CARRYINSEL (0-1)
        .CREG						            ('d0				      ),  // Pipeline stages for C (0-1)
        .DREG						            ('d0				      ),  // Pipeline stages for D (0-1)
        .INMODEREG				          ('d1				      ),  // Pipeline stages for INMODE (0-1)
        .MREG						            ('d1				      ),  // Multiplier pipeline stages (0-1)
        .OPMODEREG				          ('d1				      ),  // Pipeline stages for OPMODE (0-1)
        .PREG						            (OPTIONAL_REG0    )   // Number of pipeline stages for P (0-1)
      )
      u_DSP48_E2 
      (
         // Cascade outputs: Cascade Ports
         .ACOUT					            (                 ),  // 30-bit output: A port cascade
         .BCOUT					            (                 ),  // 18-bit output: B cascade
         .CARRYCASCOUT		          (                 ),  // 1-bit output: Cascade carry
         .MULTSIGNOUT		            (                 ),  // 1-bit output: Multiplier sign cascade
         .PCOUT					            (                 ),  // 48-bit output: Cascade output
         // Control outputs: Control Inputs/Status Bits
         .OVERFLOW					        (                 ),  // 1-bit output: Overflow in add/acc
         .PATTERNBDETECT			      (                 ), 	// 1-bit output: Pattern bar detect
         .PATTERNDETECT			        (                 ),  // 1-bit output: Pattern detect
         .UNDERFLOW				          (                 ),  // 1-bit output: Underflow in add/acc
         // Data outputs: Data Ports
         .CARRYOUT					        (	              	),  // 4-bit output: Carry
         .P						              (dsp_out_p      	),  // 48-bit output: Primary data
         .XOROUT					          (     		    		),  // 8-bit output: XOR data
         // Cascade inputs: Cascade Ports
         .ACIN						          ('d0 			        ),  // 30-bit input: A cascade data
         .BCIN						          ('d0 			        ),  // 18-bit input: B cascade
         .CARRYCASCIN		            ('d0         	    ),  // 1-bit input: Cascade carry
         .MULTSIGNIN			          ('d0       		    ),  // 1-bit input: Multiplier sign cascade
         .PCIN						          ('d0 			        ),  // 48-bit input: P cascade
         // Control inputs: Control Inputs/Status Bits
         .ALUMODE					          ('d0      	      ),  // 4-bit input: ALU control
         .CARRYINSEL				        ('d0      		  	),  // 3-bit input: Carry select
         .CLK						            (clk  		        ),  // 1-bit input: Clock
         .INMODE					          ('d0    		      ),  // 5-bit input: INMODE control
         .OPMODE					          ('h05  			      ),  // 9-bit input: Operation mode
         // Data inputs: Data Ports
         .A						              (dsp_in_a				  ),  // 30-bit input: A data
         .B						              (dsp_in_b				  ),  // 18-bit input: B data
         .C						              ('d0   		        ),  // 48-bit input: C data
         .CARRYIN			              ('d0    	        ),  // 1-bit input: Carry-in
         .D						              ('d0			        ),  // 27-bit input: D data
         // Reset/Clock Enable inputs: Reset/Clock Enable Inputs
         .CEA1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage AREG
         .CEA2						          (OPTIONAL_CE1     ),  // 1-bit input: Clock enable for 2nd stage AREG
         .CEAD						          ('d0              ),  // 1-bit input: Clock enable for ADREG
         .CEALUMODE			            ('d1              ),  // 1-bit input: Clock enable for ALUMODE
         .CEB1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage BREG
         .CEB2						          (OPTIONAL_CE1     ),  // 1-bit input: Clock enable for 2nd stage BREG
         .CEC						            ('d0              ),  // 1-bit input: Clock enable for CREG
         .CECARRYIN			            ('d0              ),  // 1-bit input: Clock enable for CARRYINREG
         .CECTRL					          ('d1              ),  // 1-bit input: Clock enable for OPMODEREG and CARRYINSELREG
         .CED						            ('d0              ),  // 1-bit input: Clock enable for DREG
         .CEINMODE				          ('d1              ),  // 1-bit input: Clock enable for INMODEREG
         .CEM						            ('d1              ),  // 1-bit input: Clock enable for MREG
         .CEP						            (OPTIONAL_CE0     ),  // 1-bit input: Clock enable for PREG
         .RSTA						          ('d0              ),  // 1-bit input: Reset for AREG
         .RSTALLCARRYIN	            ('d0          		),  // 1-bit input: Reset for CARRYINREG
         .RSTALUMODE			          ('d0              ),  // 1-bit input: Reset for ALUMODEREG
         .RSTB						          ('d0              ),  // 1-bit input: Reset for BREG
         .RSTC						          ('d0              ),  // 1-bit input: Reset for CREG
         .RSTCTRL				            ('d0              ),  // 1-bit input: Reset for OPMODEREG and CARRYINSELREG
         .RSTD						          ('d0              ),  // 1-bit input: Reset for DREG and ADREG
         .RSTINMODE			            ('d0              ),  // 1-bit input: Reset for INMODEREG
         .RSTM						          ('d0              ),  // 1-bit input: Reset for MREG
         .RSTP						          ('d0              )   // 1-bit input: Reset for PREG
      );  

    end
    1: // Multiplier based on 2 DSP, valid bit width info: 44x18->62 
    begin : mode1
        
      localparam OPTIONAL_REG0_P0 = (LATENCY >= 3);
      localparam OPTIONAL_REG1_P0 = (LATENCY == 4);
      localparam OPTIONAL_REG_P1  = (LATENCY - 2);
      localparam OPTIONAL_CE0  = (LATENCY >= 3);
      localparam OPTIONAL_CE1  = (LATENCY == 4);

      localparam A_SIGN_EXPAND_P0 = DSP_A_WIDTH - DSP_SHIFT;
      localparam A_SIGN_EXPAND_P1 = DSP_A_WIDTH - (A_WIDTH-DSP_SHIFT);
      localparam P_PART0_WIDTH = DSP_SHIFT;
      localparam P_PART1_WIDTH = P_WIDTH - P_PART0_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a_p0;
      wire [DSP_A_WIDTH-1:0] dsp_in_a_p1;
      wire [DSP_B_WIDTH-1:0] dsp_in_b;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p0;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p1;
      wire [DSP_P_WIDTH-1:0] dsp_out_pcout_p0;

      reg  [P_PART0_WIDTH-1:0] p_part0 = 'd0;
      wire [P_PART1_WIDTH-1:0] p_part1      ;

      assign dsp_in_a_p0 = {{(A_SIGN_EXPAND_P0){1'b0}},a[DSP_SHIFT-1:0]};
      assign dsp_in_a_p1 = {{(A_SIGN_EXPAND_P1){a[A_WIDTH-1]}},a[A_WIDTH-1:DSP_SHIFT]};
      assign dsp_in_b    = b;
    
      always@(posedge clk)
      begin
        p_part0 <= dsp_out_p_p0[P_PART0_WIDTH-1:0];
      end
     
      assign p_part1 = dsp_out_p_p1[P_PART1_WIDTH-1:0];

      assign p = {p_part1,p_part0};   
    
      DSP48E2
      #(
        // Feature Control Attributes: Data Path Selection
        .AMULTSEL					         ("A"			          ), 	// Selects A input to multiplier (A, AD)
        .A_INPUT						       ("DIRECT"	        ),  // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .BMULTSEL					         ("B"			          ),  // Selects B input to multiplier (AD, B)
        .B_INPUT					         ("DIRECT"	        ),  // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .PREADDINSEL				       ("A"			          ),  // Selects input to pre-adder (A, B)
        .RND						           (48'h000000000000	),  // Rounding Constant
        .USE_MULT					         ("MULTIPLY"	      ),  // Select multiplier usage (DYNAMIC, MULTIPLY, NONE)
        .USE_SIMD					         ("ONE48"		        ),  // SIMD selection (FOUR12, ONE48, TWO24)
        .USE_WIDEXOR				       ("FALSE"		        ),  // Use the Wide XOR function (FALSE, TRUE)
        .XORSIMD					         ("XOR24_48_96"		  ),  // Mode of operation for the Wide XOR (XOR12, XOR24_48_96)
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET	         ("NO_RESET"			  ),  // NO_RESET, RESET_MATCH, RESET_NOT_MATCH
        .AUTORESET_PRIORITY        ("RESET"		        ),  // Priority of AUTORESET vs. CEP (CEP, RESET).
        .MASK						           (48'h3fffffffffff	),  // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN					         (48'h000000000000	),  // 48-bit pattern match for pattern detect
        .SEL_MASK				           ("MASK"			    	),  // C, MASK, ROUNDING_MODE1, ROUNDING_MODE2
        .SEL_PATTERN				       ("PATTERN"		      ),  // Select pattern value (C, PATTERN)
        .USE_PATTERN_DETECT		     ("NO_PATDET"	      ),  // Enable pattern detect (NO_PATDET, PATDET)
        // Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
        .IS_ALUMODE_INVERTED		   (4'b0000		        ),  // Optional inversion for ALUMODE
        .IS_CARRYIN_INVERTED		   (1'b0				      ),  // Optional inversion for CARRYIN
        .IS_CLK_INVERTED			     (1'b0				      ),  // Optional inversion for CLK
        .IS_INMODE_INVERTED		     (5'b00000		      ),  // Optional inversion for INMODE
        .IS_OPMODE_INVERTED		     (9'b000000000	    ),  // Optional inversion for OPMODE
        .IS_RSTALLCARRYIN_INVERTED (1'b0			        ),  // Optional inversion for RSTALLCARRYIN
        .IS_RSTALUMODE_INVERTED		 (1'b0			        ),  // Optional inversion for RSTALUMODE
        .IS_RSTA_INVERTED			     (1'b0			        ),  // Optional inversion for RSTA
        .IS_RSTB_INVERTED			     (1'b0			        ),  // Optional inversion for RSTB
        .IS_RSTCTRL_INVERTED		   (1'b0			        ),  // Optional inversion for RSTCTRL
        .IS_RSTC_INVERTED			     (1'b0			        ),  // Optional inversion for RSTC
        .IS_RSTD_INVERTED			     (1'b0			        ),  // Optional inversion for RSTD
        .IS_RSTINMODE_INVERTED	   (1'b0			        ),  // Optional inversion for RSTINMODE
        .IS_RSTM_INVERTED			     (1'b0			        ),  // Optional inversion for RSTM
        .IS_RSTP_INVERTED			     (1'b0			        ),  // Optional inversion for RSTP
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG					         (OPTIONAL_REG0_P0  ),  // Number of pipeline stages between A/ACIN and ACOUT (0-2)
        .ADREG						         ('d0               ),  // Pipeline stages for pre-adder (0-1)
        .ALUMODEREG				         ('d1               ),  // Pipeline stages for ALUMODE (0-1)
        .AREG						           (OPTIONAL_REG0_P0  ),  // Pipeline stages for A (0-2)
        .BCASCREG					         (OPTIONAL_REG0_P0  ),  // Number of pipeline stages between B/BCIN and BCOUT (0-2)
        .BREG							         (OPTIONAL_REG0_P0  ),  // Pipeline stages for B (0-2)
        .CARRYINREG				         ('d0               ),  // Pipeline stages for CARRYIN (0-1)
        .CARRYINSELREG			       ('d0               ),  // Pipeline stages for CARRYINSEL (0-1)
        .CREG						           ('d0               ),  // Pipeline stages for C (0-1)
        .DREG						           ('d0               ),  // Pipeline stages for D (0-1)
        .INMODEREG				         ('d1               ),  // Pipeline stages for INMODE (0-1)
        .MREG						           ('d1               ),  // Multiplier pipeline stages (0-1)
        .OPMODEREG				         ('d1               ),  // Pipeline stages for OPMODE (0-1)
        .PREG						           (OPTIONAL_REG1_P0  )   // Number of pipeline stages for P (0-1)
      )
      u_DSP48_E2_p0 
      (
        // Cascade outputs: Cascade Ports
        .ACOUT					          (                 ),  // 30-bit output: A port cascade
        .BCOUT					          (                 ),  // 18-bit output: B cascade
        .CARRYCASCOUT		          (                 ),  // 1-bit output: Cascade carry
        .MULTSIGNOUT		          (                 ),  // 1-bit output: Multiplier sign cascade
        .PCOUT					          (dsp_out_pcout_p0 ),  // 48-bit output: Cascade output
        // Control outputs: Control Inputs/Status Bits
        .OVERFLOW					        (                 ),  // 1-bit output: Overflow in add/acc
        .PATTERNBDETECT			      (                 ), 	// 1-bit output: Pattern bar detect
        .PATTERNDETECT			      (                 ),  // 1-bit output: Pattern detect
        .UNDERFLOW				        (                 ),  // 1-bit output: Underflow in add/acc
        // Data outputs: Data Ports
        .CARRYOUT					        (	              	),  // 4-bit output: Carry
        .P						            (dsp_out_p_p0	   	),  // 48-bit output: Primary data
        .XOROUT					          (     		    		),  // 8-bit output: XOR data
        // Cascade inputs: Cascade Ports
        .ACIN						          ('d0 			        ),  // 30-bit input: A cascade data
        .BCIN						          ('d0 			        ),  // 18-bit input: B cascade
        .CARRYCASCIN		          ('d0         	    ),  // 1-bit input: Cascade carry
        .MULTSIGNIN			          ('d0       		    ),  // 1-bit input: Multiplier sign cascade
        .PCIN						          ('d0 			        ),  // 48-bit input: P cascade
        // Control inputs: Control Inputs/Status Bits
        .ALUMODE					        ('d0      	      ),  // 4-bit input: ALU control
        .CARRYINSEL				        ('d0      		  	),  // 3-bit input: Carry select
        .CLK						          (clk  		        ),  // 1-bit input: Clock
        .INMODE					          ('d0    		      ),  // 5-bit input: INMODE control
        .OPMODE					          ('h05  			      ),  // 9-bit input: Operation mode
        // Data inputs: Data Ports
        .A						            (dsp_in_a_p0      ),  // 30-bit input: A data
        .B						            (dsp_in_b         ),  // 18-bit input: B data
        .C						            ('d0   		        ),  // 48-bit input: C data
        .CARRYIN			            ('d0    	        ),  // 1-bit input: Carry-in
        .D						            ('d0			        ),  // 27-bit input: D data
        // Reset/Clock Enable inputs: Reset/Clock Enable Inputs
        .CEA1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage AREG
        .CEA2						          (OPTIONAL_CE0     ),  // 1-bit input: Clock enable for 2nd stage AREG
        .CEAD						          ('d0              ),  // 1-bit input: Clock enable for ADREG
        .CEALUMODE			          ('d1              ),  // 1-bit input: Clock enable for ALUMODE
        .CEB1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage BREG
        .CEB2						          (OPTIONAL_CE0     ),  // 1-bit input: Clock enable for 2nd stage BREG
        .CEC						          ('d0              ),  // 1-bit input: Clock enable for CREG
        .CECARRYIN			          ('d0              ),  // 1-bit input: Clock enable for CARRYINREG
        .CECTRL					          ('d1              ),  // 1-bit input: Clock enable for OPMODEREG and CARRYINSELREG
        .CED						          ('d0              ),  // 1-bit input: Clock enable for DREG
        .CEINMODE				          ('d1              ),  // 1-bit input: Clock enable for INMODEREG
        .CEM						          ('d1              ),  // 1-bit input: Clock enable for MREG
        .CEP						          (OPTIONAL_CE1     ),  // 1-bit input: Clock enable for PREG
        .RSTA						          ('d0              ),  // 1-bit input: Reset for AREG
        .RSTALLCARRYIN	          ('d0          		),  // 1-bit input: Reset for CARRYINREG
        .RSTALUMODE			          ('d0              ),  // 1-bit input: Reset for ALUMODEREG
        .RSTB						          ('d0              ),  // 1-bit input: Reset for BREG
        .RSTC						          ('d0              ),  // 1-bit input: Reset for CREG
        .RSTCTRL				          ('d0              ),  // 1-bit input: Reset for OPMODEREG and CARRYINSELREG
        .RSTD						          ('d0              ),  // 1-bit input: Reset for DREG and ADREG
        .RSTINMODE			          ('d0              ),  // 1-bit input: Reset for INMODEREG
        .RSTM						          ('d0              ),  // 1-bit input: Reset for MREG
        .RSTP						          ('d0              )   // 1-bit input: Reset for PREG
      );

      DSP48E2
      #(
        // Feature Control Attributes: Data Path Selection
        .AMULTSEL					          ("A"			        ), 	// Selects A input to multiplier (A, AD)
        .A_INPUT						        ("DIRECT"	        ),  // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .BMULTSEL					          ("B"			        ),  // Selects B input to multiplier (AD, B)
        .B_INPUT					          ("DIRECT"	        ),  // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .PREADDINSEL				        ("A"			        ),  // Selects input to pre-adder (A, B)
        .RND						            (48'h000000000000	),  // Rounding Constant
        .USE_MULT					          ("MULTIPLY"	      ),  // Select multiplier usage (DYNAMIC, MULTIPLY, NONE)
        .USE_SIMD					          ("ONE48"		      ),  // SIMD selection (FOUR12, ONE48, TWO24)
        .USE_WIDEXOR				        ("FALSE"		      ),  // Use the Wide XOR function (FALSE, TRUE)
        .XORSIMD					          ("XOR24_48_96"		),  // Mode of operation for the Wide XOR (XOR12, XOR24_48_96)
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET	          ("NO_RESET"			  ),  // NO_RESET, RESET_MATCH, RESET_NOT_MATCH
        .AUTORESET_PRIORITY         ("RESET"		      ),  // Priority of AUTORESET vs. CEP (CEP, RESET).
        .MASK						            (48'h3fffffffffff	),  // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN					          (48'h000000000000	),  // 48-bit pattern match for pattern detect
        .SEL_MASK				            ("MASK"			    	),  // C, MASK, ROUNDING_MODE1, ROUNDING_MODE2
        .SEL_PATTERN				        ("PATTERN"		    ),  // Select pattern value (C, PATTERN)
        .USE_PATTERN_DETECT		      ("NO_PATDET"	    ),  // Enable pattern detect (NO_PATDET, PATDET)
        // Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
        .IS_ALUMODE_INVERTED		    (4'b0000		      ),  // Optional inversion for ALUMODE
        .IS_CARRYIN_INVERTED		    (1'b0				      ),  // Optional inversion for CARRYIN
        .IS_CLK_INVERTED			      (1'b0				      ),  // Optional inversion for CLK
        .IS_INMODE_INVERTED		      (5'b00000		      ),  // Optional inversion for INMODE
        .IS_OPMODE_INVERTED		      (9'b000000000	    ),  // Optional inversion for OPMODE
        .IS_RSTALLCARRYIN_INVERTED  (1'b0			        ),  // Optional inversion for RSTALLCARRYIN
        .IS_RSTALUMODE_INVERTED		  (1'b0			        ),  // Optional inversion for RSTALUMODE
        .IS_RSTA_INVERTED			      (1'b0			        ),  // Optional inversion for RSTA
        .IS_RSTB_INVERTED			      (1'b0			        ),  // Optional inversion for RSTB
        .IS_RSTCTRL_INVERTED		    (1'b0			        ),  // Optional inversion for RSTCTRL
        .IS_RSTC_INVERTED			      (1'b0			        ),  // Optional inversion for RSTC
        .IS_RSTD_INVERTED			      (1'b0			        ),  // Optional inversion for RSTD
        .IS_RSTINMODE_INVERTED	    (1'b0			        ),  // Optional inversion for RSTINMODE
        .IS_RSTM_INVERTED			      (1'b0			        ),  // Optional inversion for RSTM
        .IS_RSTP_INVERTED			      (1'b0			        ),  // Optional inversion for RSTP
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG					          (OPTIONAL_REG_P1  ),  // Number of pipeline stages between A/ACIN and ACOUT (0-2)
        .ADREG						          ('d0              ),  // Pipeline stages for pre-adder (0-1)
        .ALUMODEREG				          ('d1              ),  // Pipeline stages for ALUMODE (0-1)
        .AREG						            (OPTIONAL_REG_P1  ),  // Pipeline stages for A (0-2)
        .BCASCREG					          (OPTIONAL_REG_P1  ),  // Number of pipeline stages between B/BCIN and BCOUT (0-2)
        .BREG							          (OPTIONAL_REG_P1  ),  // Pipeline stages for B (0-2)
        .CARRYINREG				          ('d0              ),  // Pipeline stages for CARRYIN (0-1)
        .CARRYINSELREG			        ('d0              ),  // Pipeline stages for CARRYINSEL (0-1)
        .CREG						            ('d0              ),  // Pipeline stages for C (0-1)
        .DREG						            ('d0              ),  // Pipeline stages for D (0-1)
        .INMODEREG				          ('d1              ),  // Pipeline stages for INMODE (0-1)
        .MREG						            ('d1              ),  // Multiplier pipeline stages (0-1)
        .OPMODEREG				          ('d1              ),  // Pipeline stages for OPMODE (0-1)
        .PREG						            ('d1              )   // Number of pipeline stages for P (0-1)
      )
      u_DSP48_E2_p1 
      (
        // Cascade outputs: Cascade Ports
        .ACOUT					          (                 ),  // 30-bit output: A port cascade
        .BCOUT					          (                 ),  // 18-bit output: B cascade
        .CARRYCASCOUT		          (                 ),  // 1-bit output: Cascade carry
        .MULTSIGNOUT		          (                 ),  // 1-bit output: Multiplier sign cascade
        .PCOUT					          (                 ),  // 48-bit output: Cascade output
        // Control outputs: Control Inputs/Status Bits
        .OVERFLOW					        (                 ),  // 1-bit output: Overflow in add/acc
        .PATTERNBDETECT			      (                 ), 	// 1-bit output: Pattern bar detect
        .PATTERNDETECT			      (                 ),  // 1-bit output: Pattern detect
        .UNDERFLOW				        (                 ),  // 1-bit output: Underflow in add/acc
        // Data outputs: Data Ports
        .CARRYOUT					        (	              	),  // 4-bit output: Carry
        .P						            (dsp_out_p_p1    	),  // 48-bit output: Primary data
        .XOROUT					          (     		    		),  // 8-bit output: XOR data
        // Cascade inputs: Cascade Ports
        .ACIN						          ('d0 			        ),  // 30-bit input: A cascade data
        .BCIN						          ('d0 			        ),  // 18-bit input: B cascade
        .CARRYCASCIN		          ('d0         	    ),  // 1-bit input: Cascade carry
        .MULTSIGNIN			          ('d0       		    ),  // 1-bit input: Multiplier sign cascade
        .PCIN						          (dsp_out_pcout_p0 ),  // 48-bit input: P cascade
        // Control inputs: Control Inputs/Status Bits
        .ALUMODE					        ('d0      	      ),  // 4-bit input: ALU control
        .CARRYINSEL				        ('d0      		  	),  // 3-bit input: Carry select
        .CLK						          (clk  		        ),  // 1-bit input: Clock
        .INMODE					          ('d0    		      ),  // 5-bit input: INMODE control
        .OPMODE					          ('h55  			      ),  // 9-bit input: Operation mode
        // Data inputs: Data Ports
        .A						            (dsp_in_a_p1      ),  // 30-bit input: A data
        .B						            (dsp_in_b         ),  // 18-bit input: B data
        .C						            ('d0			        ),  // 48-bit input: C data
        .CARRYIN			            ('d0    	        ),  // 1-bit input: Carry-in
        .D						            ('d0			        ),  // 27-bit input: D data
        // Reset/Clock Enable inputs: Reset/Clock Enable Inputs
        .CEA1						          (OPTIONAL_CE1     ),  // 1-bit input: Clock enable for 1st stage AREG
        .CEA2						          (OPTIONAL_CE0     ),  // 1-bit input: Clock enable for 2nd stage AREG
        .CEAD						          ('d0              ),  // 1-bit input: Clock enable for ADREG
        .CEALUMODE			          ('d1              ),  // 1-bit input: Clock enable for ALUMODE
        .CEB1						          (OPTIONAL_CE1     ),  // 1-bit input: Clock enable for 1st stage BREG
        .CEB2						          (OPTIONAL_CE0     ),  // 1-bit input: Clock enable for 2nd stage BREG
        .CEC						          ('d0              ),  // 1-bit input: Clock enable for CREG
        .CECARRYIN			          ('d0              ),  // 1-bit input: Clock enable for CARRYINREG
        .CECTRL					          ('d1              ),  // 1-bit input: Clock enable for OPMODEREG and CARRYINSELREG
        .CED						          ('d0              ),  // 1-bit input: Clock enable for DREG
        .CEINMODE				          ('d1              ),  // 1-bit input: Clock enable for INMODEREG
        .CEM						          ('d1              ),  // 1-bit input: Clock enable for MREG
        .CEP						          ('d1              ),  // 1-bit input: Clock enable for PREG
        .RSTA						          ('d0              ),  // 1-bit input: Reset for AREG
        .RSTALLCARRYIN	          ('d0          		),  // 1-bit input: Reset for CARRYINREG
        .RSTALUMODE			          ('d0              ),  // 1-bit input: Reset for ALUMODEREG
        .RSTB						          ('d0              ),  // 1-bit input: Reset for BREG
        .RSTC						          ('d0              ),  // 1-bit input: Reset for CREG
        .RSTCTRL				          ('d0              ),  // 1-bit input: Reset for OPMODEREG and CARRYINSELREG
        .RSTD						          ('d0              ),  // 1-bit input: Reset for DREG and ADREG
        .RSTINMODE			          ('d0              ),  // 1-bit input: Reset for INMODEREG
        .RSTM						          ('d0              ),  // 1-bit input: Reset for MREG
        .RSTP						          ('d0              )   // 1-bit input: Reset for PREG
      );   
    
    end
    2: // Multiplier based on 2 DSP, valid bit width info: 27x35->62 
    begin : mode2

      localparam OPTIONAL_REG0_P0 = (LATENCY >= 3);
      localparam OPTIONAL_REG1_P0 = (LATENCY == 4);
      localparam OPTIONAL_REG_P1  = (LATENCY - 2);
      localparam OPTIONAL_CE0  = (LATENCY >= 3);
      localparam OPTIONAL_CE1  = (LATENCY == 4);

      localparam A_SIGN_EXPAND = DSP_A_WIDTH - A_WIDTH;
      localparam P_PART0_WIDTH = DSP_SHIFT;
      localparam P_PART1_WIDTH = P_WIDTH - P_PART0_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a;
      wire [DSP_B_WIDTH-1:0] dsp_in_b_p0;
      wire [DSP_B_WIDTH-1:0] dsp_in_b_p1;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p0;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p1;
      wire [DSP_P_WIDTH-1:0] dsp_out_pcout_p0;

      reg  [P_PART0_WIDTH-1:0] p_part0 = 'd0;
      wire [P_PART1_WIDTH-1:0] p_part1      ;     

      assign dsp_in_a    = {{(A_SIGN_EXPAND){a[A_WIDTH-1]}},a};
      assign dsp_in_b_p0 = {1'b0,b[DSP_SHIFT-1:0]};
      assign dsp_in_b_p1 = b[B_WIDTH-1:DSP_SHIFT];
   
      always@(posedge clk)
      begin
        p_part0 <= dsp_out_p_p0[P_PART0_WIDTH-1:0];
      end
     
      assign p_part1 = dsp_out_p_p1[P_PART1_WIDTH-1:0];

      assign p = {p_part1,p_part0};  
    
      DSP48E2
      #(
        // Feature Control Attributes: Data Path Selection
        .AMULTSEL					         ("A"			          ), 	// Selects A input to multiplier (A, AD)
        .A_INPUT						       ("DIRECT"	        ),  // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .BMULTSEL					         ("B"			          ),  // Selects B input to multiplier (AD, B)
        .B_INPUT					         ("DIRECT"	        ),  // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .PREADDINSEL				       ("A"			          ),  // Selects input to pre-adder (A, B)
        .RND						           (48'h000000000000	),  // Rounding Constant
        .USE_MULT					         ("MULTIPLY"	      ),  // Select multiplier usage (DYNAMIC, MULTIPLY, NONE)
        .USE_SIMD					         ("ONE48"		        ),  // SIMD selection (FOUR12, ONE48, TWO24)
        .USE_WIDEXOR				       ("FALSE"		        ),  // Use the Wide XOR function (FALSE, TRUE)
        .XORSIMD					         ("XOR24_48_96"		  ),  // Mode of operation for the Wide XOR (XOR12, XOR24_48_96)
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET	         ("NO_RESET"			  ),  // NO_RESET, RESET_MATCH, RESET_NOT_MATCH
        .AUTORESET_PRIORITY        ("RESET"		        ),  // Priority of AUTORESET vs. CEP (CEP, RESET).
        .MASK						           (48'h3fffffffffff	),  // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN					         (48'h000000000000	),  // 48-bit pattern match for pattern detect
        .SEL_MASK				           ("MASK"			    	),  // C, MASK, ROUNDING_MODE1, ROUNDING_MODE2
        .SEL_PATTERN				       ("PATTERN"		      ),  // Select pattern value (C, PATTERN)
        .USE_PATTERN_DETECT		     ("NO_PATDET"	      ),  // Enable pattern detect (NO_PATDET, PATDET)
        // Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
        .IS_ALUMODE_INVERTED		   (4'b0000		        ),  // Optional inversion for ALUMODE
        .IS_CARRYIN_INVERTED		   (1'b0				      ),  // Optional inversion for CARRYIN
        .IS_CLK_INVERTED			     (1'b0				      ),  // Optional inversion for CLK
        .IS_INMODE_INVERTED		     (5'b00000		      ),  // Optional inversion for INMODE
        .IS_OPMODE_INVERTED		     (9'b000000000	    ),  // Optional inversion for OPMODE
        .IS_RSTALLCARRYIN_INVERTED (1'b0			        ),  // Optional inversion for RSTALLCARRYIN
        .IS_RSTALUMODE_INVERTED		 (1'b0			        ),  // Optional inversion for RSTALUMODE
        .IS_RSTA_INVERTED			     (1'b0			        ),  // Optional inversion for RSTA
        .IS_RSTB_INVERTED			     (1'b0			        ),  // Optional inversion for RSTB
        .IS_RSTCTRL_INVERTED		   (1'b0			        ),  // Optional inversion for RSTCTRL
        .IS_RSTC_INVERTED			     (1'b0			        ),  // Optional inversion for RSTC
        .IS_RSTD_INVERTED			     (1'b0			        ),  // Optional inversion for RSTD
        .IS_RSTINMODE_INVERTED	   (1'b0			        ),  // Optional inversion for RSTINMODE
        .IS_RSTM_INVERTED			     (1'b0			        ),  // Optional inversion for RSTM
        .IS_RSTP_INVERTED			     (1'b0			        ),  // Optional inversion for RSTP
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG					         (OPTIONAL_REG0_P0  ),  // Number of pipeline stages between A/ACIN and ACOUT (0-2)
        .ADREG						         ('d0               ),  // Pipeline stages for pre-adder (0-1)
        .ALUMODEREG				         ('d1               ),  // Pipeline stages for ALUMODE (0-1)
        .AREG						           (OPTIONAL_REG0_P0  ),  // Pipeline stages for A (0-2)
        .BCASCREG					         (OPTIONAL_REG0_P0  ),  // Number of pipeline stages between B/BCIN and BCOUT (0-2)
        .BREG							         (OPTIONAL_REG0_P0  ),  // Pipeline stages for B (0-2)
        .CARRYINREG				         ('d0               ),  // Pipeline stages for CARRYIN (0-1)
        .CARRYINSELREG			       ('d0               ),  // Pipeline stages for CARRYINSEL (0-1)
        .CREG						           ('d0               ),  // Pipeline stages for C (0-1)
        .DREG						           ('d0               ),  // Pipeline stages for D (0-1)
        .INMODEREG				         ('d1               ),  // Pipeline stages for INMODE (0-1)
        .MREG						           ('d1               ),  // Multiplier pipeline stages (0-1)
        .OPMODEREG				         ('d1               ),  // Pipeline stages for OPMODE (0-1)
        .PREG						           (OPTIONAL_REG1_P0  )   // Number of pipeline stages for P (0-1)
      )
      u_DSP48_E2_p0 
      (
        // Cascade outputs: Cascade Ports
        .ACOUT					          (                 ),  // 30-bit output: A port cascade
        .BCOUT					          (                 ),  // 18-bit output: B cascade
        .CARRYCASCOUT		          (                 ),  // 1-bit output: Cascade carry
        .MULTSIGNOUT		          (                 ),  // 1-bit output: Multiplier sign cascade
        .PCOUT					          (dsp_out_pcout_p0 ),  // 48-bit output: Cascade output
        // Control outputs: Control Inputs/Status Bits
        .OVERFLOW					        (                 ),  // 1-bit output: Overflow in add/acc
        .PATTERNBDETECT			      (                 ), 	// 1-bit output: Pattern bar detect
        .PATTERNDETECT			      (                 ),  // 1-bit output: Pattern detect
        .UNDERFLOW				        (                 ),  // 1-bit output: Underflow in add/acc
        // Data outputs: Data Ports
        .CARRYOUT					        (	              	),  // 4-bit output: Carry
        .P						            (dsp_out_p_p0   	),  // 48-bit output: Primary data
        .XOROUT					          (     		    		),  // 8-bit output: XOR data
        // Cascade inputs: Cascade Ports
        .ACIN						          ('d0 			        ),  // 30-bit input: A cascade data
        .BCIN						          ('d0 			        ),  // 18-bit input: B cascade
        .CARRYCASCIN		          ('d0         	    ),  // 1-bit input: Cascade carry
        .MULTSIGNIN			          ('d0       		    ),  // 1-bit input: Multiplier sign cascade
        .PCIN						          ('d0 			        ),  // 48-bit input: P cascade
        // Control inputs: Control Inputs/Status Bits
        .ALUMODE					        ('d0      	      ),  // 4-bit input: ALU control
        .CARRYINSEL				        ('d0      		  	),  // 3-bit input: Carry select
        .CLK						          (clk  		        ),  // 1-bit input: Clock
        .INMODE					          ('d0    		      ),  // 5-bit input: INMODE control
        .OPMODE					          ('h05  			      ),  // 9-bit input: Operation mode
        // Data inputs: Data Ports
        .A						            (dsp_in_a	        ),  // 30-bit input: A data
        .B						            (dsp_in_b_p0      ),  // 18-bit input: B data
        .C						            ('d0   		        ),  // 48-bit input: C data
        .CARRYIN			            ('d0    	        ),  // 1-bit input: Carry-in
        .D						            ('d0			        ),  // 27-bit input: D data
        // Reset/Clock Enable inputs: Reset/Clock Enable Inputs
        .CEA1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage AREG
        .CEA2						          (OPTIONAL_CE0     ),  // 1-bit input: Clock enable for 2nd stage AREG
        .CEAD						          ('d0              ),  // 1-bit input: Clock enable for ADREG
        .CEALUMODE			          ('d1              ),  // 1-bit input: Clock enable for ALUMODE
        .CEB1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage BREG
        .CEB2						          (OPTIONAL_CE0     ),  // 1-bit input: Clock enable for 2nd stage BREG
        .CEC						          ('d0              ),  // 1-bit input: Clock enable for CREG
        .CECARRYIN			          ('d0              ),  // 1-bit input: Clock enable for CARRYINREG
        .CECTRL					          ('d1              ),  // 1-bit input: Clock enable for OPMODEREG and CARRYINSELREG
        .CED						          ('d0              ),  // 1-bit input: Clock enable for DREG
        .CEINMODE				          ('d1              ),  // 1-bit input: Clock enable for INMODEREG
        .CEM						          ('d1              ),  // 1-bit input: Clock enable for MREG
        .CEP						          (OPTIONAL_CE1     ),  // 1-bit input: Clock enable for PREG
        .RSTA						          ('d0              ),  // 1-bit input: Reset for AREG
        .RSTALLCARRYIN	          ('d0          		),  // 1-bit input: Reset for CARRYINREG
        .RSTALUMODE			          ('d0              ),  // 1-bit input: Reset for ALUMODEREG
        .RSTB						          ('d0              ),  // 1-bit input: Reset for BREG
        .RSTC						          ('d0              ),  // 1-bit input: Reset for CREG
        .RSTCTRL				          ('d0              ),  // 1-bit input: Reset for OPMODEREG and CARRYINSELREG
        .RSTD						          ('d0              ),  // 1-bit input: Reset for DREG and ADREG
        .RSTINMODE			          ('d0              ),  // 1-bit input: Reset for INMODEREG
        .RSTM						          ('d0              ),  // 1-bit input: Reset for MREG
        .RSTP						          ('d0              )   // 1-bit input: Reset for PREG
      );

      DSP48E2
      #(
        // Feature Control Attributes: Data Path Selection
        .AMULTSEL					          ("A"			        ), 	// Selects A input to multiplier (A, AD)
        .A_INPUT						        ("DIRECT"	        ),  // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .BMULTSEL					          ("B"			        ),  // Selects B input to multiplier (AD, B)
        .B_INPUT					          ("DIRECT"	        ),  // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .PREADDINSEL				        ("A"			        ),  // Selects input to pre-adder (A, B)
        .RND						            (48'h000000000000	),  // Rounding Constant
        .USE_MULT					          ("MULTIPLY"	      ),  // Select multiplier usage (DYNAMIC, MULTIPLY, NONE)
        .USE_SIMD					          ("ONE48"		      ),  // SIMD selection (FOUR12, ONE48, TWO24)
        .USE_WIDEXOR				        ("FALSE"		      ),  // Use the Wide XOR function (FALSE, TRUE)
        .XORSIMD					          ("XOR24_48_96"		),  // Mode of operation for the Wide XOR (XOR12, XOR24_48_96)
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET	          ("NO_RESET"			  ),  // NO_RESET, RESET_MATCH, RESET_NOT_MATCH
        .AUTORESET_PRIORITY         ("RESET"		      ),  // Priority of AUTORESET vs. CEP (CEP, RESET).
        .MASK						            (48'h3fffffffffff	),  // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN					          (48'h000000000000	),  // 48-bit pattern match for pattern detect
        .SEL_MASK				            ("MASK"			    	),  // C, MASK, ROUNDING_MODE1, ROUNDING_MODE2
        .SEL_PATTERN				        ("PATTERN"		    ),  // Select pattern value (C, PATTERN)
        .USE_PATTERN_DETECT		      ("NO_PATDET"	    ),  // Enable pattern detect (NO_PATDET, PATDET)
        // Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
        .IS_ALUMODE_INVERTED		    (4'b0000		      ),  // Optional inversion for ALUMODE
        .IS_CARRYIN_INVERTED		    (1'b0				      ),  // Optional inversion for CARRYIN
        .IS_CLK_INVERTED			      (1'b0				      ),  // Optional inversion for CLK
        .IS_INMODE_INVERTED		      (5'b00000		      ),  // Optional inversion for INMODE
        .IS_OPMODE_INVERTED		      (9'b000000000	    ),  // Optional inversion for OPMODE
        .IS_RSTALLCARRYIN_INVERTED  (1'b0			        ),  // Optional inversion for RSTALLCARRYIN
        .IS_RSTALUMODE_INVERTED		  (1'b0			        ),  // Optional inversion for RSTALUMODE
        .IS_RSTA_INVERTED			      (1'b0			        ),  // Optional inversion for RSTA
        .IS_RSTB_INVERTED			      (1'b0			        ),  // Optional inversion for RSTB
        .IS_RSTCTRL_INVERTED		    (1'b0			        ),  // Optional inversion for RSTCTRL
        .IS_RSTC_INVERTED			      (1'b0			        ),  // Optional inversion for RSTC
        .IS_RSTD_INVERTED			      (1'b0			        ),  // Optional inversion for RSTD
        .IS_RSTINMODE_INVERTED	    (1'b0			        ),  // Optional inversion for RSTINMODE
        .IS_RSTM_INVERTED			      (1'b0			        ),  // Optional inversion for RSTM
        .IS_RSTP_INVERTED			      (1'b0			        ),  // Optional inversion for RSTP
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG					          (OPTIONAL_REG_P1  ),  // Number of pipeline stages between A/ACIN and ACOUT (0-2)
        .ADREG						          ('d0              ),  // Pipeline stages for pre-adder (0-1)
        .ALUMODEREG				          ('d1              ),  // Pipeline stages for ALUMODE (0-1)
        .AREG						            (OPTIONAL_REG_P1  ),  // Pipeline stages for A (0-2)
        .BCASCREG					          (OPTIONAL_REG_P1  ),  // Number of pipeline stages between B/BCIN and BCOUT (0-2)
        .BREG							          (OPTIONAL_REG_P1  ),  // Pipeline stages for B (0-2)
        .CARRYINREG				          ('d0              ),  // Pipeline stages for CARRYIN (0-1)
        .CARRYINSELREG			        ('d0              ),  // Pipeline stages for CARRYINSEL (0-1)
        .CREG						            ('d0              ),  // Pipeline stages for C (0-1)
        .DREG						            ('d0              ),  // Pipeline stages for D (0-1)
        .INMODEREG				          ('d1              ),  // Pipeline stages for INMODE (0-1)
        .MREG						            ('d1              ),  // Multiplier pipeline stages (0-1)
        .OPMODEREG				          ('d1              ),  // Pipeline stages for OPMODE (0-1)
        .PREG						            ('d1              )   // Number of pipeline stages for P (0-1)
      )
      u_DSP48_E2_p1 
      (
        // Cascade outputs: Cascade Ports
        .ACOUT					          (                 ),  // 30-bit output: A port cascade
        .BCOUT					          (                 ),  // 18-bit output: B cascade
        .CARRYCASCOUT		          (                 ),  // 1-bit output: Cascade carry
        .MULTSIGNOUT		          (                 ),  // 1-bit output: Multiplier sign cascade
        .PCOUT					          (                 ),  // 48-bit output: Cascade output
        // Control outputs: Control Inputs/Status Bits
        .OVERFLOW					        (                 ),  // 1-bit output: Overflow in add/acc
        .PATTERNBDETECT			      (                 ), 	// 1-bit output: Pattern bar detect
        .PATTERNDETECT			      (                 ),  // 1-bit output: Pattern detect
        .UNDERFLOW				        (                 ),  // 1-bit output: Underflow in add/acc
        // Data outputs: Data Ports
        .CARRYOUT					        (	              	),  // 4-bit output: Carry
        .P						            (dsp_out_p_p1    	),  // 48-bit output: Primary data
        .XOROUT					          (     		    		),  // 8-bit output: XOR data
        // Cascade inputs: Cascade Ports
        .ACIN						          ('d0 			        ),  // 30-bit input: A cascade data
        .BCIN						          ('d0 			        ),  // 18-bit input: B cascade
        .CARRYCASCIN		          ('d0         	    ),  // 1-bit input: Cascade carry
        .MULTSIGNIN			          ('d0       		    ),  // 1-bit input: Multiplier sign cascade
        .PCIN						          (dsp_out_pcout_p0 ),  // 48-bit input: P cascade
        // Control inputs: Control Inputs/Status Bits
        .ALUMODE					        ('d0      	      ),  // 4-bit input: ALU control
        .CARRYINSEL				        ('d0      		  	),  // 3-bit input: Carry select
        .CLK						          (clk  		        ),  // 1-bit input: Clock
        .INMODE					          ('d0    		      ),  // 5-bit input: INMODE control
        .OPMODE					          ('h55  			      ),  // 9-bit input: Operation mode
        // Data inputs: Data Ports
        .A						            (dsp_in_a         ),  // 30-bit input: A data
        .B						            (dsp_in_b_p1      ),  // 18-bit input: B data
        .C						            ('d0			        ),  // 48-bit input: C data
        .CARRYIN			            ('d0    	        ),  // 1-bit input: Carry-in
        .D						            ('d0			        ),  // 27-bit input: D data
        // Reset/Clock Enable inputs: Reset/Clock Enable Inputs
        .CEA1						          (OPTIONAL_CE1     ),  // 1-bit input: Clock enable for 1st stage AREG
        .CEA2						          (OPTIONAL_CE0     ),  // 1-bit input: Clock enable for 2nd stage AREG
        .CEAD						          ('d0              ),  // 1-bit input: Clock enable for ADREG
        .CEALUMODE			          ('d1              ),  // 1-bit input: Clock enable for ALUMODE
        .CEB1						          (OPTIONAL_CE1     ),  // 1-bit input: Clock enable for 1st stage BREG
        .CEB2						          (OPTIONAL_CE0     ),  // 1-bit input: Clock enable for 2nd stage BREG
        .CEC						          ('d0              ),  // 1-bit input: Clock enable for CREG
        .CECARRYIN			          ('d0              ),  // 1-bit input: Clock enable for CARRYINREG
        .CECTRL					          ('d1              ),  // 1-bit input: Clock enable for OPMODEREG and CARRYINSELREG
        .CED						          ('d0              ),  // 1-bit input: Clock enable for DREG
        .CEINMODE				          ('d1              ),  // 1-bit input: Clock enable for INMODEREG
        .CEM						          ('d1              ),  // 1-bit input: Clock enable for MREG
        .CEP						          ('d1              ),  // 1-bit input: Clock enable for PREG
        .RSTA						          ('d0              ),  // 1-bit input: Reset for AREG
        .RSTALLCARRYIN	          ('d0          		),  // 1-bit input: Reset for CARRYINREG
        .RSTALUMODE			          ('d0              ),  // 1-bit input: Reset for ALUMODEREG
        .RSTB						          ('d0              ),  // 1-bit input: Reset for BREG
        .RSTC						          ('d0              ),  // 1-bit input: Reset for CREG
        .RSTCTRL				          ('d0              ),  // 1-bit input: Reset for OPMODEREG and CARRYINSELREG
        .RSTD						          ('d0              ),  // 1-bit input: Reset for DREG and ADREG
        .RSTINMODE			          ('d0              ),  // 1-bit input: Reset for INMODEREG
        .RSTM						          ('d0              ),  // 1-bit input: Reset for MREG
        .RSTP						          ('d0              )   // 1-bit input: Reset for PREG
      );   
    
    end
    3: // Multiply-adder based on 1 DSP, valid bit-width info: 27x18+47->48 
    begin : mode3
    
      localparam A_SIGN_EXPAND = DSP_A_WIDTH - A_WIDTH;
      localparam P_PART0_WIDTH = DSP_SHIFT;
      localparam P_PART1_WIDTH = P_WIDTH - P_PART0_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a;
      wire [DSP_B_WIDTH-1:0] dsp_in_b;
      wire [DSP_C_WIDTH-1:0] dsp_in_c;
      wire [DSP_P_WIDTH-1:0] dsp_out_p;

      assign dsp_in_a = {{(A_SIGN_EXPAND){a[A_WIDTH-1]}},a};
      assign dsp_in_b = b;
      assign dsp_in_c = {c[C_WIDTH-1],c};
      assign p = dsp_out_p;

      DSP48E2
      #(
        // Feature Control Attributes: Data Path Selection
        .AMULTSEL					          ("A"			        ), 	// Selects A input to multiplier (A, AD)
        .A_INPUT						        ("DIRECT"	        ),  // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .BMULTSEL					          ("B"			        ),  // Selects B input to multiplier (AD, B)
        .B_INPUT					          ("DIRECT"	        ),  // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .PREADDINSEL				        ("A"			        ),  // Selects input to pre-adder (A, B)
        .RND						            (48'h000000000000	),  // Rounding Constant
        .USE_MULT					          ("MULTIPLY"	      ),  // Select multiplier usage (DYNAMIC, MULTIPLY, NONE)
        .USE_SIMD					          ("ONE48"		      ),  // SIMD selection (FOUR12, ONE48, TWO24)
        .USE_WIDEXOR				        ("FALSE"		      ),  // Use the Wide XOR function (FALSE, TRUE)
        .XORSIMD					          ("XOR24_48_96"		),  // Mode of operation for the Wide XOR (XOR12, XOR24_48_96)
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET	          ("NO_RESET"			  ),  // NO_RESET, RESET_MATCH, RESET_NOT_MATCH
        .AUTORESET_PRIORITY         ("RESET"		      ),  // Priority of AUTORESET vs. CEP (CEP, RESET).
        .MASK						            (48'h3fffffffffff	),  // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN					          (48'h000000000000	),  // 48-bit pattern match for pattern detect
        .SEL_MASK				            ("MASK"			    	),  // C, MASK, ROUNDING_MODE1, ROUNDING_MODE2
        .SEL_PATTERN				        ("PATTERN"		    ),  // Select pattern value (C, PATTERN)
        .USE_PATTERN_DETECT		      ("NO_PATDET"	    ),  // Enable pattern detect (NO_PATDET, PATDET)
        // Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
        .IS_ALUMODE_INVERTED		    (4'b0000		      ),  // Optional inversion for ALUMODE
        .IS_CARRYIN_INVERTED		    (1'b0				      ),  // Optional inversion for CARRYIN
        .IS_CLK_INVERTED			      (1'b0				      ),  // Optional inversion for CLK
        .IS_INMODE_INVERTED		      (5'b00000		      ),  // Optional inversion for INMODE
        .IS_OPMODE_INVERTED		      (9'b000000000	    ),  // Optional inversion for OPMODE
        .IS_RSTALLCARRYIN_INVERTED  (1'b0			        ),  // Optional inversion for RSTALLCARRYIN
        .IS_RSTALUMODE_INVERTED		  (1'b0			        ),  // Optional inversion for RSTALUMODE
        .IS_RSTA_INVERTED			      (1'b0			        ),  // Optional inversion for RSTA
        .IS_RSTB_INVERTED			      (1'b0			        ),  // Optional inversion for RSTB
        .IS_RSTCTRL_INVERTED		    (1'b0			        ),  // Optional inversion for RSTCTRL
        .IS_RSTC_INVERTED			      (1'b0			        ),  // Optional inversion for RSTC
        .IS_RSTD_INVERTED			      (1'b0			        ),  // Optional inversion for RSTD
        .IS_RSTINMODE_INVERTED	    (1'b0			        ),  // Optional inversion for RSTINMODE
        .IS_RSTM_INVERTED			      (1'b0			        ),  // Optional inversion for RSTM
        .IS_RSTP_INVERTED			      (1'b0			        ),  // Optional inversion for RSTP
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG					          ('d1				      ),  // Number of pipeline stages between A/ACIN and ACOUT (0-2)
        .ADREG						          ('d0				      ),  // Pipeline stages for pre-adder (0-1)
        .ALUMODEREG				          ('d1				      ),  // Pipeline stages for ALUMODE (0-1)
        .AREG						            ('d1				      ),  // Pipeline stages for A (0-2)
        .BCASCREG					          ('d1				      ),  // Number of pipeline stages between B/BCIN and BCOUT (0-2)
        .BREG							          ('d1				      ),  // Pipeline stages for B (0-2)
        .CARRYINREG				          ('d0				      ),  // Pipeline stages for CARRYIN (0-1)
        .CARRYINSELREG			        ('d0				      ),  // Pipeline stages for CARRYINSEL (0-1)
        .CREG						            ('d1				      ),  // Pipeline stages for C (0-1)
        .DREG						            ('d0				      ),  // Pipeline stages for D (0-1)
        .INMODEREG				          ('d1				      ),  // Pipeline stages for INMODE (0-1)
        .MREG						            ('d1				      ),  // Multiplier pipeline stages (0-1)
        .OPMODEREG				          ('d1				      ),  // Pipeline stages for OPMODE (0-1)
        .PREG						            ('d1				      )   // Number of pipeline stages for P (0-1)
      )
      u_DSP48_E2 
      (
         // Cascade outputs: Cascade Ports
         .ACOUT					            (                 ),  // 30-bit output: A port cascade
         .BCOUT					            (                 ),  // 18-bit output: B cascade
         .CARRYCASCOUT		          (                 ),  // 1-bit output: Cascade carry
         .MULTSIGNOUT		            (                 ),  // 1-bit output: Multiplier sign cascade
         .PCOUT					            (                 ),  // 48-bit output: Cascade output
         // Control outputs: Control Inputs/Status Bits
         .OVERFLOW					        (                 ),  // 1-bit output: Overflow in add/acc
         .PATTERNBDETECT			      (                 ), 	// 1-bit output: Pattern bar detect
         .PATTERNDETECT			        (                 ),  // 1-bit output: Pattern detect
         .UNDERFLOW				          (                 ),  // 1-bit output: Underflow in add/acc
         // Data outputs: Data Ports
         .CARRYOUT					        (	              	),  // 4-bit output: Carry
         .P						              (dsp_out_p				),  // 48-bit output: Primary data
         .XOROUT					          (     		    		),  // 8-bit output: XOR data
         // Cascade inputs: Cascade Ports
         .ACIN						          ('d0 			        ),  // 30-bit input: A cascade data
         .BCIN						          ('d0 			        ),  // 18-bit input: B cascade
         .CARRYCASCIN		            ('d0         	    ),  // 1-bit input: Cascade carry
         .MULTSIGNIN			          ('d0       		    ),  // 1-bit input: Multiplier sign cascade
         .PCIN						          ('d0 			        ),  // 48-bit input: P cascade
         // Control inputs: Control Inputs/Status Bits
         .ALUMODE					          ('d0      	      ),  // 4-bit input: ALU control
         .CARRYINSEL				        ('d0      		  	),  // 3-bit input: Carry select
         .CLK						            (clk  		        ),  // 1-bit input: Clock
         .INMODE					          ('d0    		      ),  // 5-bit input: INMODE control
         .OPMODE					          ('h35  			      ),  // 9-bit input: Operation mode
         // Data inputs: Data Ports
         .A						              (dsp_in_a				  ),  // 30-bit input: A data
         .B						              (dsp_in_b				  ),  // 18-bit input: B data
         .C						              (dsp_in_c				  ),  // 48-bit input: C data
         .CARRYIN			              ('d0    	        ),  // 1-bit input: Carry-in
         .D						              ('d0			        ),  // 27-bit input: D data
         // Reset/Clock Enable inputs: Reset/Clock Enable Inputs
         .CEA1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage AREG
         .CEA2						          ('d1              ),  // 1-bit input: Clock enable for 2nd stage AREG
         .CEAD						          ('d0              ),  // 1-bit input: Clock enable for ADREG
         .CEALUMODE			            ('d1              ),  // 1-bit input: Clock enable for ALUMODE
         .CEB1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage BREG
         .CEB2						          ('d1              ),  // 1-bit input: Clock enable for 2nd stage BREG
         .CEC						            ('d1              ),  // 1-bit input: Clock enable for CREG
         .CECARRYIN			            ('d0              ),  // 1-bit input: Clock enable for CARRYINREG
         .CECTRL					          ('d1              ),  // 1-bit input: Clock enable for OPMODEREG and CARRYINSELREG
         .CED						            ('d0              ),  // 1-bit input: Clock enable for DREG
         .CEINMODE				          ('d1              ),  // 1-bit input: Clock enable for INMODEREG
         .CEM						            ('d1              ),  // 1-bit input: Clock enable for MREG
         .CEP						            ('d1              ),  // 1-bit input: Clock enable for PREG
         .RSTA						          ('d0              ),  // 1-bit input: Reset for AREG
         .RSTALLCARRYIN	            ('d0          		),  // 1-bit input: Reset for CARRYINREG
         .RSTALUMODE			          ('d0              ),  // 1-bit input: Reset for ALUMODEREG
         .RSTB						          ('d0              ),  // 1-bit input: Reset for BREG
         .RSTC						          ('d0              ),  // 1-bit input: Reset for CREG
         .RSTCTRL				            ('d0              ),  // 1-bit input: Reset for OPMODEREG and CARRYINSELREG
         .RSTD						          ('d0              ),  // 1-bit input: Reset for DREG and ADREG
         .RSTINMODE			            ('d0              ),  // 1-bit input: Reset for INMODEREG
         .RSTM						          ('d0              ),  // 1-bit input: Reset for MREG
         .RSTP						          ('d0              )   // 1-bit input: Reset for PREG
      );   
    
    end
    4: // Multiply-adder based on 2 DSP, valid bit-width info: 44x18+47->62
    begin : mode4 

      localparam A_SIGN_EXPAND_P0 = DSP_A_WIDTH - DSP_SHIFT;
      localparam A_SIGN_EXPAND_P1 = DSP_A_WIDTH - (A_WIDTH-DSP_SHIFT);
      localparam P_PART0_WIDTH = DSP_SHIFT;
      localparam P_PART1_WIDTH = P_WIDTH - P_PART0_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a_p0;
      wire [DSP_A_WIDTH-1:0] dsp_in_a_p1;
      wire [DSP_B_WIDTH-1:0] dsp_in_b;
      wire [DSP_C_WIDTH-1:0] dsp_in_c;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p0;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p1;
      wire [DSP_P_WIDTH-1:0] dsp_out_pcout_p0;

      reg  [P_PART0_WIDTH-1:0] p_part0 = 'd0;
      wire [P_PART1_WIDTH-1:0] p_part1      ;

      assign dsp_in_a_p0 = {{(A_SIGN_EXPAND_P0){1'b0}},a[DSP_SHIFT-1:0]};
      assign dsp_in_a_p1 = {{(A_SIGN_EXPAND_P1){a[A_WIDTH-1]}},a[A_WIDTH-1:DSP_SHIFT]};
      assign dsp_in_b    = b;
      assign dsp_in_c    = {c[C_WIDTH-1],c};
    
      always@(posedge clk)
      begin
        p_part0 <= dsp_out_p_p0[P_PART0_WIDTH-1:0];
      end
     
      assign p_part1 = dsp_out_p_p1[P_PART1_WIDTH-1:0];

      assign p = {p_part1,p_part0};  
    
      DSP48E2
      #(
        // Feature Control Attributes: Data Path Selection
        .AMULTSEL					         ("A"			          ), 	// Selects A input to multiplier (A, AD)
        .A_INPUT						       ("DIRECT"	        ),  // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .BMULTSEL					         ("B"			          ),  // Selects B input to multiplier (AD, B)
        .B_INPUT					         ("DIRECT"	        ),  // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .PREADDINSEL				       ("A"			          ),  // Selects input to pre-adder (A, B)
        .RND						           (48'h000000000000	),  // Rounding Constant
        .USE_MULT					         ("MULTIPLY"	      ),  // Select multiplier usage (DYNAMIC, MULTIPLY, NONE)
        .USE_SIMD					         ("ONE48"		        ),  // SIMD selection (FOUR12, ONE48, TWO24)
        .USE_WIDEXOR				       ("FALSE"		        ),  // Use the Wide XOR function (FALSE, TRUE)
        .XORSIMD					         ("XOR24_48_96"		  ),  // Mode of operation for the Wide XOR (XOR12, XOR24_48_96)
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET	         ("NO_RESET"			  ),  // NO_RESET, RESET_MATCH, RESET_NOT_MATCH
        .AUTORESET_PRIORITY        ("RESET"		        ),  // Priority of AUTORESET vs. CEP (CEP, RESET).
        .MASK						           (48'h3fffffffffff	),  // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN					         (48'h000000000000	),  // 48-bit pattern match for pattern detect
        .SEL_MASK				           ("MASK"			    	),  // C, MASK, ROUNDING_MODE1, ROUNDING_MODE2
        .SEL_PATTERN				       ("PATTERN"		      ),  // Select pattern value (C, PATTERN)
        .USE_PATTERN_DETECT		     ("NO_PATDET"	      ),  // Enable pattern detect (NO_PATDET, PATDET)
        // Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
        .IS_ALUMODE_INVERTED		   (4'b0000		        ),  // Optional inversion for ALUMODE
        .IS_CARRYIN_INVERTED		   (1'b0				      ),  // Optional inversion for CARRYIN
        .IS_CLK_INVERTED			     (1'b0				      ),  // Optional inversion for CLK
        .IS_INMODE_INVERTED		     (5'b00000		      ),  // Optional inversion for INMODE
        .IS_OPMODE_INVERTED		     (9'b000000000	    ),  // Optional inversion for OPMODE
        .IS_RSTALLCARRYIN_INVERTED (1'b0			        ),  // Optional inversion for RSTALLCARRYIN
        .IS_RSTALUMODE_INVERTED		 (1'b0			        ),  // Optional inversion for RSTALUMODE
        .IS_RSTA_INVERTED			     (1'b0			        ),  // Optional inversion for RSTA
        .IS_RSTB_INVERTED			     (1'b0			        ),  // Optional inversion for RSTB
        .IS_RSTCTRL_INVERTED		   (1'b0			        ),  // Optional inversion for RSTCTRL
        .IS_RSTC_INVERTED			     (1'b0			        ),  // Optional inversion for RSTC
        .IS_RSTD_INVERTED			     (1'b0			        ),  // Optional inversion for RSTD
        .IS_RSTINMODE_INVERTED	   (1'b0			        ),  // Optional inversion for RSTINMODE
        .IS_RSTM_INVERTED			     (1'b0			        ),  // Optional inversion for RSTM
        .IS_RSTP_INVERTED			     (1'b0			        ),  // Optional inversion for RSTP
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG					         ('d1				        ),  // Number of pipeline stages between A/ACIN and ACOUT (0-2)
        .ADREG						         ('d0				        ),  // Pipeline stages for pre-adder (0-1)
        .ALUMODEREG				         ('d1				        ),  // Pipeline stages for ALUMODE (0-1)
        .AREG						           ('d1				        ),  // Pipeline stages for A (0-2)
        .BCASCREG					         ('d1				        ),  // Number of pipeline stages between B/BCIN and BCOUT (0-2)
        .BREG							         ('d1				        ),  // Pipeline stages for B (0-2)
        .CARRYINREG				         ('d0				        ),  // Pipeline stages for CARRYIN (0-1)
        .CARRYINSELREG			       ('d0				        ),  // Pipeline stages for CARRYINSEL (0-1)
        .CREG						           ('d1				        ),  // Pipeline stages for C (0-1)
        .DREG						           ('d0				        ),  // Pipeline stages for D (0-1)
        .INMODEREG				         ('d1				        ),  // Pipeline stages for INMODE (0-1)
        .MREG						           ('d1				        ),  // Multiplier pipeline stages (0-1)
        .OPMODEREG				         ('d1				        ),  // Pipeline stages for OPMODE (0-1)
        .PREG						           ('d1				        )   // Number of pipeline stages for P (0-1)
      )
      u_DSP48_E2_p0 
      (
        // Cascade outputs: Cascade Ports
        .ACOUT					          (                 ),  // 30-bit output: A port cascade
        .BCOUT					          (                 ),  // 18-bit output: B cascade
        .CARRYCASCOUT		          (                 ),  // 1-bit output: Cascade carry
        .MULTSIGNOUT		          (                 ),  // 1-bit output: Multiplier sign cascade
        .PCOUT					          (dsp_out_pcout_p0 ),  // 48-bit output: Cascade output
        // Control outputs: Control Inputs/Status Bits
        .OVERFLOW					        (                 ),  // 1-bit output: Overflow in add/acc
        .PATTERNBDETECT			      (                 ), 	// 1-bit output: Pattern bar detect
        .PATTERNDETECT			      (                 ),  // 1-bit output: Pattern detect
        .UNDERFLOW				        (                 ),  // 1-bit output: Underflow in add/acc
        // Data outputs: Data Ports
        .CARRYOUT					        (	              	),  // 4-bit output: Carry
        .P						            (dsp_out_p_p0   	),  // 48-bit output: Primary data
        .XOROUT					          (     		    		),  // 8-bit output: XOR data
        // Cascade inputs: Cascade Ports
        .ACIN						          ('d0 			        ),  // 30-bit input: A cascade data
        .BCIN						          ('d0 			        ),  // 18-bit input: B cascade
        .CARRYCASCIN		          ('d0         	    ),  // 1-bit input: Cascade carry
        .MULTSIGNIN			          ('d0       		    ),  // 1-bit input: Multiplier sign cascade
        .PCIN						          ('d0 			        ),  // 48-bit input: P cascade
        // Control inputs: Control Inputs/Status Bits
        .ALUMODE					        ('d0      	      ),  // 4-bit input: ALU control
        .CARRYINSEL				        ('d0      		  	),  // 3-bit input: Carry select
        .CLK						          (clk  		        ),  // 1-bit input: Clock
        .INMODE					          ('d0    		      ),  // 5-bit input: INMODE control
        .OPMODE					          ('h35  			      ),  // 9-bit input: Operation mode
        // Data inputs: Data Ports
        .A						            (dsp_in_a_p0      ),  // 30-bit input: A data
        .B						            (dsp_in_b		      ),  // 18-bit input: B data
        .C						            (dsp_in_c		      ),  // 48-bit input: C data
        .CARRYIN			            ('d0    	        ),  // 1-bit input: Carry-in
        .D						            ('d0			        ),  // 27-bit input: D data
        // Reset/Clock Enable inputs: Reset/Clock Enable Inputs
        .CEA1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage AREG
        .CEA2						          ('d1              ),  // 1-bit input: Clock enable for 2nd stage AREG
        .CEAD						          ('d0              ),  // 1-bit input: Clock enable for ADREG
        .CEALUMODE			          ('d1              ),  // 1-bit input: Clock enable for ALUMODE
        .CEB1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage BREG
        .CEB2						          ('d1              ),  // 1-bit input: Clock enable for 2nd stage BREG
        .CEC						          ('d1              ),  // 1-bit input: Clock enable for CREG
        .CECARRYIN			          ('d0              ),  // 1-bit input: Clock enable for CARRYINREG
        .CECTRL					          ('d1              ),  // 1-bit input: Clock enable for OPMODEREG and CARRYINSELREG
        .CED						          ('d0              ),  // 1-bit input: Clock enable for DREG
        .CEINMODE				          ('d1              ),  // 1-bit input: Clock enable for INMODEREG
        .CEM						          ('d1              ),  // 1-bit input: Clock enable for MREG
        .CEP						          ('d1              ),  // 1-bit input: Clock enable for PREG
        .RSTA						          ('d0              ),  // 1-bit input: Reset for AREG
        .RSTALLCARRYIN	          ('d0          		),  // 1-bit input: Reset for CARRYINREG
        .RSTALUMODE			          ('d0              ),  // 1-bit input: Reset for ALUMODEREG
        .RSTB						          ('d0              ),  // 1-bit input: Reset for BREG
        .RSTC						          ('d0              ),  // 1-bit input: Reset for CREG
        .RSTCTRL				          ('d0              ),  // 1-bit input: Reset for OPMODEREG and CARRYINSELREG
        .RSTD						          ('d0              ),  // 1-bit input: Reset for DREG and ADREG
        .RSTINMODE			          ('d0              ),  // 1-bit input: Reset for INMODEREG
        .RSTM						          ('d0              ),  // 1-bit input: Reset for MREG
        .RSTP						          ('d0              )   // 1-bit input: Reset for PREG
      );

      DSP48E2
      #(
        // Feature Control Attributes: Data Path Selection
        .AMULTSEL					          ("A"			        ), 	// Selects A input to multiplier (A, AD)
        .A_INPUT						        ("DIRECT"	        ),  // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .BMULTSEL					          ("B"			        ),  // Selects B input to multiplier (AD, B)
        .B_INPUT					          ("DIRECT"	        ),  // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .PREADDINSEL				        ("A"			        ),  // Selects input to pre-adder (A, B)
        .RND						            (48'h000000000000	),  // Rounding Constant
        .USE_MULT					          ("MULTIPLY"	      ),  // Select multiplier usage (DYNAMIC, MULTIPLY, NONE)
        .USE_SIMD					          ("ONE48"		      ),  // SIMD selection (FOUR12, ONE48, TWO24)
        .USE_WIDEXOR				        ("FALSE"		      ),  // Use the Wide XOR function (FALSE, TRUE)
        .XORSIMD					          ("XOR24_48_96"		),  // Mode of operation for the Wide XOR (XOR12, XOR24_48_96)
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET	          ("NO_RESET"			  ),  // NO_RESET, RESET_MATCH, RESET_NOT_MATCH
        .AUTORESET_PRIORITY         ("RESET"		      ),  // Priority of AUTORESET vs. CEP (CEP, RESET).
        .MASK						            (48'h3fffffffffff	),  // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN					          (48'h000000000000	),  // 48-bit pattern match for pattern detect
        .SEL_MASK				            ("MASK"			    	),  // C, MASK, ROUNDING_MODE1, ROUNDING_MODE2
        .SEL_PATTERN				        ("PATTERN"		    ),  // Select pattern value (C, PATTERN)
        .USE_PATTERN_DETECT		      ("NO_PATDET"	    ),  // Enable pattern detect (NO_PATDET, PATDET)
        // Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
        .IS_ALUMODE_INVERTED		    (4'b0000		      ),  // Optional inversion for ALUMODE
        .IS_CARRYIN_INVERTED		    (1'b0				      ),  // Optional inversion for CARRYIN
        .IS_CLK_INVERTED			      (1'b0				      ),  // Optional inversion for CLK
        .IS_INMODE_INVERTED		      (5'b00000		      ),  // Optional inversion for INMODE
        .IS_OPMODE_INVERTED		      (9'b000000000	    ),  // Optional inversion for OPMODE
        .IS_RSTALLCARRYIN_INVERTED  (1'b0			        ),  // Optional inversion for RSTALLCARRYIN
        .IS_RSTALUMODE_INVERTED		  (1'b0			        ),  // Optional inversion for RSTALUMODE
        .IS_RSTA_INVERTED			      (1'b0			        ),  // Optional inversion for RSTA
        .IS_RSTB_INVERTED			      (1'b0			        ),  // Optional inversion for RSTB
        .IS_RSTCTRL_INVERTED		    (1'b0			        ),  // Optional inversion for RSTCTRL
        .IS_RSTC_INVERTED			      (1'b0			        ),  // Optional inversion for RSTC
        .IS_RSTD_INVERTED			      (1'b0			        ),  // Optional inversion for RSTD
        .IS_RSTINMODE_INVERTED	    (1'b0			        ),  // Optional inversion for RSTINMODE
        .IS_RSTM_INVERTED			      (1'b0			        ),  // Optional inversion for RSTM
        .IS_RSTP_INVERTED			      (1'b0			        ),  // Optional inversion for RSTP
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG					          ('d2				      ),  // Number of pipeline stages between A/ACIN and ACOUT (0-2)
        .ADREG						          ('d0				      ),  // Pipeline stages for pre-adder (0-1)
        .ALUMODEREG				          ('d1				      ),  // Pipeline stages for ALUMODE (0-1)
        .AREG						            ('d2				      ),  // Pipeline stages for A (0-2)
        .BCASCREG					          ('d2				      ),  // Number of pipeline stages between B/BCIN and BCOUT (0-2)
        .BREG							          ('d2				      ),  // Pipeline stages for B (0-2)
        .CARRYINREG				          ('d0				      ),  // Pipeline stages for CARRYIN (0-1)
        .CARRYINSELREG			        ('d0				      ),  // Pipeline stages for CARRYINSEL (0-1)
        .CREG						            ('d0				      ),  // Pipeline stages for C (0-1)
        .DREG						            ('d0				      ),  // Pipeline stages for D (0-1)
        .INMODEREG				          ('d1				      ),  // Pipeline stages for INMODE (0-1)
        .MREG						            ('d1				      ),  // Multiplier pipeline stages (0-1)
        .OPMODEREG				          ('d1				      ),  // Pipeline stages for OPMODE (0-1)
        .PREG						            ('d1				      )   // Number of pipeline stages for P (0-1)
      )
      u_DSP48_E2_p1 
      (
        // Cascade outputs: Cascade Ports
        .ACOUT					          (                 ),  // 30-bit output: A port cascade
        .BCOUT					          (                 ),  // 18-bit output: B cascade
        .CARRYCASCOUT		          (                 ),  // 1-bit output: Cascade carry
        .MULTSIGNOUT		          (                 ),  // 1-bit output: Multiplier sign cascade
        .PCOUT					          (                 ),  // 48-bit output: Cascade output
        // Control outputs: Control Inputs/Status Bits
        .OVERFLOW					        (                 ),  // 1-bit output: Overflow in add/acc
        .PATTERNBDETECT			      (                 ), 	// 1-bit output: Pattern bar detect
        .PATTERNDETECT			      (                 ),  // 1-bit output: Pattern detect
        .UNDERFLOW				        (                 ),  // 1-bit output: Underflow in add/acc
        // Data outputs: Data Ports
        .CARRYOUT					        (	              	),  // 4-bit output: Carry
        .P						            (dsp_out_p_p1    	),  // 48-bit output: Primary data
        .XOROUT					          (     		    		),  // 8-bit output: XOR data
        // Cascade inputs: Cascade Ports
        .ACIN						          ('d0 			        ),  // 30-bit input: A cascade data
        .BCIN						          ('d0 			        ),  // 18-bit input: B cascade
        .CARRYCASCIN		          ('d0         	    ),  // 1-bit input: Cascade carry
        .MULTSIGNIN			          ('d0       		    ),  // 1-bit input: Multiplier sign cascade
        .PCIN						          (dsp_out_pcout_p0 ),  // 48-bit input: P cascade
        // Control inputs: Control Inputs/Status Bits
        .ALUMODE					        ('d0      	      ),  // 4-bit input: ALU control
        .CARRYINSEL				        ('d0      		  	),  // 3-bit input: Carry select
        .CLK						          (clk  		        ),  // 1-bit input: Clock
        .INMODE					          ('d0    		      ),  // 5-bit input: INMODE control
        .OPMODE					          ('h55  			      ),  // 9-bit input: Operation mode
        // Data inputs: Data Ports
        .A						            (dsp_in_a_p1      ),  // 30-bit input: A data
        .B						            (dsp_in_b	        ),  // 18-bit input: B data
        .C						            ('d0			        ),  // 48-bit input: C data
        .CARRYIN			            ('d0    	        ),  // 1-bit input: Carry-in
        .D						            ('d0			        ),  // 27-bit input: D data
        // Reset/Clock Enable inputs: Reset/Clock Enable Inputs
        .CEA1						          ('d1              ),  // 1-bit input: Clock enable for 1st stage AREG
        .CEA2						          ('d1              ),  // 1-bit input: Clock enable for 2nd stage AREG
        .CEAD						          ('d0              ),  // 1-bit input: Clock enable for ADREG
        .CEALUMODE			          ('d1              ),  // 1-bit input: Clock enable for ALUMODE
        .CEB1						          ('d1              ),  // 1-bit input: Clock enable for 1st stage BREG
        .CEB2						          ('d1              ),  // 1-bit input: Clock enable for 2nd stage BREG
        .CEC						          ('d0              ),  // 1-bit input: Clock enable for CREG
        .CECARRYIN			          ('d0              ),  // 1-bit input: Clock enable for CARRYINREG
        .CECTRL					          ('d1              ),  // 1-bit input: Clock enable for OPMODEREG and CARRYINSELREG
        .CED						          ('d0              ),  // 1-bit input: Clock enable for DREG
        .CEINMODE				          ('d1              ),  // 1-bit input: Clock enable for INMODEREG
        .CEM						          ('d1              ),  // 1-bit input: Clock enable for MREG
        .CEP						          ('d1              ),  // 1-bit input: Clock enable for PREG
        .RSTA						          ('d0              ),  // 1-bit input: Reset for AREG
        .RSTALLCARRYIN	          ('d0          		),  // 1-bit input: Reset for CARRYINREG
        .RSTALUMODE			          ('d0              ),  // 1-bit input: Reset for ALUMODEREG
        .RSTB						          ('d0              ),  // 1-bit input: Reset for BREG
        .RSTC						          ('d0              ),  // 1-bit input: Reset for CREG
        .RSTCTRL				          ('d0              ),  // 1-bit input: Reset for OPMODEREG and CARRYINSELREG
        .RSTD						          ('d0              ),  // 1-bit input: Reset for DREG and ADREG
        .RSTINMODE			          ('d0              ),  // 1-bit input: Reset for INMODEREG
        .RSTM						          ('d0              ),  // 1-bit input: Reset for MREG
        .RSTP						          ('d0              )   // 1-bit input: Reset for PREG
      );   
    
    end
    5: // Multiply-adder based on 2 DSP, valid bit-width info: 27x35+47->62
    begin : mode5

      localparam A_SIGN_EXPAND = DSP_A_WIDTH - A_WIDTH;
      localparam P_PART0_WIDTH = DSP_SHIFT;
      localparam P_PART1_WIDTH = P_WIDTH - P_PART0_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a;
      wire [DSP_B_WIDTH-1:0] dsp_in_b_p0;
      wire [DSP_B_WIDTH-1:0] dsp_in_b_p1;
      wire [DSP_C_WIDTH-1:0] dsp_in_c;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p0;
      wire [DSP_P_WIDTH-1:0] dsp_out_p_p1;
      wire [DSP_P_WIDTH-1:0] dsp_out_pcout_p0;

      reg  [P_PART0_WIDTH-1:0] p_part0 = 'd0;
      wire [P_PART1_WIDTH-1:0] p_part1      ;     

      assign dsp_in_a    = {{(A_SIGN_EXPAND){a[A_WIDTH-1]}},a};
      assign dsp_in_b_p0 = {1'b0,b[DSP_SHIFT-1:0]};
      assign dsp_in_b_p1 = b[B_WIDTH-1:DSP_SHIFT];
      assign dsp_in_c    = {c[C_WIDTH-1],c};
   
      always@(posedge clk)
      begin
        p_part0 <= dsp_out_p_p0[P_PART0_WIDTH-1:0];
      end
     
      assign p_part1 = dsp_out_p_p1[P_PART1_WIDTH-1:0];

      assign p = {p_part1,p_part0};  
    
      DSP48E2
      #(
        // Feature Control Attributes: Data Path Selection
        .AMULTSEL					         ("A"			          ), 	// Selects A input to multiplier (A, AD)
        .A_INPUT						       ("DIRECT"	        ),  // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .BMULTSEL					         ("B"			          ),  // Selects B input to multiplier (AD, B)
        .B_INPUT					         ("DIRECT"	        ),  // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .PREADDINSEL				       ("A"			          ),  // Selects input to pre-adder (A, B)
        .RND						           (48'h000000000000	),  // Rounding Constant
        .USE_MULT					         ("MULTIPLY"	      ),  // Select multiplier usage (DYNAMIC, MULTIPLY, NONE)
        .USE_SIMD					         ("ONE48"		        ),  // SIMD selection (FOUR12, ONE48, TWO24)
        .USE_WIDEXOR				       ("FALSE"		        ),  // Use the Wide XOR function (FALSE, TRUE)
        .XORSIMD					         ("XOR24_48_96"		  ),  // Mode of operation for the Wide XOR (XOR12, XOR24_48_96)
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET	         ("NO_RESET"			  ),  // NO_RESET, RESET_MATCH, RESET_NOT_MATCH
        .AUTORESET_PRIORITY        ("RESET"		        ),  // Priority of AUTORESET vs. CEP (CEP, RESET).
        .MASK						           (48'h3fffffffffff	),  // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN					         (48'h000000000000	),  // 48-bit pattern match for pattern detect
        .SEL_MASK				           ("MASK"			    	),  // C, MASK, ROUNDING_MODE1, ROUNDING_MODE2
        .SEL_PATTERN				       ("PATTERN"		      ),  // Select pattern value (C, PATTERN)
        .USE_PATTERN_DETECT		     ("NO_PATDET"	      ),  // Enable pattern detect (NO_PATDET, PATDET)
        // Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
        .IS_ALUMODE_INVERTED		   (4'b0000		        ),  // Optional inversion for ALUMODE
        .IS_CARRYIN_INVERTED		   (1'b0				      ),  // Optional inversion for CARRYIN
        .IS_CLK_INVERTED			     (1'b0				      ),  // Optional inversion for CLK
        .IS_INMODE_INVERTED		     (5'b00000		      ),  // Optional inversion for INMODE
        .IS_OPMODE_INVERTED		     (9'b000000000	    ),  // Optional inversion for OPMODE
        .IS_RSTALLCARRYIN_INVERTED (1'b0			        ),  // Optional inversion for RSTALLCARRYIN
        .IS_RSTALUMODE_INVERTED		 (1'b0			        ),  // Optional inversion for RSTALUMODE
        .IS_RSTA_INVERTED			     (1'b0			        ),  // Optional inversion for RSTA
        .IS_RSTB_INVERTED			     (1'b0			        ),  // Optional inversion for RSTB
        .IS_RSTCTRL_INVERTED		   (1'b0			        ),  // Optional inversion for RSTCTRL
        .IS_RSTC_INVERTED			     (1'b0			        ),  // Optional inversion for RSTC
        .IS_RSTD_INVERTED			     (1'b0			        ),  // Optional inversion for RSTD
        .IS_RSTINMODE_INVERTED	   (1'b0			        ),  // Optional inversion for RSTINMODE
        .IS_RSTM_INVERTED			     (1'b0			        ),  // Optional inversion for RSTM
        .IS_RSTP_INVERTED			     (1'b0			        ),  // Optional inversion for RSTP
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG					         ('d1				        ),  // Number of pipeline stages between A/ACIN and ACOUT (0-2)
        .ADREG						         ('d0				        ),  // Pipeline stages for pre-adder (0-1)
        .ALUMODEREG				         ('d1				        ),  // Pipeline stages for ALUMODE (0-1)
        .AREG						           ('d1				        ),  // Pipeline stages for A (0-2)
        .BCASCREG					         ('d1				        ),  // Number of pipeline stages between B/BCIN and BCOUT (0-2)
        .BREG							         ('d1				        ),  // Pipeline stages for B (0-2)
        .CARRYINREG				         ('d0				        ),  // Pipeline stages for CARRYIN (0-1)
        .CARRYINSELREG			       ('d0				        ),  // Pipeline stages for CARRYINSEL (0-1)
        .CREG						           ('d1				        ),  // Pipeline stages for C (0-1)
        .DREG						           ('d0				        ),  // Pipeline stages for D (0-1)
        .INMODEREG				         ('d1				        ),  // Pipeline stages for INMODE (0-1)
        .MREG						           ('d1				        ),  // Multiplier pipeline stages (0-1)
        .OPMODEREG				         ('d1				        ),  // Pipeline stages for OPMODE (0-1)
        .PREG						           ('d1				        )   // Number of pipeline stages for P (0-1)
      )
      u_DSP48_E2_p0 
      (
        // Cascade outputs: Cascade Ports
        .ACOUT					          (                 ),  // 30-bit output: A port cascade
        .BCOUT					          (                 ),  // 18-bit output: B cascade
        .CARRYCASCOUT		          (                 ),  // 1-bit output: Cascade carry
        .MULTSIGNOUT		          (                 ),  // 1-bit output: Multiplier sign cascade
        .PCOUT					          (dsp_out_pcout_p0 ),  // 48-bit output: Cascade output
        // Control outputs: Control Inputs/Status Bits
        .OVERFLOW					        (                 ),  // 1-bit output: Overflow in add/acc
        .PATTERNBDETECT			      (                 ), 	// 1-bit output: Pattern bar detect
        .PATTERNDETECT			      (                 ),  // 1-bit output: Pattern detect
        .UNDERFLOW				        (                 ),  // 1-bit output: Underflow in add/acc
        // Data outputs: Data Ports
        .CARRYOUT					        (	              	),  // 4-bit output: Carry
        .P						            (dsp_out_p_p0    	),  // 48-bit output: Primary data
        .XOROUT					          (     		    		),  // 8-bit output: XOR data
        // Cascade inputs: Cascade Ports
        .ACIN						          ('d0 			        ),  // 30-bit input: A cascade data
        .BCIN						          ('d0 			        ),  // 18-bit input: B cascade
        .CARRYCASCIN		          ('d0         	    ),  // 1-bit input: Cascade carry
        .MULTSIGNIN			          ('d0       		    ),  // 1-bit input: Multiplier sign cascade
        .PCIN						          ('d0 			        ),  // 48-bit input: P cascade
        // Control inputs: Control Inputs/Status Bits
        .ALUMODE					        ('d0      	      ),  // 4-bit input: ALU control
        .CARRYINSEL				        ('d0      		  	),  // 3-bit input: Carry select
        .CLK						          (clk  		        ),  // 1-bit input: Clock
        .INMODE					          ('d0    		      ),  // 5-bit input: INMODE control
        .OPMODE					          ('h35  			      ),  // 9-bit input: Operation mode
        // Data inputs: Data Ports
        .A						            (dsp_in_a	        ),  // 30-bit input: A data
        .B						            (dsp_in_b_p0      ),  // 18-bit input: B data
        .C						            (dsp_in_c         ),  // 48-bit input: C data
        .CARRYIN			            ('d0    	        ),  // 1-bit input: Carry-in
        .D						            ('d0			        ),  // 27-bit input: D data
        // Reset/Clock Enable inputs: Reset/Clock Enable Inputs
        .CEA1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage AREG
        .CEA2						          ('d1              ),  // 1-bit input: Clock enable for 2nd stage AREG
        .CEAD						          ('d0              ),  // 1-bit input: Clock enable for ADREG
        .CEALUMODE			          ('d1              ),  // 1-bit input: Clock enable for ALUMODE
        .CEB1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage BREG
        .CEB2						          ('d1              ),  // 1-bit input: Clock enable for 2nd stage BREG
        .CEC						          ('d1              ),  // 1-bit input: Clock enable for CREG
        .CECARRYIN			          ('d0              ),  // 1-bit input: Clock enable for CARRYINREG
        .CECTRL					          ('d1              ),  // 1-bit input: Clock enable for OPMODEREG and CARRYINSELREG
        .CED						          ('d0              ),  // 1-bit input: Clock enable for DREG
        .CEINMODE				          ('d1              ),  // 1-bit input: Clock enable for INMODEREG
        .CEM						          ('d1              ),  // 1-bit input: Clock enable for MREG
        .CEP						          ('d1              ),  // 1-bit input: Clock enable for PREG
        .RSTA						          ('d0              ),  // 1-bit input: Reset for AREG
        .RSTALLCARRYIN	          ('d0          		),  // 1-bit input: Reset for CARRYINREG
        .RSTALUMODE			          ('d0              ),  // 1-bit input: Reset for ALUMODEREG
        .RSTB						          ('d0              ),  // 1-bit input: Reset for BREG
        .RSTC						          ('d0              ),  // 1-bit input: Reset for CREG
        .RSTCTRL				          ('d0              ),  // 1-bit input: Reset for OPMODEREG and CARRYINSELREG
        .RSTD						          ('d0              ),  // 1-bit input: Reset for DREG and ADREG
        .RSTINMODE			          ('d0              ),  // 1-bit input: Reset for INMODEREG
        .RSTM						          ('d0              ),  // 1-bit input: Reset for MREG
        .RSTP						          ('d0              )   // 1-bit input: Reset for PREG
      );

      DSP48E2
      #(
        // Feature Control Attributes: Data Path Selection
        .AMULTSEL					          ("A"			        ), 	// Selects A input to multiplier (A, AD)
        .A_INPUT						        ("DIRECT"	        ),  // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .BMULTSEL					          ("B"			        ),  // Selects B input to multiplier (AD, B)
        .B_INPUT					          ("DIRECT"	        ),  // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .PREADDINSEL				        ("A"			        ),  // Selects input to pre-adder (A, B)
        .RND						            (48'h000000000000	),  // Rounding Constant
        .USE_MULT					          ("MULTIPLY"	      ),  // Select multiplier usage (DYNAMIC, MULTIPLY, NONE)
        .USE_SIMD					          ("ONE48"		      ),  // SIMD selection (FOUR12, ONE48, TWO24)
        .USE_WIDEXOR				        ("FALSE"		      ),  // Use the Wide XOR function (FALSE, TRUE)
        .XORSIMD					          ("XOR24_48_96"		),  // Mode of operation for the Wide XOR (XOR12, XOR24_48_96)
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET	          ("NO_RESET"			  ),  // NO_RESET, RESET_MATCH, RESET_NOT_MATCH
        .AUTORESET_PRIORITY         ("RESET"		      ),  // Priority of AUTORESET vs. CEP (CEP, RESET).
        .MASK						            (48'h3fffffffffff	),  // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN					          (48'h000000000000	),  // 48-bit pattern match for pattern detect
        .SEL_MASK				            ("MASK"			    	),  // C, MASK, ROUNDING_MODE1, ROUNDING_MODE2
        .SEL_PATTERN				        ("PATTERN"		    ),  // Select pattern value (C, PATTERN)
        .USE_PATTERN_DETECT		      ("NO_PATDET"	    ),  // Enable pattern detect (NO_PATDET, PATDET)
        // Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
        .IS_ALUMODE_INVERTED		    (4'b0000		      ),  // Optional inversion for ALUMODE
        .IS_CARRYIN_INVERTED		    (1'b0				      ),  // Optional inversion for CARRYIN
        .IS_CLK_INVERTED			      (1'b0				      ),  // Optional inversion for CLK
        .IS_INMODE_INVERTED		      (5'b00000		      ),  // Optional inversion for INMODE
        .IS_OPMODE_INVERTED		      (9'b000000000	    ),  // Optional inversion for OPMODE
        .IS_RSTALLCARRYIN_INVERTED  (1'b0			        ),  // Optional inversion for RSTALLCARRYIN
        .IS_RSTALUMODE_INVERTED		  (1'b0			        ),  // Optional inversion for RSTALUMODE
        .IS_RSTA_INVERTED			      (1'b0			        ),  // Optional inversion for RSTA
        .IS_RSTB_INVERTED			      (1'b0			        ),  // Optional inversion for RSTB
        .IS_RSTCTRL_INVERTED		    (1'b0			        ),  // Optional inversion for RSTCTRL
        .IS_RSTC_INVERTED			      (1'b0			        ),  // Optional inversion for RSTC
        .IS_RSTD_INVERTED			      (1'b0			        ),  // Optional inversion for RSTD
        .IS_RSTINMODE_INVERTED	    (1'b0			        ),  // Optional inversion for RSTINMODE
        .IS_RSTM_INVERTED			      (1'b0			        ),  // Optional inversion for RSTM
        .IS_RSTP_INVERTED			      (1'b0			        ),  // Optional inversion for RSTP
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG					          ('d2				      ),  // Number of pipeline stages between A/ACIN and ACOUT (0-2)
        .ADREG						          ('d0				      ),  // Pipeline stages for pre-adder (0-1)
        .ALUMODEREG				          ('d1				      ),  // Pipeline stages for ALUMODE (0-1)
        .AREG						            ('d2				      ),  // Pipeline stages for A (0-2)
        .BCASCREG					          ('d2				      ),  // Number of pipeline stages between B/BCIN and BCOUT (0-2)
        .BREG							          ('d2				      ),  // Pipeline stages for B (0-2)
        .CARRYINREG				          ('d0				      ),  // Pipeline stages for CARRYIN (0-1)
        .CARRYINSELREG			        ('d0				      ),  // Pipeline stages for CARRYINSEL (0-1)
        .CREG						            ('d0				      ),  // Pipeline stages for C (0-1)
        .DREG						            ('d0				      ),  // Pipeline stages for D (0-1)
        .INMODEREG				          ('d1				      ),  // Pipeline stages for INMODE (0-1)
        .MREG						            ('d1				      ),  // Multiplier pipeline stages (0-1)
        .OPMODEREG				          ('d1				      ),  // Pipeline stages for OPMODE (0-1)
        .PREG						            ('d1				      )   // Number of pipeline stages for P (0-1)
      )
      u_DSP48_E2_p1 
      (
        // Cascade outputs: Cascade Ports
        .ACOUT					          (                 ),  // 30-bit output: A port cascade
        .BCOUT					          (                 ),  // 18-bit output: B cascade
        .CARRYCASCOUT		          (                 ),  // 1-bit output: Cascade carry
        .MULTSIGNOUT		          (                 ),  // 1-bit output: Multiplier sign cascade
        .PCOUT					          (                 ),  // 48-bit output: Cascade output
        // Control outputs: Control Inputs/Status Bits
        .OVERFLOW					        (                 ),  // 1-bit output: Overflow in add/acc
        .PATTERNBDETECT			      (                 ), 	// 1-bit output: Pattern bar detect
        .PATTERNDETECT			      (                 ),  // 1-bit output: Pattern detect
        .UNDERFLOW				        (                 ),  // 1-bit output: Underflow in add/acc
        // Data outputs: Data Ports
        .CARRYOUT					        (	              	),  // 4-bit output: Carry
        .P						            (dsp_out_p_p1    	),  // 48-bit output: Primary data
        .XOROUT					          (     		    		),  // 8-bit output: XOR data
        // Cascade inputs: Cascade Ports
        .ACIN						          ('d0 			        ),  // 30-bit input: A cascade data
        .BCIN						          ('d0 			        ),  // 18-bit input: B cascade
        .CARRYCASCIN		          ('d0         	    ),  // 1-bit input: Cascade carry
        .MULTSIGNIN			          ('d0       		    ),  // 1-bit input: Multiplier sign cascade
        .PCIN						          (dsp_out_pcout_p0 ),  // 48-bit input: P cascade
        // Control inputs: Control Inputs/Status Bits
        .ALUMODE					        ('d0      	      ),  // 4-bit input: ALU control
        .CARRYINSEL				        ('d0      		  	),  // 3-bit input: Carry select
        .CLK						          (clk  		        ),  // 1-bit input: Clock
        .INMODE					          ('d0    		      ),  // 5-bit input: INMODE control
        .OPMODE					          ('h55  			      ),  // 9-bit input: Operation mode
        // Data inputs: Data Ports
        .A						            (dsp_in_a	        ),  // 30-bit input: A data
        .B						            (dsp_in_b_p1      ),  // 18-bit input: B data
        .C						            ('d0			        ),  // 48-bit input: C data
        .CARRYIN			            ('d0    	        ),  // 1-bit input: Carry-in
        .D						            ('d0			        ),  // 27-bit input: D data
        // Reset/Clock Enable inputs: Reset/Clock Enable Inputs
        .CEA1						          ('d1              ),  // 1-bit input: Clock enable for 1st stage AREG
        .CEA2						          ('d1              ),  // 1-bit input: Clock enable for 2nd stage AREG
        .CEAD						          ('d0              ),  // 1-bit input: Clock enable for ADREG
        .CEALUMODE			          ('d1              ),  // 1-bit input: Clock enable for ALUMODE
        .CEB1						          ('d1              ),  // 1-bit input: Clock enable for 1st stage BREG
        .CEB2						          ('d1              ),  // 1-bit input: Clock enable for 2nd stage BREG
        .CEC						          ('d0              ),  // 1-bit input: Clock enable for CREG
        .CECARRYIN			          ('d0              ),  // 1-bit input: Clock enable for CARRYINREG
        .CECTRL					          ('d1              ),  // 1-bit input: Clock enable for OPMODEREG and CARRYINSELREG
        .CED						          ('d0              ),  // 1-bit input: Clock enable for DREG
        .CEINMODE				          ('d1              ),  // 1-bit input: Clock enable for INMODEREG
        .CEM						          ('d1              ),  // 1-bit input: Clock enable for MREG
        .CEP						          ('d1              ),  // 1-bit input: Clock enable for PREG
        .RSTA						          ('d0              ),  // 1-bit input: Reset for AREG
        .RSTALLCARRYIN	          ('d0          		),  // 1-bit input: Reset for CARRYINREG
        .RSTALUMODE			          ('d0              ),  // 1-bit input: Reset for ALUMODEREG
        .RSTB						          ('d0              ),  // 1-bit input: Reset for BREG
        .RSTC						          ('d0              ),  // 1-bit input: Reset for CREG
        .RSTCTRL				          ('d0              ),  // 1-bit input: Reset for OPMODEREG and CARRYINSELREG
        .RSTD						          ('d0              ),  // 1-bit input: Reset for DREG and ADREG
        .RSTINMODE			          ('d0              ),  // 1-bit input: Reset for INMODEREG
        .RSTM						          ('d0              ),  // 1-bit input: Reset for MREG
        .RSTP						          ('d0              )   // 1-bit input: Reset for PREG
      );   

    end
    6: // Preadd-multiply-adder based on 1 DSP, valid bit-width info: (27+27)x18+47->48
    begin : mode6
       
      localparam A_SIGN_EXPAND = DSP_A_WIDTH - A_WIDTH;

      wire [DSP_A_WIDTH-1:0] dsp_in_a;
      wire [DSP_B_WIDTH-1:0] dsp_in_b;
      wire [DSP_C_WIDTH-1:0] dsp_in_c;
      wire [DSP_D_WIDTH-1:0] dsp_in_d;
      wire [DSP_P_WIDTH-1:0] dsp_out_p;

      assign dsp_in_a = {{(A_SIGN_EXPAND){a[A_WIDTH-1]}},a};
      assign dsp_in_b = b;
      assign dsp_in_c = {c[C_WIDTH-1],c};
      assign dsp_in_d = {d[D_WIDTH-1],d};
      assign p = dsp_out_p;     

      DSP48E2
      #(
        // Feature Control Attributes: Data Path Selection
        .AMULTSEL					          ("AD"			        ), 	// Selects A input to multiplier (A, AD)
        .A_INPUT						        ("DIRECT"	        ),  // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .BMULTSEL					          ("B"			        ),  // Selects B input to multiplier (AD, B)
        .B_INPUT					          ("DIRECT"	        ),  // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .PREADDINSEL				        ("A"			        ),  // Selects input to pre-adder (A, B)
        .RND						            (48'h000000000000	),  // Rounding Constant
        .USE_MULT					          ("MULTIPLY"	      ),  // Select multiplier usage (DYNAMIC, MULTIPLY, NONE)
        .USE_SIMD					          ("ONE48"		      ),  // SIMD selection (FOUR12, ONE48, TWO24)
        .USE_WIDEXOR				        ("FALSE"		      ),  // Use the Wide XOR function (FALSE, TRUE)
        .XORSIMD					          ("XOR24_48_96"		),  // Mode of operation for the Wide XOR (XOR12, XOR24_48_96)
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET	          ("NO_RESET"			  ),  // NO_RESET, RESET_MATCH, RESET_NOT_MATCH
        .AUTORESET_PRIORITY         ("RESET"		      ),  // Priority of AUTORESET vs. CEP (CEP, RESET).
        .MASK						            (48'h3fffffffffff	),  // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN					          (48'h000000000000	),  // 48-bit pattern match for pattern detect
        .SEL_MASK				            ("MASK"			    	),  // C, MASK, ROUNDING_MODE1, ROUNDING_MODE2
        .SEL_PATTERN				        ("PATTERN"		    ),  // Select pattern value (C, PATTERN)
        .USE_PATTERN_DETECT		      ("NO_PATDET"	    ),  // Enable pattern detect (NO_PATDET, PATDET)
        // Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
        .IS_ALUMODE_INVERTED		    (4'b0000		      ),  // Optional inversion for ALUMODE
        .IS_CARRYIN_INVERTED		    (1'b0				      ),  // Optional inversion for CARRYIN
        .IS_CLK_INVERTED			      (1'b0				      ),  // Optional inversion for CLK
        .IS_INMODE_INVERTED		      (5'b00000		      ),  // Optional inversion for INMODE
        .IS_OPMODE_INVERTED		      (9'b000000000	    ),  // Optional inversion for OPMODE
        .IS_RSTALLCARRYIN_INVERTED	(1'b0			        ),  // Optional inversion for RSTALLCARRYIN
        .IS_RSTALUMODE_INVERTED	    (1'b0			        ),  // Optional inversion for RSTALUMODE
        .IS_RSTA_INVERTED			      (1'b0			        ),  // Optional inversion for RSTA
        .IS_RSTB_INVERTED			      (1'b0			        ),  // Optional inversion for RSTB
        .IS_RSTCTRL_INVERTED		    (1'b0			        ),  // Optional inversion for RSTCTRL
        .IS_RSTC_INVERTED			      (1'b0			        ),  // Optional inversion for RSTC
        .IS_RSTD_INVERTED			      (1'b0			        ),  // Optional inversion for RSTD
        .IS_RSTINMODE_INVERTED	    (1'b0			        ),  // Optional inversion for RSTINMODE
        .IS_RSTM_INVERTED			      (1'b0			        ),  // Optional inversion for RSTM
        .IS_RSTP_INVERTED			      (1'b0			        ),  // Optional inversion for RSTP
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG					          ('d0			        ),  // Number of pipeline stages between A/ACIN and ACOUT (0-2)
        .ADREG						          ('d1			        ),  // Pipeline stages for pre-adder (0-1)
        .ALUMODEREG				          ('d1			        ),  // Pipeline stages for ALUMODE (0-1)
        .AREG						            ('d0			        ),  // Pipeline stages for A (0-2)
        .BCASCREG					          ('d1			        ),  // Number of pipeline stages between B/BCIN and BCOUT (0-2)
        .BREG							          ('d1			        ),  // Pipeline stages for B (0-2)
        .CARRYINREG				          ('d0			        ),  // Pipeline stages for CARRYIN (0-1)
        .CARRYINSELREG			        ('d0			        ),  // Pipeline stages for CARRYINSEL (0-1)
        .CREG						            ('d1			        ),  // Pipeline stages for C (0-1)
        .DREG						            ('d0			        ),  // Pipeline stages for D (0-1)
        .INMODEREG				          ('d1			        ),  // Pipeline stages for INMODE (0-1)
        .MREG						            ('d1			        ),  // Multiplier pipeline stages (0-1)
        .OPMODEREG				          ('d1			        ),  // Pipeline stages for OPMODE (0-1)
        .PREG						            ('d1			        )   // Number of pipeline stages for P (0-1)
      )
      u_DSP48_E2 
      (
         // Cascade outputs: Cascade Ports
         .ACOUT					            (                 ),  // 30-bit output: A port cascade
         .BCOUT					            (                 ),  // 18-bit output: B cascade
         .CARRYCASCOUT		          (                 ),  // 1-bit output: Cascade carry
         .MULTSIGNOUT		            (                 ),  // 1-bit output: Multiplier sign cascade
         .PCOUT					            (                 ),  // 48-bit output: Cascade output
         // Control outputs: Control Inputs/Status Bits
         .OVERFLOW					        (                 ),  // 1-bit output: Overflow in add/acc
         .PATTERNBDETECT			      (                 ), 	// 1-bit output: Pattern bar detect
         .PATTERNDETECT			        (                 ),  // 1-bit output: Pattern detect
         .UNDERFLOW				          (                 ),  // 1-bit output: Underflow in add/acc
         // Data outputs: Data Ports
         .CARRYOUT					        (	              	),  // 4-bit output: Carry
         .P						              (dsp_out_p       	),  // 48-bit output: Primary data
         .XOROUT					          (     		    		),  // 8-bit output: XOR data
         // Cascade inputs: Cascade Ports
         .ACIN						          ('d0 			        ),  // 30-bit input: A cascade data
         .BCIN						          ('d0 			        ),  // 18-bit input: B cascade
         .CARRYCASCIN		            ('d0         	    ),  // 1-bit input: Cascade carry
         .MULTSIGNIN			          ('d0       		    ),  // 1-bit input: Multiplier sign cascade
         .PCIN						          ('d0 			        ),  // 48-bit input: P cascade
         // Control inputs: Control Inputs/Status Bits
         .ALUMODE					          ('d0      	      ),  // 4-bit input: ALU control
         .CARRYINSEL				        ('d0      		  	),  // 3-bit input: Carry select
         .CLK						            (clk  		        ),  // 1-bit input: Clock
         .INMODE					          ('d4    		      ),  // 5-bit input: INMODE control
         .OPMODE					          ('h35  			      ),  // 9-bit input: Operation mode
         // Data inputs: Data Ports
         .A						              (dsp_in_a				  ),  // 30-bit input: A data
         .B						              (dsp_in_b				  ),  // 18-bit input: B data
         .C						              (dsp_in_c				  ),  // 48-bit input: C data
         .CARRYIN			              ('d0    	        ),  // 1-bit input: Carry-in
         .D						              (dsp_in_d	        ),  // 27-bit input: D data
         // Reset/Clock Enable inputs: Reset/Clock Enable Inputs
         .CEA1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage AREG
         .CEA2						          ('d0              ),  // 1-bit input: Clock enable for 2nd stage AREG
         .CEAD						          ('d1              ),  // 1-bit input: Clock enable for ADREG
         .CEALUMODE			            ('d1              ),  // 1-bit input: Clock enable for ALUMODE
         .CEB1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage BREG
         .CEB2						          ('d1              ),  // 1-bit input: Clock enable for 2nd stage BREG
         .CEC						            ('d1              ),  // 1-bit input: Clock enable for CREG
         .CECARRYIN			            ('d0              ),  // 1-bit input: Clock enable for CARRYINREG
         .CECTRL					          ('d1              ),  // 1-bit input: Clock enable for OPMODEREG and CARRYINSELREG
         .CED						            ('d0              ),  // 1-bit input: Clock enable for DREG
         .CEINMODE				          ('d1              ),  // 1-bit input: Clock enable for INMODEREG
         .CEM						            ('d1              ),  // 1-bit input: Clock enable for MREG
         .CEP						            ('d1              ),  // 1-bit input: Clock enable for PREG
         .RSTA						          ('d0              ),  // 1-bit input: Reset for AREG
         .RSTALLCARRYIN	            ('d0          		),  // 1-bit input: Reset for CARRYINREG
         .RSTALUMODE			          ('d0              ),  // 1-bit input: Reset for ALUMODEREG
         .RSTB						          ('d0              ),  // 1-bit input: Reset for BREG
         .RSTC						          ('d0              ),  // 1-bit input: Reset for CREG
         .RSTCTRL				            ('d0              ),  // 1-bit input: Reset for OPMODEREG and CARRYINSELREG
         .RSTD						          ('d0              ),  // 1-bit input: Reset for DREG and ADREG
         .RSTINMODE			            ('d0              ),  // 1-bit input: Reset for INMODEREG
         .RSTM						          ('d0              ),  // 1-bit input: Reset for MREG
         .RSTP						          ('d0              )   // 1-bit input: Reset for PREG
      );
    
    end
    7: // Four 12bit-adder based on 1 DSP, valid bit-width info: {30,18}+48->52
    begin : mode7
    
      localparam OPTIONAL_REG       = (LATENCY == 2);
      localparam OPTIONAL_CE        = (LATENCY == 2);
      localparam DSP_CARRYOUT_WIDTH = 4;

      wire [DSP_A_WIDTH-1:0]        dsp_in_a;
      wire [DSP_B_WIDTH-1:0]        dsp_in_b;
      wire [DSP_C_WIDTH-1:0]        dsp_in_c;
      wire [DSP_P_WIDTH-1:0]        dsp_out_p;
      wire [DSP_CARRYOUT_WIDTH-1:0] dsp_carryout;

      assign dsp_in_a = a;
      assign dsp_in_b = b;
      assign dsp_in_c = c;
      assign p = {dsp_carryout[3],dsp_out_p[36+:12],
                  dsp_carryout[2],dsp_out_p[24+:12],    
                  dsp_carryout[1],dsp_out_p[12+:12],
                  dsp_carryout[0],dsp_out_p[0 +:12]};

      DSP48E2
      #(
        // Feature Control Attributes: Data Path Selection
        .AMULTSEL					          ("A"			        ), 	// Selects A input to multiplier (A, AD)
        .A_INPUT						        ("DIRECT"	        ),  // Selects A input source, "DIRECT" (A port) or "CASCADE" (ACIN port)
        .BMULTSEL					          ("B"			        ),  // Selects B input to multiplier (AD, B)
        .B_INPUT					          ("DIRECT"	        ),  // Selects B input source, "DIRECT" (B port) or "CASCADE" (BCIN port)
        .PREADDINSEL				        ("A"			        ),  // Selects input to pre-adder (A, B)
        .RND						            (48'h000000000000	),  // Rounding Constant
        .USE_MULT					          ("NONE"   	      ),  // Select multiplier usage (DYNAMIC, MULTIPLY, NONE)
        .USE_SIMD					          ("FOUR12"		      ),  // SIMD selection (FOUR12, ONE48, TWO24)
        .USE_WIDEXOR				        ("FALSE"		      ),  // Use the Wide XOR function (FALSE, TRUE)
        .XORSIMD					          ("XOR24_48_96"		),  // Mode of operation for the Wide XOR (XOR12, XOR24_48_96)
        // Pattern Detector Attributes: Pattern Detection Configuration
        .AUTORESET_PATDET	          ("NO_RESET"			  ),  // NO_RESET, RESET_MATCH, RESET_NOT_MATCH
        .AUTORESET_PRIORITY         ("RESET"		      ),  // Priority of AUTORESET vs. CEP (CEP, RESET).
        .MASK						            (48'h3fffffffffff	),  // 48-bit mask value for pattern detect (1=ignore)
        .PATTERN					          (48'h000000000000	),  // 48-bit pattern match for pattern detect
        .SEL_MASK				            ("MASK"			    	),  // C, MASK, ROUNDING_MODE1, ROUNDING_MODE2
        .SEL_PATTERN				        ("PATTERN"		    ),  // Select pattern value (C, PATTERN)
        .USE_PATTERN_DETECT		      ("NO_PATDET"	    ),  // Enable pattern detect (NO_PATDET, PATDET)
        // Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
        .IS_ALUMODE_INVERTED		    (4'b0000		      ),  // Optional inversion for ALUMODE
        .IS_CARRYIN_INVERTED		    (1'b0				      ),  // Optional inversion for CARRYIN
        .IS_CLK_INVERTED			      (1'b0				      ),  // Optional inversion for CLK
        .IS_INMODE_INVERTED		      (5'b00000		      ),  // Optional inversion for INMODE
        .IS_OPMODE_INVERTED		      (9'b000000000	    ),  // Optional inversion for OPMODE
        .IS_RSTALLCARRYIN_INVERTED	(1'b0			        ),  // Optional inversion for RSTALLCARRYIN
        .IS_RSTALUMODE_INVERTED	    (1'b0			        ),  // Optional inversion for RSTALUMODE
        .IS_RSTA_INVERTED			      (1'b0			        ),  // Optional inversion for RSTA
        .IS_RSTB_INVERTED			      (1'b0			        ),  // Optional inversion for RSTB
        .IS_RSTCTRL_INVERTED		    (1'b0			        ),  // Optional inversion for RSTCTRL
        .IS_RSTC_INVERTED			      (1'b0			        ),  // Optional inversion for RSTC
        .IS_RSTD_INVERTED			      (1'b0			        ),  // Optional inversion for RSTD
        .IS_RSTINMODE_INVERTED	    (1'b0			        ),  // Optional inversion for RSTINMODE
        .IS_RSTM_INVERTED			      (1'b0			        ),  // Optional inversion for RSTM
        .IS_RSTP_INVERTED			      (1'b0			        ),  // Optional inversion for RSTP
        // Register Control Attributes: Pipeline Register Configuration
        .ACASCREG					          (OPTIONAL_REG     ),  // Number of pipeline stages between A/ACIN and ACOUT (0-2)
        .ADREG						          ('d0				      ),  // Pipeline stages for pre-adder (0-1)
        .ALUMODEREG				          ('d1				      ),  // Pipeline stages for ALUMODE (0-1)
        .AREG						            (OPTIONAL_REG			),  // Pipeline stages for A (0-2)
        .BCASCREG					          (OPTIONAL_REG			),  // Number of pipeline stages between B/BCIN and BCOUT (0-2)
        .BREG							          (OPTIONAL_REG			),  // Pipeline stages for B (0-2)
        .CARRYINREG				          ('d0				      ),  // Pipeline stages for CARRYIN (0-1)
        .CARRYINSELREG			        ('d0				      ),  // Pipeline stages for CARRYINSEL (0-1)
        .CREG						            (OPTIONAL_REG     ),  // Pipeline stages for C (0-1)
        .DREG						            ('d0				      ),  // Pipeline stages for D (0-1)
        .INMODEREG				          ('d1				      ),  // Pipeline stages for INMODE (0-1)
        .MREG						            ('d0				      ),  // Multiplier pipeline stages (0-1)
        .OPMODEREG				          ('d1				      ),  // Pipeline stages for OPMODE (0-1)
        .PREG						            ('d1				      )   // Number of pipeline stages for P (0-1)
      )
      u_DSP48_E2 
      (
         // Cascade outputs: Cascade Ports
         .ACOUT					            (                 ),  // 30-bit output: A port cascade
         .BCOUT					            (                 ),  // 18-bit output: B cascade
         .CARRYCASCOUT		          (                 ),  // 1-bit output: Cascade carry
         .MULTSIGNOUT		            (                 ),  // 1-bit output: Multiplier sign cascade
         .PCOUT					            (                 ),  // 48-bit output: Cascade output
         // Control outputs: Control Inputs/Status Bits
         .OVERFLOW					        (                 ),  // 1-bit output: Overflow in add/acc
         .PATTERNBDETECT			      (                 ), 	// 1-bit output: Pattern bar detect
         .PATTERNDETECT			        (                 ),  // 1-bit output: Pattern detect
         .UNDERFLOW				          (                 ),  // 1-bit output: Underflow in add/acc
         // Data outputs: Data Ports
         .CARRYOUT					        (dsp_carryout     ),  // 4-bit output: Carry
         .P						              (dsp_out_p      	),  // 48-bit output: Primary data
         .XOROUT					          (     		    		),  // 8-bit output: XOR data
         // Cascade inputs: Cascade Ports
         .ACIN						          ('d0 			        ),  // 30-bit input: A cascade data
         .BCIN						          ('d0 			        ),  // 18-bit input: B cascade
         .CARRYCASCIN		            ('d0         	    ),  // 1-bit input: Cascade carry
         .MULTSIGNIN			          ('d0       		    ),  // 1-bit input: Multiplier sign cascade
         .PCIN						          ('d0 			        ),  // 48-bit input: P cascade
         // Control inputs: Control Inputs/Status Bits
         .ALUMODE					          ('d0      	      ),  // 4-bit input: ALU control
         .CARRYINSEL				        ('d0      		  	),  // 3-bit input: Carry select
         .CLK						            (clk  		        ),  // 1-bit input: Clock
         .INMODE					          ('d0    		      ),  // 5-bit input: INMODE control
         .OPMODE					          ('hf  			      ),  // 9-bit input: Operation mode
         // Data inputs: Data Ports
         .A						              (dsp_in_a         ),  // 30-bit input: A data
         .B						              (dsp_in_b         ),  // 18-bit input: B data
         .C						              (dsp_in_c         ),  // 48-bit input: C data
         .CARRYIN			              ('d0    	        ),  // 1-bit input: Carry-in
         .D						              ('d0			        ),  // 27-bit input: D data
         // Reset/Clock Enable inputs: Reset/Clock Enable Inputs
         .CEA1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage AREG
         .CEA2						          (OPTIONAL_CE      ),  // 1-bit input: Clock enable for 2nd stage AREG
         .CEAD						          ('d0              ),  // 1-bit input: Clock enable for ADREG
         .CEALUMODE			            ('d1              ),  // 1-bit input: Clock enable for ALUMODE
         .CEB1						          ('d0              ),  // 1-bit input: Clock enable for 1st stage BREG
         .CEB2						          (OPTIONAL_CE      ),  // 1-bit input: Clock enable for 2nd stage BREG
         .CEC						            (OPTIONAL_CE      ),  // 1-bit input: Clock enable for CREG
         .CECARRYIN			            ('d0              ),  // 1-bit input: Clock enable for CARRYINREG
         .CECTRL					          ('d1              ),  // 1-bit input: Clock enable for OPMODEREG and CARRYINSELREG
         .CED						            ('d0              ),  // 1-bit input: Clock enable for DREG
         .CEINMODE				          ('d1              ),  // 1-bit input: Clock enable for INMODEREG
         .CEM						            ('d0              ),  // 1-bit input: Clock enable for MREG
         .CEP						            ('d1              ),  // 1-bit input: Clock enable for PREG
         .RSTA						          ('d0              ),  // 1-bit input: Reset for AREG
         .RSTALLCARRYIN	            ('d0          		),  // 1-bit input: Reset for CARRYINREG
         .RSTALUMODE			          ('d0              ),  // 1-bit input: Reset for ALUMODEREG
         .RSTB						          ('d0              ),  // 1-bit input: Reset for BREG
         .RSTC						          ('d0              ),  // 1-bit input: Reset for CREG
         .RSTCTRL				            ('d0              ),  // 1-bit input: Reset for OPMODEREG and CARRYINSELREG
         .RSTD						          ('d0              ),  // 1-bit input: Reset for DREG and ADREG
         .RSTINMODE			            ('d0              ),  // 1-bit input: Reset for INMODEREG
         .RSTM						          ('d0              ),  // 1-bit input: Reset for MREG
         .RSTP						          ('d0              )   // 1-bit input: Reset for PREG
      );
    
    end
    endcase
 
  end
endgenerate

endmodule
