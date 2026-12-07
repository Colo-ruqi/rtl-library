`timescale 1ns / 1ps

module mt25ql256aba_flash_bfm
#(
  parameter          SIO_TYPE     = "normal"         , //support "IO","normal"
  parameter          SIO_DW       = 4                , 
  parameter          MIN_USE_ADDR = 'h0              , //use to addr offset
  parameter          MEM_FILE     = "./flash_mem.txt"
)
(
  input                                       clk      , 
  input                                       rst      , 
//  output                                flash_cmd_vld           , 
//  output               [7  :0]          flash_cmd               , 
//  output                                flash_addr_vld          , 
//  output               [23 :0]          flash_addr              , 
//  output               [7  :0]          flash_status_register   , 

  input                                       i_sck    , 
  input                                       i_cs     , 
  inout                [SIO_DW -1:0]          io_sio
);

localparam LP_FLASH_ADDR_DW = 32 ;
localparam LP_SPI_PARAM_DW = 32 ;


localparam LP_PP_COMMAND = 8'h02 ;
localparam LP_4BYTE_PROGRAM_COMMAND     = 8'h12                 ; 

localparam LP_ERA4K_COMMAND = 8'h20 ;
localparam LP_ERA32K_COMMAND = 8'h52 ;
localparam LP_ERA64K_COMMAND = 8'hd8 ;
localparam LP_4BYTE_ERA64K_COMMAND     = 8'hdc                 ; 

localparam LP_READ_COMMAND = 8'h03 ;
localparam LP_FAST_READ_COMMAND = 8'h0B ;
localparam LP_4BYTE_READ_COMMAND     = 8'h13                 ; 

localparam LP_WREN_COMMAND = 8'h06 ;
localparam LP_RDSR_COMMAND = 8'h05 ;
localparam LP_ENHANCE_VOLAT_COMMAND     = 8'h61                 ; 
localparam LP_VOLAT_COMMAND             = 8'h81                 ; 
localparam LP_ENTER_ADDR32B_COMMAND     = 8'hb7                 ; 

localparam LP_EXIT_ADDR32B_COMMAND     = 8'he9                 ; 

localparam LP_PP_WAIT_TIME     = 1000 ;//unit:cycle
localparam LP_ERA4K_WAIT_TIME  = 1500 ;//unit:cycle
localparam LP_ERA32K_WAIT_TIME = 2000 ;//unit:cycle
localparam LP_ERA64K_WAIT_TIME = 2500 ;//unit:cycle

event wip_pos;
event wel_pos;
event st_pre;
event cmd_not_support;
wire  w_spi_busy ;
wire  w_eof ;
wire  w_tx_rdy ;
wire  w_rx_vld ;
wire [7:0]w_rx_data ;
wire [7:0]flash_status_register ;
wire  flash_hold;

integer fd;
reg                            w_tx_vld       = 'd0 ; 
reg           [7  :0]          w_tx_data      = 'd0 ; 
reg                            w_multi_io_en  = 'd0 ; 
reg                            w_tx_en        = 'd0 ; 
reg           [7  :0]          flash_cmd      = 'd0 ; 
reg                            rd_flg         = 'd0 ; 
reg                            wr_flg         = 'd0 ; 
reg                            erase_flg      = 'd0 ; 
reg           [LP_FLASH_ADDR_DW-1 :0]          flash_addr     = 'd0 ; 
reg           [7  :0]          enhance_volat_register ; 
reg           [7  :0]          volat_register ; 
reg                            enable_hold    = 'd1 ; 

//reg                            not_support    = 'd0 ; 
reg                            wel            = 'd0 ; 
reg                            wip            = 'd0 ; 
reg                            s_addr_4byte_cmd = 'd0 ; 
reg                            s_addr_4byte_en  = 'd0 ; 
reg           [3  :0]          dummy_cycle      = 'd0 ; 

reg           [31 :0]          rx_cnt           = 'd0 ; 
reg           [31 :0]          tx_cnt           = 'd0 ; 
reg                            test1            = 'd0 ; 
reg                            test2            = 'd0 ; 
reg                            test3            = 'd0 ; 

assign  flash_status_register = {6'd0,wel,wip};
assign  flash_hold = enable_hold & (~io_sio[3]);//for 1EW7 flash

initial begin:main
  dummy_cycle = 'd8;
  volat_register = 8'hfb;
  enhance_volat_register = 8'hff;
  enable_hold = 'd1;
  #1;
  fd = $fopen(MEM_FILE, "wb+");
  @(negedge rst);
  forever begin
    @(negedge i_cs);

    receive_cmd;
  end
end

task receive_cmd;
begin:receive_cmd_body

  fork
    begin
      @(negedge w_rx_vld);
      if(flash_hold) begin
        $display("**************************************************************");
        $display("********************** Error,FLASH hold **********************");
        $display("**************************************************************");
        $finish;
      end
      flash_cmd = w_rx_data;
      case(flash_cmd)
        LP_READ_COMMAND,LP_FAST_READ_COMMAND,LP_4BYTE_READ_COMMAND:
        begin
          if(((flash_cmd == LP_READ_COMMAND) || (flash_cmd == LP_4BYTE_READ_COMMAND)) && w_multi_io_en) begin
            $display("**************************************************************");
            $display("**** Error,command 0x03 and 0x13 not support dual/quad spi****");
            $display("**************************************************************");
            $finish;
          end
          rd_flg = 1;
          if(flash_cmd == LP_4BYTE_READ_COMMAND) begin
            s_addr_4byte_cmd = 1;
          end
          receive_addr;
        end

        LP_PP_COMMAND,LP_4BYTE_PROGRAM_COMMAND:
        begin
          if((!wel) || wip) begin
            $display("**************************************************************");
            $display("**** Error program command ,wip no rdy or no WREN command ****");
            $display("**************************************************************");
            $finish;
          end
          wr_flg = 1;
          if(flash_cmd == LP_4BYTE_PROGRAM_COMMAND) begin
            s_addr_4byte_cmd = 1;
          end
          receive_addr;
        end

        LP_ERA4K_COMMAND,LP_ERA32K_COMMAND,LP_ERA64K_COMMAND,LP_4BYTE_ERA64K_COMMAND:
        begin
          if((!wel) || wip) begin
            $display("************************************************************");
            $display("**** Error erase command ,wip no rdy or no WREN command ****");
            $display("************************************************************");
            $finish;
          end
          erase_flg = 1;
          if(flash_cmd == LP_4BYTE_ERA64K_COMMAND) begin
            s_addr_4byte_cmd = 1;
          end
          receive_addr;
        end

        LP_WREN_COMMAND:
        begin
          set_wel;
        end

        LP_RDSR_COMMAND:
        begin
          rd_status;
        end

        LP_ENHANCE_VOLAT_COMMAND:
        begin
          set_enhance_volat_register;
        end

        LP_VOLAT_COMMAND:
        begin
          set_volat_register;
        end

        LP_ENTER_ADDR32B_COMMAND:
        begin
          set_addr_32b;
        end

        LP_EXIT_ADDR32B_COMMAND:
        begin
          exit_addr_32b;
        end

        default : 
        begin
          $display("************************************************************");
          $display("*************** RECEIVE NOT SUPPORT COMMAND  ***************");
          $display("************************************************************");
          $finish;
        end
      endcase
    end

    begin
      @(posedge i_cs);
      disable receive_cmd_body;
    end
  join_any

end
endtask

task receive_addr;
begin:receive_addr_body

  fork
    begin
      if(s_addr_4byte_en || s_addr_4byte_cmd) begin
        @(negedge w_rx_vld);
        flash_addr[31:24] = w_rx_data;
      end
      else begin
        flash_addr[31:24] = 'd0;
      end
      @(negedge w_rx_vld);
      flash_addr[23:16] = w_rx_data;
      @(negedge w_rx_vld);
      flash_addr[15:8] = w_rx_data;
      @(negedge w_rx_vld);
      flash_addr[7:0] = w_rx_data;
      s_addr_4byte_cmd = 0;
      
      if(rd_flg) begin
        send_dat(flash_addr - MIN_USE_ADDR);
      end
      else if(wr_flg) begin
        save_dat(flash_addr - MIN_USE_ADDR);
      end
      else if(erase_flg) begin
        erase_wait;
      end
      else begin
      end
    end

    begin
      @(posedge i_cs);
      disable receive_addr_body;
    end
  join_any

end
endtask

task save_dat(input [LP_FLASH_ADDR_DW-1 :0] addr);
begin:save_dat_body
  integer code;

  -> wip_pos;
  fork
    begin
      forever begin
        @(negedge w_rx_vld);
        rx_cnt <= rx_cnt + 'd1;
        code = $fseek(fd, addr, 0);
        if (code != 0)
        begin
            $display("**************************************************************");
            $display("%m: at time %t ERROR: fseek to %d failed", $time, addr);
            $display("**************************************************************");
            $finish;
        end

        $fwrite(fd, "%z", w_rx_data);
        addr = addr + 1;
      end
    end

    begin
      @(posedge i_cs);
      -> st_pre;
      rx_cnt <= 'd0;
      wr_flg = 'd0;
      disable save_dat_body;
    end
  join_any

end
endtask

task send_dat(input [LP_FLASH_ADDR_DW-1 :0] addr);
begin:send_dat_body
  integer code;
  reg [1023:0] msg;

  if(flash_cmd == LP_FAST_READ_COMMAND) begin
    repeat(dummy_cycle) begin
      @(posedge i_sck);
    end
  end
  w_tx_en <= 'd1;

  fork
    begin
      forever begin

        code = $fseek(fd, addr, 0);
        if (code != 0)
        begin
            $display("**************************************************************");
            $display("%m: at time %t ERROR: fseek to %d failed", $time, addr);
            $display("**************************************************************");
            $finish;
        end
//        code = $fscanf(fd, "%z", w_tx_data);
        code = $fread(w_tx_data, fd);
        if (code != 1)
        begin
            if ($ferror(fd,msg) != 0)
            begin
                $display("**************************************************************");
                $display("%m: at time %t ERROR: fscanf failed at %d", $time, addr);
                $display("**************************************************************");
                $display(msg);
                $finish;
            end
            else
                w_tx_data = 'hx;
        end

        w_tx_vld <= 'd1;
        @(posedge clk);
        w_tx_vld <= 'd0;
        addr = addr + 1;
        tx_cnt <= tx_cnt + 'd1;
        @(posedge w_tx_rdy);

      end
    end

    begin
      @(posedge i_cs);
      w_tx_en <= 'd0;
      tx_cnt <= 'd0;
      rd_flg = 'd0;
      disable send_dat_body;
    end

  join_any

end
endtask

task set_wel;
  @(posedge i_cs);
  -> wel_pos;
endtask

task erase_wait;
  @(posedge i_cs);
  erase_flg = 'd0;
  -> wip_pos;
  -> st_pre;
endtask

task rd_status;
begin:rd_status_body

  w_tx_en <= 'd1;
  fork
    begin
      forever begin
        w_tx_data <= flash_status_register;
        w_tx_vld  <= 'd1;
        @(posedge clk);
        w_tx_vld <= 'd0;
        @(posedge w_tx_rdy);
      end
    end

    begin
      @(posedge i_cs);
      w_tx_en <= 'd0;
      disable rd_status_body;
    end
  join_any

end
endtask

task set_enhance_volat_register;
begin:set_enhance_volat_register_body

  @(negedge w_rx_vld);
  enhance_volat_register = w_rx_data;
  enable_hold = w_rx_data[4];
  if(SIO_DW==4) begin
    if((!w_rx_data[7]) && w_rx_data[4]) begin
      $display("**************************************************************");
      $display("******** Error,quad mode need disable Reset/Hold pin *********");
      $display("**************************************************************");
      $finish;
    end
    w_multi_io_en = ~w_rx_data[7];
  end
  else if(SIO_DW==2) begin
    w_multi_io_en = ~w_rx_data[6];
  end
  @(posedge i_cs);
  -> st_pre;
//  disable set_enhance_volat_register_body;

end
endtask

task set_volat_register;
begin:set_volat_register_body

  @(negedge w_rx_vld);
  volat_register = w_rx_data;
  if(w_rx_data[7:4]=='d0) begin
    dummy_cycle = 4'b1111;
  end
  else begin
    dummy_cycle = w_rx_data[7:4];
  end
  @(posedge i_cs);
  -> st_pre;
//  disable set_volat_register_body;

end
endtask

task set_addr_32b;
  s_addr_4byte_en = 1;
  @(posedge i_cs);
endtask

task exit_addr_32b;
  s_addr_4byte_en = 0;
  @(posedge i_cs);
endtask

initial begin
  #1;
  forever @(wel_pos) begin
    wel=1;
    @st_pre;
    case(flash_cmd)
      LP_ENHANCE_VOLAT_COMMAND,LP_VOLAT_COMMAND:
      begin
        @(posedge clk);
      end

      LP_PP_COMMAND,LP_4BYTE_PROGRAM_COMMAND:
      begin
        repeat(LP_PP_WAIT_TIME) begin
          @(posedge clk);
        end
      end

      LP_ERA4K_COMMAND:
      begin
        repeat(LP_ERA4K_WAIT_TIME) begin
          @(posedge clk);
        end
      end

      LP_ERA32K_COMMAND:
      begin
        repeat(LP_ERA32K_WAIT_TIME) begin
          @(posedge clk);
        end
      end

      LP_ERA64K_COMMAND,LP_4BYTE_ERA64K_COMMAND:
      begin
        repeat(LP_ERA64K_WAIT_TIME) begin
          @(posedge clk);
        end
      end

      default : 
      begin
        #0;
      end
    endcase
    wel=0;
  end
end

initial begin
  #1;
  forever @(wip_pos) begin
    wip=1;
    case(flash_cmd)
      LP_PP_COMMAND,LP_4BYTE_PROGRAM_COMMAND:
      begin
        repeat(LP_PP_WAIT_TIME) begin
          @(posedge clk);
        end
      end

      LP_ERA4K_COMMAND:
      begin
        repeat(LP_ERA4K_WAIT_TIME) begin
          @(posedge clk);
        end
      end

      LP_ERA32K_COMMAND:
      begin
        repeat(LP_ERA32K_WAIT_TIME) begin
          @(posedge clk);
        end
      end

      LP_ERA64K_COMMAND,LP_4BYTE_ERA64K_COMMAND:
      begin
        repeat(LP_ERA64K_WAIT_TIME) begin
          @(posedge clk);
        end
      end

      default : 
      begin
        #0;
      end
    endcase
    wip=0;
  end
end

spi_slave_v3
#(
     .CPOL       ( 0        ),//clk default level
     .CPHA       ( 0        ),//data sample edge,0:first edge capture,1:first edge launch
     .SIO_TYPE   ( SIO_TYPE ),//support "IO","normal"
     .SIO_DW     ( SIO_DW   ),
     .TX_DATA_DW ( 8        ),
     .RX_DATA_DW ( 8        ),
     .MSB        ( 1        ) 
)
u_spi
(
     .clk           ( clk         ),//[ I] ,          1-bit
     .rst           ( rst         ),//[ I] ,          1-bit

     .i_multi_io_en ( w_multi_io_en ),//[ I] ,          1-bit: real-time
     .i_tx_en       ( w_tx_en       ),//[ I] ,          1-bit: real-time
     .o_spi_busy    ( w_spi_busy    ),//[ O] ,          1-bit
     .o_eof         ( w_eof         ),//[ O] ,          1-bit
     .i_tx_vld      ( w_tx_vld      ),//[ I] ,          1-bit
     .i_tx_data     ( w_tx_data     ),//[ I] , TX_DATA_DW-bit
     .o_tx_rdy      ( w_tx_rdy      ),//[ O] ,          1-bit
     .o_rx_vld      ( w_rx_vld      ),//[ O] ,          1-bit
     .o_rx_data     ( w_rx_data     ),//[ O] , RX_DATA_DW-bit

     .i_sck         ( i_sck         ),//[ I] ,          1-bit
     .i_cs          ( i_cs          ),//[ I] ,          1-bit
     .io_sio        ( io_sio      ) //[IO] ,     SIO_DW-bit
);

endmodule
