`timescale 1ps/1ps
module ddr_process#(
  parameter          WR_MODE                = "block"                , //support "block" ,"break" 
  parameter          RD_MODE                = "block"                , //support "block" ,"break" 
  parameter          WR_TIME_MODE           = "cycle"                , //break write process select
                                                                       //support "time" unit:ns ,or "cycle" 
  parameter          WR_WAIT_TIME           = 1000                   , //break write process time,unit:ns or cycle
  parameter          WR_USER_NUM            = 2                      , 
  parameter          RD_USER_NUM            = 2                      , 
  parameter          USER_NUM               = WR_USER_NUM+RD_USER_NUM, 
  parameter          CMD_MODE               = "SINGLE"               , //support "SINGLE","STORE"
  parameter          WR_DATA_WIDTH          = 256                    , 
  parameter          RD_DATA_WIDTH          = 256                    , 
  parameter          START_ADDR_W           = 16                     , 
  parameter          SKIP_ADDR_W            = 16                     , 
  parameter          BURST_LEN_W            = 32                     , 
  parameter          BURST_NUM_W            = 16                     , 
  parameter          CMD_FIFO_DEPTH         = 512                    , 
  parameter          CMD_FIFO_PROG_FULL     = 3                      , //cmd arbit level up num
  parameter          WR_DATA_FIFO_DEPTH     = 2048                   , //usr write port depth
  parameter          WR_DATA_FIFO_PROG_FULL = WR_DATA_FIFO_DEPTH/2   ,
  parameter          RD_DATA_FIFO_DEPTH     = 2048                   , //usr read port depth
  parameter          RD_DATA_FIFO_RDY_NUM   = RD_DATA_FIFO_DEPTH/2   , //user_rd_data_rdy=1 when fifo save RD_DATA_FIFO_RDY_NUM num
  parameter          RD_DATA_FIFO_PROG_FULL = RD_DATA_FIFO_DEPTH*7/8 ,

  parameter          UI_PRD                 = 10                     , //ui_clk period,unit:ns
  parameter          DDR_DATA_WIDTH         = 256                    , 
  parameter          ADDR_STEP              = 8                      , 
  parameter          DATA_END_TYPE          = 1                      , 
  parameter          ADDR_W                 = 32                     , 
  parameter          WAIT_END_CYCLE         = 1
)
(
  //----------------------------
  //-  user interface signals  -
  //----------------------------
  input                [USER_NUM                  -1:0]          user_clk_i           , 
  input                [USER_NUM                  -1:0]          user_rst_i           , 

  input                [USER_NUM                  -1:0]          user_cmd_en          , 
  input                [BURST_LEN_W*USER_NUM      -1:0]          user_burst_length    , 
  input                [BURST_NUM_W*USER_NUM      -1:0]          user_burst_num       , 
  input                [START_ADDR_W*USER_NUM     -1:0]          user_start_addr      , 
  input                [SKIP_ADDR_W*USER_NUM      -1:0]          user_skip_addr       , 
  output               [USER_NUM                  -1:0]          user_cmd_tready      , 
  output               [USER_NUM                  -1:0]          user_done            , 
  output               [USER_NUM                  -1:0]          user_dat_prog_full   , 

  input                [WR_USER_NUM               -1:0]          user_data_wr_en      , 
  input                [WR_DATA_WIDTH*WR_USER_NUM -1:0]          user_wr_data         , 

  input                [RD_USER_NUM               -1:0]          user_data_rd_en      , 
  output               [RD_USER_NUM               -1:0]          user_data_rd_empty   , 
  output               [RD_USER_NUM               -1:0]          user_rd_data_rdy     , 
  output               [RD_USER_NUM               -1:0]          user_rd_data_vld     , 
  output               [RD_DATA_WIDTH*RD_USER_NUM -1:0]          user_rd_data         , 
  //----------------------------
  //-  ddr interface           -
  //----------------------------
  input                                                          ddr_clk_i            , 
  input                                                          ddr_rst_i            , 
  output reg                                                     ddr_en               , 
  output reg           [2                           :0]          ddr_cmd              , 
  output reg           [ADDR_W                    -1:0]          ddr_addr             , 
  input                                                          ddr_rdy              , 
  input                                                          ddr_wdf_rdy          , 

  output reg                                                     ddr_wdata_vld        , 
  output reg                                                     ddr_wdata_end        , 
  output reg           [DDR_DATA_WIDTH            -1:0]          ddr_wdata            , 
  output reg           [DDR_DATA_WIDTH/8          -1:0]          ddr_mask             , 

  input                                                          ddr_rdata_vld        , 
  input                [DDR_DATA_WIDTH            -1:0]          ddr_rdata            , 
  input                                                          ddr_rdata_end         
);
//-----------------------------------------------------------------------------------//
//Parameter definitions
//-----------------------------------------------------------------------------------//
localparam          LP_USER_NUM_DW = $clog2(USER_NUM); 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [7                :0]          s_ddr_rd_count                      = 'd0 ; 
reg                                          s_ddr_rd_done                       = 'd0 ; 
reg           [RD_USER_NUM    -1:0]          w_ddr_rdata_vld                     = 'd0 ; 
reg           [RD_USER_NUM    -1:0]          w_ddr_rdata_end                     = 'd0 ; 
reg           [DDR_DATA_WIDTH -1:0]          w_ddr_rdata       [0:RD_USER_NUM-1]       ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire          [USER_NUM         -1:0]          w_usr_cmd_done                           ; 
wire          [USER_NUM         -1:0]          w_usr_cmd_busy                           ; 
wire          [USER_NUM         -1:0]          w_usr_cmd_empty                          ; 
wire          [USER_NUM         -1:0]          w_usr_cmd_prog_full                      ; 
wire          [WR_USER_NUM      -1:0]          w_usr_data_empty                         ; 
wire          [WR_USER_NUM      -1:0]          w_usr_data_prog_full                     ; 
wire          [USER_NUM         -1:0]          w_usr_priority_raise                     ; 

wire          [USER_NUM         -1:0]          w_ddr_ch_en                              ; 
wire          [USER_NUM         -1:0]          w_arbit_grant                            ; 
wire                                           w_rd_grant                               ; 
wire                                           w_arbit_done                             ; 

wire          [USER_NUM         -1:0]          w_ddr_en                                 ; 
wire          [2                  :0]          w_ddr_cmd              [0:USER_NUM-1]    ; 
wire          [ADDR_W           -1:0]          w_ddr_addr             [0:USER_NUM-1]    ; 

wire          [WR_USER_NUM      -1:0]          w_ddr_wdata_vld                          ; 
wire          [DDR_DATA_WIDTH   -1:0]          w_ddr_wdata            [0:WR_USER_NUM-1] ; 
wire          [WR_USER_NUM      -1:0]          w_ddr_wdata_end                          ; 
wire          [DDR_DATA_WIDTH/8 -1:0]          w_ddr_mask             [0:WR_USER_NUM-1] ; 
wire                                           s_ddr_rd_en                              ; 
wire          [LP_USER_NUM_DW   -1:0]          s_ch_num                                 ; 

//-----------------------------------------------------------------------------------//
//Logic Function
//-----------------------------------------------------------------------------------//
genvar i;
generate
for(i=0;i<WR_USER_NUM;i=i+1)
begin : wr_loop

  ddr_user_wr_if
  #(
     .CMD_MODE            ( CMD_MODE               ),//support "SINGLE","STORE"
     .ADDR_STEP           ( ADDR_STEP              ),
     .DATA_END_TYPE       ( DATA_END_TYPE          ),
     .DATA_WIDTH          ( WR_DATA_WIDTH          ),
     .DDR_DATA_WIDTH      ( DDR_DATA_WIDTH         ),
     .BURST_LEN_W         ( BURST_LEN_W            ),
     .BURST_NUM_W         ( BURST_NUM_W            ),
     .ADDR_W              ( ADDR_W                 ),
     .START_ADDR_W        ( START_ADDR_W           ),
     .SKIP_ADDR_W         ( SKIP_ADDR_W            ),
     .DATA_FIFO_DEPTH     ( WR_DATA_FIFO_DEPTH     ),//usr write port depth
     .CMD_FIFO_DEPTH      ( CMD_FIFO_DEPTH         ),
     .CMD_FIFO_PROG_FULL  ( CMD_FIFO_PROG_FULL     ),//cmd accumulate number
     .DATA_FIFO_PROG_FULL ( WR_DATA_FIFO_PROG_FULL ) 
  )
  u_ddr_user_wr_if
  (
    // user interface
     .user_clk_i             ( user_clk_i[i]                                   ),//[ I] ,                1-bit
     .user_rst_i             ( user_rst_i[i]                                   ),//[ I] ,                1-bit
  
     .user_cmd_en            ( user_cmd_en[i]                                  ),//[ I] ,                1-bit
     .user_burst_length      ( user_burst_length[(i*BURST_LEN_W)+:BURST_LEN_W] ),//[ I] ,      BURST_LEN_W-bit
     .user_burst_num         ( user_burst_num[(i*BURST_NUM_W)+:BURST_NUM_W]    ),//[ I] ,      BURST_NUM_W-bit
     .user_start_addr        ( user_start_addr[(i*START_ADDR_W)+:START_ADDR_W] ),//[ I] ,     START_ADDR_W-bit
     .user_skip_addr         ( user_skip_addr[(i*SKIP_ADDR_W)+:SKIP_ADDR_W]    ),//[ I] ,      SKIP_ADDR_W-bit
     .user_cmd_tready        ( user_cmd_tready[i]                              ),//[ O] ,                1-bit
     .user_done              ( user_done[i]                                    ),//[ O] ,                1-bit
     .user_data_wr_en        ( user_data_wr_en[i]                              ),//[ I] ,                1-bit
     .user_wr_data           ( user_wr_data[(i*WR_DATA_WIDTH)+:WR_DATA_WIDTH]  ),//[ I] ,       DATA_WIDTH-bit
     .user_dat_prog_full     ( user_dat_prog_full[i]                           ),//[ O] ,                1-bit
  	
    // arbiter interface
     .ddr_clk_i              ( ddr_clk_i                                       ),//[ I] ,                1-bit
     .ddr_rst_i              ( ddr_rst_i                                       ),//[ I] ,                1-bit

     .ddr_en                 ( w_ddr_en[i]                                     ),//[ O] ,                1-bit
     .ddr_cmd                ( w_ddr_cmd[i]                                    ),//[ O] ,                3-bit
     .ddr_addr               ( w_ddr_addr[i]                                   ),//[ O] ,           ADDR_W-bit
     .ddr_wdata_vld          ( w_ddr_wdata_vld[i]                              ),//[ O] ,                1-bit
     .ddr_wdata              ( w_ddr_wdata[i]                                  ),//[ O] ,   DDR_DATA_WIDTH-bit
     .ddr_wdata_end          ( w_ddr_wdata_end[i]                              ),//[ O] ,                1-bit
     .ddr_mask               ( w_ddr_mask[i]                                   ),//[ O] , DDR_DATA_WIDTH/8-bit

     .ddr_rdy                ( ddr_rdy                                         ),//[ I] ,                1-bit
     .ddr_wdf_rdy            ( ddr_wdf_rdy                                     ),//[ I] ,                1-bit
  
     .arbiter_done           ( w_arbit_done                                    ),//[ I] ,                1-bit
     .arbiter_grant          ( w_arbit_grant[i]                                ),//[ I] ,                1-bit
     .arbiter_cmd_busy       ( w_usr_cmd_busy[i]                               ),//[ O] ,                1-bit
     .arbiter_cmd_done       ( w_usr_cmd_done[i]                               ),//[ O] ,                1-bit
     .arbiter_cmd_empty      ( w_usr_cmd_empty[i]                              ),//[ O] ,                1-bit
     .arbiter_cmd_prog_full  ( w_usr_cmd_prog_full[i]                          ),//[ O] ,                1-bit
     .arbiter_data_empty     ( w_usr_data_empty[i]                             ),//[ O] ,                1-bit
     .arbiter_data_prog_full ( w_usr_data_prog_full[i]                         ),//[ O] ,                1-bit
     .arbiter_priority_raise ( w_usr_priority_raise[i]                         ) //[ O] ,                1-bit
  );

end
endgenerate

generate
for(i=WR_USER_NUM;i<USER_NUM;i=i+1)
begin : rd_loop

  ddr_user_rd_if
  #(
       .CMD_MODE            ( CMD_MODE               ),//support "SINGLE","STORE"
       .ADDR_STEP           ( ADDR_STEP              ),
       .DATA_WIDTH          ( RD_DATA_WIDTH          ),
       .DDR_DATA_WIDTH      ( DDR_DATA_WIDTH         ),
       .BURST_LEN_W         ( BURST_LEN_W            ),
       .BURST_NUM_W         ( BURST_NUM_W            ),
       .ADDR_W              ( ADDR_W                 ),
       .START_ADDR_W        ( START_ADDR_W           ),
       .SKIP_ADDR_W         ( SKIP_ADDR_W            ),
       .DATA_FIFO_DEPTH     ( RD_DATA_FIFO_DEPTH     ),//usr read port depth
       .DATA_FIFO_RDY_NUM   ( RD_DATA_FIFO_RDY_NUM   ),//user_rd_data_rdy=1 when fifo save DATA_FIFO_RDY_NUM num
       .DATA_FIFO_PROG_FULL ( RD_DATA_FIFO_PROG_FULL ),//user_tready = 0 when fifo save num large DATA_FIFO_PROG_FULL
       .CMD_FIFO_DEPTH      ( CMD_FIFO_DEPTH         ),
       .CMD_FIFO_PROG_FULL  ( CMD_FIFO_PROG_FULL     ) 
  )
  u_ddr_user_rd_if
  (
    // user interface
       .user_clk_i             ( user_clk_i[i]                                                ),//[ I] ,              1-bit
       .user_rst_i             ( user_rst_i[i]                                                ),//[ I] ,              1-bit
  
       .user_cmd_en            ( user_cmd_en[i]                                               ),//[ I] ,              1-bit
       .user_burst_length      ( user_burst_length[(i*BURST_LEN_W)+:BURST_LEN_W]              ),//[ I] ,    BURST_LEN_W-bit
       .user_burst_num         ( user_burst_num[(i*BURST_NUM_W)+:BURST_NUM_W]                 ),//[ I] ,    BURST_NUM_W-bit
       .user_start_addr        ( user_start_addr[(i*START_ADDR_W)+:START_ADDR_W]              ),//[ I] ,   START_ADDR_W-bit
       .user_skip_addr         ( user_skip_addr[(i*SKIP_ADDR_W)+:SKIP_ADDR_W]                 ),//[ I] ,    SKIP_ADDR_W-bit
       .user_cmd_tready        ( user_cmd_tready[i]                                           ),//[ O] ,              1-bit
       .user_done              ( user_done[i]                                                 ),//[ O] ,              1-bit
  
       .user_data_rd_en        ( user_data_rd_en[i-WR_USER_NUM]                               ),//[ I] ,              1-bit
       .user_data_rd_empty     ( user_data_rd_empty[i-WR_USER_NUM]                            ),//[ O] ,              1-bit
       .user_rd_data_rdy       ( user_rd_data_rdy[i-WR_USER_NUM]                              ),//[ O] ,              1-bit
       .user_rd_data_vld       ( user_rd_data_vld[i-WR_USER_NUM]                              ),//[ O] ,              1-bit
       .user_rd_data           ( user_rd_data[((i-WR_USER_NUM)*RD_DATA_WIDTH)+:RD_DATA_WIDTH] ),//[ O] ,     DATA_WIDTH-bit
       .user_dat_prog_full     ( user_dat_prog_full[i]                                        ),//[ O] ,              1-bit
  	
    // arbiter interface
       .ddr_clk_i              ( ddr_clk_i                                                    ),//[ I] ,              1-bit
       .ddr_rst_i              ( ddr_rst_i                                                    ),//[ I] ,              1-bit
  
       .ddr_en                 ( w_ddr_en[i]                                                  ),//[ O] ,              1-bit
       .ddr_cmd                ( w_ddr_cmd[i]                                                 ),//[ O] ,              3-bit
       .ddr_addr               ( w_ddr_addr[i]                                                ),//[ O] ,         ADDR_W-bit
  
       .ddr_rdy                ( ddr_rdy                                                      ),//[ I] ,              1-bit
  
       .ddr_rdata_vld          ( w_ddr_rdata_vld[i-WR_USER_NUM]                               ),//[ I] ,              1-bit
       .ddr_rdata              ( w_ddr_rdata[i-WR_USER_NUM]                                   ),//[ I] , DDR_DATA_WIDTH-bit
       .ddr_rdata_end          ( w_ddr_rdata_end[i-WR_USER_NUM]                               ),//[ I] ,              1-bit
  
       .arbiter_done           ( w_arbit_done                                                 ),//[ I] ,              1-bit
       .arbiter_grant          ( w_arbit_grant[i]                                             ),//[ I] ,              1-bit
       .arbiter_cmd_busy       ( w_usr_cmd_busy[i]                                            ),//[ O] ,              1-bit
       .arbiter_cmd_done       ( w_usr_cmd_done[i]                                            ),//[ O] ,              1-bit
       .arbiter_cmd_empty      ( w_usr_cmd_empty[i]                                           ),//[ O] ,              1-bit
       .arbiter_cmd_prog_full  ( w_usr_cmd_prog_full[i]                                       ),//[ O] ,              1-bit
       .arbiter_priority_raise ( w_usr_priority_raise[i]                                      ) //[ O] ,              1-bit
  );

end
endgenerate

ddr_arbiter #(
     .WR_MODE        ( WR_MODE        ),//support "block" ,"break" 
     .RD_MODE        ( RD_MODE        ),//support "block" ,"break" 
     .WR_TIME_MODE   ( WR_TIME_MODE   ),//support "time",unit:ns
                                        //or "cycle" 
     .UI_PRD         ( UI_PRD         ),//unit:ns
     .WR_WAIT_TIME   ( WR_WAIT_TIME   ),//unit:ns or cycle
     .WR_USER_NUM    ( WR_USER_NUM    ),
     .RD_USER_NUM    ( RD_USER_NUM    ),
     .WAIT_END_CYCLE ( WAIT_END_CYCLE ) 
)
u_ddr_arbiter
(
     .clk                  ( ddr_clk_i            ),//[ I] ,           1-bit
     .rst                  ( ddr_rst_i            ),//[ I] ,           1-bit

     .i_usr_cmd_done       ( w_usr_cmd_done       ),//[ I] ,    USER_NUM-bit
     .i_usr_cmd_busy       ( w_usr_cmd_busy       ),//[ I] ,    USER_NUM-bit
     .i_usr_cmd_empty      ( w_usr_cmd_empty      ),//[ I] ,    USER_NUM-bit
     .i_usr_cmd_prog_full  ( w_usr_cmd_prog_full  ),//[ I] ,    USER_NUM-bit
     .i_usr_data_empty     ( w_usr_data_empty     ),//[ I] , WR_USER_NUM-bit
     .i_usr_data_prog_full ( w_usr_data_prog_full ),//[ I] , WR_USER_NUM-bit
     .i_usr_priority_raise ( w_usr_priority_raise ),//[ I] ,    USER_NUM-bit

     .i_ddr_rd_done        ( s_ddr_rd_done        ),//[ I] ,           1-bit
     .o_ddr_ch_en          ( w_ddr_ch_en          ),//[ O] ,    USER_NUM-bit
     .o_ddr_ch_num         ( s_ch_num             ),//[ O] , USER_NUM_DW-bit
     .o_arbit_grant        ( w_arbit_grant        ),//[ O] ,    USER_NUM-bit
     .o_rd_grant           ( w_rd_grant           ),//[ O] ,           1-bit
     .o_arbit_done         ( w_arbit_done         ) //[ O] ,           1-bit
); 

//[1]
assign  s_ddr_rd_en = ddr_rdy && (ddr_cmd == 'd1) && ddr_en;

//[8]
always@(posedge ddr_clk_i)
begin
  if(ddr_rst_i)
  begin
    s_ddr_rd_count <= 'd0;
  end
  else if(s_ddr_rd_en && ddr_rdata_vld)
  begin
    s_ddr_rd_count <= s_ddr_rd_count;
  end
  else if(s_ddr_rd_en)
  begin
    s_ddr_rd_count <= s_ddr_rd_count + 'd1;
  end
  else if(ddr_rdata_vld)
  begin
    s_ddr_rd_count <= s_ddr_rd_count - 'd1;
  end
  else
  begin
    s_ddr_rd_count <= s_ddr_rd_count;
  end
end

//[1]
always@(posedge ddr_clk_i)
begin
  s_ddr_rd_done <= (s_ddr_rd_count == 'd0);
end

//generate
//for(i=0;i<USER_NUM;i=i+1)
//begin : grant_gen
//  //[LP_USER_NUM_DW]
//  assign  s_ch_num = (w_ddr_ch_en[i] == 'd1) ? i : 'd0;
//end
//endgenerate

generate
for(i=0;i<RD_USER_NUM;i=i+1)
begin : rd_sel
  //[RD_USER_NUM]
  always@(posedge ddr_clk_i)
  begin
    w_ddr_rdata_vld[i] <= ddr_rdata_vld & w_ddr_ch_en[WR_USER_NUM + i];
    w_ddr_rdata_end[i] <= ddr_rdata_end & w_ddr_ch_en[WR_USER_NUM + i];
  end

  //[DDR_DATA_WIDTH,0,RD_USER_NUM]
  always@(posedge ddr_clk_i)
  begin
//    w_ddr_rdata[i] <= (s_ch_num == (WR_USER_NUM+i)) ? ddr_rdata : w_ddr_rdata[i];
    w_ddr_rdata[i] <= ddr_rdata;
  end
end
endgenerate

always@(posedge ddr_clk_i)
begin
  ddr_en <= |(w_ddr_en & w_ddr_ch_en);
  ddr_cmd <= w_ddr_cmd[s_ch_num];
  ddr_addr <= w_ddr_addr[s_ch_num];
  ddr_wdata_vld <= |(w_ddr_wdata_vld & w_ddr_ch_en[0+:WR_USER_NUM]);
  ddr_wdata_end <= |(w_ddr_wdata_end & w_ddr_ch_en[0+:WR_USER_NUM]);
  ddr_wdata <= w_ddr_wdata[s_ch_num];
  ddr_mask <= w_ddr_mask[s_ch_num];
end

endmodule 
