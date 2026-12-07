//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2026/11/12 16:40
//File Name:    mt25ql256aba_config.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:use step:1.set i_usr_charge_req=1 2.check o_usr_grant=1 3.set i_sof=1 4.wait o_eof assert or o_work_busy=0
//              when USR_NUM=1,step:1.set i_sof=1 2.wait o_eof assert or o_work_busy=0
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
//`define SIM_EN
module mt25ql256aba_config
#(
  parameter          CLK_PRD           = 10      , //unit:ns 
  parameter          SIO_TYPE          = "normal", //support "IO","normal"
  parameter          SIO_DW            = 4       , 
  parameter          FLASH_DUMMY_CYCLE = 4'd14   , 
  parameter          FLASH_ADDR_DW     = 32      , 
  parameter          FLASH_PARAM_DW    = 8
)
(
  input                                               clk                        , 
  input                                               rst                        , 

  output reg                                          o_config_done         = 'd0, 
  output reg                                          o_config_fail         = 'd0, 

  //0:standard SPI protocol; 1:dual or quad protocol;
  output                                              o_io_mode                  , 
  output reg                                          o_flash_sof           = 'd0, 
  output reg                                          o_flash_rd_operation  = 'd0, //current is read or write operation.1:read
  output reg           [7                :0]          o_flash_command       = 'd0, 
  output reg           [FLASH_PARAM_DW -1:0]          o_flash_op_num        = 'd0, //write or read number
  output               [7                :0]          o_flash_dummy_cycle        , 
  output                                              o_flash_addr_flg           , //indicate current operation exists i_flash_addr
  output               [FLASH_ADDR_DW  -1:0]          o_flash_addr               , 
  output reg                                          o_flash_multi_io_mode = 'd0, 

  input                                               i_flash_eof                , 
  output reg                                          o_flash_wr_fifo_rdy   = 'd0, //indicate outside fifo saved i_op_num number data
  input                                               i_flash_wr_fifo_rd_en      , 
  output reg                                          o_flash_wr_vld        = 'd0, //delay o_wr_fifo_rd_en assert in SCK_FRQ_DIV-2 cycle
  output reg           [7                :0]          o_flash_wr_data       = 'd0, //from outside fifo
  input                                               i_flash_rd_vld             , 
  input                [7                :0]          i_flash_rd_data
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          LP_SET_MULTI_IO_EN           = (SIO_TYPE=="IO")     ? 'd1 : 
                                                   (SIO_TYPE=="normal") ? 'd0 : 'd1; 

localparam          LP_WREN_COMMAND              = 8'h06                 ; 
localparam          LP_RDSR_COMMAND              = 8'h05                 ; 

localparam          LP_ENHANCE_VOLAT_COMMAND     = 8'h61                 ; 
localparam          LP_VOLAT_COMMAND             = 8'h81                 ; 
localparam          LP_ENTER_ADDR32B_COMMAND     = 8'hb7                 ; 

`ifdef SIM_EN
localparam          LP_WAIT_STEP                 = 100*CLK_PRD           ; //unit:cycle
`else
localparam          LP_WAIT_STEP                 = 2000                  ; //unit:ns
`endif
localparam          LP_WAIT_DW                   = $clog2(LP_WAIT_STEP+1); //unit:ns

//localparam          FSM_VOLAT_STEP               = 11                    ; 
//localparam          FSM_ENHANCE_VOLAT_STEP       = 8                     ; 
//localparam          FSM_ENTER_ADDR32B_STEP       = 14                    ; 
localparam          IDLE                         = 0 ; 
localparam          FSM_SET_WREN                 = 1 ; 
localparam          FSM_WREN_WAIT_SPI_DOWN       = 2 ; 
localparam          FSM_CHECK_WREN_DOWN          = 3 ; 
localparam          FSM_WREN_CHECK_WAIT_SPI_DOWN = 4 ; 
localparam          FSM_CHECK_WREN_SUCCESS       = 5 ; 
localparam          FSM_ENHANCE_VOLAT_START      = 6 ; 
localparam          FSM_WAIT_ENHANCE_VOLAT_END   = 7 ; 
localparam          FSM_SET_ENHANCE_DONE         = 8 ; 
localparam          FSM_VOLAT_START              = 9 ; 
localparam          FSM_WAIT_VOLAT_END           = 10; 
localparam          FSM_ENTER_ADDR32B_START      = 11; 
localparam          FSM_WAIT_ENTER_ADDR32B_END   = 12; 
localparam          FSM_CONFIG_END               = 13; 
localparam          FSM_CONFIG_FAIL              = 14; 
localparam          LP_FSM_NUM                   = 15; 
localparam          LP_FSM_DW                    = $clog2(LP_FSM_NUM)    ; 

localparam          TRY_TIME                     = 10 ; 
localparam          TRY_TIME_DW                  = $clog2(TRY_TIME+1) ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [LP_FSM_DW   -1:0]          s_fsm_cur       = 'd0 ; 
reg           [LP_FSM_DW   -1:0]          s_fsm_nxt       = 'd0 ; 
reg           [TRY_TIME_DW -1:0]          s_try_cnt       = 'd0 ; 
reg                                       s_volat_flg     = 'd0 ; 
reg           [7             :0]          s_flash_status  = 'd0 ; 
reg                                       s_io_mode       = 'd0 ; 
reg           [LP_WAIT_DW  -1:0]          s_wait_cnt      = 'd0 ; 
 
//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire          [7 :0]          enhance_volat_register ; 
wire          [7 :0]          volat_register         ; 
wire                          s_flash_wel            ; 
wire                          s_flash_wip            ; 
wire                          w_volat_flg_sel        ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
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
      s_fsm_nxt = FSM_SET_WREN;
    end

    FSM_SET_WREN:
    begin
      s_fsm_nxt = FSM_WREN_WAIT_SPI_DOWN;
    end

    FSM_WREN_WAIT_SPI_DOWN:
    begin
      if(i_flash_eof) begin
        s_fsm_nxt = FSM_CHECK_WREN_DOWN;
      end
      else begin
        s_fsm_nxt = FSM_WREN_WAIT_SPI_DOWN;
      end
    end

    FSM_CHECK_WREN_DOWN:
    begin
      s_fsm_nxt = FSM_WREN_CHECK_WAIT_SPI_DOWN;
    end

    FSM_WREN_CHECK_WAIT_SPI_DOWN:
    begin
      if(i_flash_eof) begin
        s_fsm_nxt = FSM_CHECK_WREN_SUCCESS;
      end
      else begin
        s_fsm_nxt = FSM_WREN_CHECK_WAIT_SPI_DOWN;
      end
    end

    FSM_CHECK_WREN_SUCCESS:
    begin
      if(w_volat_flg_sel && s_flash_wel) begin
        s_fsm_nxt = FSM_VOLAT_START;
      end
      else if(s_flash_wel) begin
        s_fsm_nxt = FSM_ENHANCE_VOLAT_START;
      end
      else if((!s_flash_wel) && (s_try_cnt == TRY_TIME)) begin
        s_fsm_nxt = FSM_CONFIG_FAIL;
      end
      else begin
        s_fsm_nxt = FSM_SET_WREN;
      end
    end

    FSM_ENHANCE_VOLAT_START:
    begin
      s_fsm_nxt = FSM_WAIT_ENHANCE_VOLAT_END;
    end

    FSM_WAIT_ENHANCE_VOLAT_END:
    begin
      if(i_flash_eof) begin
        s_fsm_nxt = FSM_SET_ENHANCE_DONE;
//        s_fsm_nxt = FSM_ENHANCE_VOLAT_STEP;
      end
      else begin
        s_fsm_nxt = FSM_WAIT_ENHANCE_VOLAT_END;
      end
    end

    FSM_SET_ENHANCE_DONE:
    begin
      s_fsm_nxt = FSM_SET_WREN;
    end

//    FSM_ENHANCE_VOLAT_STEP:
//    begin
//      if(s_wait_cnt == LP_WAIT_STEP/CLK_PRD) begin
//        s_fsm_nxt = FSM_SET_WREN;
//      end
//      else begin
//        s_fsm_nxt = FSM_ENHANCE_VOLAT_STEP;
//      end
//    end

    FSM_VOLAT_START:
    begin
      s_fsm_nxt = FSM_WAIT_VOLAT_END;
    end

    FSM_WAIT_VOLAT_END:
    begin
      if(i_flash_eof) begin
        s_fsm_nxt = FSM_ENTER_ADDR32B_START;
//        s_fsm_nxt = FSM_VOLAT_STEP;
      end
      else begin
        s_fsm_nxt = FSM_WAIT_VOLAT_END;
      end
    end

//    FSM_VOLAT_STEP:
//    begin
//      if(s_wait_cnt == LP_WAIT_STEP/CLK_PRD) begin
//        s_fsm_nxt = FSM_ENTER_ADDR32B_START;
//      end
//      else begin
//        s_fsm_nxt = FSM_VOLAT_STEP;
//      end
//    end

    FSM_ENTER_ADDR32B_START:
    begin
      s_fsm_nxt = FSM_WAIT_ENTER_ADDR32B_END;
    end

    FSM_WAIT_ENTER_ADDR32B_END:
    begin
      if(i_flash_eof) begin
        s_fsm_nxt = FSM_CONFIG_END;
//        s_fsm_nxt = FSM_ENTER_ADDR32B_STEP;
      end
      else begin
        s_fsm_nxt = FSM_WAIT_ENTER_ADDR32B_END;
      end
    end

//    FSM_ENTER_ADDR32B_STEP:
//    begin
//      if(s_wait_cnt == LP_WAIT_STEP/CLK_PRD) begin
//        s_fsm_nxt = FSM_CONFIG_END;
//      end
//      else begin
//        s_fsm_nxt = FSM_ENTER_ADDR32B_STEP;
//      end
//    end

    FSM_CONFIG_END :
    begin
      s_fsm_nxt = FSM_CONFIG_END;
    end

    FSM_CONFIG_FAIL :
    begin
      s_fsm_nxt = FSM_CONFIG_FAIL;
    end

    default :
    begin
      s_fsm_nxt = IDLE;
    end
  endcase
end

//[TRY_TIME_DW]
always@(posedge clk)
begin
  if(rst) begin
    s_try_cnt <= 'd0;
  end
  else if((s_fsm_cur == FSM_CHECK_WREN_SUCCESS) && (s_fsm_nxt == FSM_SET_WREN)) begin
    s_try_cnt <= s_try_cnt + 'd1;
  end
  else begin
    s_try_cnt <= s_try_cnt;
  end
end

//[1]
always@(posedge clk)
begin
  s_volat_flg <= (rst || (s_fsm_cur == FSM_ENTER_ADDR32B_START)) ? 'd0 : (s_fsm_cur == FSM_SET_ENHANCE_DONE) ? 'd1 : s_volat_flg;
end

generate
  if(LP_SET_MULTI_IO_EN) begin
    assign  w_volat_flg_sel = s_volat_flg;
  end
  else begin
    assign  w_volat_flg_sel = 'd1;
  end
endgenerate

//[8]
always@(posedge clk)
begin
  if(i_flash_rd_vld) begin
    case(s_fsm_cur)
      FSM_WREN_CHECK_WAIT_SPI_DOWN:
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

generate
  if(SIO_DW==4) begin
    //{quad en ,dual en ,double rate ,reset/hold en ,fixed 1'b1 ,output driver strength 3'b111}
    assign  enhance_volat_register = {1'b0,1'b1,1'b1,1'b0,1'b1,3'b111};
  end
  else if(SIO_DW==2) begin
    assign  enhance_volat_register = {1'b1,1'b0,1'b1,1'b1,1'b1,3'b111};
  end
  else begin
  end
endgenerate

assign  volat_register = {FLASH_DUMMY_CYCLE,1'b1,1'b0,2'b11};

//[1]
assign  s_flash_wel = s_flash_status[1];
assign  s_flash_wip = s_flash_status[0];

////[LP_WAIT_DW]
//always@(posedge clk)
//begin
//  case(s_fsm_cur)
//    FSM_ENHANCE_VOLAT_STEP,FSM_VOLAT_STEP,FSM_ENTER_ADDR32B_STEP:
//    begin
//      s_wait_cnt <= s_wait_cnt + 'd1;
//    end
//    default : 
//    begin
//      s_wait_cnt <= 'd0;
//    end
//  endcase
//end

//[1]
always@(posedge clk)
begin
  s_io_mode <= rst ? 'd0 : (s_fsm_cur == FSM_SET_ENHANCE_DONE) ? 'd1 : s_io_mode;
end

generate
  if(LP_SET_MULTI_IO_EN) begin
    assign  o_io_mode = s_io_mode;
  end
  else begin
    assign  o_io_mode = 'd0;
  end
endgenerate

always@(posedge clk)
begin
  if(rst || i_flash_eof) begin
    o_flash_wr_fifo_rdy <= 'd0;
  end
  else begin
    case(s_fsm_cur)
      FSM_SET_WREN,FSM_CHECK_WREN_DOWN,FSM_ENHANCE_VOLAT_START,FSM_VOLAT_START,FSM_ENTER_ADDR32B_START:
      begin
        o_flash_wr_fifo_rdy <= 'd1;
      end

      default : 
      begin
        o_flash_wr_fifo_rdy <= o_flash_wr_fifo_rdy;
      end
    endcase
  end
end

always@(posedge clk)
begin
  if(rst) begin
    o_flash_wr_vld <= 'd0;
  end
  else case(s_fsm_cur)

    FSM_WAIT_ENHANCE_VOLAT_END,FSM_WAIT_VOLAT_END:
    begin
      o_flash_wr_vld <= i_flash_wr_fifo_rd_en;
    end

    default : 
    begin
      o_flash_wr_vld <= 'd0;
    end
  endcase
end

always@(posedge clk)
begin
  if(rst) begin
    o_flash_wr_data <= 'd0;
  end
  else case(s_fsm_cur)

    FSM_ENHANCE_VOLAT_START:
    begin
      o_flash_wr_data <= enhance_volat_register;
    end

    FSM_VOLAT_START:
    begin
      o_flash_wr_data <= volat_register;
    end

    default : 
    begin
      o_flash_wr_data <= o_flash_wr_data;
    end
  endcase
end

always@(posedge clk)
begin
  if(rst) begin
    o_flash_sof <= 'd0;
  end
  else case(s_fsm_cur)

    FSM_SET_WREN,FSM_CHECK_WREN_DOWN,FSM_ENHANCE_VOLAT_START,FSM_VOLAT_START,FSM_ENTER_ADDR32B_START:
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

    FSM_SET_WREN,FSM_ENHANCE_VOLAT_START,FSM_VOLAT_START,FSM_ENTER_ADDR32B_START:
    begin
      o_flash_rd_operation <= 'd0;
    end

    FSM_CHECK_WREN_DOWN:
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

    FSM_CHECK_WREN_DOWN:
    begin
      o_flash_command <= LP_RDSR_COMMAND;
    end

    FSM_ENHANCE_VOLAT_START:
    begin
      o_flash_command <= LP_ENHANCE_VOLAT_COMMAND;
    end

    FSM_VOLAT_START:
    begin
      o_flash_command <= LP_VOLAT_COMMAND;
    end

    FSM_ENTER_ADDR32B_START:
    begin
      o_flash_command <= LP_ENTER_ADDR32B_COMMAND;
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

    FSM_SET_WREN,FSM_ENTER_ADDR32B_START:
    begin
      o_flash_op_num <= 'd0;
    end

    FSM_CHECK_WREN_DOWN,FSM_ENHANCE_VOLAT_START,FSM_VOLAT_START:
    begin
      o_flash_op_num <= 'd1;
    end

    default : 
    begin
      o_flash_op_num <= o_flash_op_num;
    end
  endcase
end

assign  o_flash_dummy_cycle = 'd0;

always@(posedge clk)
begin
  case(s_fsm_cur)

    FSM_SET_WREN,FSM_CHECK_WREN_DOWN,FSM_ENHANCE_VOLAT_START,FSM_VOLAT_START,FSM_ENTER_ADDR32B_START:
    begin
      o_flash_multi_io_mode <= o_io_mode;
    end

    default : 
    begin
      o_flash_multi_io_mode <= o_flash_multi_io_mode;
    end
  endcase
end

assign  o_flash_addr_flg = 'd0;

assign  o_flash_addr = 'd0;

always@(posedge clk)
begin
  o_config_done <= (s_fsm_cur == FSM_CONFIG_END);
  o_config_fail <= (s_fsm_cur == FSM_CONFIG_FAIL);
end

endmodule 
