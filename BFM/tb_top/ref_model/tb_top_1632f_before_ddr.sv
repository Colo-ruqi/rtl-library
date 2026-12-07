`timescale 1ns / 1ps
//`timescale 1ns / 100fs
`define SIM_EN
module tb_top_1632f;

parameter RST_ACT_LOW = 1;
parameter RESET_PERIOD = 1000;
parameter CLKIN_PERIOD = 2.5;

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
//BFM
//**************************************************************************//
localparam P_LVDS_LANE = 1 ;
localparam P_LVDS_DW = 10 ;
localparam P_SYNC_CODE_DW = 20 ;
localparam P_BLANK_DW = 20 ;
localparam P_BLANK_DAT = 'h9f183 ;// 27c 183
localparam string FILE_PATH = "D:/work/satu163f/prj/sim_prj/tb/" ;

//reg [15:0] slave_p0_num = 'd2;
//reg [15:0] slave_p1_num = 'd2;
//reg [15:0] slave_p2_num = 'd0;
//reg [15:0] slave_p3_num = 'd0;
//reg [15:0] slave_p4_num = 'd0;
//reg [15:0] slave_p5_num = 'd0;
//reg [15:0] slave_p6_num = 'd0;
//reg [15:0] slave_p7_num = 'd0;

reg [15:0] slave_p0_num = 'd4;
reg [15:0] slave_p1_num = 'd5;
reg [15:0] slave_p2_num = 'd5;
reg [15:0] slave_p3_num = 'd6;
reg [15:0] slave_p4_num = 'd6;
reg [15:0] slave_p5_num = 'd5;
reg [15:0] slave_p6_num = 'd4;
reg [15:0] slave_p7_num = 'd0;

wire [15:0]w_line_num0 ;
wire [15:0]w_line_num1 ;
wire [15:0]w_line_num2 ;
wire [15:0]w_line_num3 ;
wire [15:0]w_line_num4 ;
wire [15:0]w_line_num5 ;
wire [15:0]w_line_num6 ;
wire [15:0]w_line_num7 ;


assign  w_line_num0 = slave_p0_num;
assign  w_line_num1 = slave_p1_num;
assign  w_line_num2 = slave_p2_num;
assign  w_line_num3 = slave_p3_num;
assign  w_line_num4 = slave_p4_num;
assign  w_line_num5 = slave_p5_num;
assign  w_line_num6 = slave_p6_num;
assign  w_line_num7 = slave_p7_num;

wire  w_slave0_start_n ;
wire  w_slave0_start_p;

wire  w_lvds0_data_p ;
wire  w_lvds0_data_n ;

wire  w_lvds1_data_p ;
wire  w_lvds1_data_n ;

wire  w_lvds2_data_p ;
wire  w_lvds2_data_n ;

wire  w_lvds3_data_p ;
wire  w_lvds3_data_n ;

wire  w_lvds4_data_p ;
wire  w_lvds4_data_n ;

wire  w_lvds5_data_p ;
wire  w_lvds5_data_n ;

wire  w_lvds6_data_p ;
wire  w_lvds6_data_n ;

wire  w_lvds7_data_p ;
wire  w_lvds7_data_n ;

reg  w_data_start ;
wire  w_data_stop ;
wire [15:0]w_pix_num ;
wire [15:0]w_frame_num ;
wire [P_SYNC_CODE_DW-1:0]w_vld_sav ;
wire [P_SYNC_CODE_DW-1:0]w_vld_eav ;
wire [P_SYNC_CODE_DW-1:0]w_invld_sav ;
wire [P_SYNC_CODE_DW-1:0]w_invld_eav ;
wire [P_LVDS_DW-1:0]w_init_dat ;
wire [15:0]w_blank_pix_num ;
wire [15:0]w_gap_pix_num ;
wire [15:0]w_invld_line_num ;
wire [P_LVDS_LANE-1:0]w_lvds_data_p ;
wire [P_LVDS_LANE-1:0]w_lvds_data_n ;
wire  w_lvds_frame0_done ;
wire  w_lvds_dat_vld0 ;
wire [P_LVDS_DW*P_LVDS_LANE-1:0]w_lvds_dat0 ;
//string file_path = "D:/work/satu163f/prj/sim_prj/tb/";
//string result;

//assign result = {file_path, "link1_data.txt"};

assign  w_vld_sav = 'd0;
assign  w_vld_eav = 'd0;
assign  w_invld_sav = 'd0;
assign  w_invld_eav = 'd0;
assign  w_init_dat = 'd0;

assign  w_pix_num = 'd1040;
assign  w_frame_num = 'd1;
assign  w_blank_pix_num = 'd300;
assign  w_gap_pix_num = 'd0;
assign  w_invld_line_num = 'd0;

assign  w_data_stop = 'd0;
initial begin
  w_data_start <= 'd0;
  #1;
  forever @(posedge w_slave0_start_p) begin
    #3us;
    w_data_start <= 'd1;
    #CLKIN_PERIOD;
    w_data_start <= 'd0;
  end
end


lvds_bfm
#(
     .P_LVDS_LANE     ( P_LVDS_LANE    ),
     .LVDS_CLK_PERIOD ( CLKIN_PERIOD   ),//ns
     .P_START_MODE    ( "single"       ),//support:"single","continue"
     .P_MSB           ( 1              ),//1:output msb first
     .P_LVDS_MODE     ( "SDR"          ),//support:"DDR","SDR"
     .P_DAT_SRC       ( "file"         ),//support:"file","fixed","sequence"
//     .P_MEM_FILE      ( "D:/work/satu163f/prj/sim_prj/tb/output_data.txt" ),//"../xxx.txt"
     .P_MEM_FILE      ( {FILE_PATH, "link1_data.txt"} ),//"../xxx.txt"
     .P_BLANK_DW      ( P_BLANK_DW     ),//blank and gap data width
     .P_BLANK_DAT     ( P_BLANK_DAT    ),//blank and gap line repeat data
     .P_SYNC_CODE_DW  ( P_SYNC_CODE_DW ),
     .P_LVDS_DW       ( 10             ) 
)
u_ch0_lvds_bfm
(
     .lvds_clk        ( sys_clk            ),//[ I] ,                     1-bit
     .data_start      ( w_data_start       ),//[ I] ,                     1-bit
     .data_stop       ( w_data_stop        ),//[ I] ,                     1-bit
     .pix_num         ( w_pix_num          ),//[ I] ,                    16-bit
     .line_num        ( w_line_num0        ),//[ I] ,                    16-bit
  //When repeat frame_num vld frames,output the invld frame with blank line
     .frame_num       ( w_frame_num        ),//[ I] ,                    16-bit
     .vld_sav         ( w_vld_sav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .vld_eav         ( w_vld_eav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_sav       ( w_invld_sav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_eav       ( w_invld_eav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .init_dat        ( w_init_dat         ),//[ I] ,             P_LVDS_DW-bit
     .blank_pix_num   ( w_blank_pix_num    ),//[ I] ,                    16-bit: blank line pix number
     .gap_pix_num     ( w_gap_pix_num      ),//[ I] ,                    16-bit: frame and frame gap pix number
     .invld_line_num  ( w_invld_line_num   ),//[ I] ,                    16-bit: invld frame line number

     .lvds_data_p     ( w_lvds0_data_p     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_data_n     ( w_lvds0_data_n     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_frame_done ( w_lvds_frame0_done ),//[ O] ,                     1-bit
     .lvds_dat_vld    ( w_lvds_dat_vld0    ),//[ O] ,                     1-bit
     .lvds_dat        ( w_lvds_dat0        ) //[ O] , P_LVDS_DW*P_LVDS_LANE-bit
);

//*****************************************************************************************************//
//*********************************** CH1 *************************************************************//
//*****************************************************************************************************//

wire  w_lvds_frame1_done ;
wire  w_lvds_dat_vld1 ;
wire [P_LVDS_DW*P_LVDS_LANE-1:0]w_lvds_dat1 ;

lvds_bfm
#(
     .P_LVDS_LANE     ( P_LVDS_LANE    ),
     .LVDS_CLK_PERIOD ( CLKIN_PERIOD   ),//ns
     .P_START_MODE    ( "single"       ),//support:"single","continue"
     .P_MSB           ( 1              ),//1:output msb first
     .P_LVDS_MODE     ( "SDR"          ),//support:"DDR","SDR"
     .P_DAT_SRC       ( "file"         ),//support:"file","fixed","sequence"
     .P_MEM_FILE      ( {FILE_PATH, "link2_data.txt"} ),//"../xxx.txt"
     .P_BLANK_DW      ( P_BLANK_DW     ),//blank and gap data width
     .P_BLANK_DAT     ( P_BLANK_DAT    ),//blank and gap line repeat data
     .P_SYNC_CODE_DW  ( P_SYNC_CODE_DW ),
     .P_LVDS_DW       ( 10             ) 
)
u_ch1_lvds_bfm
(
     .lvds_clk        ( sys_clk            ),//[ I] ,                     1-bit
     .data_start      ( w_data_start       ),//[ I] ,                     1-bit
     .data_stop       ( w_data_stop        ),//[ I] ,                     1-bit
     .pix_num         ( w_pix_num          ),//[ I] ,                    16-bit
     .line_num        ( w_line_num1        ),//[ I] ,                    16-bit
  //When repeat frame_num vld frames,output the invld frame with blank line
     .frame_num       ( w_frame_num        ),//[ I] ,                    16-bit
     .vld_sav         ( w_vld_sav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .vld_eav         ( w_vld_eav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_sav       ( w_invld_sav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_eav       ( w_invld_eav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .init_dat        ( w_init_dat         ),//[ I] ,             P_LVDS_DW-bit
     .blank_pix_num   ( w_blank_pix_num    ),//[ I] ,                    16-bit: blank line pix number
     .gap_pix_num     ( w_gap_pix_num      ),//[ I] ,                    16-bit: frame and frame gap pix number
     .invld_line_num  ( w_invld_line_num   ),//[ I] ,                    16-bit: invld frame line number

     .lvds_data_p     ( w_lvds1_data_p     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_data_n     ( w_lvds1_data_n     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_frame_done ( w_lvds_frame1_done ),//[ O] ,                     1-bit
     .lvds_dat_vld    ( w_lvds_dat_vld1    ),//[ O] ,                     1-bit
     .lvds_dat        ( w_lvds_dat1        ) //[ O] , P_LVDS_DW*P_LVDS_LANE-bit
);

//*****************************************************************************************************//
//*********************************** CH2 *************************************************************//
//*****************************************************************************************************//

wire  w_lvds_frame2_done ;
wire  w_lvds_dat_vld2 ;
wire [P_LVDS_DW*P_LVDS_LANE-1:0]w_lvds_dat2 ;

lvds_bfm
#(
     .P_LVDS_LANE     ( P_LVDS_LANE    ),
     .LVDS_CLK_PERIOD ( CLKIN_PERIOD   ),//ns
     .P_START_MODE    ( "single"       ),//support:"single","continue"
     .P_MSB           ( 1              ),//1:output msb first
     .P_LVDS_MODE     ( "SDR"          ),//support:"DDR","SDR"
     .P_DAT_SRC       ( "file"         ),//support:"file","fixed","sequence"
     .P_MEM_FILE      ( {FILE_PATH, "link3_data.txt"} ),//"../xxx.txt"
     .P_BLANK_DW      ( P_BLANK_DW     ),//blank and gap data width
     .P_BLANK_DAT     ( P_BLANK_DAT    ),//blank and gap line repeat data
     .P_SYNC_CODE_DW  ( P_SYNC_CODE_DW ),
     .P_LVDS_DW       ( 10             ) 
)
u_ch2_lvds_bfm
(
     .lvds_clk        ( sys_clk            ),//[ I] ,                     1-bit
     .data_start      ( w_data_start       ),//[ I] ,                     1-bit
     .data_stop       ( w_data_stop        ),//[ I] ,                     1-bit
     .pix_num         ( w_pix_num          ),//[ I] ,                    16-bit
     .line_num        ( w_line_num2        ),//[ I] ,                    16-bit
  //When repeat frame_num vld frames,output the invld frame with blank line
     .frame_num       ( w_frame_num        ),//[ I] ,                    16-bit
     .vld_sav         ( w_vld_sav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .vld_eav         ( w_vld_eav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_sav       ( w_invld_sav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_eav       ( w_invld_eav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .init_dat        ( w_init_dat         ),//[ I] ,             P_LVDS_DW-bit
     .blank_pix_num   ( w_blank_pix_num    ),//[ I] ,                    16-bit: blank line pix number
     .gap_pix_num     ( w_gap_pix_num      ),//[ I] ,                    16-bit: frame and frame gap pix number
     .invld_line_num  ( w_invld_line_num   ),//[ I] ,                    16-bit: invld frame line number

     .lvds_data_p     ( w_lvds2_data_p     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_data_n     ( w_lvds2_data_n     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_frame_done ( w_lvds_frame2_done ),//[ O] ,                     1-bit
     .lvds_dat_vld    ( w_lvds_dat_vld2    ),//[ O] ,                     1-bit
     .lvds_dat        ( w_lvds_dat2        ) //[ O] , P_LVDS_DW*P_LVDS_LANE-bit
);

//*****************************************************************************************************//
//*********************************** CH3 *************************************************************//
//*****************************************************************************************************//

wire  w_lvds_frame3_done ;
wire  w_lvds_dat_vld3 ;
wire [P_LVDS_DW*P_LVDS_LANE-1:0]w_lvds_dat3 ;

lvds_bfm
#(
     .P_LVDS_LANE     ( P_LVDS_LANE    ),
     .LVDS_CLK_PERIOD ( CLKIN_PERIOD   ),//ns
     .P_START_MODE    ( "single"       ),//support:"single","continue"
     .P_MSB           ( 1              ),//1:output msb first
     .P_LVDS_MODE     ( "SDR"          ),//support:"DDR","SDR"
     .P_DAT_SRC       ( "file"         ),//support:"file","fixed","sequence"
     .P_MEM_FILE      ( {FILE_PATH, "link4_data.txt"} ),//"../xxx.txt"
     .P_BLANK_DW      ( P_BLANK_DW     ),//blank and gap data width
     .P_BLANK_DAT     ( P_BLANK_DAT    ),//blank and gap line repeat data
     .P_SYNC_CODE_DW  ( P_SYNC_CODE_DW ),
     .P_LVDS_DW       ( 10             ) 
)
u_ch3_lvds_bfm
(
     .lvds_clk        ( sys_clk            ),//[ I] ,                     1-bit
     .data_start      ( w_data_start       ),//[ I] ,                     1-bit
     .data_stop       ( w_data_stop        ),//[ I] ,                     1-bit
     .pix_num         ( w_pix_num          ),//[ I] ,                    16-bit
     .line_num        ( w_line_num3        ),//[ I] ,                    16-bit
  //When repeat frame_num vld frames,output the invld frame with blank line
     .frame_num       ( w_frame_num        ),//[ I] ,                    16-bit
     .vld_sav         ( w_vld_sav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .vld_eav         ( w_vld_eav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_sav       ( w_invld_sav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_eav       ( w_invld_eav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .init_dat        ( w_init_dat         ),//[ I] ,             P_LVDS_DW-bit
     .blank_pix_num   ( w_blank_pix_num    ),//[ I] ,                    16-bit: blank line pix number
     .gap_pix_num     ( w_gap_pix_num      ),//[ I] ,                    16-bit: frame and frame gap pix number
     .invld_line_num  ( w_invld_line_num   ),//[ I] ,                    16-bit: invld frame line number

     .lvds_data_p     ( w_lvds3_data_p     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_data_n     ( w_lvds3_data_n     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_frame_done ( w_lvds_frame3_done ),//[ O] ,                     1-bit
     .lvds_dat_vld    ( w_lvds_dat_vld3    ),//[ O] ,                     1-bit
     .lvds_dat        ( w_lvds_dat3        ) //[ O] , P_LVDS_DW*P_LVDS_LANE-bit
);

//*****************************************************************************************************//
//*********************************** CH4 *************************************************************//
//*****************************************************************************************************//

wire  w_lvds_frame4_done ;
wire  w_lvds_dat_vld4 ;
wire [P_LVDS_DW*P_LVDS_LANE-1:0]w_lvds_dat4 ;

lvds_bfm
#(
     .P_LVDS_LANE     ( P_LVDS_LANE    ),
     .LVDS_CLK_PERIOD ( CLKIN_PERIOD   ),//ns
     .P_START_MODE    ( "single"       ),//support:"single","continue"
     .P_MSB           ( 1              ),//1:output msb first
     .P_LVDS_MODE     ( "SDR"          ),//support:"DDR","SDR"
     .P_DAT_SRC       ( "file"         ),//support:"file","fixed","sequence"
     .P_MEM_FILE      ( {FILE_PATH, "link5_data.txt"} ),//"../xxx.txt"
     .P_BLANK_DW      ( P_BLANK_DW     ),//blank and gap data width
     .P_BLANK_DAT     ( P_BLANK_DAT    ),//blank and gap line repeat data
     .P_SYNC_CODE_DW  ( P_SYNC_CODE_DW ),
     .P_LVDS_DW       ( 10             ) 
)
u_ch4_lvds_bfm
(
     .lvds_clk        ( sys_clk            ),//[ I] ,                     1-bit
     .data_start      ( w_data_start       ),//[ I] ,                     1-bit
     .data_stop       ( w_data_stop        ),//[ I] ,                     1-bit
     .pix_num         ( w_pix_num          ),//[ I] ,                    16-bit
     .line_num        ( w_line_num4        ),//[ I] ,                    16-bit
  //When repeat frame_num vld frames,output the invld frame with blank line
     .frame_num       ( w_frame_num        ),//[ I] ,                    16-bit
     .vld_sav         ( w_vld_sav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .vld_eav         ( w_vld_eav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_sav       ( w_invld_sav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_eav       ( w_invld_eav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .init_dat        ( w_init_dat         ),//[ I] ,             P_LVDS_DW-bit
     .blank_pix_num   ( w_blank_pix_num    ),//[ I] ,                    16-bit: blank line pix number
     .gap_pix_num     ( w_gap_pix_num      ),//[ I] ,                    16-bit: frame and frame gap pix number
     .invld_line_num  ( w_invld_line_num   ),//[ I] ,                    16-bit: invld frame line number

     .lvds_data_p     ( w_lvds4_data_p     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_data_n     ( w_lvds4_data_n     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_frame_done ( w_lvds_frame4_done ),//[ O] ,                     1-bit
     .lvds_dat_vld    ( w_lvds_dat_vld4    ),//[ O] ,                     1-bit
     .lvds_dat        ( w_lvds_dat4        ) //[ O] , P_LVDS_DW*P_LVDS_LANE-bit
);

//*****************************************************************************************************//
//*********************************** CH5 *************************************************************//
//*****************************************************************************************************//

wire  w_lvds_frame5_done ;
wire  w_lvds_dat_vld5 ;
wire [P_LVDS_DW*P_LVDS_LANE-1:0]w_lvds_dat5 ;

lvds_bfm
#(
     .P_LVDS_LANE     ( P_LVDS_LANE    ),
     .LVDS_CLK_PERIOD ( CLKIN_PERIOD   ),//ns
     .P_START_MODE    ( "single"       ),//support:"single","continue"
     .P_MSB           ( 1              ),//1:output msb first
     .P_LVDS_MODE     ( "SDR"          ),//support:"DDR","SDR"
     .P_DAT_SRC       ( "file"         ),//support:"file","fixed","sequence"
     .P_MEM_FILE      ( {FILE_PATH, "link6_data.txt"} ),//"../xxx.txt"
     .P_BLANK_DW      ( P_BLANK_DW     ),//blank and gap data width
     .P_BLANK_DAT     ( P_BLANK_DAT    ),//blank and gap line repeat data
     .P_SYNC_CODE_DW  ( P_SYNC_CODE_DW ),
     .P_LVDS_DW       ( 10             ) 
)
u_ch5_lvds_bfm
(
     .lvds_clk        ( sys_clk            ),//[ I] ,                     1-bit
     .data_start      ( w_data_start       ),//[ I] ,                     1-bit
     .data_stop       ( w_data_stop        ),//[ I] ,                     1-bit
     .pix_num         ( w_pix_num          ),//[ I] ,                    16-bit
     .line_num        ( w_line_num5        ),//[ I] ,                    16-bit
  //When repeat frame_num vld frames,output the invld frame with blank line
     .frame_num       ( w_frame_num        ),//[ I] ,                    16-bit
     .vld_sav         ( w_vld_sav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .vld_eav         ( w_vld_eav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_sav       ( w_invld_sav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_eav       ( w_invld_eav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .init_dat        ( w_init_dat         ),//[ I] ,             P_LVDS_DW-bit
     .blank_pix_num   ( w_blank_pix_num    ),//[ I] ,                    16-bit: blank line pix number
     .gap_pix_num     ( w_gap_pix_num      ),//[ I] ,                    16-bit: frame and frame gap pix number
     .invld_line_num  ( w_invld_line_num   ),//[ I] ,                    16-bit: invld frame line number

     .lvds_data_p     ( w_lvds5_data_p     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_data_n     ( w_lvds5_data_n     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_frame_done ( w_lvds_frame5_done ),//[ O] ,                     1-bit
     .lvds_dat_vld    ( w_lvds_dat_vld5    ),//[ O] ,                     1-bit
     .lvds_dat        ( w_lvds_dat5        ) //[ O] , P_LVDS_DW*P_LVDS_LANE-bit
);

//*****************************************************************************************************//
//*********************************** CH6 *************************************************************//
//*****************************************************************************************************//

wire  w_lvds_frame6_done ;
wire  w_lvds_dat_vld6 ;
wire [P_LVDS_DW*P_LVDS_LANE-1:0]w_lvds_dat6 ;

lvds_bfm
#(
     .P_LVDS_LANE     ( P_LVDS_LANE    ),
     .LVDS_CLK_PERIOD ( CLKIN_PERIOD   ),//ns
     .P_START_MODE    ( "single"       ),//support:"single","continue"
     .P_MSB           ( 1              ),//1:output msb first
     .P_LVDS_MODE     ( "SDR"          ),//support:"DDR","SDR"
     .P_DAT_SRC       ( "file"         ),//support:"file","fixed","sequence"
     .P_MEM_FILE      ( {FILE_PATH, "link7_data.txt"} ),//"../xxx.txt"
     .P_BLANK_DW      ( P_BLANK_DW     ),//blank and gap data width
     .P_BLANK_DAT     ( P_BLANK_DAT    ),//blank and gap line repeat data
     .P_SYNC_CODE_DW  ( P_SYNC_CODE_DW ),
     .P_LVDS_DW       ( 10             ) 
)
u_ch6_lvds_bfm
(
     .lvds_clk        ( sys_clk            ),//[ I] ,                     1-bit
     .data_start      ( w_data_start       ),//[ I] ,                     1-bit
     .data_stop       ( w_data_stop        ),//[ I] ,                     1-bit
     .pix_num         ( w_pix_num          ),//[ I] ,                    16-bit
     .line_num        ( w_line_num6        ),//[ I] ,                    16-bit
  //When repeat frame_num vld frames,output the invld frame with blank line
     .frame_num       ( w_frame_num        ),//[ I] ,                    16-bit
     .vld_sav         ( w_vld_sav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .vld_eav         ( w_vld_eav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_sav       ( w_invld_sav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_eav       ( w_invld_eav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .init_dat        ( w_init_dat         ),//[ I] ,             P_LVDS_DW-bit
     .blank_pix_num   ( w_blank_pix_num    ),//[ I] ,                    16-bit: blank line pix number
     .gap_pix_num     ( w_gap_pix_num      ),//[ I] ,                    16-bit: frame and frame gap pix number
     .invld_line_num  ( w_invld_line_num   ),//[ I] ,                    16-bit: invld frame line number

     .lvds_data_p     ( w_lvds6_data_p     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_data_n     ( w_lvds6_data_n     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_frame_done ( w_lvds_frame6_done ),//[ O] ,                     1-bit
     .lvds_dat_vld    ( w_lvds_dat_vld6    ),//[ O] ,                     1-bit
     .lvds_dat        ( w_lvds_dat6        ) //[ O] , P_LVDS_DW*P_LVDS_LANE-bit
);

//*****************************************************************************************************//
//*********************************** CH7 *************************************************************//
//*****************************************************************************************************//

wire  w_lvds_frame7_done ;
wire  w_lvds_dat_vld7 ;
wire [P_LVDS_DW*P_LVDS_LANE-1:0]w_lvds_dat7 ;

lvds_bfm
#(
     .P_LVDS_LANE     ( P_LVDS_LANE    ),
     .LVDS_CLK_PERIOD ( CLKIN_PERIOD   ),//ns
     .P_START_MODE    ( "single"       ),//support:"single","continue"
     .P_MSB           ( 1              ),//1:output msb first
     .P_LVDS_MODE     ( "SDR"          ),//support:"DDR","SDR"
     .P_DAT_SRC       ( "file"         ),//support:"file","fixed","sequence"
     .P_MEM_FILE      ( {FILE_PATH, "link8_data.txt"} ),//"../xxx.txt"
     .P_BLANK_DW      ( P_BLANK_DW     ),//blank and gap data width
     .P_BLANK_DAT     ( P_BLANK_DAT    ),//blank and gap line repeat data
     .P_SYNC_CODE_DW  ( P_SYNC_CODE_DW ),
     .P_LVDS_DW       ( 10             ) 
)
u_ch7_lvds_bfm
(
     .lvds_clk        ( sys_clk            ),//[ I] ,                     1-bit
     .data_start      ( 'd0       ),//[ I] ,                     1-bit
     .data_stop       ( 'd0       ),//[ I] ,                     1-bit
     .pix_num         ( w_pix_num          ),//[ I] ,                    16-bit
     .line_num        ( w_line_num7        ),//[ I] ,                    16-bit
  //When repeat frame_num vld frames,output the invld frame with blank line
     .frame_num       ( w_frame_num        ),//[ I] ,                    16-bit
     .vld_sav         ( w_vld_sav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .vld_eav         ( w_vld_eav          ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_sav       ( w_invld_sav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .invld_eav       ( w_invld_eav        ),//[ I] ,        P_SYNC_CODE_DW-bit
     .init_dat        ( w_init_dat         ),//[ I] ,             P_LVDS_DW-bit
     .blank_pix_num   ( w_blank_pix_num    ),//[ I] ,                    16-bit: blank line pix number
     .gap_pix_num     ( w_gap_pix_num      ),//[ I] ,                    16-bit: frame and frame gap pix number
     .invld_line_num  ( w_invld_line_num   ),//[ I] ,                    16-bit: invld frame line number

     .lvds_data_p     ( w_lvds7_data_p     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_data_n     ( w_lvds7_data_n     ),//[ O] ,           P_LVDS_LANE-bit
     .lvds_frame_done ( w_lvds_frame7_done ),//[ O] ,                     1-bit
     .lvds_dat_vld    ( w_lvds_dat_vld7    ),//[ O] ,                     1-bit
     .lvds_dat        ( w_lvds_dat7        ) //[ O] , P_LVDS_DW*P_LVDS_LANE-bit
);

//**************************************************************************//
//        USER PART
//**************************************************************************//
	localparam      Cmd_Bus_Sample_Roi      = 4'd3;
    localparam      Cmd_Bus_Clr             = 4'd4;
    localparam      Cmd_Bus_Sample          = 4'd5;
    localparam      Cmd_Bus_Stop            = 4'd6;

reg  samp_start ;
reg  w_hvg_a_sync_in ;
wire  w_hvg_b_sync_in ;
wire  w_sync_pulse_in ;
wire  w_home_pulse_in ;



//localparam LP_SYNC_CYCLE = 690000 ;//ns
//localparam LP_SYNC_CYCLE = 100000 ;//ns
localparam LP_SYNC_CYCLE = 250000 ;//ns

reg [15:0] integrate_time = LP_SYNC_CYCLE/1000;
reg [15:0] image_pulse_times = 'd2;
reg [7:0] trigger_mode = 'd2;



assign  u_dut_top.u_image_generate.s_inner_integrate_time = integrate_time;
assign  u_dut_top.u_image_generate.s_image_pulse_times = image_pulse_times;
assign  u_dut_top.u_image_generate.s_trigger_mode = trigger_mode;

assign u_dut_top.s_slave_p0_num = slave_p0_num;
assign u_dut_top.s_slave_p1_num = slave_p1_num;
assign u_dut_top.s_slave_p2_num = slave_p2_num;
assign u_dut_top.s_slave_p3_num = slave_p3_num;
assign u_dut_top.s_slave_p4_num = slave_p4_num;
assign u_dut_top.s_slave_p5_num = slave_p5_num;
assign u_dut_top.s_slave_p6_num = slave_p6_num;
assign u_dut_top.s_slave_p7_num = slave_p7_num;

initial begin
  samp_start <= 0;
  #1;
  @(negedge u_dut_top.s_slave_eos);
  #1000;
  samp_start <= 1;
end

initial begin
  w_hvg_a_sync_in <= 0;
  #1;
  @(posedge samp_start);
  #2000;
  forever begin
    w_hvg_a_sync_in <= ~w_hvg_a_sync_in;
    #(LP_SYNC_CYCLE/2);
  end
end

initial begin
  u_dut_top.s_sample_cmd_en <= 0;
  u_dut_top.s_sample_cmd_bus <= 0;
  #1;

  @(posedge samp_start);
  #10;
  u_dut_top.s_sample_cmd_en <= 1;
  u_dut_top.s_sample_cmd_bus <= Cmd_Bus_Sample;
  @(posedge u_dut_top.s_sample_cmd_en_ack);
  #10;
  u_dut_top.s_sample_cmd_en <= 0;

end

tb_top_master u_dut_top(

    //_____________________________________________________________________________________________________
	//Exerternal
	// 
     .i_hvg_a_sync_in ( w_hvg_a_sync_in ),//[ I] , 1-bit
     .i_hvg_b_sync_in ( 'd0 ),//[ I] , 1-bit
     .i_sync_pulse_in ( 'd0 ),//[ I] , 1-bit
     .i_home_pulse_in ( 'd0 ),//[ I] , 1-bit
	//_____________________________________________________________________________________________________
	//LVDS Interface
	//
     .i_lvds0_data_p ( w_lvds0_data_p ),//[ I] , 1-bit: share pin with "i_uart_rxd_out" & "o_uart_txd_out"
     .i_lvds0_data_n ( w_lvds0_data_n ),//[ I] , 1-bit
     .o_lvds0_data_p (  ),//[ O] , 1-bit
     .o_lvds0_data_n (  ),//[ O] , 1-bit
     .o_lvds0_clk_p  (  ),//[ O] , 1-bit
     .o_lvds0_clk_n  (  ),//[ O] , 1-bit

     .i_lvds1_data_p ( w_lvds1_data_p ),//[ I] , 1-bit: share pin with "i_uart_rxd_out" & "o_uart_txd_out"
     .i_lvds1_data_n ( w_lvds1_data_n ),//[ I] , 1-bit
     .o_lvds1_data_p (  ),//[ O] , 1-bit
     .o_lvds1_data_n (  ),//[ O] , 1-bit
     .o_lvds1_clk_p  (  ),//[ O] , 1-bit
     .o_lvds1_clk_n  (  ),//[ O] , 1-bit

     .i_lvds2_data_p ( w_lvds2_data_p ),//[ I] , 1-bit: share pin with "i_uart_rxd_out" & "o_uart_txd_out"
     .i_lvds2_data_n ( w_lvds2_data_n ),//[ I] , 1-bit
     .o_lvds2_data_p (  ),//[ O] , 1-bit
     .o_lvds2_data_n (  ),//[ O] , 1-bit
     .o_lvds2_clk_p  (  ),//[ O] , 1-bit
     .o_lvds2_clk_n  (  ),//[ O] , 1-bit

     .i_lvds3_data_p ( w_lvds3_data_p ),//[ I] , 1-bit: share pin with "i_uart_rxd_out" & "o_uart_txd_out"
     .i_lvds3_data_n ( w_lvds3_data_n ),//[ I] , 1-bit
     .o_lvds3_data_p (  ),//[ O] , 1-bit
     .o_lvds3_data_n (  ),//[ O] , 1-bit
     .o_lvds3_clk_p  (  ),//[ O] , 1-bit
     .o_lvds3_clk_n  (  ),//[ O] , 1-bit
  
     .i_lvds4_data_p ( w_lvds4_data_p ),//[ I] , 1-bit: share pin with "i_uart_rxd_out" & "o_uart_txd_out"
     .i_lvds4_data_n ( w_lvds4_data_n ),//[ I] , 1-bit
     .o_lvds4_data_p (  ),//[ O] , 1-bit
     .o_lvds4_data_n (  ),//[ O] , 1-bit
     .o_lvds4_clk_p  (  ),//[ O] , 1-bit
     .o_lvds4_clk_n  (  ),//[ O] , 1-bit

     .i_lvds5_data_p ( w_lvds5_data_p ),//[ I] , 1-bit: share pin with "i_uart_rxd_out" & "o_uart_txd_out"
     .i_lvds5_data_n ( w_lvds5_data_n ),//[ I] , 1-bit
     .o_lvds5_data_p (  ),//[ O] , 1-bit
     .o_lvds5_data_n (  ),//[ O] , 1-bit
     .o_lvds5_clk_p  (  ),//[ O] , 1-bit
     .o_lvds5_clk_n  (  ),//[ O] , 1-bit

     .i_lvds6_data_p ( w_lvds6_data_p ),//[ I] , 1-bit: share pin with "i_uart_rxd_out" & "o_uart_txd_out"
     .i_lvds6_data_n ( w_lvds6_data_n ),//[ I] , 1-bit
     .o_lvds6_data_p (  ),//[ O] , 1-bit
     .o_lvds6_data_n (  ),//[ O] , 1-bit
     .o_lvds6_clk_p  (  ),//[ O] , 1-bit
     .o_lvds6_clk_n  (  ),//[ O] , 1-bit

     .i_lvds7_data_p ( w_lvds7_data_p ),//[ I] , 1-bit: share pin with 
     .i_lvds7_data_n ( w_lvds7_data_n ),//[ I] , 1-bit
     .o_lvds7_data_p (  ),//[ O] , 1-bit
     .o_lvds7_data_n (  ),//[ O] , 1-bit
     .o_lvds7_clk_p  (  ),//[ O] , 1-bit
     .o_lvds7_clk_n  (  ),//[ O] , 1-bit
//____________________________________________________________________________________________________
  //Image Trigger
  //
     .o_slave0_start_n      ( w_slave0_start_n      ),//[ O] , 1-bit
     .o_slave0_start_p			( w_slave0_start_p					 ),//[ O] , 1-bit
     .o_slave1_start_n      (    ),//[ O] , 1-bit
     .o_slave1_start_p			(  			 ),//[ O] , 1-bit
     .o_slave2_start_n      (    ),//[ O] , 1-bit
     .o_slave2_start_p			(  			 ),//[ O] , 1-bit
     .o_slave3_start_n      (    ),//[ O] , 1-bit
     .o_slave3_start_p			(  			 ),//[ O] , 1-bit
     .o_slave4_start_n      (    ),//[ O] , 1-bit
     .o_slave4_start_p			(  			 ),//[ O] , 1-bit
     .o_slave5_start_n      (    ),//[ O] , 1-bit
     .o_slave5_start_p			(  			 ),//[ O] , 1-bit
     .o_slave6_start_n      (    ),//[ O] , 1-bit
     .o_slave6_start_p			(  			 ),//[ O] , 1-bit
     .o_slave7_start_n      (    ),//[ O] , 1-bit
     .o_slave7_start_p	    (     )//[ O] , 1-bit
);




reg         s_decode_data_vld     ;
wire [ 7:0] s_decode_data         ;
wire [ 4:0] s_rom_dout_l          ;
wire [ 2:0] s_rom_dout_h          ;

rom_adjust_l u_rom_adjust_l (
    .clka (sys_clk                                                                                              ), // input wire i_sys_clka
    .ena  (w_lvds_dat_vld0                                                                                   ), // input wire ena
    .addra({w_lvds_dat0[0],w_lvds_dat0[1],w_lvds_dat0[2],w_lvds_dat0[3],w_lvds_dat0[4],w_lvds_dat0[5]}), // input wire [5 : 0] addra
    .douta(s_rom_dout_l                                                                                           )  // output wire [4 : 0] douta
);

rom_adjust_h u_rom_adjust_h (
    .clka (sys_clk                                                            ), // input wire i_sys_clka
    .ena  (w_lvds_dat_vld0                                                 ), // input wire ena
    .addra({w_lvds_dat0[6],w_lvds_dat0[7],w_lvds_dat0[8],w_lvds_dat0[9]}), // input wire [3 : 0] addra
    .douta(s_rom_dout_h                                                         )  // output wire [2 : 0] douta
);

always@(posedge sys_clk)
begin
  s_decode_data_vld <= w_lvds_dat_vld0;
end

assign  s_decode_data = {s_rom_dout_h,s_rom_dout_l};

integer      file_h;          // 鏂囦欢鍙ユ焺
reg   [127:0] mem [0:16383];
reg error;
reg [31:0] data_cnt;

initial begin
  data_cnt <= 'd0;
  #10;
  forever @(posedge u_dut_top.s_clk_100m)begin
//    if(u_dut_top.s_get_temp_en)
    if(u_dut_top.s_image_vs)
    begin
      data_cnt <= 'd0;
    end
    else if(u_dut_top.s_image_hs)
//    if(u_dut_top.s_image_hs)
    begin
      data_cnt <= data_cnt+'d1;
    end
    else
    begin
      data_cnt <= data_cnt;
    end
  end
end

initial begin
  error = 0;
//  $readmemh("D:/work/satu163f/prj/sim_prj/tb/verify_data.txt",mem);
  $readmemh("D:/work/satu163f/prj/sim_prj/tb/verify_data_new.txt",mem);
  #1;

  forever @(posedge u_dut_top.s_clk_100m)begin
    if((u_dut_top.s_image_hs) && (mem[data_cnt] != u_dut_top.s_image_data)) begin
      error = 1;
      #10;
      error = 0;
    end
  end

end


//    initial begin
//        file_h = $fopen("D:/work/satu163f/prj/sim_prj/tb/verify_data.txt", "w");
//        if (file_h == 0) begin
//            $error("cannot open file verify_data.txt");
//            $finish;
//        end
//        $display("file is open sucesess");
//        #200us
//        $fclose(file_h);
//        $display("simulation finish,close file");
//        $finish;

//    end

//    always @(posedge u_dut_top.s_clk_100m) begin
//        if (u_dut_top.s_image_hs) begin
//            $fwrite(file_h, "%h\n", u_dut_top.s_image_data);
//        end
//    end

/* GTKWave */
initial
begin            
    $dumpfile("wave.vcd"); //生成的vcd文件名称
    $dumpvars(0, tb_top_1632f);    //tb模块名称
end
/* GTKWave */

endmodule
