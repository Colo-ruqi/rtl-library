//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2025/12/05 14:29
//File Name:    async_oversamp4x_top.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
module async_oversamp4x_top
#(
  parameter          P_REF_FREQ   = 300.0, 
  parameter          P_CH_SYNC_EN = 1    ,
  parameter          P_SYNC_DW    = 32   , 
  parameter          P_RXWIDTH    = 2    , 
  parameter          P_DATA_RATE  = 800  , //unit:ps
  parameter          P_DATAWIDTH  = 10    
)
(
  input                                                      i_serdes_clk0      , 
  input                                                      i_serdes_clk90     , 
  input                                                      i_ref_clk          , 
  input                                                      i_ref_clk_rst      , 
  input                [P_RXWIDTH             -1:0]          i_rxd_p            , 
  input                [P_RXWIDTH             -1:0]          i_rxd_n            , 

  input                                                      i_usr_clk          , 
  input                                                      i_usr_clkdiv       , 
  input                                                      i_usr_clkdiv_rst   , 
  input                                                      i_unlock           , //in i_usr_clkdiv domain
  input                [P_SYNC_DW             -1:0]          i_sync_code        , 
  output               [P_RXWIDTH             -1:0]          o_align_lock       , 
  output               [P_RXWIDTH             -1:0]          o_rxdata_vld       , 
  output               [P_RXWIDTH*P_DATAWIDTH -1:0]          o_rxdata           , 
  output               [1                       :0]          o_dfx_status
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam  real    LP_DATA_RATE_RE   = P_DATA_RATE                    ; 
localparam  real    LP_DAT_SHIFT_TIME = LP_DATA_RATE_RE/4              ; 
localparam  real    LP_REF_FREQ_RE    = P_REF_FREQ                     ; 
localparam  real    LP_IDLY_PRECI     = 10**6/64/LP_REF_FREQ_RE        ; 
localparam          LP_IDLY_TAP_M     = 0                              ; 
localparam  integer LP_IDLY_TAP_S     = LP_DAT_SHIFT_TIME/LP_IDLY_PRECI;//integer equal round func

localparam          LP_FIFO_DEPTH     = 32                              ; 
localparam          LP_FIFO_COUNT     = $clog2(LP_FIFO_DEPTH)+1         ; 

localparam          LP_REG_DEPTH  = 2 ; //recommend larger 1

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg                                                    s_clk_div_advance                    = 'd0 ; 
reg                                                    s_clk_div_cdc                        = 'd0 ; 
reg                                                    s_clk_div_cdc_d1                     = 'd0 ; 
reg                                                    s_usr_clk_en                         = 'd0 ; 
reg           [LP_REG_DEPTH*P_DATAWIDTH -1:0]          s_dat_reg            [0:P_RXWIDTH-1]       ; 
reg           [LP_REG_DEPTH             -1:0]          s_dat_vld_reg        [0:P_RXWIDTH-1]       ; 
reg           [P_DATAWIDTH*P_RXWIDTH    -1:0]          s_dat_out                            = 'd0 ; 
reg           [P_RXWIDTH                -1:0]          s_vld_reg_overflow                   = 'd0 ; 
reg                                                    s_rd_en                              = 'd0 ; 
reg                                                    s_dat_out_vld                        = 'd0 ; 
reg                                                    s_need_ch_sync                       = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire          [P_RXWIDTH*8           -1:0]          s_isrds_dout      ; 
wire          [P_RXWIDTH             -1:0]          w_dat_vld         ; 
wire          [P_DATAWIDTH*P_RXWIDTH -1:0]          w_dat             ; 
wire          [P_RXWIDTH             -1:0]          s_ch_rdy          ; 
wire                                                s_depth_too_small ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
genvar  i;
integer j;

always@(posedge i_usr_clkdiv)
begin
  s_clk_div_advance <= ~s_clk_div_advance;
end

always@(posedge i_usr_clk)
begin
  s_clk_div_cdc    <= s_clk_div_advance;
  s_clk_div_cdc_d1 <= s_clk_div_cdc;

  s_usr_clk_en    <= s_clk_div_cdc == s_clk_div_cdc_d1;
end

generate
  for(i=0;i<P_RXWIDTH;i=i+1) begin : rxd_proc

    oversamp4x_interface
    #(
       .P_INST_ILDCTRL_N ( i                ),
       .P_REF_FREQ       ( P_REF_FREQ       ),
       .P_IDLY_TAP_M     ( LP_IDLY_TAP_M    ),
       .P_IDLY_TAP_S     ( LP_IDLY_TAP_S    ) 
    )
    u_oversamp4x_interface
    (
       .i_clk0          ( i_serdes_clk0          ),//[ I] , 1-bit
       .i_clk90         ( i_serdes_clk90         ),//[ I] , 1-bit
       .i_ref_clk       ( i_ref_clk              ),//[ I] , 1-bit
       .i_ref_clk_rst   ( i_ref_clk_rst          ),//[ I] , 1-bit
       .i_clkdiv_rst    ( i_usr_clkdiv_rst       ),//[ I] , 1-bit
       .i_rxd_p         ( i_rxd_p[i]             ),//[ I] , 1-bit
       .i_rxd_n         ( i_rxd_n[i]             ),//[ I] , 1-bit
       .o_idly_ctrl_rdy (                        ),//[ O] , 1-bit
       .o_isrds_dout    ( s_isrds_dout[i*8 +: 8] ) //[ O] , 8-bit
    );

    oversamp4x_dru_5bit
    #(
     .P_SYNC_DW   ( P_SYNC_DW   ),
     .P_DATAWIDTH ( P_DATAWIDTH ) 
    )
    u_oversamp4x_dru
    (
     .clk                 ( i_usr_clk                           ),//[ I] , 1-bit
     .clkdiv              ( i_usr_clkdiv                        ),//[ I] , 1-bit
     .clkdiv_rst          ( i_usr_clkdiv_rst                    ),//[ I] , 1-bit
     .i_usr_clk_en        ( s_usr_clk_en                        ),//[ I] , 1-bit
     .i_unlock            ( i_unlock                            ),//[ I] , 1-bit
     .i_sync_code         ( i_sync_code                         ),//[ I] , P_SYNC_DW-bit
     .i_isrds_rx          ( s_isrds_dout[i*8 +: 8]              ),//[ I] , 8-bit
     .o_align_lock        ( o_align_lock[i]                     ),//[ O] , 1-bit
     .o_deserialz_out_vld ( w_dat_vld[i]                        ),//[ O] , 1-bit
     .o_deserialz_out     ( w_dat[i*P_DATAWIDTH +: P_DATAWIDTH] ) //[ O] , P_DATAWIDTH-bit
    );

  end
endgenerate

generate
  if(P_CH_SYNC_EN)
  begin

    for(i=0;i<P_RXWIDTH;i=i+1) begin
      //[LP_REG_DEPTH*P_DATAWIDTH,0,P_RXWIDTH]
      always@(posedge i_usr_clkdiv)
      begin
        if(w_dat_vld[i])
        begin
          s_dat_reg[i] <= {s_dat_reg[i][0+:(LP_REG_DEPTH-1)*P_DATAWIDTH],w_dat[i*P_DATAWIDTH +: P_DATAWIDTH]};
        end
        else
        begin
          s_dat_reg[i] <= s_dat_reg[i];
        end
      end

      //[LP_REG_DEPTH,0,P_RXWIDTH]
      always@(posedge i_usr_clkdiv)
      begin
        if(i_usr_clkdiv_rst)
        begin
          s_dat_vld_reg[i] <= 'd0;
        end
        else if(i_unlock)
        begin
          s_dat_vld_reg[i] <= 'd0;
        end
        else if(s_rd_en && (&s_ch_rdy) && w_dat_vld[i])
        begin
          s_dat_vld_reg[i] <= s_dat_vld_reg[i];
        end
        else if(w_dat_vld[i])
        begin
          s_dat_vld_reg[i] <= {s_dat_vld_reg[i][0+:(LP_REG_DEPTH-1)],1'b1};
        end
        else if(s_rd_en && (&s_ch_rdy))
        begin
          s_dat_vld_reg[i] <= {1'b0,s_dat_vld_reg[i][1+:(LP_REG_DEPTH-1)]};
        end
        else
        begin
          s_dat_vld_reg[i] <= s_dat_vld_reg[i];
        end
      end

      //[P_RXWIDTH]
      assign  s_ch_rdy[i] = |s_dat_vld_reg[i];

      //[P_DATAWIDTH*P_RXWIDTH]
//      for(j=0;j<LP_REG_DEPTH;j=j+1) begin
//        always@(posedge i_usr_clkdiv)
//        begin
//          if(s_dat_vld_reg[i][j])
//          begin
//            s_dat_out[i*P_DATAWIDTH +: P_DATAWIDTH] <= s_dat_reg[i][j*P_DATAWIDTH+:P_DATAWIDTH];
//          end
//        end
//      end
      always@(posedge i_usr_clkdiv)
      begin
        s_dat_out <= s_dat_out;
        for(j=0;j<LP_REG_DEPTH;j=j+1) begin
          if(s_dat_vld_reg[i][j])
          begin
            s_dat_out[i*P_DATAWIDTH +: P_DATAWIDTH] <= s_dat_reg[i][j*P_DATAWIDTH+:P_DATAWIDTH];
          end
        end
      end

      //[P_RXWIDTH]
      always@(posedge i_usr_clkdiv)
      begin
        if(i_usr_clkdiv_rst)
        begin
          s_vld_reg_overflow[i] <= 'd0;
        end
        else if((s_dat_vld_reg[i] == {LP_REG_DEPTH{1'b1}}) && (w_dat_vld[i]) && (!s_rd_en))
        begin
          s_vld_reg_overflow[i] <= 'd1;
        end
        else
        begin
          s_vld_reg_overflow[i] <= s_vld_reg_overflow[i];
        end
      end

      //[1]
      assign  s_depth_too_small = (|s_vld_reg_overflow);
    end

    //[1]
    always@(posedge i_usr_clkdiv)
    begin
      if(i_usr_clkdiv_rst)
      begin
        s_rd_en <= 'd0;
      end
      else if(&s_ch_rdy)
      begin
        s_rd_en <= 'd1;
      end
      else
      begin
        s_rd_en <= 'd0;
      end
    end

    always@(posedge i_usr_clkdiv)
    begin
      s_dat_out_vld <= i_usr_clkdiv_rst ? 'd0 : (s_rd_en & (&s_ch_rdy));
    end

    assign  o_rxdata_vld = {P_RXWIDTH{s_dat_out_vld}};
    assign  o_rxdata     = s_dat_out;
  
  end
  else
  begin
    assign  o_rxdata_vld = w_dat_vld;
    assign  o_rxdata     = w_dat;
  end
endgenerate

//[1]
always@(posedge i_usr_clkdiv)
begin
  if(i_usr_clkdiv_rst)
  begin
    s_need_ch_sync <= 'd0;
  end
  else if((!(&o_rxdata_vld)) && (|o_rxdata_vld))
  begin
    s_need_ch_sync <= 'd1;
  end
  else
  begin
    s_need_ch_sync <= s_need_ch_sync;
  end
end

assign  o_dfx_status = {s_depth_too_small, s_need_ch_sync};

endmodule 
