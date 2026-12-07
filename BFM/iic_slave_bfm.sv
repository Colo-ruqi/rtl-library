`timescale 1ns / 1ps

module iic_slave_bfm
#(
  parameter          MSB                 = 1                 , 
  parameter          ADDR_BYTE_NUM       = 2                 , 
  parameter          DEVICE_ID           = 7'd0              , 
  parameter          PATTERN             = "SEQUEN"          , //"SEQUEN","FILE",others:"1"
  parameter          MST_RD_FILE         = "../table/xxx.txt", //attention must use /
  parameter          MST_WR_COMPARE_FILE = "../table/xxx.txt", //surport "none"
  parameter          SCL_PRD             = 10.000              //unit:ns
)
(
  input                                 scl                , 
  inout                                 sda                , 

  output                                o_id_vld           , 
  output               [6  :0]          o_recv_id          , 
  output                                o_addr_vld         , 
  output               [ADDR_BYTE_NUM*8-1:0]          o_addr             , 
  output                                o_mst_wr_flg       , 
  output                                o_mst_rd_flg       , 
  output                                o_mst_wr_dat_vld   , 
  output               [7  :0]          o_mst_wr_dat       , 
  output  logic        [31 :0]          o_wr_num           , 
  output                                o_mst_rd_dat_vld   , 
  output               [7  :0]          o_mst_rd_dat       , 
  output  logic        [31 :0]          o_rd_num           , 
  output  logic                         o_mst_wr_error      
);

localparam          LP_MEM_DEPTH  = 16384; 

localparam          FSM_IDLE      = 0; 
localparam          FSM_GET_ID    = 1; 
localparam          FSM_SLV_SEND  = 2; 
localparam          FSM_GET_ADDR  = 3; 
localparam          FSM_RECIV_DAT = 4; 
localparam          FSM_SEND_DAT  = 5; 

reg   [7:0] slave_mem [0:LP_MEM_DEPTH-1];
reg   [7:0] state ='d0;

logic [7:0] receive_reg;
logic [6:0] deviceID;
logic [ADDR_BYTE_NUM*8-1:0] cur_addr;
logic [ADDR_BYTE_NUM*8-1:0] addr_tmp;
logic [31:0] rd_sequence;
logic [7:0] cur_dat;
logic [7:0] slv_send_byte;
logic  mst_rd_cmd;
logic  slave_nack_flg;
logic  mst_nack_flg;
logic  slave_charge;
logic  sda_en;
logic  slave_sda;
logic  mst_ack;
logic  this_slv_flg;

logic  sda_dly;
logic  get_id_done;
logic  get_addr_done;
logic  send_dat_done;
logic  receive_done;
logic  receive_byte_vld;
logic  send_byte_vld;

assign #2ns sda_dly = sda;
assign #0 sda_en = (sda === 1'bz) ? 'd1 : (sda === 1'bx) ? 1'b0 : sda_en;
assign this_slv_flg = ((sda_dly !== sda) && scl) ? 'd0 : (get_id_done && (deviceID == DEVICE_ID)) ? 'd1 : this_slv_flg;

//assign sda = (sda_en && slave_charge) ? slave_sda : 1'bz;
wire oe;
assign  oe = (slave_charge && (!slave_sda)) ? 'd1 : 'd0;
assign sda = oe ? 'd0 : 1'bz;

logic test_s1;
logic test_s2;
logic test_s3;
logic test_s4;
logic [7:0]test_num1;
logic [7:0]test_num2;

always_comb begin : next_state_logic

    if(sda && (!sda_dly) && scl) begin
      state = FSM_IDLE;
    end
    //restart
    else if((state != FSM_IDLE) && ((sda_dly===1'bz) || (sda_dly===1'b1)) && (!sda) && scl) begin
      state = FSM_GET_ID;
    end
    else begin
	    case(state)
        FSM_IDLE : begin
          //first restart
          if(((sda_dly===1'bz) || (sda_dly===1'b1)) && (!sda) && scl) begin
            state = FSM_GET_ID;
          end
          else begin
            state = FSM_IDLE;
          end
        end

        FSM_GET_ID : begin
          if(get_id_done && mst_rd_cmd) begin
            state = FSM_SEND_DAT;
          end
          else if(get_id_done) begin
            state = FSM_GET_ADDR;
          end
          else begin
            state = FSM_GET_ID;
          end
        end

        FSM_GET_ADDR : begin
          if(get_addr_done) begin
            state = FSM_RECIV_DAT;
          end
          else begin
            state = FSM_GET_ADDR;
          end
        end

        FSM_RECIV_DAT : begin
          state = FSM_RECIV_DAT;
        end

        FSM_SEND_DAT : begin
          if(send_dat_done) begin
            state = FSM_IDLE;
          end
          else begin
            state = FSM_SEND_DAT;
          end
        end

        default : begin
          state = state;
        end

	    endcase
    end
end


initial begin
  test_s1          = 0;
  test_s2          = 0;
  test_s3          = 0;
  test_s4          = 0;
  test_num1        = 255;
  test_num2        = 255;
                   
  deviceID         = 255;
  cur_addr         = 255;
  addr_tmp         = 255;
  cur_dat          = 255;
  receive_reg      = 255;
  mst_rd_cmd       = 0;
  slave_sda        = 0;
  slave_charge     = 0;
  mst_ack          = 0;
  slave_nack_flg   = 0;
  mst_nack_flg     = 0;
  get_id_done      = 0;
  get_addr_done    = 0;
  send_dat_done    = 0;
  receive_done     = 0;
  receive_byte_vld = 0;
  send_byte_vld    = 0;
  slv_send_byte    = 255;

  #5ns;
  if(PATTERN == "FILE") begin
    $readmemh(MST_RD_FILE,slave_mem);
//    $display("XXXXX----------XXXXXXXX is %p",slave_mem);
  end

  forever begin
    #1;
    wait((state == FSM_GET_ID) || (state == FSM_GET_ADDR) || (state == FSM_RECIV_DAT) || (state == FSM_SEND_DAT));
    case(state)
      FSM_GET_ID : begin
        receive_deviceID;
      end

      FSM_GET_ADDR : begin
        if(this_slv_flg)
        begin
          receive_addr;
        end
        else begin
          do_nothing;
        end
      end

      FSM_RECIV_DAT : begin
        if(this_slv_flg)
        begin
          receive_dat;
        end
        else begin
          do_nothing;
        end
      end

      FSM_SEND_DAT : begin
        if(this_slv_flg)
        begin
          send_dat;
        end
        else begin
          do_nothing;
        end
      end
      
      default : begin
        do_nothing;
      end
    endcase
  end

end

/*****************************/
/************ task ***********/
/*****************************/

task receive_byte;
  for(integer k=0;k<8;k++) begin : loop_recv
    @(negedge scl);
    if(!MSB) begin
      receive_reg[k] = sda;
    end
    else begin
      receive_reg[7-k] = sda;
    end
    test_num1 = k;
  end
endtask

task receive_deviceID;
  @(negedge scl);
  receive_byte;
  #1ns;

  deviceID   = receive_reg[7:1];
  mst_rd_cmd = receive_reg[0];

  #(SCL_PRD/4);
  if(deviceID == DEVICE_ID) begin
    slave_ack;
  test_s1          = ~test_s1;
  end
  else begin
    slave_nack;
    $display("device ID error");
  test_s2          = ~test_s2;
  end

  get_id_done = 1;
  #1ns;
  get_id_done = 0;
endtask

task receive_addr;
  for(integer i=0;i<ADDR_BYTE_NUM;i++) begin
    receive_byte;
    #1ns;
    cur_addr[(ADDR_BYTE_NUM-i)*8-1 -: 8] = receive_reg;

    #(SCL_PRD/4);
    slave_ack;
  end
//  addr_tmp = cur_addr - MEM_OFFSET_ADDR;

  get_addr_done = 1;
  #1ns;
  get_addr_done = 0;
endtask

task receive_dat;
begin : receive_dat_task_body

  fork

    begin : recv_dat_body
      receive_byte;
      #1ns;
      cur_dat = receive_reg;

      #(SCL_PRD/4);
      slave_ack;
    
      receive_byte_vld = 1;
      #1ns;
      receive_byte_vld = 0;

//      return;
    end

    begin : recv_stop_body
      forever@(posedge sda or negedge sda) begin
        if(scl) begin
          disable receive_dat_task_body;
        end
      end
    end

  join_any

end
endtask

task send_byte(input bit[7:0] send_reg);
  slave_charge = 1;
  for(integer k=0;k<8;k++) begin
    if(!MSB) begin
      slave_sda = send_reg[k];
    end
    else begin
      slave_sda = send_reg[7-k];
    end
    test_num2 = k;
    @(negedge scl);
    #(SCL_PRD/4);
    if(k==7) begin
      send_byte_vld = 1;
      slv_send_byte = send_reg;
      #1ns;
      send_byte_vld = 0;
    end
  end
//  slave_sda = 0;
  slave_charge = 0;
endtask

task send_dat;
begin : send_dat_task_body

  fork
    
    begin : send_8clk
      if(PATTERN == "FILE") begin
//        send_byte(slave_mem[addr_tmp]);
        send_byte(slave_mem[o_rd_num]);
      end
      else if(PATTERN == "SEQUEN") begin
        send_byte(o_rd_num);
      end
      else begin
        send_byte(PATTERN);
      end
      addr_tmp = addr_tmp + 1;
      @(posedge scl);
      mst_ack = sda;
      if(mst_ack)
      begin
        $display("master reject slave,nack");
        send_dat_done = 1;
        #1ns;
        send_dat_done = 0;
      end
      #(SCL_PRD*3/4);
//      return;
//      disable monitor_send_stop;
    end

    begin : monitor_send_stop
//          @(posedge sda or negedge sda);
        forever@(posedge sda or negedge sda) begin
          if (scl) begin
            slave_charge  = 0;
            send_dat_done = 1;
            #1ns;
            send_dat_done = 0;
            disable send_dat_task_body;
          end
        end
    end

  join_any

end
endtask

task slave_ack;
  slave_charge = 1;
  slave_sda    = 0;
  #SCL_PRD;
  slave_charge = 0;
  slave_sda    = 0;
endtask

task slave_nack;
  slave_charge = 1;
  slave_sda    = 1;
  slave_nack_flg = 1;
  #SCL_PRD;
  slave_charge = 0;
  slave_sda    = 0;
  slave_nack_flg = 0;
  $display("slave nack");
endtask

task detect_mst_ack;
  @(posedge scl);
  mst_nack_flg = sda;
  #SCL_PRD;
  if(mst_nack_flg) begin
    $display("master nack");
  end
  mst_nack_flg = 0;
endtask

task do_nothing;
  #5ns;
  test_s1            = test_s1         ;
  test_s2            = test_s2         ;
  test_s3            = test_s3         ;
  test_s4            = test_s4         ;
  test_num1          = test_num1       ;
  test_num2          = test_num2       ;
  deviceID           = deviceID        ;
  mst_rd_cmd         = mst_rd_cmd      ;
  cur_addr           = cur_addr        ;
  addr_tmp           = addr_tmp        ;
  cur_dat            = cur_dat         ;
  receive_reg        = receive_reg     ;
  slave_sda          = slave_sda       ;
  slave_charge       = slave_charge    ;
  mst_ack            = mst_ack         ;
  slave_nack_flg     = slave_nack_flg  ;
  mst_nack_flg       = mst_nack_flg    ;
  get_id_done        = get_id_done     ;
  get_addr_done      = get_addr_done   ;
  send_dat_done      = send_dat_done   ;
  receive_done       = receive_done    ;
  receive_byte_vld   = receive_byte_vld;
  send_byte_vld      = send_byte_vld   ;
  slv_send_byte      = slv_send_byte   ;
endtask

assign  o_id_vld = get_id_done;
assign  o_recv_id = deviceID;
assign  o_addr_vld = get_addr_done;
assign  o_addr = cur_addr;
assign  o_mst_wr_flg = (state == FSM_RECIV_DAT);
assign  o_mst_rd_flg = (state == FSM_SEND_DAT);
assign  o_mst_wr_dat_vld = receive_byte_vld;
assign  o_mst_wr_dat = cur_dat;
assign  o_mst_rd_dat_vld = send_byte_vld;
assign  o_mst_rd_dat = slv_send_byte;

initial begin
  o_wr_num = 0;
  forever @(posedge o_mst_wr_dat_vld)begin
    o_wr_num = o_wr_num + 'd1;
  end
end

reg   [7:0] mst_mem [0:LP_MEM_DEPTH-1];

initial begin
  o_mst_wr_error = 0;
  if(MST_WR_COMPARE_FILE == "none") begin
    #5ns;
    o_mst_wr_error = 0;
  end
  else begin
    $readmemh(MST_WR_COMPARE_FILE,mst_mem);
//    $display("XXXXX---WRDAT---XXXXXXXX is %p",mst_mem);
    forever @(negedge o_mst_wr_dat_vld)begin
      if(mst_mem[o_wr_num-1] != o_mst_wr_dat) begin
        o_mst_wr_error = 1;
        #1ns;
        o_mst_wr_error = 0;
      end
    end
  end
end

initial begin
  o_rd_num = 0;
  forever @(posedge o_mst_rd_dat_vld)begin
    o_rd_num = o_rd_num + 'd1;
  end
end

endmodule
