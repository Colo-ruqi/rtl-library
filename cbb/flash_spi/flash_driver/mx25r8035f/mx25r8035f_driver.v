//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/11/12 16:40
//File Name:    mx25r8035f_driver.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:use step:1.set i_usr_charge_req=1 2.check o_usr_grant=1 3.set i_sof=1 4.wait o_eof assert or o_work_busy=0
//              when USR_NUM=1,step:1.set i_sof=1 2.wait o_eof assert or o_work_busy=0
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
`define SIM_EN
module mx25r8035f_driver
#(
  parameter          USR_NUM           = 2                  , 
  parameter          CLK_PRD           = 10                 , //unit:ns 
  parameter          FLASH_WR_BOUNDARY = 256                , 
  parameter          PLATFORM          = "amd"              , //support "amd" or "gowin"
  parameter          SIO_DW            = 4                  , 
  parameter          WR_DEPTH          = 2*FLASH_WR_BOUNDARY, //Recommended greater than 2*FLASH_WR_BOUNDARY
  parameter          WR_PROG_FULL      = WR_DEPTH*3/4       , 
  parameter          WR_DATA_DW        = 8                  , 
//  parameter          RD_DATA_DW        = 8                  , 
  parameter          FLASH_ADDR_DW     = 24                 , 
  parameter          FLASH_PARAM_DW    = 8                   
)
(
  input                                                      clk                        , 
  input                                                      rst                        , 

  input                [USR_NUM               -1:0]          i_usr_charge_req           , //[0]have highest prior
  output               [USR_NUM               -1:0]          o_usr_grant                , 
//  input             [USR_NUM  -1:0]                  i_usr_charge_rels  , //no use

  input                [USR_NUM               -1:0]          i_sof                      , 
  input                [USR_NUM               -1:0]          i_operation                , //1:read
  input                [FLASH_ADDR_DW*USR_NUM -1:0]          i_op_total_byte_num        , //read or write byte num
  //0:normal read; 1:fast read; 2:dual read
  input                [3*USR_NUM             -1:0]          i_read_mode                , 
  input                [FLASH_ADDR_DW*USR_NUM -1:0]          i_start_addr               , 
  input                [USR_NUM               -1:0]          i_wr_fifo_data_vld         , 
  input                [WR_DATA_DW*USR_NUM    -1:0]          i_wr_fifo_data             , 
  output reg           [USR_NUM               -1:0]          o_rd_data_vld         = 'd0, 
  output reg           [8*USR_NUM             -1:0]          o_rd_data             = 'd0, 

  output                                                     o_wr_prog_fifo_full        , 
  output reg                                                 o_work_busy           = 'd0, 
  output reg                                                 o_eof                 = 'd0, 
//  output reg                                          o_program_busy        = 'd0, 
  output reg                                                 o_erase_busy          = 'd0, 

  output reg                                                 o_flash_sof           = 'd0, 
  output reg                                                 o_flash_rd_operation  = 'd0, //current is read or write operation.1:read
  output reg           [7                       :0]          o_flash_command       = 'd0, 
  output reg           [FLASH_PARAM_DW        -1:0]          o_flash_op_num        = 'd0, //write or read number
  output reg           [FLASH_PARAM_DW        -1:0]          o_flash_dummy_cycle   = 'd0, 
  output reg                                                 o_flash_addr_flg      = 'd0, //indicate current operation exists i_flash_addr
  output reg           [FLASH_ADDR_DW         -1:0]          o_flash_addr          = 'd0, 
  output reg                                                 o_flash_multi_io_mode = 'd0, 

  input                                                      i_flash_eof                , 
  output reg                                                 o_flash_wr_fifo_rdy   = 'd0, //indicate outside fifo saved i_op_num number data
  input                                                      i_flash_wr_fifo_rd_en      , 
  output                                                     o_flash_wr_vld             , //delay o_wr_fifo_rd_en assert in SCK_FRQ_DIV-2 cycle
  output               [7                       :0]          o_flash_wr_data            , //from outside fifo
  input                                                      i_flash_rd_vld             , 
  input                [7                       :0]          i_flash_rd_data             
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
//localparam LP_CHECK_SUCCESS_EN = 1 ;
localparam LP_WREN_COMMAND = 8'h06 ;
localparam LP_RDSR_COMMAND = 8'h05 ;
//localparam LP_RDSCUR_COMMAND = 8'h2b ;
localparam LP_PP_COMMAND = 8'h02 ;
localparam LP_ERA4K_COMMAND = 8'h20 ;
localparam LP_ERA32K_COMMAND = 8'h52 ;
localparam LP_ERA64K_COMMAND = 8'hbe ;

localparam LP_READ_COMMAND = 8'h03 ;
localparam LP_FAST_READ_COMMAND = 8'h0B ;
localparam LP_DUAL_READ_COMMAND = 8'h3B ;
//localparam LP_QUAD_READ_COMMAND = 8'h6B ;
//localparam LP_MULT_READ_COMMAND = (SIO_DW == 4) ? LP_QUAD_READ_COMMAND : LP_DUAL_READ_COMMAND;
localparam LP_4K = 4096 ;
localparam LP_32K = LP_4K*8 ;
localparam LP_64K = LP_32K*2 ;
//localparam LP_USR_DAT_BYTE_NUM = WR_DATA_DW/8 ;
`ifdef SIM_EN
localparam  LP_WAIT_STEP        =  100*CLK_PRD; //unit:cycle
localparam  LP_PP_WAIT_TIME     =  900*CLK_PRD; //unit:cycle
localparam  LP_ERA4K_WAIT_TIME  = 1400*CLK_PRD; //unit:cycle
localparam  LP_ERA32K_WAIT_TIME = 1900*CLK_PRD; //unit:cycle
localparam  LP_ERA64K_WAIT_TIME = 2400*CLK_PRD; //unit:cycle
`else
localparam  LP_WAIT_STEP        = 2000     ; //unit:ns
//localparam  LP_WRSR_WAIT_TIME   = 10500000 ; //unit:ns
localparam  LP_PP_WAIT_TIME     = 3250000  ; //unit:ns
localparam  LP_ERA4K_WAIT_TIME  = 58500000 ; //unit:ns
localparam  LP_ERA32K_WAIT_TIME = 400500000; //unit:ns
localparam  LP_ERA64K_WAIT_TIME = 800500000; //unit:ns
`endif

//localparam LP_SPI_CS_LEAST_HIGH_TIME = 40 ;//unit:ns
localparam LP_SPI_CS_LEAST_HIGH_TIME = 10 ;//unit:cycle

localparam LP_WAIT_DW = $clog2(LP_ERA64K_WAIT_TIME+1) ;//unit:ns

localparam LP_USR_NUM_DW = $clog2(USR_NUM);
localparam      LP_FIFO_TYPE  = "sync"  ; //support "async" or "sync"
localparam      LP_MEMORY_TYPE  = "auto" ; //support "auto" or "block" or "distributed"
localparam      LP_READ_DLY     = 1      ; //0-10
localparam      LP_DAT_FIFO_READ_DEPTH = WR_DEPTH*WR_DATA_DW/8 ;
localparam      LP_FIFO_RD_COUNT      = $clog2(LP_DAT_FIFO_READ_DEPTH)+1 ;

localparam          IDLE                            = 0                 ; 
localparam          FSM_WAIT_USR_START              = 1                 ; 
localparam          FSM_SET_WREN                    = 2                 ; 
localparam          FSM_WREN_WAIT_SPI_DOWN          = 3                 ; 
localparam          FSM_WREN_STEP_WAIT              = 4                 ; 
localparam          FSM_CHECK_WREN_DOWN             = 5                 ; 
localparam          FSM_WREN_CHECK_WAIT_SPI_DOWN    = 6                 ; 
localparam          FSM_FLASH_COOL_WAIT1            = 7                 ; 
localparam          FSM_CHECK_WREN_SUCCESS          = 8                 ; 
localparam          FSM_SET_ERASE                   = 9                 ; 
localparam          FSM_ERASE_WAIT_SPI_DOWN         = 10                ; 
localparam          FSM_ERASE_WAIT_END              = 11                ; 
localparam          FSM_CHECK_ERASE_DOWN            = 12                ; 
localparam          FSM_ERASE_CHECK_WAIT_SPI_DOWN   = 13                ; 
localparam          FSM_FLASH_COOL_WAIT2            = 14                ; 
localparam          FSM_CHECK_ERASE_FLASH_DONE      = 15                ; 
localparam          FSM_ERASE_STEP_WAIT             = 16                ; 
localparam          FSM_CHECK_ERASE_FINISH          = 17                ; 
localparam          FSM_START_PROGRAM               = 18                ; 
localparam          FSM_WAIT_WR_DATA_RDY            = 19                ; 
localparam          FSM_SET_PRGRAM                  = 20                ; 
localparam          FSM_PROGRAM_WAIT_SPI_DOWN       = 21                ; 
localparam          FSM_PROGRAM_WAIT_END            = 22                ; 
localparam          FSM_CHECK_PROGRAM_DOWN          = 23                ; 
localparam          FSM_PROGRAM_CHECK_WAIT_SPI_DOWN = 24                ; 
localparam          FSM_FLASH_COOL_WAIT3            = 25                ; 
localparam          FSM_CHECK_PROGRAM_FLASH_DONE    = 26                ; 
localparam          FSM_PROGRAM_STEP_WAIT           = 27                ; 
localparam          FSM_CHECK_PRGRAM_FINISH         = 28                ; 
localparam          FSM_SET_READ                    = 29                ; 
localparam          FSM_READ_WAIT_SPI_DOWN          = 30                ; 
localparam          FSM_FLASH_COOL_WAIT4            = 31                ; 
localparam          FSM_SET_USR_RELEASE             = 32                ; 
localparam          LP_FSM_NUM                      = 33                ; 
localparam          LP_FSM_DW                       = $clog2(LP_FSM_NUM); 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [LP_USR_NUM_DW -1:0]          s_grant_num             = 'd0 ; 
reg                                         s_sof_mux               = 'd0 ; 
reg                                         s_operation_mux         = 'd0 ; 
reg                                         s_wr_data_vld_mux       = 'd0 ; 
reg           [2               :0]          s_read_mode_mux         = 'd0 ; 
reg           [2               :0]          s_read_mode_reg         = 'd0 ; 
reg           [FLASH_ADDR_DW -1:0]          s_start_addr_mux        = 'd0 ; 
reg           [FLASH_ADDR_DW -1:0]          s_op_total_byte_num_mux = 'd0 ; 
reg           [FLASH_ADDR_DW -1:0]          s_start_addr_reg        = 'd0 ; 
reg           [FLASH_ADDR_DW -1:0]          s_op_total_byte_num_reg = 'd0 ; 
reg           [WR_DATA_DW    -1:0]          s_wr_data_mux           = 'd0 ; 
reg                                         sof_d1                  = 'd0 ; 
reg                                         s_operation_reg         = 'd0 ; 
reg           [LP_FSM_DW     -1:0]          s_fsm_cur               = 'd0 ; 
reg           [LP_FSM_DW     -1:0]          s_fsm_nxt               = 'd0 ; 
reg           [FLASH_ADDR_DW -1:0]          s_erase_addr            = 'd0 ; 
reg           [FLASH_ADDR_DW -1:0]          s_prog_addr             = 'd0 ; 
reg           [FLASH_ADDR_DW   :0]          s_erase_byte_num        = 'd0 ; 
reg           [FLASH_ADDR_DW   :0]          s_prog_byte_num         = 'd0 ; 
reg                                         s_erase_finish          = 'd0 ; 
reg           [7               :0]          s_flash_status          = 'd0 ; 
reg                                         s_program_flg           = 'd0 ; 
reg                                         s_prog_finish           = 'd0 ; 
reg           [LP_WAIT_DW    -1:0]          s_wait_cnt              = 'd0 ; 
reg           [USR_NUM       -1:0]          s_usr_grant             = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//

//************************************ inst port ************************************//
wire          [LP_FIFO_RD_COUNT -1:0]          w_rd_data_count                        ; 
wire                                           w_overflow                             ; 
wire                                           w_underflow                            ; 

//************************************ inst port ************************************//
wire          [2                  :0]          s_read_mode              [0:USR_NUM-1] ; 
wire          [FLASH_ADDR_DW    -1:0]          s_start_addr             [0:USR_NUM-1] ; 
wire          [FLASH_ADDR_DW    -1:0]          s_op_total_byte_num      [0:USR_NUM-1] ; 
wire          [WR_DATA_DW       -1:0]          s_wr_fifo_data           [0:USR_NUM-1] ; 
wire                                           sof_pos                                ; 
wire                                           s_flash_wel                            ; 
wire                                           s_flash_wip                            ; 
wire                                           s_flash_operate_success                ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
genvar i;
integer j;

generate
  if(USR_NUM>1) begin

    //[LP_USR_NUM_DW]
    always@(*)
    begin
      s_grant_num = 'd0;
      for(j=0;j<USR_NUM;j=j+1) begin
        if(o_usr_grant[j]) begin
          s_grant_num = j;
        end
      end
    end

  end
  else begin

    always@(*)
    begin
      s_grant_num = 'd0;
    end

  end
endgenerate

generate
  for(i=0;i<USR_NUM;i=i+1) begin
    //[3,0,USR_NUM]
    assign  s_read_mode[i] = i_read_mode[i*3 +: 3];

    //[FLASH_ADDR_DW,0,USR_NUM]
    assign  s_start_addr[i] = i_start_addr[i*FLASH_ADDR_DW +: FLASH_ADDR_DW];
    assign  s_op_total_byte_num[i] = i_op_total_byte_num[i*FLASH_ADDR_DW +: FLASH_ADDR_DW];

    //[WR_DATA_DW,0,USR_NUM]
    assign  s_wr_fifo_data[i] = i_wr_fifo_data[i*WR_DATA_DW +: WR_DATA_DW];
  end
endgenerate

//[1]
always@(posedge clk)
begin
  s_sof_mux <= i_sof[s_grant_num];
  s_operation_mux <= i_operation[s_grant_num];
  s_wr_data_vld_mux <= i_wr_fifo_data_vld[s_grant_num];
end

//[3]
always@(posedge clk)
begin
  s_read_mode_mux <= s_read_mode[s_grant_num];
end

always@(posedge clk)
begin
  s_read_mode_reg <= sof_pos ? s_read_mode_mux : s_read_mode_reg;
end

//[FLASH_ADDR_DW]
always@(posedge clk)
begin
  s_start_addr_mux <= s_start_addr[s_grant_num];
  s_op_total_byte_num_mux <= s_op_total_byte_num[s_grant_num];
end

always@(posedge clk)
begin
  s_start_addr_reg <= sof_pos ? s_start_addr_mux : s_start_addr_reg;
  s_op_total_byte_num_reg <= sof_pos ? s_op_total_byte_num_mux : s_op_total_byte_num_reg;
end

//[WR_DATA_DW]
always@(posedge clk)
begin
  s_wr_data_mux <= s_wr_fifo_data[s_grant_num];
end

//[1]
always@(posedge clk)
begin
  sof_d1 <= rst ? 'd0 : s_sof_mux;
end

assign  sof_pos = s_sof_mux & (~sof_d1);

//always@(posedge clk)
//begin
//  sof_pos_d1 <= sof_pos;
//end

always@(posedge clk)
begin
  s_operation_reg <= sof_pos ? s_operation_mux : s_operation_reg;
end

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
      if(USR_NUM<=1) begin
        s_fsm_nxt = FSM_WAIT_USR_START;
      end
      else if(i_usr_charge_req != 'd0) begin
        s_fsm_nxt = FSM_WAIT_USR_START;
      end
      else begin
        s_fsm_nxt = IDLE;
      end
    end

    FSM_WAIT_USR_START:
    begin
      if(sof_pos && s_operation_mux) begin
        s_fsm_nxt = FSM_SET_READ;
      end
      else if(sof_pos) begin
        s_fsm_nxt = FSM_SET_WREN;
      end
      else begin
        s_fsm_nxt = FSM_WAIT_USR_START;
      end
    end

    FSM_SET_WREN:
    begin
      s_fsm_nxt = FSM_WREN_WAIT_SPI_DOWN;
    end

    FSM_WREN_WAIT_SPI_DOWN:
    begin
      if(i_flash_eof) begin
//        s_fsm_nxt = FSM_WREN_STEP_WAIT;
        s_fsm_nxt = FSM_CHECK_WREN_DOWN;
      end
      else begin
        s_fsm_nxt = FSM_WREN_WAIT_SPI_DOWN;
      end
    end

//    FSM_WREN_STEP_WAIT:
//    begin
//      if(s_wait_cnt == LP_WAIT_STEP/CLK_PRD) begin
//        s_fsm_nxt = FSM_CHECK_WREN_DOWN;
//      end
//      else begin
//        s_fsm_nxt = FSM_WREN_STEP_WAIT;
//      end
//    end

    FSM_CHECK_WREN_DOWN:
    begin
      s_fsm_nxt = FSM_WREN_CHECK_WAIT_SPI_DOWN;
    end

    FSM_WREN_CHECK_WAIT_SPI_DOWN:
    begin
      if(i_flash_eof) begin
        s_fsm_nxt = FSM_FLASH_COOL_WAIT1;
      end
      else begin
        s_fsm_nxt = FSM_WREN_CHECK_WAIT_SPI_DOWN;
      end
    end

    FSM_FLASH_COOL_WAIT1:
    begin
      if(s_wait_cnt == LP_SPI_CS_LEAST_HIGH_TIME) begin
        s_fsm_nxt = FSM_CHECK_WREN_SUCCESS;
      end
      else begin
        s_fsm_nxt = FSM_FLASH_COOL_WAIT1;
      end
    end

    FSM_CHECK_WREN_SUCCESS:
    begin
      if(s_program_flg && s_flash_wel) begin
        s_fsm_nxt = FSM_WAIT_WR_DATA_RDY;
      end
      else if(s_flash_wel) begin
        s_fsm_nxt = FSM_SET_ERASE;
      end
      else begin
        s_fsm_nxt = FSM_SET_WREN;
      end
    end

    FSM_SET_ERASE:
    begin
      s_fsm_nxt = FSM_ERASE_WAIT_SPI_DOWN;
    end

    FSM_ERASE_WAIT_SPI_DOWN:
    begin
      if(i_flash_eof) begin
        s_fsm_nxt = FSM_ERASE_WAIT_END;
      end
      else begin
        s_fsm_nxt = FSM_ERASE_WAIT_SPI_DOWN;
      end
    end

    FSM_ERASE_WAIT_END:
    begin
      if((o_flash_command == LP_ERA4K_COMMAND) && (s_wait_cnt == LP_ERA4K_WAIT_TIME/CLK_PRD)) begin
        s_fsm_nxt = FSM_CHECK_ERASE_DOWN;
      end
      else if((o_flash_command == LP_ERA32K_COMMAND) && (s_wait_cnt == LP_ERA32K_WAIT_TIME/CLK_PRD)) begin
        s_fsm_nxt = FSM_CHECK_ERASE_DOWN;
      end
      else if((o_flash_command == LP_ERA64K_COMMAND) && (s_wait_cnt == LP_ERA64K_WAIT_TIME/CLK_PRD)) begin
        s_fsm_nxt = FSM_CHECK_ERASE_DOWN;
      end
      else begin
        s_fsm_nxt = FSM_ERASE_WAIT_END;//error
      end
    end

    FSM_CHECK_ERASE_DOWN:
    begin
      s_fsm_nxt = FSM_ERASE_CHECK_WAIT_SPI_DOWN;
    end

    FSM_ERASE_CHECK_WAIT_SPI_DOWN:
    begin
      if(i_flash_eof) begin
        s_fsm_nxt = FSM_FLASH_COOL_WAIT2;
      end
      else begin
        s_fsm_nxt = FSM_ERASE_CHECK_WAIT_SPI_DOWN;
      end
    end

    FSM_FLASH_COOL_WAIT2:
    begin
      if(s_wait_cnt == LP_SPI_CS_LEAST_HIGH_TIME) begin
        s_fsm_nxt = FSM_CHECK_ERASE_FLASH_DONE;
      end
      else begin
        s_fsm_nxt = FSM_FLASH_COOL_WAIT2;
      end
    end

    FSM_CHECK_ERASE_FLASH_DONE:
    begin
      if(s_flash_operate_success) begin
        s_fsm_nxt = FSM_CHECK_ERASE_FINISH;
      end
      else begin
        s_fsm_nxt = FSM_ERASE_STEP_WAIT;
      end
    end

    FSM_ERASE_STEP_WAIT:
    begin
      if(s_wait_cnt == LP_WAIT_STEP/CLK_PRD) begin
        s_fsm_nxt = FSM_CHECK_ERASE_DOWN;
      end
      else begin
        s_fsm_nxt = FSM_ERASE_STEP_WAIT;
      end
    end

    FSM_CHECK_ERASE_FINISH:
    begin
      if(s_erase_finish) begin
        s_fsm_nxt = FSM_START_PROGRAM;
      end
      else begin
        s_fsm_nxt = FSM_SET_WREN;
      end
    end

//===================PROGRAM PROCESS===========================//

    FSM_START_PROGRAM :
    begin
      s_fsm_nxt = FSM_SET_WREN;
    end

    FSM_WAIT_WR_DATA_RDY:
    begin
      if(o_flash_wr_fifo_rdy) begin
        s_fsm_nxt = FSM_SET_PRGRAM;
      end
      else begin
        s_fsm_nxt = FSM_WAIT_WR_DATA_RDY;
      end
    end

    FSM_SET_PRGRAM:
    begin
      s_fsm_nxt = FSM_PROGRAM_WAIT_SPI_DOWN;
    end

    FSM_PROGRAM_WAIT_SPI_DOWN:
    begin
      if(i_flash_eof) begin
        s_fsm_nxt = FSM_PROGRAM_WAIT_END;
      end
      else begin
        s_fsm_nxt = FSM_PROGRAM_WAIT_SPI_DOWN;
      end
    end

    FSM_PROGRAM_WAIT_END:
    begin
      if(s_wait_cnt == LP_PP_WAIT_TIME/CLK_PRD) begin
        s_fsm_nxt = FSM_CHECK_PROGRAM_DOWN;
      end
      else begin
        s_fsm_nxt = FSM_PROGRAM_WAIT_END;
      end
    end

    FSM_CHECK_PROGRAM_DOWN:
    begin
      s_fsm_nxt = FSM_PROGRAM_CHECK_WAIT_SPI_DOWN;
    end

    FSM_PROGRAM_CHECK_WAIT_SPI_DOWN:
    begin
      if(i_flash_eof) begin
        s_fsm_nxt = FSM_FLASH_COOL_WAIT3;
      end
      else begin
        s_fsm_nxt = FSM_PROGRAM_CHECK_WAIT_SPI_DOWN;
      end
    end

    FSM_FLASH_COOL_WAIT3:
    begin
      if(s_wait_cnt == LP_SPI_CS_LEAST_HIGH_TIME) begin
        s_fsm_nxt = FSM_CHECK_PROGRAM_FLASH_DONE;
      end
      else begin
        s_fsm_nxt = FSM_FLASH_COOL_WAIT3;
      end
    end

    FSM_CHECK_PROGRAM_FLASH_DONE:
    begin
      if(s_flash_operate_success) begin
        s_fsm_nxt = FSM_CHECK_PRGRAM_FINISH;
      end
      else begin
        s_fsm_nxt = FSM_PROGRAM_STEP_WAIT;
      end
    end

    FSM_PROGRAM_STEP_WAIT:
    begin
      if(s_wait_cnt == LP_WAIT_STEP/CLK_PRD) begin
        s_fsm_nxt = FSM_CHECK_PROGRAM_DOWN;
      end
      else begin
        s_fsm_nxt = FSM_PROGRAM_STEP_WAIT;
      end
    end

    FSM_CHECK_PRGRAM_FINISH:
    begin
      if(s_prog_finish) begin
        s_fsm_nxt = FSM_SET_USR_RELEASE;
      end
      else begin
        s_fsm_nxt = FSM_SET_WREN;
      end
    end

//===================READ PROCESS===========================//

    FSM_SET_READ:
    begin
      s_fsm_nxt = FSM_READ_WAIT_SPI_DOWN;
    end

    FSM_READ_WAIT_SPI_DOWN:
    begin
      if(i_flash_eof) begin
        s_fsm_nxt = FSM_FLASH_COOL_WAIT4;
      end
      else begin
        s_fsm_nxt = FSM_READ_WAIT_SPI_DOWN;
      end
    end

    FSM_FLASH_COOL_WAIT4:
    begin
      if(s_wait_cnt == LP_SPI_CS_LEAST_HIGH_TIME) begin
        s_fsm_nxt = FSM_SET_USR_RELEASE;
      end
      else begin
        s_fsm_nxt = FSM_FLASH_COOL_WAIT4;
      end
    end

//===================END===========================//

    FSM_SET_USR_RELEASE:
    begin
      s_fsm_nxt = IDLE;
    end

    default :
    begin
      s_fsm_nxt = IDLE;
    end
  endcase
end

//[FLASH_ADDR_DW]
always@(posedge clk)
begin
  if(sof_pos) begin
    s_erase_addr <= s_start_addr_mux;
  end
  else if(s_fsm_cur == FSM_SET_ERASE) begin
    if(s_erase_byte_num >= LP_64K) begin
      s_erase_addr <= s_erase_addr + LP_64K;
    end
    else if(s_erase_byte_num >= LP_32K) begin
      s_erase_addr <= s_erase_addr + LP_32K;
    end
    else begin
      s_erase_addr <= s_erase_addr + LP_4K;
    end
  end
  else begin
    s_erase_addr <= s_erase_addr;
  end
end

always@(posedge clk)
begin
  if(sof_pos) begin
    s_prog_addr <= s_start_addr_mux;
  end
  else if(s_fsm_cur == FSM_SET_PRGRAM) begin
    s_prog_addr <= s_prog_addr + FLASH_WR_BOUNDARY;
  end
  else begin
    s_prog_addr <= s_prog_addr;
  end
end

//[FLASH_ADDR_DW+1]
always@(posedge clk)
begin
  if(sof_pos) begin
    s_erase_byte_num <= s_op_total_byte_num_mux;
//    s_erase_byte_num <= 'd99328;
  end
  else if(s_fsm_cur == FSM_SET_ERASE) begin
    if(s_erase_byte_num >= LP_64K) begin
      s_erase_byte_num <= s_erase_byte_num - LP_64K;
    end
    else if(s_erase_byte_num >= LP_32K) begin
      s_erase_byte_num <= s_erase_byte_num - LP_32K;
    end
    else begin
      s_erase_byte_num <= s_erase_byte_num - LP_4K;
    end
  end
  else begin
    s_erase_byte_num <= s_erase_byte_num;
  end
end

always@(posedge clk)
begin
  if(sof_pos) begin
    s_prog_byte_num <= s_op_total_byte_num_mux;
  end
  else if((s_fsm_cur == FSM_PROGRAM_WAIT_SPI_DOWN) && i_flash_eof) begin
    s_prog_byte_num <= s_prog_byte_num - FLASH_WR_BOUNDARY;
  end
  else begin
    s_prog_byte_num <= s_prog_byte_num;
  end
end

//[1]
always@(posedge clk)
begin
  s_erase_finish <= s_erase_byte_num[FLASH_ADDR_DW] || (s_erase_byte_num == 'd0);
end

//[8]
always@(posedge clk)
begin
  if(i_flash_rd_vld) begin
    case(s_fsm_cur)
      FSM_WREN_CHECK_WAIT_SPI_DOWN,FSM_ERASE_CHECK_WAIT_SPI_DOWN,FSM_PROGRAM_CHECK_WAIT_SPI_DOWN:
      begin
        s_flash_status <= i_flash_rd_data;
      end

      default : 
      begin
        s_flash_status <= s_flash_status;
      end
    endcase
  end
  else begin
    s_flash_status <= s_flash_status;
  end
end

//[1]
assign  s_flash_wel = s_flash_status[1];
assign  s_flash_wip = s_flash_status[0];
assign  s_flash_operate_success = (~s_flash_wel) & (~s_flash_wip);

always@(posedge clk)
begin
  s_program_flg <= (rst || (s_fsm_cur == FSM_SET_USR_RELEASE)) ? 'd0 : (s_fsm_cur == FSM_START_PROGRAM) ? 'd1 : s_program_flg;
end

always@(posedge clk)
begin
  s_prog_finish <= s_prog_byte_num[FLASH_ADDR_DW] || (s_prog_byte_num == 'd0);
end

always@(posedge clk)
begin
  o_flash_wr_fifo_rdy <= (w_rd_data_count >= FLASH_WR_BOUNDARY) || 
                         ((w_rd_data_count >= s_prog_byte_num[LP_FIFO_RD_COUNT-1:0]) && (s_prog_byte_num[FLASH_ADDR_DW-1:LP_FIFO_RD_COUNT] == 'd0));
end

//[LP_WAIT_DW]
always@(posedge clk)
begin
  case(s_fsm_cur)
    FSM_WREN_STEP_WAIT,FSM_FLASH_COOL_WAIT1,FSM_ERASE_WAIT_END,FSM_FLASH_COOL_WAIT2,FSM_ERASE_STEP_WAIT,FSM_PROGRAM_WAIT_END,FSM_FLASH_COOL_WAIT3,FSM_PROGRAM_STEP_WAIT,FSM_FLASH_COOL_WAIT4:
    begin
      s_wait_cnt <= s_wait_cnt + 'd1;
    end
    default : 
    begin
      s_wait_cnt <= 'd0;
    end
  endcase
end

always@(posedge clk)
begin
  if(rst) begin
    o_flash_sof <= 'd0;
  end
  else case(s_fsm_cur)

    FSM_SET_WREN,FSM_CHECK_WREN_DOWN,FSM_SET_ERASE,FSM_CHECK_ERASE_DOWN,FSM_SET_PRGRAM,FSM_CHECK_PROGRAM_DOWN,FSM_SET_READ:
    begin
      o_flash_sof <= 'd1;
    end

    default : 
    begin
      o_flash_sof <= 'd0;
    end
  endcase
end

always@(posedge clk)
begin
  case(s_fsm_cur)

    FSM_SET_WREN,FSM_SET_ERASE,FSM_SET_PRGRAM:
    begin
      o_flash_rd_operation <= 'd0;
    end

    FSM_SET_READ,FSM_CHECK_WREN_DOWN,FSM_CHECK_ERASE_DOWN,FSM_CHECK_PROGRAM_DOWN:
    begin
      o_flash_rd_operation <= 'd1;
    end

    default : 
    begin
      o_flash_rd_operation <= o_flash_rd_operation;
    end
  endcase
end

always@(posedge clk)
begin
  case(s_fsm_cur)

    FSM_SET_WREN:
    begin
      o_flash_command <= LP_WREN_COMMAND;
    end

    FSM_CHECK_WREN_DOWN,FSM_CHECK_ERASE_DOWN,FSM_CHECK_PROGRAM_DOWN:
    begin
      o_flash_command <= LP_RDSR_COMMAND;
    end

    FSM_SET_ERASE:
    begin
      if(s_erase_byte_num >= LP_64K) begin
        o_flash_command <= LP_ERA64K_COMMAND;
      end
      else if(s_erase_byte_num >= LP_32K) begin
        o_flash_command <= LP_ERA32K_COMMAND;
      end
      else begin
        o_flash_command <= LP_ERA4K_COMMAND;
      end
    end

    FSM_SET_PRGRAM:
    begin
      o_flash_command <= LP_PP_COMMAND;
    end

    FSM_SET_READ:
    begin
      case(s_read_mode_reg)
        'd0 :
        begin
          o_flash_command <= LP_READ_COMMAND;
        end

        'd1 :
        begin
          o_flash_command <= LP_FAST_READ_COMMAND;
        end

        'd2 :
        begin
          o_flash_command <= LP_DUAL_READ_COMMAND;
        end

        default : 
        begin
          o_flash_command <= LP_READ_COMMAND;
        end
      endcase
    end

    default : 
    begin
      o_flash_command <= o_flash_command;
    end
  endcase
end

always@(posedge clk)
begin
  case(s_fsm_cur)

    FSM_SET_WREN,FSM_SET_ERASE:
    begin
      o_flash_op_num <= 'd0;
    end

    FSM_CHECK_WREN_DOWN,FSM_CHECK_ERASE_DOWN,FSM_CHECK_PROGRAM_DOWN:
    begin
      o_flash_op_num <= 'd1;
    end

    FSM_SET_PRGRAM:
    begin
      if(s_prog_byte_num >= FLASH_WR_BOUNDARY) begin
        o_flash_op_num <= FLASH_WR_BOUNDARY;
      end
      else begin
        o_flash_op_num <= s_prog_byte_num;
      end
    end

    FSM_SET_READ:
    begin
      o_flash_op_num <= s_op_total_byte_num_reg;
    end

    default : 
    begin
      o_flash_op_num <= o_flash_op_num;
    end
  endcase
end

always@(posedge clk)
begin
  case(s_fsm_cur)

    FSM_SET_WREN,FSM_CHECK_WREN_DOWN,FSM_SET_ERASE,FSM_CHECK_ERASE_DOWN,FSM_SET_PRGRAM,FSM_CHECK_PROGRAM_DOWN:
    begin
      o_flash_dummy_cycle <= 'd0;
    end

    FSM_SET_READ:
    begin
      case(s_read_mode_reg)
        'd1,'d2:
        begin
          o_flash_dummy_cycle <= 'd8;
        end

        default : 
        begin
          o_flash_dummy_cycle <= 'd0;
        end
      endcase
    end

    default : 
    begin
      o_flash_dummy_cycle <= o_flash_dummy_cycle;
    end
  endcase
end

always@(posedge clk)
begin
  case(s_fsm_cur)

    FSM_SET_WREN,FSM_CHECK_WREN_DOWN,FSM_SET_ERASE,FSM_CHECK_ERASE_DOWN,FSM_SET_PRGRAM,FSM_CHECK_PROGRAM_DOWN:
    begin
      o_flash_multi_io_mode <= 'd0;
    end

    FSM_SET_READ:
    begin
      case(s_read_mode_reg)
        'd2:
        begin
          o_flash_multi_io_mode <= 'd1;
        end

        default : 
        begin
          o_flash_multi_io_mode <= 'd0;
        end
      endcase
    end

    default : 
    begin
      o_flash_multi_io_mode <= o_flash_multi_io_mode;
    end
  endcase
end

always@(posedge clk)
begin
  case(s_fsm_cur)

    FSM_SET_WREN,FSM_CHECK_WREN_DOWN,FSM_CHECK_ERASE_DOWN,FSM_CHECK_PROGRAM_DOWN:
    begin
      o_flash_addr_flg <= 'd0;
    end

    FSM_SET_ERASE,FSM_SET_PRGRAM,FSM_SET_READ:
    begin
      o_flash_addr_flg <= 'd1;
    end

    default : 
    begin
      o_flash_addr_flg <= o_flash_addr_flg;
    end
  endcase
end

always@(posedge clk)
begin
  case(s_fsm_cur)

    FSM_SET_ERASE:
    begin
      o_flash_addr <= s_erase_addr;
    end

    FSM_SET_PRGRAM:
    begin
      o_flash_addr <= s_prog_addr;
    end

    FSM_SET_READ:
    begin
      o_flash_addr <= s_start_addr_reg;
    end

    default : 
    begin
      o_flash_addr <= o_flash_addr;
    end
  endcase
end

always@(posedge clk)
begin
  o_eof <= rst ? 'd0 : (s_fsm_cur == FSM_SET_USR_RELEASE);
end

always@(posedge clk)
begin
  o_work_busy <= (rst || o_eof) ? 'd0 : sof_pos ? 'd1 : o_work_busy;
  o_erase_busy <= (rst || (s_fsm_cur == FSM_START_PROGRAM)) ? 'd0 : ((s_fsm_cur == FSM_WAIT_USR_START) && sof_pos) ? 'd1 : o_erase_busy;
//  o_program_busy <= (rst || o_eof) ? 'd0 : (s_fsm_cur == FSM_START_PROGRAM) ? 'd1 : o_program_busy;
end

generate
  if(USR_NUM>1) begin

    //[USR_NUM]
    always@(posedge clk)
    begin
      if(rst || o_eof) begin
        s_usr_grant <= 'd0;
      end
      else if((s_fsm_cur == IDLE) && (i_usr_charge_req != 'd0)) begin
        s_usr_grant <= i_usr_charge_req & (~i_usr_charge_req + 1'b1);
      end
      else begin
        s_usr_grant <= s_usr_grant;    
      end
    end

    assign  o_usr_grant = s_usr_grant;

  end
  else begin
    assign  o_usr_grant = 'd1;
  end
endgenerate

generate
for(i=0;i<USR_NUM;i=i+1)
begin : rd_sel
  //[USR_NUM]
  always@(posedge clk)
  begin
    o_rd_data_vld[i] <= rst ? 'd0 : i_flash_rd_vld & o_usr_grant[i];
  end

  //[8*USR_NUM]
  always@(posedge clk)
  begin
    o_rd_data[i*8 +: 8] <= i_flash_rd_data;
  end
end
endgenerate

cbb_fifo
#(
     .P_PLATFORM         ( PLATFORM       ),//support "amd" or "gowin"
     .P_PROG_FULL_THRESH ( WR_PROG_FULL   ),//>=5
     .P_FIFO_TYPE        ( LP_FIFO_TYPE   ),//support "async" or "sync"
     .P_MEMORY_TYPE      ( LP_MEMORY_TYPE ),//support "auto" or "block" or "distributed"
     .P_READ_MODE        ( "std"          ),//support "std" or "fwft"
     .P_READ_DLY         ( LP_READ_DLY    ),//0-10
     .P_WR_DEPTH         ( WR_DEPTH       ),//>=16
     .P_WR_WIDTH         ( WR_DATA_DW     ),
     .P_RD_WIDTH         ( 8              ) 
)
u_cbb_fifo
(
     .wr_clk        ( clk                   ),//[ I] ,               1-bit
     .rst           ( rst                   ),//[ I] ,               1-bit: synchronous to wr_clk
     .rd_clk        ( clk                   ),//[ I] ,               1-bit

     .wr_en         ( s_wr_data_vld_mux     ),//[ I] ,               1-bit
     .wr_data       ( s_wr_data_mux         ),//[ I] ,      P_WR_WIDTH-bit
     .rd_en         ( i_flash_wr_fifo_rd_en ),//[ I] ,               1-bit
     .rd_vld        ( o_flash_wr_vld        ),//[ O] ,               1-bit
     .rd_data       ( o_flash_wr_data       ),//[ O] ,      P_RD_WIDTH-bit

     .empty         (                       ),//[ O] ,               1-bit
     .full          (                       ),//[ O] ,               1-bit
     .prog_empty    (                       ),//[ O] ,               1-bit
     .prog_full     ( o_wr_prog_fifo_full   ),//[ O] ,               1-bit
     .rd_data_count ( w_rd_data_count       ),//[ O] , P_FIFO_RD_COUNT-bit
     .wr_data_count (                       ),//[ O] , P_FIFO_WR_COUNT-bit
     .almost_empty  (                       ),//[ O] ,               1-bit
     .almost_full   (                       ),//[ O] ,               1-bit
     .overflow      ( w_overflow            ),//[ O] ,               1-bit
     .underflow     ( w_underflow           ) //[ O] ,               1-bit
);

endmodule 
