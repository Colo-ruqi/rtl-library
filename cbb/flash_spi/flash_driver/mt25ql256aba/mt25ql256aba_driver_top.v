//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/11/16 16:15
//File Name:    mt25ql256aba_driver_top.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:use step:1.set i_usr_charge_req=1 2.check o_usr_grant=1 3.set i_sof=1 4.wait o_eof assert or o_work_busy=0
//              when USR_NUM=1,step:1.set i_sof=1 2.wait o_eof assert or o_work_busy=0
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module mt25ql256aba_driver_top
#(
  parameter          USR_NUM           = 2                  , 
  parameter          CLK_PRD           = 10                 , //unit:ns 
  parameter          SCK_FRQ_DIV       = 4                  , //support >=4
  parameter          SIO_TYPE          = "normal"           , //support "IO","normal"
  parameter          SIO_DW            = 4                  , 
  parameter          FLASH_WR_BOUNDARY = 256                , 
  parameter          PLATFORM          = "amd"              , //support "amd" or "gowin"
  parameter          WR_DEPTH          = 2*FLASH_WR_BOUNDARY, //Recommended greater than 2*FLASH_WR_BOUNDARY
  parameter          WR_PROG_FULL      = WR_DEPTH*3/4       , 
  parameter          WR_DATA_DW        = 8                  , 
//  parameter          RD_DATA_DW        = 8                  , 
  parameter          FLASH_ADDR_DW     = 32
)
(
  input                                                      clk                   , 
  input                                                      rst                   , 

  input                [USR_NUM               -1:0]          i_usr_charge_req      , //[0]have highest prior
  output               [USR_NUM               -1:0]          o_usr_grant           , 
//  input                [USR_NUM               -1:0]          i_usr_charge_rels     , //no use

  input                [USR_NUM               -1:0]          i_sof                 , 
  input                [USR_NUM               -1:0]          i_operation           , //1:read
  input                [FLASH_ADDR_DW*USR_NUM -1:0]          i_op_total_byte_num   , //read or write byte num
  input                [FLASH_ADDR_DW*USR_NUM -1:0]          i_start_addr          , 
  output                                                     o_wr_prog_fifo_full   , 
  output                                                     o_wr_fifo_empty       , 
  input                [USR_NUM               -1:0]          i_wr_fifo_data_vld    , 
  input                [WR_DATA_DW*USR_NUM    -1:0]          i_wr_fifo_data        , 
  output               [USR_NUM               -1:0]          o_rd_data_vld         , 
  output               [8*USR_NUM             -1:0]          o_rd_data             , 
  output                                                     o_init_config_done    , 
  output                                                     o_init_config_fail    , 
  output                                                     o_work_busy           , 
  output                                                     o_eof                 , 
//  output                                                     o_program_busy        , 
  output                                                     o_erase_busy          , 

  output                                                     o_sck                 , 
  output                                                     o_cs                  , 
  inout                [SIO_DW                -1:0]          io_sio
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_FLASH_DUMMY_CYCLE = 4'd14                      ; 
localparam          LP_CS_INTERVAL_TIME  = 60                         ; //ns
localparam          LP_CS_INTERVAL       = LP_CS_INTERVAL_TIME/CLK_PRD; 
localparam          LP_OP_NUM_DW         = 25; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                        s_flash_drv_sof           ='d0; 
reg                                        s_flash_drv_rd_operation  ='d0; 
reg          [7               :0]          s_flash_drv_command       ='d0; 
reg          [FLASH_ADDR_DW -1:0]          s_flash_drv_op_num        ='d0; 
reg          [7               :0]          s_flash_drv_dummy_cycle   ='d0; 
reg                                        s_flash_drv_addr_flg      ='d0; 
reg          [FLASH_ADDR_DW -1:0]          s_flash_drv_addr          ='d0; 
reg                                        s_flash_drv_multi_io_mode ='d0; 
reg                                        s_flash_drv_wr_fifo_rdy   ='d0; 
reg                                        s_flash_drv_wr_vld        ='d0; 
reg          [7               :0]          s_flash_drv_wr_data       ='d0; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                                        w_flash_sof           ; 
wire                                        w_flash_rd_operation  ; 
wire          [7               :0]          w_flash_command       ; 
wire          [FLASH_ADDR_DW -1:0]          w_flash_op_num        ; 
wire          [7               :0]          w_flash_dummy_cycle   ; 
wire                                        w_flash_addr_flg      ; 
wire          [FLASH_ADDR_DW -1:0]          w_flash_addr          ; 
wire                                        w_flash_multi_io_mode ; 
wire                                        w_flash_eof           ; 

wire                                        w_flash_wr_fifo_rdy   ; 
wire                                        w_flash_wr_fifo_rd_en ; 
wire                                        w_flash_wr_vld        ; 
wire          [7               :0]          w_flash_wr_data       ; 
wire                                        w_flash_rd_vld        ; 
wire          [7               :0]          w_flash_rd_data       ; 

wire                                         w_io_mode                     ; 
wire                                         w_flash_config_sof            ; 
wire                                         w_flash_config_rd_operation   ; 
wire          [7                :0]          w_flash_config_command        ; 
wire          [FLASH_ADDR_DW  -1:0]          w_flash_config_op_num         ; 
wire          [7                :0]          w_flash_config_dummy_cycle    ; 
wire                                         w_flash_config_addr_flg       ; 
wire          [FLASH_ADDR_DW  -1:0]          w_flash_config_addr           ; 
wire                                         w_flash_config_multi_io_mode  ; 
wire                                         w_flash_config_wr_fifo_rdy    ; 
wire                                         w_flash_config_wr_vld         ; 
wire          [7                :0]          w_flash_config_wr_data        ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

mt25ql256aba_config
#(
     .CLK_PRD           ( CLK_PRD              ),//unit:ns 
     .SIO_TYPE          ( SIO_TYPE             ),//support "IO","normal"
     .SIO_DW            ( SIO_DW               ),
     .FLASH_DUMMY_CYCLE ( LP_FLASH_DUMMY_CYCLE ),
     .FLASH_ADDR_DW     ( FLASH_ADDR_DW        ),
     .FLASH_PARAM_DW    ( FLASH_ADDR_DW        ) 
)
u_mt25ql256aba_config
(
     .clk                   ( clk                          ),//[ I] ,              1-bit
     .rst                   ( rst                          ),//[ I] ,              1-bit

     .o_config_done         ( o_init_config_done           ),//[ O] ,              1-bit
     .o_config_fail         ( o_init_config_fail           ),//[ O] , 1-bit

  //0:standard SPI protocol; 1:dual or quad protocol;
     .o_io_mode             ( w_io_mode                    ),//[ O] ,              1-bit
     .o_flash_sof           ( w_flash_config_sof           ),//[ O] ,              1-bit
     .o_flash_rd_operation  ( w_flash_config_rd_operation  ),//[ O] ,              1-bit: current is read or write operation.1:read
     .o_flash_command       ( w_flash_config_command       ),//[ O] ,              8-bit
     .o_flash_op_num        ( w_flash_config_op_num        ),//[ O] , FLASH_PARAM_DW-bit: write or read number
     .o_flash_dummy_cycle   ( w_flash_config_dummy_cycle   ),//[ O] ,              8-bit
     .o_flash_addr_flg      ( w_flash_config_addr_flg      ),//[ O] ,              1-bit: indicate current operation exists i_flash_addr
     .o_flash_addr          ( w_flash_config_addr          ),//[ O] ,  FLASH_ADDR_DW-bit
     .o_flash_multi_io_mode ( w_flash_config_multi_io_mode ),//[ O] ,              1-bit

     .i_flash_eof           ( w_flash_eof                  ),//[ I] ,              1-bit
     .o_flash_wr_fifo_rdy   ( w_flash_config_wr_fifo_rdy   ),//[ O] ,              1-bit: indicate outside fifo saved i_op_num number data
     .i_flash_wr_fifo_rd_en ( w_flash_wr_fifo_rd_en        ),//[ I] ,          1-bit
     .o_flash_wr_vld        ( w_flash_config_wr_vld        ),//[ O] ,              1-bit: delay o_wr_fifo_rd_en assert in SCK_FRQ_DIV-2 cycle
     .o_flash_wr_data       ( w_flash_config_wr_data       ),//[ O] ,              8-bit: from outside fifo
     .i_flash_rd_vld        ( w_flash_rd_vld               ),//[ I] ,              1-bit
     .i_flash_rd_data       ( w_flash_rd_data              ) //[ I] ,              8-bit
);

mt25ql256aba_driver
#(
     .USR_NUM           ( USR_NUM              ),
     .CLK_PRD           ( CLK_PRD              ),//unit:ns 
     .FLASH_WR_BOUNDARY ( FLASH_WR_BOUNDARY    ),
     .PLATFORM          ( PLATFORM             ),//support "amd" or "gowin"
     .WR_DEPTH          ( WR_DEPTH             ),//Recommended greater than 2*FLASH_WR_BOUNDARY
     .WR_PROG_FULL      ( WR_PROG_FULL         ),
     .WR_DATA_DW        ( WR_DATA_DW           ),
//     .RD_DATA_DW ( RD_DATA_DW ),
     .FLASH_DUMMY_CYCLE ( LP_FLASH_DUMMY_CYCLE ),
     .FLASH_ADDR_DW     ( FLASH_ADDR_DW        ),
     .FLASH_PARAM_DW    ( FLASH_ADDR_DW        ) 
)
u_mt25ql256aba_driver
(
     .clk                   ( clk                   ),//[ I] ,                     1-bit
     .rst                   ( rst                   ),//[ I] ,                     1-bit

     .i_usr_charge_req      ( i_usr_charge_req      ),//[ I] ,               USR_NUM-bit: [0]have highest prior
     .o_usr_grant           ( o_usr_grant           ),//[ O] ,               USR_NUM-bit
//     .i_usr_charge_rels   ( i_usr_charge_rels   ),//[ I] ,               USR_NUM-bit: no use

     .i_sof                 ( i_sof                 ),//[ I] ,               USR_NUM-bit
     .i_operation           ( i_operation           ),//[ I] ,               USR_NUM-bit: 1:read
     .i_op_total_byte_num   ( i_op_total_byte_num   ),//[ I] , FLASH_ADDR_DW*USR_NUM-bit: read or write byte num
     .i_start_addr          ( i_start_addr          ),//[ I] , FLASH_ADDR_DW*USR_NUM-bit
     .i_wr_fifo_data_vld    ( i_wr_fifo_data_vld    ),//[ I] ,               USR_NUM-bit
     .i_wr_fifo_data        ( i_wr_fifo_data        ),//[ I] ,    WR_DATA_DW*USR_NUM-bit
     .o_rd_data_vld         ( o_rd_data_vld         ),//[ O] ,               USR_NUM-bit
     .o_rd_data             ( o_rd_data             ),//[ O] ,             8*USR_NUM-bit

     .o_wr_prog_fifo_full   ( o_wr_prog_fifo_full   ),//[ O] , 1-bit
     .o_wr_fifo_empty       ( o_wr_fifo_empty       ),//[ O] , 1-bit
     .o_work_busy           ( o_work_busy           ),//[ O] , 1-bit
     .o_eof                 ( o_eof                 ),//[ O] , 1-bit
//     .o_program_busy        ( o_program_busy        ),//[ O] , 1-bit
     .o_erase_busy          ( o_erase_busy          ),//[ O] , 1-bit

     .i_config_done         ( o_init_config_done    ),//[ I] , 1-bit
     .i_io_mode             ( w_io_mode             ),//[ I] , 1-bit
     .o_flash_sof           ( w_flash_sof           ),//[ O] ,              1-bit
     .o_flash_rd_operation  ( w_flash_rd_operation  ),//[ O] ,              1-bit: current is read or write operation.1:read
     .o_flash_command       ( w_flash_command       ),//[ O] ,              8-bit
     .o_flash_op_num        ( w_flash_op_num        ),//[ O] , FLASH_PARAM_DW-bit: write or read number
     .o_flash_dummy_cycle   ( w_flash_dummy_cycle   ),//[ O] ,              8-bit
     .o_flash_addr_flg      ( w_flash_addr_flg      ),//[ O] ,              1-bit: indicate current operation exists i_flash_addr
     .o_flash_addr          ( w_flash_addr          ),//[ O] ,  FLASH_ADDR_DW-bit
     .o_flash_multi_io_mode ( w_flash_multi_io_mode ),//[ O] ,              1-bit

     .i_flash_eof           ( w_flash_eof           ),//[ I] ,              1-bit
     .o_flash_wr_fifo_rdy   ( w_flash_wr_fifo_rdy   ),//[ O] ,              1-bit: indicate outside fifo saved i_op_num number data
     .i_flash_wr_fifo_rd_en ( w_flash_wr_fifo_rd_en ),//[ I] ,              1-bit
     .o_flash_wr_vld        ( w_flash_wr_vld        ),//[ O] ,              1-bit: delay o_wr_fifo_rd_en assert in SCK_FRQ_DIV-2 cycle
     .o_flash_wr_data       ( w_flash_wr_data       ),//[ O] ,              8-bit: from outside fifo
     .i_flash_rd_vld        ( w_flash_rd_vld        ),//[ I] ,              1-bit
     .i_flash_rd_data       ( w_flash_rd_data       ) //[ I] ,              8-bit
);

always@(posedge clk)
begin
  s_flash_drv_sof           <= o_init_config_done ? w_flash_sof           : w_flash_config_sof          ;
  s_flash_drv_rd_operation  <= o_init_config_done ? w_flash_rd_operation  : w_flash_config_rd_operation ;
  s_flash_drv_command       <= o_init_config_done ? w_flash_command       : w_flash_config_command      ;
  s_flash_drv_op_num        <= o_init_config_done ? w_flash_op_num        : w_flash_config_op_num       ;
  s_flash_drv_dummy_cycle   <= o_init_config_done ? w_flash_dummy_cycle   : w_flash_config_dummy_cycle  ;
  s_flash_drv_addr_flg      <= o_init_config_done ? w_flash_addr_flg      : w_flash_config_addr_flg     ;
  s_flash_drv_addr          <= o_init_config_done ? w_flash_addr          : w_flash_config_addr         ;
  s_flash_drv_multi_io_mode <= o_init_config_done ? w_flash_multi_io_mode : w_flash_config_multi_io_mode;
  s_flash_drv_wr_fifo_rdy   <= o_init_config_done ? w_flash_wr_fifo_rdy   : w_flash_config_wr_fifo_rdy  ;
  s_flash_drv_wr_vld        <= o_init_config_done ? w_flash_wr_vld        : w_flash_config_wr_vld       ;
  s_flash_drv_wr_data       <= o_init_config_done ? w_flash_wr_data       : w_flash_config_wr_data      ;
end

//wire test_sof;
//wire test_operation;
//wire [7:0]test_command;
//wire [7:0]test_op_num;
//wire [7:0]test_dummy_cycle;
//wire test_addr_flg;
//wire [24:0]test_addr;
//wire test_flg;
//wire test_multi_io;

//vio_1 your_instance_name (
//  .clk(clk),                // input wire clk
//  .probe_out0(test_sof),  // output wire [0 : 0] probe_out0
//  .probe_out1(test_operation),  // output wire [0 : 0] probe_out1
//  .probe_out2(test_command),  // output wire [7 : 0] probe_out2
//  .probe_out3(test_op_num),  // output wire [7 : 0] probe_out3
//  .probe_out4(test_dummy_cycle),  // output wire [7 : 0] probe_out4
//  .probe_out5(test_addr_flg),  // output wire [0 : 0] probe_out5
//  .probe_out6(test_addr),  // output wire [24 : 0] probe_out6
//  .probe_out7(test_multi_io),  // output wire [0 : 0] probe_out7
//  .probe_out8(test_flg),  // output wire [0 : 0] probe_out8
//  .probe_out9(test_data)  // output wire [7 : 0] probe_out9
//);

//always@(posedge clk)
//begin
//  s_flash_drv_sof           <= test_flg ? test_sof : o_init_config_done ? w_flash_sof           : w_flash_config_sof          ;
//  s_flash_drv_rd_operation  <= test_flg ? test_operation : o_init_config_done ? w_flash_rd_operation  : w_flash_config_rd_operation ;
//  s_flash_drv_command       <= test_flg ? test_command : o_init_config_done ? w_flash_command       : w_flash_config_command      ;
//  s_flash_drv_op_num        <= test_flg ? test_op_num : o_init_config_done ? w_flash_op_num        : w_flash_config_op_num       ;
//  s_flash_drv_dummy_cycle   <= test_flg ? test_dummy_cycle : o_init_config_done ? w_flash_dummy_cycle   : w_flash_config_dummy_cycle  ;
//  s_flash_drv_addr_flg      <= test_flg ? test_addr_flg : o_init_config_done ? w_flash_addr_flg      : w_flash_config_addr_flg     ;
//  s_flash_drv_addr          <= test_flg ? test_addr : o_init_config_done ? w_flash_addr          : w_flash_config_addr         ;
//  s_flash_drv_multi_io_mode <= test_flg ? test_multi_io : o_init_config_done ? w_flash_multi_io_mode : w_flash_config_multi_io_mode;
//  s_flash_drv_wr_fifo_rdy   <= test_flg ? 'd1 : o_init_config_done ? w_flash_wr_fifo_rdy   : w_flash_config_wr_fifo_rdy  ;
//  s_flash_drv_wr_vld        <= test_flg ? w_flash_wr_fifo_rd_en : o_init_config_done ? w_flash_wr_vld        : w_flash_config_wr_vld       ;
//  s_flash_drv_wr_data       <= test_flg ? test_data : o_init_config_done ? w_flash_wr_data       : w_flash_config_wr_data      ;
//end

flash_driver
#(
     .FLASH_WR_BOUNDARY ( FLASH_WR_BOUNDARY ),
     .SCK_FRQ_DIV       ( SCK_FRQ_DIV       ),//support >=2
     .CPOL              ( 0                 ),//clk default level
     .CPHA              ( 0                 ),//data sample edge,0:first edge capture,1:first edge launch
     .SIO_TYPE          ( SIO_TYPE          ),//support "IO","normal"
     .SIO_DW            ( SIO_DW            ),
     .USR_NUM_DW        ( LP_OP_NUM_DW      ),
     .CS_INTERVAL       ( LP_CS_INTERVAL    ),//cs posedge and negedge min interval,unit: clk cycle
     .FLASH_ADDR_DW     ( FLASH_ADDR_DW     ) 
)
u_flash_driver
(
     .clk             ( clk                       ),//[ I] ,             1-bit
     .rst             ( rst                       ),//[ I] ,             1-bit

     .i_sof           ( s_flash_drv_sof           ),//[ I] ,             1-bit
     .i_rd_operation  ( s_flash_drv_rd_operation  ),//[ I] ,             1-bit: current is read or write operation.1:read
     .i_command       ( s_flash_drv_command       ),//[ I] ,             8-bit
     .i_op_num        ( s_flash_drv_op_num        ),//[ I] ,    USR_NUM_DW-bit: write or read number
     .i_dummy_cycle   ( s_flash_drv_dummy_cycle   ),//[ I] ,             8-bit: 
     .i_addr_flg      ( s_flash_drv_addr_flg      ),//[ I] ,             1-bit: indicate current operation exists i_flash_addr
     .i_flash_addr    ( s_flash_drv_addr          ),//[ I] , FLASH_ADDR_DW-bit
     .i_multi_io_mode ( s_flash_drv_multi_io_mode ),//[ I] ,             1-bit
     .o_flash_busy    (                           ),//[ O] ,             1-bit
     .o_eof           ( w_flash_eof               ),//[ O] ,             1-bit
     .o_wr_op_error   (                           ),//[ O] ,             1-bit

     .i_wr_fifo_rdy   ( s_flash_drv_wr_fifo_rdy   ),//[ I] ,             1-bit: indicate outside fifo saved i_op_num number data
     .o_wr_fifo_rd_en ( w_flash_wr_fifo_rd_en     ),//[ O] ,             1-bit
     .i_wr_vld        ( s_flash_drv_wr_vld        ),//[ I] ,             1-bit: delay o_wr_fifo_rd_en assert in SCK_FRQ_DIV-2 cycle
     .i_wr_data       ( s_flash_drv_wr_data       ),//[ I] ,             8-bit: from outside fifo
     .o_rd_vld        ( w_flash_rd_vld            ),//[ O] ,             1-bit
     .o_rd_data       ( w_flash_rd_data           ),//[ O] ,             8-bit

     .o_sck           ( o_sck                     ),//[ O] ,             1-bit
     .o_cs            ( o_cs                      ),//[ O] ,             1-bit
     .io_sio          ( io_sio                    ) //[IO] ,        SIO_DW-bit
);

endmodule 
