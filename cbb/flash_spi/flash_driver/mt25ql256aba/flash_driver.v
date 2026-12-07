//////////////////////////////////////////////////////////////
//Company:
//Engineer:     ruqi.yan
// 
//Created Time: 2026/09/27 14:06
//File Name:    flash_driver.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition: spi_master_v2 NOT SUPPORT MULTI IO WRITE,but support multi io read
//               MOSI timing:command ,(i_flash_addr) ,(i_dummy_cycle) ,i_wr_data/o_rd_data
//               MISO timing:high-z  ,(high-z)       ,(high-z)        ,o_rd_data
//
//               or use spi_master_v3 and i_multi_io_mode set 1
//               io_sio[0] timing:command ,(i_flash_addr) ,(i_dummy_cycle) ,i_wr_data/o_rd_data
//               io_sio[1] timing:command ,(i_flash_addr) ,...             ,i_wr_data/o_rd_data
//
//               only one data type(i_wr_data,o_rd_data) exists,use i_rd_operation to select wr or rd
//               (i_wr_data,o_rd_data) can wr or rd i_op_num times,but wirte operation i_op_num limit in FLASH_WR_BOUNDARY,read arbitrary

//               write operation do not support i_dummy_cycle>0
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
`define SPI_V3
module flash_driver
#(
  parameter          FLASH_WR_BOUNDARY = 256        , 
  parameter          SCK_FRQ_DIV       = 4          , //support >=2
  parameter          CPOL              = 0          , //clk default level
  parameter          CPHA              = 1          , //data sample edge,0:first edge capture,1:first edge launch
  parameter          SIO_TYPE          = "normal"   , //support "IO","normal"
  parameter          SIO_DW            = 4          , 
  parameter          USR_NUM_DW        = 8          , 
  parameter          CS_INTERVAL       = SCK_FRQ_DIV, //cs posedge and negedge min interval,unit: clk cycle
  parameter          FLASH_ADDR_DW     = 24
)
(
  input                                              clk                  , 
  input                                              rst                  , 

  input                                              i_sof                , 
  input                                              i_rd_operation       , //current is read or write operation.1:read
  input                [7               :0]          i_command            , 
  input                [USR_NUM_DW    -1:0]          i_op_num             , //write or read number
  input                [7               :0]          i_dummy_cycle        , //
  input                                              i_addr_flg           , //indicate current operation exists i_flash_addr
  input                [FLASH_ADDR_DW -1:0]          i_flash_addr         , 
  input                                              i_multi_io_mode      , 
  output reg                                         o_flash_busy    = 'd0, 
  output                                             o_eof                , 
  output reg                                         o_wr_op_error   = 'd0, 

  input                                              i_wr_fifo_rdy        , //indicate outside fifo saved i_op_num number data
  output                                             o_wr_fifo_rd_en      , 
  input                                              i_wr_vld             , //delay o_wr_fifo_rd_en assert in SCK_FRQ_DIV-2 cycle
  input                [7               :0]          i_wr_data            , //from outside fifo
  output                                             o_rd_vld             , 
  output               [7               :0]          o_rd_data            , 

  output                                             o_sck                , 
  output                                             o_cs                 , 
  inout                [SIO_DW        -1:0]          io_sio
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam LP_FLASH_WR_DW =  $clog2(FLASH_WR_BOUNDARY+1);
localparam LP_ADDR_NUM_DW =  $clog2(FLASH_ADDR_DW+1);
localparam LP_ADDR_BYTE_NUM =  FLASH_ADDR_DW/8;
localparam LP_BYTE_CNT_DW =  $clog2(LP_ADDR_BYTE_NUM+1);
//localparam LP_USR_DAT_BYTE_NUM = DATA_DW/8 ;
localparam LP_USR_DAT_BYTE_NUM = 1 ;
localparam LP_USR_DAT_MAX_NUM = 2**USR_NUM_DW-1 ;//relative i_op_num
//not include i_dummy_cycle,i_dummy_cycle should not too large(plus 1 for i_dummy_cycle number)
localparam LP_SPI_TMP = LP_USR_DAT_MAX_NUM*LP_USR_DAT_BYTE_NUM*8 ;
localparam LP_SPI_PARAM_DW = $clog2(8+FLASH_ADDR_DW+LP_USR_DAT_MAX_NUM*LP_USR_DAT_BYTE_NUM*8)+1 ;
localparam LP_BYTE_SIO_NUM =  8/SIO_DW;
localparam LP_SHIFT_NUM =  $clog2(LP_BYTE_SIO_NUM);

localparam          IDLE           = 0; 
localparam          FSM_PARAM_LOAD = 1; 
localparam          FSM_WAIT1      = 2; 
localparam          FSM_WAIT2      = 3; 
localparam          FSM_WAIT3      = 4; 
localparam          FSM_WR_CMD     = 5; 
localparam          FSM_WR_ADDR    = 6; 
localparam          FSM_WR_DATA    = 7; 
localparam          LP_FSM_NUM     = 8; 
localparam          LP_FSM_DW      = $clog2(LP_FSM_NUM); 
//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                           sof_d1            = 'd0 ; 
reg           [LP_FSM_DW       -1:0]          s_fsm_cur         = 'd0 ; 
reg           [LP_FSM_DW       -1:0]          s_fsm_nxt         = 'd0 ; 
reg                                           s_operation_reg   = 'd0 ; 
reg                                           s_addr_flg_reg    = 'd0 ; 
reg                                           s_multi_mode_reg  = 'd0 ; 
reg           [7                 :0]          s_command_reg     = 'd0 ; 
reg           [USR_NUM_DW      -1:0]          s_op_num_reg      = 'd0 ; 
reg           [7                 :0]          s_dummy_cycle_reg = 'd0 ; 
reg           [FLASH_ADDR_DW   -1:0]          s_flash_addr_reg  = 'd0 ; 
//reg           [LP_ADDR_NUM_DW  -1:0]          s_addr_dw         = 'd0 ; 
reg           [LP_ADDR_NUM_DW    :0]          s_sck_num1        = 'd0 ; 
reg           [LP_SPI_PARAM_DW -1:0]          s_spi_sck_num     = 'd0 ; 
reg           [LP_SPI_PARAM_DW -1:0]          s_spi_rd_start    = 'd0 ; 
reg           [LP_FLASH_WR_DW  -1:0]          s_spi_wr_num      = 'd0 ; 
reg           [LP_BYTE_CNT_DW  -1:0]          s_byte_cnt        = 'd0 ; 
reg                                           s_spi_sof         = 'd0 ; 
reg                                           s_spi_wr_rdy_d1   = 'd0 ; 
reg                                           s_spi_wr_vld      = 'd0 ; 
reg           [7                 :0]          s_spi_wr_data     = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                          w_spi_busy    ; 
wire                          w_spi_eof     ; 
wire                          w_spi_wr_rdy  ; 
wire                          sof_pos       ; 
wire                          s_spi_rdy_pos ; 
wire          [7 :0]          s_addr_wr     ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
//[1]
always@(posedge clk)
begin
  sof_d1 <= rst ? 'd0 : i_sof;
end

assign  sof_pos = i_sof & (~sof_d1);

//[LP_FSM_DW]
always@(posedge clk)
begin
  if(rst) begin
    s_fsm_cur <= IDLE;
  end
  else begin
    s_fsm_cur <= s_fsm_nxt;
  end
end

always @(*) 
begin
  case(s_fsm_cur)

    IDLE:
    begin
      if(sof_pos) begin
        s_fsm_nxt = FSM_PARAM_LOAD;
      end
      else begin
        s_fsm_nxt = IDLE;
      end
    end

    FSM_PARAM_LOAD:
    begin
      s_fsm_nxt = FSM_WAIT1;
    end

    FSM_WAIT1:
    begin
      s_fsm_nxt = FSM_WAIT2;
    end

    FSM_WAIT2:
    begin
      if(o_wr_op_error) begin
        s_fsm_nxt = IDLE;
      end
      else if(((!s_operation_reg) && (s_op_num_reg == 'd0)) || s_operation_reg) begin
        s_fsm_nxt = FSM_WAIT3;
      end
      else if(i_wr_fifo_rdy) begin//write and (op_num>0)
        s_fsm_nxt = FSM_WAIT3;
      end
      else begin
        s_fsm_nxt = FSM_WAIT2;
      end
    end

    FSM_WAIT3:
    begin
      s_fsm_nxt = FSM_WR_CMD;
    end

    FSM_WR_CMD:
    begin
      if(s_addr_flg_reg) begin
        s_fsm_nxt = FSM_WR_ADDR;
      end
      else if((!s_operation_reg) && (s_op_num_reg > 'd0)) begin
        s_fsm_nxt = FSM_WR_DATA;
      end
      else begin
        s_fsm_nxt = IDLE;
      end
    end

    FSM_WR_ADDR:
    begin
      if((!s_operation_reg) && (s_op_num_reg > 'd0) && (s_byte_cnt == LP_ADDR_BYTE_NUM)) begin
        s_fsm_nxt = FSM_WR_DATA;
      end
      else if((!s_operation_reg) && (s_op_num_reg == 'd0)) begin
        s_fsm_nxt = IDLE;
      end
      else if(s_byte_cnt == LP_ADDR_BYTE_NUM) begin
        s_fsm_nxt = IDLE;
      end
      else begin
        s_fsm_nxt = FSM_WR_ADDR;
      end
    end

    FSM_WR_DATA:
    begin
      if(w_spi_eof) begin
        s_fsm_nxt = IDLE;
      end
      else begin
        s_fsm_nxt = FSM_WR_DATA;
      end
    end

    default :
    begin
      s_fsm_nxt = IDLE;
    end
  endcase
end

//[1]
always@(posedge clk)
begin
  if(rst) begin
    o_wr_op_error <= 'd0;
  end
  else if(sof_pos) begin
    if((!i_rd_operation) && ((i_op_num > FLASH_WR_BOUNDARY) || (i_dummy_cycle > 'd0))) begin
      o_wr_op_error <= 'd1;
    end
    else begin
      o_wr_op_error <= 'd0;
    end
  end
  else begin
    o_wr_op_error <= o_wr_op_error;
  end
end

always@(posedge clk)
begin
  s_operation_reg   <= sof_pos ? i_rd_operation : s_operation_reg;
  s_addr_flg_reg    <= sof_pos ? i_addr_flg : s_addr_flg_reg;
  s_multi_mode_reg  <= sof_pos ? i_multi_io_mode : s_multi_mode_reg;
end

//[8]
always@(posedge clk)
begin
  s_command_reg <= sof_pos ? i_command : s_command_reg;
end

//[USR_NUM_DW]
always@(posedge clk)
begin
  s_op_num_reg <= sof_pos ? i_op_num : s_op_num_reg;
end

//[8]
always@(posedge clk)
begin
  s_dummy_cycle_reg <= sof_pos ? i_dummy_cycle : s_dummy_cycle_reg;
end

//[FLASH_ADDR_DW]
always@(posedge clk)
begin
  if(sof_pos) begin
    s_flash_addr_reg <= i_flash_addr;
  end
  else if((s_fsm_cur == FSM_WR_ADDR) && s_spi_rdy_pos) begin
    s_flash_addr_reg <= {s_flash_addr_reg[FLASH_ADDR_DW-9:0] ,8'd0};
  end
  else begin
    s_flash_addr_reg <= s_flash_addr_reg;
  end
end

////[LP_ADDR_NUM_DW]
//always@(posedge clk)
//begin
//  s_addr_dw <= s_addr_flg_reg ? FLASH_ADDR_DW : 'd0;
//end

//[LP_ADDR_NUM_DW+1]
always@(posedge clk)
begin
//  s_sck_num1 <= s_addr_dw + 'd8;
`ifdef SPI_V3
  case({s_multi_mode_reg, s_addr_flg_reg})
    2'b00:
    begin
      s_sck_num1 <= 'd8;
    end
    2'b01:
    begin
      s_sck_num1 <= (FLASH_ADDR_DW + 8);
    end
    2'b10:
    begin
      s_sck_num1 <= LP_BYTE_SIO_NUM;
    end
    2'b11:
    begin
      s_sck_num1 <= (FLASH_ADDR_DW/SIO_DW + LP_BYTE_SIO_NUM);
    end
    default : 
    begin
      s_sck_num1 <= 'd8;
    end
  endcase
`else
  s_sck_num1 <= s_addr_flg_reg ? (FLASH_ADDR_DW + 8) : 'd8;
`endif
end

//[LP_SPI_PARAM_DW]
always@(posedge clk)
begin
`ifdef SPI_V3
  if(s_multi_mode_reg) begin
`else
  if(s_operation_reg && s_multi_mode_reg) begin//read && multi io
`endif
    s_spi_sck_num <= s_sck_num1 + s_dummy_cycle_reg + {s_op_num_reg, {LP_SHIFT_NUM{1'b0}}};
  end
  else begin
    s_spi_sck_num <= s_sck_num1 + s_dummy_cycle_reg + {s_op_num_reg, 3'd0};
  end
end

always@(posedge clk)
begin
  if(!s_operation_reg) begin
    s_spi_rd_start <= s_spi_sck_num + 'd1;
  end
  else begin
    s_spi_rd_start <= s_sck_num1 + s_dummy_cycle_reg + 'd1;
  end
end

//[LP_FLASH_WR_DW]
always@(posedge clk)
begin
  case({s_addr_flg_reg, s_operation_reg})
    2'b00:
    begin
      s_spi_wr_num <= s_op_num_reg + 'd1;
    end
    2'b01:
    begin
      s_spi_wr_num <= 'd1;
    end
    2'b10:
    begin
      s_spi_wr_num <= (s_op_num_reg + 'd1 + LP_ADDR_BYTE_NUM);
    end
    2'b11:
    begin
      s_spi_wr_num <= (LP_ADDR_BYTE_NUM+1);
    end
    default : 
    begin
      s_spi_wr_num <= 'd0;
    end
  endcase
end

//[LP_BYTE_CNT_DW]
always@(posedge clk)
begin
  if(rst || (s_byte_cnt == LP_ADDR_BYTE_NUM)) begin
    s_byte_cnt <= 'd0;
  end
  else if((s_fsm_cur == FSM_WR_ADDR) && s_spi_wr_vld) begin
    s_byte_cnt <= s_byte_cnt + 'd1;
  end
  else begin
    s_byte_cnt <= s_byte_cnt;
  end
end

//[1]
always@(posedge clk)
begin
  s_spi_sof <= rst ? 'd0 : (s_fsm_cur == FSM_WAIT3);
  s_spi_wr_rdy_d1 <= w_spi_wr_rdy;
end

assign  s_spi_rdy_pos = w_spi_wr_rdy & (~s_spi_wr_rdy_d1);

//delay s_spi_rdy_pos at least 2 cycle
always@(posedge clk)
begin
  case(s_fsm_cur)
    FSM_WAIT3:
    begin
      s_spi_wr_vld <= 'd1;
    end

    FSM_WR_ADDR:
    begin
      s_spi_wr_vld <= s_spi_rdy_pos;
    end

    FSM_WR_DATA:
    begin
      s_spi_wr_vld <= i_wr_vld;
    end

    default : 
    begin
      s_spi_wr_vld <= 'd0;
    end
  endcase
end

//[8]
assign  s_addr_wr = s_flash_addr_reg[FLASH_ADDR_DW-1 -: 8];

always@(posedge clk)
begin
  case(s_fsm_cur)
    FSM_WAIT3:
    begin
      s_spi_wr_data <= s_command_reg;
    end

    FSM_WR_ADDR:
    begin
      s_spi_wr_data <= s_addr_wr;
    end

    FSM_WR_DATA:
    begin
      s_spi_wr_data <= i_wr_data;
    end

    default : 
    begin
      s_spi_wr_data <= s_spi_wr_data;
    end
  endcase
end

assign  o_wr_fifo_rd_en = (s_fsm_cur == FSM_WR_DATA) && s_spi_rdy_pos;
assign  o_eof = w_spi_eof;

always@(posedge clk)
begin
  o_flash_busy <= w_spi_eof ? 'd0 : sof_pos ? 'd1 : o_flash_busy;
end

`ifdef SPI_V3
spi_master_v3
`else
spi_master_v2
`endif
#(
     .FRQ_DIV     ( SCK_FRQ_DIV     ),//support >=2
     .CPOL        ( CPOL            ),//clk default level
     .CPHA        ( CPHA            ),//data sample edge,0:first edge capture,1:first edge launch
     .SIO_TYPE    ( SIO_TYPE        ),//support "IO","normal"
     .SIO_DW      ( SIO_DW          ),
     .WR_DATA_DW  ( 8               ),
     .RD_DATA_DW  ( 8               ),
     .USR_NUM_DW  ( LP_SPI_PARAM_DW ),
     .CS_INTERVAL ( CS_INTERVAL     ),//cs posedge and negedge min interval,unit: clk cycle
     .MSB         ( 1               ) 
)
u_spi
(
     .clk             ( clk              ),//[ I] ,          1-bit
     .rst             ( rst              ),//[ I] ,          1-bit

     .i_sof           ( s_spi_sof        ),//[ I] ,          1-bit
     .i_wr_num        ({'d0,s_spi_wr_num}),//[ I] , USR_NUM_DW-bit
     .i_multi_io_mode ( s_multi_mode_reg ),//[ I] , 1-bit
     .i_rd_start_bit  ( s_spi_rd_start   ),//[ I] , USR_NUM_DW-bit: 
     .i_sck_num       ( s_spi_sck_num    ),//[ I] , USR_NUM_DW-bit
     .o_spi_busy      ( w_spi_busy       ),//[ O] ,          1-bit
     .o_eof           ( w_spi_eof        ),//[ O] ,          1-bit
     .i_wr_vld        ( s_spi_wr_vld     ),//[ I] ,          1-bit
     .i_wr_data       ( s_spi_wr_data    ),//[ I] , WR_DATA_DW-bit
     .o_wr_rdy        ( w_spi_wr_rdy     ),//[ O] ,          1-bit
     .o_rd_vld        ( o_rd_vld         ),//[ O] ,          1-bit
     .o_rd_data       ( o_rd_data        ),//[ O] , RD_DATA_DW-bit

     .o_sck           ( o_sck            ),//[ O] ,          1-bit
     .o_cs            ( o_cs             ),//[ O] ,          1-bit
     .io_sio          ( io_sio           ) //[IO] , SIO_DW-bit
);

endmodule
