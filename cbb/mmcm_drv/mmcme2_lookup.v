module mmcme2_lookup
#(
  parameter          P_BANDWIDTH = "LOW", 
  parameter          P_ADDR_DW   = 6    , //only 6
  parameter          P_LOCK_DW   = 40   , 
  parameter          P_FILTER_DW = 10    
)
(
  input  wire                                      clk                , 
  input  wire                                      rst                , 
  input  wire          [P_ADDR_DW   -1:0]          i_lock_addr        , 
  input  wire          [P_ADDR_DW   -1:0]          i_filter_addr      , 
  output reg           [P_LOCK_DW   -1:0]          o_lock_reg    = 'd0, 
  output reg           [P_FILTER_DW -1:0]          o_filter_reg  = 'd0 
);
//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
(* rom_style = "distributed" *)reg           [P_LOCK_DW  -1 :0]          r_lock_rom     [0:63]    ; 
(* rom_style = "distributed" *)reg           [P_FILTER_DW-1 :0]          r_filter_rom   [0:63]    ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
integer ii;

initial begin

    // This table is composed of:
    // LockRefDly_LockFBDly_LockCnt_LockSatHigh_UnlockCnt
    //[P_LOCK_DW,0,64]
    r_lock_rom[0] = 40'b00110_00110_1111101000_1111101001_0000000001;//M=1
    r_lock_rom[1] = 40'b00110_00110_1111101000_1111101001_0000000001;//M=2
    r_lock_rom[2] = 40'b01000_01000_1111101000_1111101001_0000000001;
    r_lock_rom[3] = 40'b01011_01011_1111101000_1111101001_0000000001;
    r_lock_rom[4] = 40'b01110_01110_1111101000_1111101001_0000000001;
    r_lock_rom[5] = 40'b10001_10001_1111101000_1111101001_0000000001;
    r_lock_rom[6] = 40'b10011_10011_1111101000_1111101001_0000000001;
    r_lock_rom[7] = 40'b10110_10110_1111101000_1111101001_0000000001;
    r_lock_rom[8] = 40'b11001_11001_1111101000_1111101001_0000000001;
    r_lock_rom[9] = 40'b11100_11100_1111101000_1111101001_0000000001;
    r_lock_rom[10] = 40'b11111_11111_1110000100_1111101001_0000000001;
    r_lock_rom[11] = 40'b11111_11111_1100111001_1111101001_0000000001;
    r_lock_rom[12] = 40'b11111_11111_1011101110_1111101001_0000000001;
    r_lock_rom[13] = 40'b11111_11111_1010111100_1111101001_0000000001;
    r_lock_rom[14] = 40'b11111_11111_1010001010_1111101001_0000000001;
    r_lock_rom[15] = 40'b11111_11111_1001110001_1111101001_0000000001;
    r_lock_rom[16] = 40'b11111_11111_1000111111_1111101001_0000000001;
    r_lock_rom[17] = 40'b11111_11111_1000100110_1111101001_0000000001;
    r_lock_rom[18] = 40'b11111_11111_1000001101_1111101001_0000000001;
    r_lock_rom[19] = 40'b11111_11111_0111110100_1111101001_0000000001;
    r_lock_rom[20] = 40'b11111_11111_0111011011_1111101001_0000000001;
    r_lock_rom[21] = 40'b11111_11111_0111000010_1111101001_0000000001;
    r_lock_rom[22] = 40'b11111_11111_0110101001_1111101001_0000000001;
    r_lock_rom[23] = 40'b11111_11111_0110010000_1111101001_0000000001;
    r_lock_rom[24] = 40'b11111_11111_0110010000_1111101001_0000000001;
    r_lock_rom[25] = 40'b11111_11111_0101110111_1111101001_0000000001;
    r_lock_rom[26] = 40'b11111_11111_0101011110_1111101001_0000000001;
    r_lock_rom[27] = 40'b11111_11111_0101011110_1111101001_0000000001;
    r_lock_rom[28] = 40'b11111_11111_0101000101_1111101001_0000000001;
    r_lock_rom[29] = 40'b11111_11111_0101000101_1111101001_0000000001;
    r_lock_rom[30] = 40'b11111_11111_0100101100_1111101001_0000000001;
    r_lock_rom[31] = 40'b11111_11111_0100101100_1111101001_0000000001;
    r_lock_rom[32] = 40'b11111_11111_0100101100_1111101001_0000000001;
    r_lock_rom[33] = 40'b11111_11111_0100010011_1111101001_0000000001;
    r_lock_rom[34] = 40'b11111_11111_0100010011_1111101001_0000000001;
    r_lock_rom[35] = 40'b11111_11111_0100010011_1111101001_0000000001;
    r_lock_rom[36] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[37] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[38] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[39] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[40] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[41] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[42] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[43] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[44] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[45] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[46] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[47] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[48] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[49] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[50] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[51] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[52] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[53] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[54] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[55] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[56] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[57] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[58] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[59] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[60] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[61] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[62] = 40'b11111_11111_0011111010_1111101001_0000000001;
    r_lock_rom[63] = 40'b11111_11111_0011111010_1111101001_0000000001;//M=64

end

generate
  case(P_BANDWIDTH)

    "LOW" : begin
      initial begin
        // CP_RES_LFHF
        //[P_FILTER_DW,0,64]
        r_filter_rom[0 ] = 10'b0010_1111_00; // M=1
        r_filter_rom[1 ] = 10'b0010_1111_00; // M=2
        r_filter_rom[2 ] = 10'b0010_1111_00; // M=3
        r_filter_rom[3 ] = 10'b0010_1111_00; // M=4
        r_filter_rom[4 ] = 10'b0010_0111_00; // ....
        r_filter_rom[5 ] = 10'b0010_1011_00;
        r_filter_rom[6 ] = 10'b0010_1101_00;
        r_filter_rom[7 ] = 10'b0010_0011_00;
        r_filter_rom[8 ] = 10'b0010_0101_00;
        r_filter_rom[9 ] = 10'b0010_0101_00;
        r_filter_rom[10] = 10'b0010_1001_00;
        r_filter_rom[11] = 10'b0010_1110_00;
        r_filter_rom[12] = 10'b0010_1110_00;
        r_filter_rom[13] = 10'b0010_1110_00;
        r_filter_rom[14] = 10'b0010_1110_00;
        r_filter_rom[15] = 10'b0010_0001_00;
        r_filter_rom[16] = 10'b0010_0001_00;
        r_filter_rom[17] = 10'b0010_0001_00;
        r_filter_rom[18] = 10'b0010_0110_00;
        r_filter_rom[19] = 10'b0010_0110_00;
        r_filter_rom[20] = 10'b0010_0110_00;
        r_filter_rom[21] = 10'b0010_0110_00;
        r_filter_rom[22] = 10'b0010_0110_00;
        r_filter_rom[23] = 10'b0010_0110_00;
        r_filter_rom[24] = 10'b0010_0110_00;
        r_filter_rom[25] = 10'b0010_1010_00;
        r_filter_rom[26] = 10'b0010_1010_00;
        r_filter_rom[27] = 10'b0010_1010_00;
        r_filter_rom[28] = 10'b0010_1010_00;
        r_filter_rom[29] = 10'b0010_1010_00;
        r_filter_rom[30] = 10'b0010_1100_00;
        r_filter_rom[31] = 10'b0010_1100_00;
        r_filter_rom[32] = 10'b0010_1100_00;
        r_filter_rom[33] = 10'b0010_1100_00;
        r_filter_rom[34] = 10'b0010_1100_00;
        r_filter_rom[35] = 10'b0010_1100_00;
        r_filter_rom[36] = 10'b0010_1100_00;
        r_filter_rom[37] = 10'b0010_1100_00;
        r_filter_rom[38] = 10'b0010_1100_00;
        r_filter_rom[39] = 10'b0010_1100_00;
        r_filter_rom[40] = 10'b0010_1100_00;
        r_filter_rom[41] = 10'b0010_1100_00;
        r_filter_rom[42] = 10'b0010_1100_00;
        r_filter_rom[43] = 10'b0010_1100_00;
        r_filter_rom[44] = 10'b0010_1100_00;
        r_filter_rom[45] = 10'b0010_1100_00;
        r_filter_rom[46] = 10'b0010_1100_00;
        r_filter_rom[47] = 10'b0010_0010_00;
        r_filter_rom[48] = 10'b0010_0010_00;
        r_filter_rom[49] = 10'b0010_0010_00;
        r_filter_rom[50] = 10'b0010_0010_00;
        r_filter_rom[51] = 10'b0010_0010_00;
        r_filter_rom[52] = 10'b0010_0010_00;
        r_filter_rom[53] = 10'b0010_0010_00;
        r_filter_rom[54] = 10'b0010_0010_00;
        r_filter_rom[55] = 10'b0010_0010_00;
        r_filter_rom[56] = 10'b0010_0010_00;
        r_filter_rom[57] = 10'b0010_0010_00;
        r_filter_rom[58] = 10'b0010_0010_00;
        r_filter_rom[59] = 10'b0010_0010_00; // ....
        r_filter_rom[60] = 10'b0010_0010_00; // M=61
        r_filter_rom[61] = 10'b0010_0010_00; // M=62
        r_filter_rom[62] = 10'b0010_0010_00; // M=63
        r_filter_rom[63] = 10'b0010_0010_00; // M=64      
      end
    end

    "LOW_SS" : begin
      initial begin
        // CP_RES_LFHF
        r_filter_rom[0 ] = 10'b0010_1111_11; // 1
        r_filter_rom[1 ] = 10'b0010_1111_11; // 2
        r_filter_rom[2 ] = 10'b0010_1111_11; // 3
        r_filter_rom[3 ] = 10'b0010_1111_11; // 4
        r_filter_rom[4 ] = 10'b0010_0111_11; // ....
        r_filter_rom[5 ] = 10'b0010_1011_11;
        r_filter_rom[6 ] = 10'b0010_1101_11;
        r_filter_rom[7 ] = 10'b0010_0011_11;
        r_filter_rom[8 ] = 10'b0010_0101_11;
        r_filter_rom[9 ] = 10'b0010_0101_11;
        r_filter_rom[10] = 10'b0010_1001_11;
        r_filter_rom[11] = 10'b0010_1110_11;
        r_filter_rom[12] = 10'b0010_1110_11;
        r_filter_rom[13] = 10'b0010_1110_11;
        r_filter_rom[14] = 10'b0010_1110_11;
        r_filter_rom[15] = 10'b0010_0001_11;
        r_filter_rom[16] = 10'b0010_0001_11;
        r_filter_rom[17] = 10'b0010_0001_11;
        r_filter_rom[18] = 10'b0010_0110_11;
        r_filter_rom[19] = 10'b0010_0110_11;
        r_filter_rom[20] = 10'b0010_0110_11;
        r_filter_rom[21] = 10'b0010_0110_11;
        r_filter_rom[22] = 10'b0010_0110_11;
        r_filter_rom[23] = 10'b0010_0110_11;
        r_filter_rom[24] = 10'b0010_0110_11;
        r_filter_rom[25] = 10'b0010_1010_11;
        r_filter_rom[26] = 10'b0010_1010_11;
        r_filter_rom[27] = 10'b0010_1010_11;
        r_filter_rom[28] = 10'b0010_1010_11;
        r_filter_rom[29] = 10'b0010_1010_11;
        r_filter_rom[30] = 10'b0010_1100_11;
        r_filter_rom[31] = 10'b0010_1100_11;
        r_filter_rom[32] = 10'b0010_1100_11;
        r_filter_rom[33] = 10'b0010_1100_11;
        r_filter_rom[34] = 10'b0010_1100_11;
        r_filter_rom[35] = 10'b0010_1100_11;
        r_filter_rom[36] = 10'b0010_1100_11;
        r_filter_rom[37] = 10'b0010_1100_11;
        r_filter_rom[38] = 10'b0010_1100_11;
        r_filter_rom[39] = 10'b0010_1100_11;
        r_filter_rom[40] = 10'b0010_1100_11;
        r_filter_rom[41] = 10'b0010_1100_11;
        r_filter_rom[42] = 10'b0010_1100_11;
        r_filter_rom[43] = 10'b0010_1100_11;
        r_filter_rom[44] = 10'b0010_1100_11;
        r_filter_rom[45] = 10'b0010_1100_11;
        r_filter_rom[46] = 10'b0010_1100_11;
        r_filter_rom[47] = 10'b0010_0010_11;
        r_filter_rom[48] = 10'b0010_0010_11;
        r_filter_rom[49] = 10'b0010_0010_11;
        r_filter_rom[50] = 10'b0010_0010_11;
        r_filter_rom[51] = 10'b0010_0010_11;
        r_filter_rom[52] = 10'b0010_0010_11;
        r_filter_rom[53] = 10'b0010_0010_11;
        r_filter_rom[54] = 10'b0010_0010_11;
        r_filter_rom[55] = 10'b0010_0010_11;
        r_filter_rom[56] = 10'b0010_0010_11;
        r_filter_rom[57] = 10'b0010_0010_11;
        r_filter_rom[58] = 10'b0010_0010_11;
        r_filter_rom[59] = 10'b0010_0010_11; // ....
        r_filter_rom[60] = 10'b0010_0010_11; // 61
        r_filter_rom[61] = 10'b0010_0010_11; // 62
        r_filter_rom[62] = 10'b0010_0010_11; // 63
        r_filter_rom[63] = 10'b0010_0010_11; // 64
      end
    end

    "HIGH" : begin
      initial begin
        // CP_RES_LFHF
        r_filter_rom[0 ] = 10'b0010_1111_00; // 1
        r_filter_rom[1 ] = 10'b0100_1111_00; // 2
        r_filter_rom[2 ] = 10'b0101_1011_00; // 3
        r_filter_rom[3 ] = 10'b0111_0111_00; // 4
        r_filter_rom[4 ] = 10'b1101_0111_00; // ....
        r_filter_rom[5 ] = 10'b1110_1011_00;
        r_filter_rom[6 ] = 10'b1110_1101_00;
        r_filter_rom[7 ] = 10'b1111_0011_00;
        r_filter_rom[8 ] = 10'b1110_0101_00;
        r_filter_rom[9 ] = 10'b1111_0101_00;
        r_filter_rom[10] = 10'b1111_1001_00;
        r_filter_rom[11] = 10'b1101_0001_00;
        r_filter_rom[12] = 10'b1111_1001_00;
        r_filter_rom[13] = 10'b1111_1001_00;
        r_filter_rom[14] = 10'b1111_1001_00;
        r_filter_rom[15] = 10'b1111_1001_00;
        r_filter_rom[16] = 10'b1111_0101_00;
        r_filter_rom[17] = 10'b1111_0101_00;
        r_filter_rom[18] = 10'b1100_0001_00;
        r_filter_rom[19] = 10'b1100_0001_00;
        r_filter_rom[20] = 10'b1100_0001_00;
        r_filter_rom[21] = 10'b0101_1100_00;
        r_filter_rom[22] = 10'b0101_1100_00;
        r_filter_rom[23] = 10'b0101_1100_00;
        r_filter_rom[24] = 10'b0101_1100_00;
        r_filter_rom[25] = 10'b0011_0100_00;
        r_filter_rom[26] = 10'b0011_0100_00;
        r_filter_rom[27] = 10'b0011_0100_00;
        r_filter_rom[28] = 10'b0011_0100_00;
        r_filter_rom[29] = 10'b0011_0100_00;
        r_filter_rom[30] = 10'b0011_0100_00;
        r_filter_rom[31] = 10'b0011_0100_00;
        r_filter_rom[32] = 10'b0011_0100_00;
        r_filter_rom[33] = 10'b0011_0100_00;
        r_filter_rom[34] = 10'b0011_0100_00;
        r_filter_rom[35] = 10'b0011_0100_00;
        r_filter_rom[36] = 10'b0011_0100_00;
        r_filter_rom[37] = 10'b0011_0100_00;
        r_filter_rom[38] = 10'b0011_0100_00;
        r_filter_rom[39] = 10'b0011_0100_00;
        r_filter_rom[40] = 10'b0011_0100_00;
        r_filter_rom[41] = 10'b0010_1000_00;
        r_filter_rom[42] = 10'b0010_1000_00;
        r_filter_rom[43] = 10'b0010_1000_00;
        r_filter_rom[44] = 10'b0010_1000_00;
        r_filter_rom[45] = 10'b0010_1000_00;
        r_filter_rom[46] = 10'b0111_0001_00;
        r_filter_rom[47] = 10'b0111_0001_00;
        r_filter_rom[48] = 10'b0100_1100_00;
        r_filter_rom[49] = 10'b0100_1100_00;
        r_filter_rom[50] = 10'b0100_1100_00;
        r_filter_rom[51] = 10'b0100_1100_00;
        r_filter_rom[52] = 10'b0110_0001_00;
        r_filter_rom[53] = 10'b0110_0001_00;
        r_filter_rom[54] = 10'b0101_0110_00;
        r_filter_rom[55] = 10'b0101_0110_00;
        r_filter_rom[56] = 10'b0101_0110_00;
        r_filter_rom[57] = 10'b0010_0100_00;
        r_filter_rom[58] = 10'b0010_0100_00;
        r_filter_rom[59] = 10'b0010_0100_00; // ....
        r_filter_rom[60] = 10'b0010_0100_00; // 61
        r_filter_rom[61] = 10'b0100_1010_00; // 62
        r_filter_rom[62] = 10'b0011_1100_00; // 63
        r_filter_rom[63] = 10'b0011_1100_00; // 64
      end
    end

    "OPTIMIZED" : begin
      initial begin
        // CP_RES_LFHF
        r_filter_rom[0 ] = 10'b0010_1111_00; // 1
        r_filter_rom[1 ] = 10'b0100_1111_00; // 2
        r_filter_rom[2 ] = 10'b0101_1011_00; // 3
        r_filter_rom[3 ] = 10'b0111_0111_00; // 4
        r_filter_rom[4 ] = 10'b1101_0111_00; // ....
        r_filter_rom[5 ] = 10'b1110_1011_00;
        r_filter_rom[6 ] = 10'b1110_1101_00;
        r_filter_rom[7 ] = 10'b1111_0011_00;
        r_filter_rom[8 ] = 10'b1110_0101_00;
        r_filter_rom[9 ] = 10'b1111_0101_00;
        r_filter_rom[10] = 10'b1111_1001_00;
        r_filter_rom[11] = 10'b1101_0001_00;
        r_filter_rom[12] = 10'b1111_1001_00;
        r_filter_rom[13] = 10'b1111_1001_00;
        r_filter_rom[14] = 10'b1111_1001_00;
        r_filter_rom[15] = 10'b1111_1001_00;
        r_filter_rom[16] = 10'b1111_0101_00;
        r_filter_rom[17] = 10'b1111_0101_00;
        r_filter_rom[18] = 10'b1100_0001_00;
        r_filter_rom[19] = 10'b1100_0001_00;
        r_filter_rom[20] = 10'b1100_0001_00;
        r_filter_rom[21] = 10'b0101_1100_00;
        r_filter_rom[22] = 10'b0101_1100_00;
        r_filter_rom[23] = 10'b0101_1100_00;
        r_filter_rom[24] = 10'b0101_1100_00;
        r_filter_rom[25] = 10'b0011_0100_00;
        r_filter_rom[26] = 10'b0011_0100_00;
        r_filter_rom[27] = 10'b0011_0100_00;
        r_filter_rom[28] = 10'b0011_0100_00;
        r_filter_rom[29] = 10'b0011_0100_00;
        r_filter_rom[30] = 10'b0011_0100_00;
        r_filter_rom[31] = 10'b0011_0100_00;
        r_filter_rom[32] = 10'b0011_0100_00;
        r_filter_rom[33] = 10'b0011_0100_00;
        r_filter_rom[34] = 10'b0011_0100_00;
        r_filter_rom[35] = 10'b0011_0100_00;
        r_filter_rom[36] = 10'b0011_0100_00;
        r_filter_rom[37] = 10'b0011_0100_00;
        r_filter_rom[38] = 10'b0011_0100_00;
        r_filter_rom[39] = 10'b0011_0100_00;
        r_filter_rom[40] = 10'b0011_0100_00;
        r_filter_rom[41] = 10'b0010_1000_00;
        r_filter_rom[42] = 10'b0010_1000_00;
        r_filter_rom[43] = 10'b0010_1000_00;
        r_filter_rom[44] = 10'b0010_1000_00;
        r_filter_rom[45] = 10'b0010_1000_00;
        r_filter_rom[46] = 10'b0111_0001_00;
        r_filter_rom[47] = 10'b0111_0001_00;
        r_filter_rom[48] = 10'b0100_1100_00;
        r_filter_rom[49] = 10'b0100_1100_00;
        r_filter_rom[50] = 10'b0100_1100_00;
        r_filter_rom[51] = 10'b0100_1100_00;
        r_filter_rom[52] = 10'b0110_0001_00;
        r_filter_rom[53] = 10'b0110_0001_00;
        r_filter_rom[54] = 10'b0101_0110_00;
        r_filter_rom[55] = 10'b0101_0110_00;
        r_filter_rom[56] = 10'b0101_0110_00;
        r_filter_rom[57] = 10'b0010_0100_00;
        r_filter_rom[58] = 10'b0010_0100_00;
        r_filter_rom[59] = 10'b0010_0100_00; // ....
        r_filter_rom[60] = 10'b0010_0100_00; // 61
        r_filter_rom[61] = 10'b0100_1010_00; // 62
        r_filter_rom[62] = 10'b0011_1100_00; // 63
        r_filter_rom[63] = 10'b0011_1100_00; // 64
      end
    end

    default : begin

      initial begin
        // Initialize the rest of the ROM
        for(ii = 0; ii < 64; ii = ii +1) begin
           r_filter_rom[ii] = 0;
        end
      end

    end
  endcase
endgenerate

// Output the initialized rom value based on rom_addr each clock cycle
//[P_LOCK_DW]
always @(posedge clk) begin
  if(rst)
  begin
    o_lock_reg <= 'd0;
  end
  else begin
   o_lock_reg <= r_lock_rom[i_lock_addr];
  end
end

//[P_FILTER_DW]
always @(posedge clk) begin
  if(rst)
  begin
    o_filter_reg <= 'd0;
  end
  else begin
   o_filter_reg <= r_filter_rom[i_filter_addr];
  end
end

endmodule 
