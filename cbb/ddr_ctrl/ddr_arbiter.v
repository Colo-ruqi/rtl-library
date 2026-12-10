module ddr_arbiter 
#(
  parameter          WR_MODE        = "block"                , //support "block" ,"break" 
  parameter          RD_MODE        = "block"                , //support "block" ,"break" 
  parameter          WR_TIME_MODE   = "cycle"                , //support "time",unit:ns
                                                               //or "cycle" 
  parameter          UI_PRD         = 10                     , //unit:ns
  parameter          WR_WAIT_TIME   = 1000                   , //unit:ns or cycle
  parameter          WR_USER_NUM    = 3                      , 
  parameter          RD_USER_NUM    = 1                      , 
  parameter          USER_NUM       = WR_USER_NUM+RD_USER_NUM, 
  parameter          USER_NUM_DW    = $clog2(USER_NUM)       , 
  parameter          WAIT_END_CYCLE = 1                       
)
(
//system signals
  input                                            clk                    , 
  input                                            rst                    , 

  input                [USER_NUM    -1:0]          i_usr_cmd_done         , 
  input                [USER_NUM    -1:0]          i_usr_cmd_busy         , 
  input                [USER_NUM    -1:0]          i_usr_cmd_empty        , 
  input                [USER_NUM    -1:0]          i_usr_cmd_prog_full    , 
  input                [WR_USER_NUM -1:0]          i_usr_data_empty       , 
  input                [WR_USER_NUM -1:0]          i_usr_data_prog_full   , 
  input                [USER_NUM    -1:0]          i_usr_priority_raise   , 

  input                                            i_ddr_rd_done          , 
  output reg           [USER_NUM    -1:0]          o_ddr_ch_en            , 
  output reg           [USER_NUM_DW -1:0]          o_ddr_ch_num           , 
  output reg           [USER_NUM    -1:0]          o_arbit_grant          , 
  output reg                                       o_rd_grant             , 
  output reg                                       o_arbit_done
); 

//-----------------------------------------------------------------------------------//
//Parameter definitions
//-----------------------------------------------------------------------------------//
localparam          LP_LEVEL_W        = 8                  ; 
localparam          LP_USR_NUM_W      = $clog2(USER_NUM); 
localparam          LP_WAIT_NUM       = (WR_TIME_MODE == "cycle") ? WR_WAIT_TIME : (WR_WAIT_TIME/UI_PRD); 

localparam          IDLE              = 0                  ; 
localparam          FSM_COMPARE_LEVEL = 1                  ; 
localparam          FSM_GRANTING      = 2                  ; 
localparam          FSM_WAIT1         = 3                  ; 
localparam          FSM_WAIT2         = 4                  ; 
localparam          FSM_WAIT3         = 5                  ; 
localparam          FSM_NUM           = 6                  ; 
localparam          LP_FSM_DW         = $clog2(FSM_NUM)    ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [LP_LEVEL_W   -1:0]          s_usr_level_mask  [0:USER_NUM-1]       ; 
reg           [LP_USR_NUM_W -1:0]          s_usr_cnt                           = 'd0 ; 
reg           [LP_USR_NUM_W -1:0]          s_max_ch_num                        = 'd0 ; 
reg           [LP_LEVEL_W   -1:0]          s_max_level                         = 'd0 ; 
reg           [USER_NUM  -1:0]          s_cmd_rdy                           = 'd0 ; 
reg           [USER_NUM  -1:0]          s_need_arbit                        = 'd0 ; 
reg           [LP_FSM_DW    -1:0]          s_fsm_cur                           = 'd0 ; 
reg           [LP_FSM_DW    -1:0]          s_fsm_nxt                           = 'd0 ; 
reg           [4              :0]          s_wait_cnt                          = 'd0 ; 
reg                                        s_rd_pause                          = 'd0 ; 
reg                                        s_wr_pause                          = 'd0 ; 
reg           [19             :0]          s_wr_empty_cnt                      = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire          [USER_NUM -1:0]          s_wr_data_empty                        ; 
wire          [USER_NUM -1:0]          s_wr_cmd_empty                         ; 
wire          [USER_NUM -1:0]          s_wr_cmd_busy                          ; 
wire          [USER_NUM -1:0]          s_wr_prior_raise                       ; 
wire          [USER_NUM -1:0]          s_wr_cmd_prog_full                     ; 
wire          [USER_NUM -1:0]          s_wr_data_prog_full                    ; 
wire          [USER_NUM -1:0]          s_rd_cmd_empty                         ; 
wire          [USER_NUM -1:0]          s_rd_cmd_busy                          ; 
wire          [USER_NUM -1:0]          s_rd_prior_raise                       ; 
wire          [USER_NUM -1:0]          s_rd_cmd_prog_full                     ; 
wire          [USER_NUM -1:0]          prior_level0                           ; 
wire          [USER_NUM -1:0]          prior_level1                           ; 
wire          [USER_NUM -1:0]          prior_level2                           ; 
wire          [USER_NUM -1:0]          prior_level3                           ; 
wire          [USER_NUM -1:0]          prior_level4                           ; 
wire          [USER_NUM -1:0]          prior_level5                           ; 
wire          [USER_NUM -1:0]          prior_level6                           ; 
wire          [USER_NUM -1:0]          prior_level7                           ; 
wire          [LP_LEVEL_W  -1:0]          s_usr_level          [0:USER_NUM-1] ; 
wire          [USER_NUM -1:0]          s_cmd_rdy_net                          ; 

//-----------------------------------------------------------------------------------//
//Logic
//-----------------------------------------------------------------------------------//

//[USER_NUM]
assign  s_wr_data_empty     = {{RD_USER_NUM{1'b1}}, i_usr_data_empty};
assign  s_wr_cmd_empty      = {{RD_USER_NUM{1'b1}}, i_usr_cmd_empty[0 +: WR_USER_NUM]};
assign  s_wr_cmd_busy       = {{RD_USER_NUM{1'b0}}, i_usr_cmd_busy [0 +: WR_USER_NUM]};
assign  s_wr_prior_raise    = {{RD_USER_NUM{1'b0}}, i_usr_priority_raise[0 +: WR_USER_NUM]};
assign  s_wr_cmd_prog_full  = {{RD_USER_NUM{1'b0}}, i_usr_cmd_prog_full [0 +: WR_USER_NUM]};
assign  s_wr_data_prog_full = {{RD_USER_NUM{1'b0}}, i_usr_data_prog_full[0 +: WR_USER_NUM]};

assign  s_rd_cmd_empty     = {i_usr_cmd_empty[USER_NUM-1       -: RD_USER_NUM], {WR_USER_NUM{1'b1}}};
assign  s_rd_cmd_busy      = {i_usr_cmd_busy [USER_NUM-1       -: RD_USER_NUM], {WR_USER_NUM{1'b0}}};
assign  s_rd_prior_raise   = {i_usr_priority_raise[USER_NUM-1  -: RD_USER_NUM], {WR_USER_NUM{1'b0}}};
assign  s_rd_cmd_prog_full = {i_usr_cmd_prog_full [USER_NUM-1  -: RD_USER_NUM], {WR_USER_NUM{1'b0}}};

genvar i;
generate
  for(i = 0 ; i < USER_NUM; i = i + 1) begin : prior_level

    //[USER_NUM]
    assign  prior_level0[i] = ((~s_wr_cmd_empty[i] | s_wr_cmd_busy[i]) & (s_wr_data_empty[i]));
    assign  prior_level1[i] = (~s_rd_cmd_empty[i] | s_rd_cmd_busy[i]) ;
    assign  prior_level2[i] = s_rd_prior_raise[i];
    assign  prior_level3[i] = s_rd_cmd_prog_full[i];
    assign  prior_level4[i] = ((~s_wr_cmd_empty[i] | s_wr_cmd_busy[i]) & (~s_wr_data_empty[i]));
    assign  prior_level5[i] = s_wr_prior_raise[i] & (~s_wr_data_empty[i]);
    assign  prior_level6[i] = s_wr_cmd_prog_full[i] & (~s_wr_data_empty[i]);
    assign  prior_level7[i] = ((~s_wr_cmd_empty[i] | s_wr_cmd_busy[i]) & s_wr_data_prog_full[i]);

    //[LP_LEVEL_W,0,USER_NUM]
    assign  s_usr_level[i] = {prior_level7[i], prior_level6[i], prior_level5[i], prior_level4[i], prior_level3[i], prior_level2[i], prior_level1[i], prior_level0[i]};

    always@(posedge clk)
    begin
      if(rst)
      begin
        s_usr_level_mask[i] <= 'd0;
      end
      else if(o_ddr_ch_en[i] || (s_fsm_cur == FSM_COMPARE_LEVEL))
      begin
        s_usr_level_mask[i] <= 'd0;
      end
      else
      begin
        s_usr_level_mask[i] <= s_usr_level[i];
      end
    end

  end
endgenerate

//[LP_USR_NUM_W]
always@(posedge clk)
begin
  if(rst)
  begin
    s_usr_cnt <= 'd0;
  end
  else if(s_usr_cnt == (USER_NUM-1))
  begin
    s_usr_cnt <= 'd0;
  end
  else
  begin
    s_usr_cnt <= s_usr_cnt + 'd1;
  end
end

always@(posedge clk)
begin
  if(rst)
  begin
    s_max_ch_num <= 'd0;
  end
  else if(s_fsm_cur == FSM_COMPARE_LEVEL)
  begin
    s_max_ch_num <= 'd0;
  end
  //0 ch have the highest priority
  else if(s_usr_level_mask[s_usr_cnt] > s_max_level)
  begin
      s_max_ch_num <= s_usr_cnt;
  end
  else
  begin
    s_max_ch_num <= s_max_ch_num;
  end
end

//[LP_LEVEL_W]
always@(posedge clk)
begin
  if(rst)
  begin
    s_max_level <= 'd0;
  end
  else if(s_fsm_cur == FSM_COMPARE_LEVEL)
  begin
    s_max_level <= 'd0;
  end
  //0 ch have the highest priority
  else if(s_usr_level_mask[s_usr_cnt] > s_max_level)
  begin
    s_max_level <= s_usr_level_mask[s_usr_cnt];
  end
  else
  begin
    s_max_level <= s_max_level;
  end
end

//[USER_NUM]
assign  s_cmd_rdy_net = (i_usr_cmd_busy | (~i_usr_cmd_empty));

always@(posedge clk)
begin
  s_cmd_rdy <= s_cmd_rdy_net;
end

generate
  for(i = 0 ; i < USER_NUM; i = i + 1) begin

    //[USER_NUM]
    always@(posedge clk)
    begin
      if(rst)
      begin
        o_arbit_grant[i] <= 'd0;
      end
      else if(i_usr_cmd_done[i] || s_rd_pause || s_wr_pause)
      begin
        o_arbit_grant[i] <= 'd0;
      end
      else if(s_fsm_cur == FSM_COMPARE_LEVEL)
      begin
        if(s_max_ch_num == i)
        begin
          o_arbit_grant[i] <= 'd1;
        end
        else
        begin
          o_arbit_grant[i] <= 'd0;
        end
      end
      else
      begin
        o_arbit_grant[i] <= o_arbit_grant[i];
      end
    end

    always@(posedge clk)
    begin
      if(rst)
      begin
        o_ddr_ch_en[i] <= 'd0;
      end
      else if((s_fsm_cur == FSM_WAIT3) && ((o_rd_grant && i_ddr_rd_done) || ((!o_rd_grant) && (s_wait_cnt == WAIT_END_CYCLE))))
      begin
        o_ddr_ch_en[i] <= 'd0;
      end
      else if(s_fsm_cur == FSM_COMPARE_LEVEL)
      begin
        if(s_max_ch_num == i)
        begin
          o_ddr_ch_en[i] <= 'd1;
        end
        else
        begin
          o_ddr_ch_en[i] <= 'd0;
        end
      end
      else
      begin
        o_ddr_ch_en[i] <= o_ddr_ch_en[i];
      end
    end

    always@(posedge clk)
    begin
      if(rst)
      begin
        s_need_arbit[i] <= 'd0;
      end
      else 
      begin
//        s_need_arbit <= (|i_usr_cmd_busy) | (~(&i_usr_cmd_empty));
        s_need_arbit[i] <= (!s_cmd_rdy_net[i]) ? 'd0 : (s_cmd_rdy[i] && (s_usr_cnt == i)) ?  'd1 : s_need_arbit[i];
      end
    end

  end
endgenerate

//[USER_NUM_DW]
always@(posedge clk)
begin
  if(rst)
  begin
    o_ddr_ch_num <= 'd0;
  end
  else if((s_fsm_cur == FSM_WAIT3) && ((o_rd_grant && i_ddr_rd_done) || ((!o_rd_grant) && (s_wait_cnt == WAIT_END_CYCLE))))
  begin
    o_ddr_ch_num <= 'd0;
  end
  else if(s_fsm_cur == FSM_COMPARE_LEVEL)
  begin
    o_ddr_ch_num <= s_max_ch_num;
  end
  else
  begin
    o_ddr_ch_num <= o_ddr_ch_num;
  end
end

//[1]
always@(posedge clk)
begin
  if(rst)
  begin
    o_rd_grant <= 'd0;
  end
  else if((s_fsm_cur == FSM_WAIT3) && (o_rd_grant && i_ddr_rd_done))
  begin
    o_rd_grant <= 'd0;
  end
  else if((s_fsm_cur == FSM_COMPARE_LEVEL) && (s_max_ch_num >= WR_USER_NUM))
  begin
    o_rd_grant <= 'd1;
  end
  else
  begin
    o_rd_grant <= o_rd_grant;
  end
end

//[LP_FSM_DW]
always@(posedge clk)
begin
  if(rst)
  begin
    s_fsm_cur <= IDLE;
  end
  else
  begin
    s_fsm_cur <= s_fsm_nxt;
  end
end

always @(*) 
begin
  case(s_fsm_cur)

    IDLE:
    begin
      if(|s_need_arbit)
      begin
        s_fsm_nxt = FSM_COMPARE_LEVEL;
      end
      else begin
        s_fsm_nxt = IDLE;
      end      
    end

    FSM_COMPARE_LEVEL:
    begin
      s_fsm_nxt = FSM_GRANTING;
    end

    FSM_GRANTING:
    begin
      if((|i_usr_cmd_done) || s_rd_pause || s_wr_pause)
      begin
        s_fsm_nxt = FSM_WAIT1;
      end
      else begin
        s_fsm_nxt = FSM_GRANTING;
      end      
    end

    //sync s_ddr_rd_en
    FSM_WAIT1:
    begin
      s_fsm_nxt = FSM_WAIT2;
    end

    //sync s_ddr_rd_count
    FSM_WAIT2:
    begin
      s_fsm_nxt = FSM_WAIT3;
    end

    //sync s_ddr_rd_done,read mode according i_ddr_rd_done to close o_ddr_ch_en to pass last data
    //WAIT_END_CYCLE use for wait o_ddr_ch_en done to pass last data in write mode
    FSM_WAIT3:
    begin
      if((o_rd_grant && i_ddr_rd_done) || ((!o_rd_grant) && (s_wait_cnt == WAIT_END_CYCLE)))
      begin
        s_fsm_nxt = IDLE;
      end
      else begin
        s_fsm_nxt = FSM_WAIT3;
      end      
    end

    default :
    begin
      s_fsm_nxt = IDLE;
    end
  endcase
end

//[5]
always@(posedge clk)
begin
  if(rst)
  begin
    s_wait_cnt <= 'd0;
  end
  else if(s_fsm_cur == FSM_WAIT3)
  begin
    s_wait_cnt <= s_wait_cnt + 'd1;
  end
  else
  begin
    s_wait_cnt <= 'd0;
  end
end


//[1]
generate
  if(RD_MODE == "break")
  begin

    always@(posedge clk)
    begin
      if(o_rd_grant && (s_fsm_cur == FSM_GRANTING))
      begin
        s_rd_pause <= (|prior_level4);
      end
      else
      begin
        s_rd_pause <= 'd0;
      end
    end

  end
  else
  begin
    always@(posedge clk)
    begin
        s_rd_pause <= 'd0;
    end
  end
endgenerate



generate
  if(WR_MODE == "break")
  begin

    always@(posedge clk)
    begin
      s_wr_pause <= (s_wr_empty_cnt == LP_WAIT_NUM);
    end

    //[20]
    always@(posedge clk)
    begin
      if(rst)
      begin
        s_wr_empty_cnt <= 'd0;
      end
//      else if(s_fsm_cur == FSM_WAIT3)
//      begin
//        s_wr_empty_cnt <= 'd0;
//      end
      else if((!o_rd_grant) && (|(o_arbit_grant & s_wr_data_empty)))
      begin
        s_wr_empty_cnt <= s_wr_empty_cnt + 'd1;
      end
      else
      begin
        s_wr_empty_cnt <= 'd0;
      end
    end
    
  end
  else
  begin
    always@(posedge clk)
    begin
        s_wr_pause <= 'd0;
    end
  end
endgenerate

//[1]
always@(posedge clk)
begin
  o_arbit_done <= (s_fsm_cur == FSM_COMPARE_LEVEL);
end

endmodule
