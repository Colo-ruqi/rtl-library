//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/11/16 16:15
//File Name:    mx25r8035f_driver_top.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:use step:1.set i_usr_charge_req=1 2.check o_usr_grant=1 3.set i_sof=1 4.wait o_eof assert or o_work_busy=0
//              when USR_NUM=1,step:1.set i_sof=1 2.wait o_eof assert or o_work_busy=0
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module mx25r8035f_driver_top
#(
  parameter          USR_NUM           = 2                  , 
  parameter          CLK_PRD           = 10                 , //unit:ns 
  parameter          SCK_FRQ_DIV       = 4                  , //support >=4
  parameter          CPOL              = 0                  , //clk default level
  parameter          CPHA              = 0                  , //data sample edge,0:first edge capture,1:first edge launch
  parameter          SIO_TYPE          = "normal"           , //support "IO","normal"
  parameter          SIO_DW            = 4                  , 
  parameter          FLASH_WR_BOUNDARY = 256                , 
  parameter          PLATFORM          = "amd"              , //support "amd" or "gowin"
  parameter          WR_DEPTH          = 2*FLASH_WR_BOUNDARY, //Recommended greater than 2*FLASH_WR_BOUNDARY
  parameter          WR_PROG_FULL      = WR_DEPTH*3/4       , 
  parameter          WR_DATA_DW        = 8                  , 
//  parameter          RD_DATA_DW        = 8                  , 
  parameter          FLASH_ADDR_DW     = 24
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
  //0:normal read; 1:fast read; 2:dual read
  input                [3*USR_NUM             -1:0]          i_read_mode           , 
  input                [FLASH_ADDR_DW*USR_NUM -1:0]          i_start_addr          , 
  output                                                     o_wr_prog_fifo_full   , 
  input                [USR_NUM               -1:0]          i_wr_fifo_data_vld    , 
  input                [WR_DATA_DW*USR_NUM    -1:0]          i_wr_fifo_data        , 
  output               [USR_NUM               -1:0]          o_rd_data_vld         , 
  output               [8*USR_NUM             -1:0]          o_rd_data             , 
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

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                                        w_flash_sof           ; 
wire                                        w_flash_rd_operation  ; 
wire          [7               :0]          w_flash_command       ; 
wire          [FLASH_ADDR_DW -1:0]          w_flash_op_num        ; 
wire          [FLASH_ADDR_DW -1:0]          w_flash_dummy_cycle   ; 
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

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//



mx25r8035f_driver
#(
     .USR_NUM           ( USR_NUM           ),
     .CLK_PRD           ( CLK_PRD           ),//unit:ns 
     .FLASH_WR_BOUNDARY ( FLASH_WR_BOUNDARY ),
     .PLATFORM          ( PLATFORM          ),//support "amd" or "gowin"
     .WR_DEPTH          ( WR_DEPTH          ),//Recommended greater than 2*FLASH_WR_BOUNDARY
     .WR_PROG_FULL      ( WR_PROG_FULL      ),
     .WR_DATA_DW        ( WR_DATA_DW        ),
//     .RD_DATA_DW ( RD_DATA_DW ),
     .FLASH_ADDR_DW     ( FLASH_ADDR_DW     ),
     .FLASH_PARAM_DW    ( FLASH_ADDR_DW     ) 
)
u_mx25r8035f_driver
(
     .clk                 ( clk               ),//[ I] ,                     1-bit
     .rst                 ( rst               ),//[ I] ,                     1-bit

     .i_usr_charge_req    ( i_usr_charge_req    ),//[ I] ,               USR_NUM-bit: [0]have highest prior
     .o_usr_grant         ( o_usr_grant         ),//[ O] ,               USR_NUM-bit
//     .i_usr_charge_rels   ( i_usr_charge_rels   ),//[ I] ,               USR_NUM-bit: no use

     .i_sof               ( i_sof               ),//[ I] ,               USR_NUM-bit
     .i_operation         ( i_operation         ),//[ I] ,               USR_NUM-bit: 1:read
     .i_op_total_byte_num ( i_op_total_byte_num ),//[ I] , FLASH_ADDR_DW*USR_NUM-bit: read or write byte num
  //0:normal read; 1:fast read; 2:dual read
     .i_read_mode         ( i_read_mode         ),//[ I] ,             3*USR_NUM-bit
     .i_start_addr        ( i_start_addr        ),//[ I] , FLASH_ADDR_DW*USR_NUM-bit
     .i_wr_fifo_data_vld  ( i_wr_fifo_data_vld  ),//[ I] ,               USR_NUM-bit
     .i_wr_fifo_data      ( i_wr_fifo_data      ),//[ I] ,    WR_DATA_DW*USR_NUM-bit
     .o_rd_data_vld       ( o_rd_data_vld       ),//[ O] ,               USR_NUM-bit
     .o_rd_data           ( o_rd_data           ),//[ O] ,             8*USR_NUM-bit


     .o_wr_prog_fifo_full ( o_wr_prog_fifo_full ),//[ O] , 1-bit
     .o_work_busy         ( o_work_busy         ),//[ O] , 1-bit
     .o_eof               ( o_eof               ),//[ O] , 1-bit
//     .o_program_busy      ( o_program_busy      ),//[ O] , 1-bit
     .o_erase_busy        ( o_erase_busy        ),//[ O] , 1-bit

     .o_flash_sof           ( w_flash_sof           ),//[ O] ,              1-bit
     .o_flash_rd_operation  ( w_flash_rd_operation  ),//[ O] ,              1-bit: current is read or write operation.1:read
     .o_flash_command       ( w_flash_command       ),//[ O] ,              8-bit
     .o_flash_op_num        ( w_flash_op_num        ),//[ O] , FLASH_PARAM_DW-bit: write or read number
     .o_flash_dummy_cycle   ( w_flash_dummy_cycle   ),//[ O] , FLASH_PARAM_DW-bit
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

flash_driver
#(
     .FLASH_WR_BOUNDARY ( FLASH_WR_BOUNDARY ),
     .SCK_FRQ_DIV       ( SCK_FRQ_DIV       ),//support >=2
     .CPOL              ( CPOL              ),//clk default level
     .CPHA              ( CPHA              ),//data sample edge,0:first edge capture,1:first edge launch
     .SIO_TYPE          ( SIO_TYPE          ),//support "IO","normal"
     .SIO_DW            ( SIO_DW            ),
     .USR_NUM_DW        ( FLASH_ADDR_DW     ),
     .FLASH_ADDR_DW     ( FLASH_ADDR_DW     ) 
)
u_flash_driver
(
     .clk             ( clk                   ),//[ I] ,             1-bit
     .rst             ( rst                   ),//[ I] ,             1-bit

     .i_sof           ( w_flash_sof           ),//[ I] ,             1-bit
     .i_rd_operation  ( w_flash_rd_operation  ),//[ I] ,             1-bit: current is read or write operation.1:read
     .i_command       ( w_flash_command       ),//[ I] ,             8-bit
     .i_op_num        ( w_flash_op_num        ),//[ I] ,    USR_NUM_DW-bit: write or read number
     .i_dummy_cycle   ( w_flash_dummy_cycle   ),//[ I] ,    USR_NUM_DW-bit: 
     .i_addr_flg      ( w_flash_addr_flg      ),//[ I] ,             1-bit: indicate current operation exists i_flash_addr
     .i_flash_addr    ( w_flash_addr          ),//[ I] , FLASH_ADDR_DW-bit
     .i_multi_io_mode ( w_flash_multi_io_mode ),//[ I] ,             1-bit
     .o_flash_busy    (                       ),//[ O] ,             1-bit
     .o_eof           ( w_flash_eof           ),//[ O] ,             1-bit
     .o_wr_op_error   (                       ),//[ O] ,             1-bit

     .i_wr_fifo_rdy   ( w_flash_wr_fifo_rdy   ),//[ I] ,             1-bit: indicate outside fifo saved i_op_num number data
     .o_wr_fifo_rd_en ( w_flash_wr_fifo_rd_en ),//[ O] ,             1-bit
     .i_wr_vld        ( w_flash_wr_vld        ),//[ I] ,             1-bit: delay o_wr_fifo_rd_en assert in SCK_FRQ_DIV-2 cycle
     .i_wr_data       ( w_flash_wr_data       ),//[ I] ,             8-bit: from outside fifo
     .o_rd_vld        ( w_flash_rd_vld        ),//[ O] ,             1-bit
     .o_rd_data       ( w_flash_rd_data       ),//[ O] ,             8-bit

     .o_sck           ( o_sck                 ),//[ O] ,             1-bit
     .o_cs            ( o_cs                  ),//[ O] ,             1-bit
     .io_sio          ( io_sio                ) //[IO] ,        SIO_DW-bit
);

endmodule 
