//////////////////////////////////////////////////////////////
//Company:      
//Engineer:     ruqi.yan
// 
//Created Time: 2025/12/06 12:06
//File Name:    oversamp4x_dru.v
//Project Name:
//Target Devices:
//Tool Versions:
//Descriprition:
//Dependencies:
//Revision:      V0.01 , File Created
//Additional Comments
////////////////////////////////////////////////////////////
`timescale 1ns / 1ps
//must have
//set_multicycle_path 2 -setup -start -from clk -to clkdiv
//set_multicycle_path 1 -hold -from clk -to clkdiv
module oversamp4x_dru_5bit
#(
  parameter          P_SYNC_DW   = 32, 
  parameter          P_DATAWIDTH = 10 
)
(
  input                                            clk                   , 
  input                                            clkdiv                , 
  input                                            clkdiv_rst            , 
  input                                            i_usr_clk_en          , 
  input                                            i_unlock              , 
  input                [P_SYNC_DW   -1:0]          i_sync_code           , 
  input                [7             :0]          i_isrds_rx            , 
  output                                           o_align_lock          , 
  output                                           o_deserialz_out_vld   , 
  output               [P_DATAWIDTH -1:0]          o_deserialz_out
);
//-----------------------------------------------------------------------------------//
//Localparam definitions
//-----------------------------------------------------------------------------------//
localparam          S0         = 0                 ; 
localparam          S1         = 1                 ; 
localparam          S2         = 2                 ; 
localparam          S3         = 3                 ; 
localparam          LP_FSM_NUM = 4                 ; 
localparam          LP_FSM_DW  = $clog2(LP_FSM_NUM); 

localparam          RESI4      = 4                 ; 
localparam          RESI3      = 3                 ; 
localparam          RESI2      = 2                 ; 
localparam          RESI1      = 1                 ; 
localparam          RESI0      = 0                 ; 

//-----------------------------------------------------------------------------------//
//Reg declarations
//-----------------------------------------------------------------------------------//
reg           [7           :0]          s_isrds_rx_d1           = 'd0 ; 
reg           [7           :0]          s_adjust_polar          = 'd0 ; 
reg           [7           :0]          s_adjust_polar_d1       = 'd0 ; 
reg           [3           :0]          s_e4                    = 'd0 ; 
reg                                     s_adjust7_d1            = 'd0 ; 
reg           [1           :0]          s_crossover             = 'd0 ; 
reg           [1           :0]          s_crossover_code        = 'd0 ; 
reg           [2           :0]          s_crossover_code_tmp    = 'd0 ; 
reg           [2           :0]          s_crossover_code_hold   = 'd0 ; 
reg           [4           :0]          s_data_joint            = 'd0 ; 
reg           [4           :0]          s_data_joint_hold       = 'd0 ; 
reg           [LP_FSM_DW -1:0]          s_fsm_cur               = 'd0 ; 
reg           [LP_FSM_DW -1:0]          s_fsm_nxt               = 'd0 ; 
reg           [2           :0]          s_smp_sel               = 'd0 ; 
reg                                     s_clkdiv_adv_d1         = 'd0 ; 
reg                                     s_clkdiv_adv_d2         = 'd0 ; 
reg                                     s_clk_div_advance       = 'd0 ; 
reg           [2           :0]          s_crossover_code_tmp_d1 = 'd0 ; 
reg           [4           :0]          s_data_joint_d1         = 'd0 ; 
reg           [8           :0]          s_rx_shift              = 'd0 ; 
reg                                     s_3bit_d1               = 'd0 ; 
reg                                     s_5bit_d1               = 'd0 ; 
reg           [2           :0]          s_divfsm_cur            = 'd0 ; 
reg           [2           :0]          s_divfsm_cur_d1         = 'd0 ; 
reg           [2           :0]          s_divfsm_nxt            = 'd0 ; 
reg                                     s_rx_dat_vld            = 'd0 ; 
reg           [4           :0]          s_rx_dat                = 'd0 ; 

//-----------------------------------------------------------------------------------//
//Wire declarations
//-----------------------------------------------------------------------------------//
wire                         s_3bit ; 
wire                         s_4bit ; 
wire                         s_5bit ; 

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//

//[8]
always@(posedge clk)
begin
  s_isrds_rx_d1     <= i_isrds_rx;
  s_adjust_polar    <= s_isrds_rx_d1 ^ (8'h55);
//  s_adjust_polar_d1 <= s_adjust_polar;
end

//[4]
always@(posedge clk)
begin
  s_e4[0] <= (s_isrds_rx_d1[0] ~^ s_isrds_rx_d1[1]) | (s_isrds_rx_d1[4] ~^ s_isrds_rx_d1[5]);
  s_e4[1] <= (s_isrds_rx_d1[1] ~^ s_isrds_rx_d1[2]) | (s_isrds_rx_d1[5] ~^ s_isrds_rx_d1[6]);
  s_e4[2] <= (s_isrds_rx_d1[2] ~^ s_isrds_rx_d1[3]) | (s_isrds_rx_d1[6] ~^ s_isrds_rx_d1[7]);
  s_e4[3] <= (s_isrds_rx_d1[3] ~^ s_isrds_rx_d1[4]) | (s_adjust_polar[7] ~^ s_isrds_rx_d1[0]);//上次采的最后一个和当前第一个
end

//[1]
always@(posedge clk)
begin
  s_adjust7_d1 <= s_adjust_polar[7];
end

//[2]
always@(posedge clk)
begin
  //当前采样点的采样方式会出现错误
  s_crossover[0] <= (s_fsm_cur == S3) && (!s_e4[3]) && (s_e4[2]) ? 'd1 : 'd0;//跨越左边界，左点重复，右点丢失
  s_crossover[1] <= (s_fsm_cur == S0) && (!s_e4[3]) && (s_e4[0]) ? 'd1 : 'd0;//跨越右边界，左点丢失

  s_crossover_code[0] <= s_crossover[0] | s_crossover[1];//1:出现跨界
  s_crossover_code[1] <= (~s_crossover[0]) | s_crossover[1];//0:仅有左边界跨越
end

//[3]
//对跨界信息编码，记住相邻2个s_data_joint的跨界信息
//clkdiv只有一半频率，因此要记住两个信息
//011:有一次左跨; 100:两次都正常; 101:有一次右跨
always@(posedge clk)
begin
  s_crossover_code_tmp <= (!i_usr_clk_en) ? (s_crossover_code_tmp + s_crossover_code) : s_crossover_code;
end

//for multicycle constrain
always@(posedge clk)
begin
  s_crossover_code_hold <= i_usr_clk_en ? s_crossover_code_tmp : s_crossover_code_hold;
end

//[5]
//暂时不管第一次采数时出现跨界情况，仅对第二次采数跨界做处理
//前提：rx_dat不可能连续两个周期出现跨界，数据稳定后状态机最多只会跳转一次
always@(posedge clk)
begin
  if(!i_usr_clk_en)
  begin
    case(s_crossover_code)
      //第二次根据是否出现越界选择填充bit
      2'b01 : begin
        //一组数中只有低3bit是正确有效的
        s_data_joint <= {s_data_joint[3:0] ,s_smp_sel[0]};//出现跨越左边界
      end
      2'b10 : begin
        s_data_joint <= {s_data_joint[2:0] ,s_smp_sel[1:0]};//正常情况
      end
      2'b11 : begin
        s_data_joint <= {s_data_joint[1:0] ,s_smp_sel[2:0]};//出现跨越右边界
      end
      default : 
      begin
        s_data_joint <= 'd0;
      end
    endcase
  end
  else begin
    //如果上一组数正常采数，而当前组第一次采数出现左跨界
    //则结果就是s_smp_sel[2:1]都是上一组最后一个bit的采样结果，因此当前组会少掉1个bit
    s_data_joint <= {2'b00 ,s_smp_sel};//第一次高位填2个0
  end
end

//for multicycle constrain
always@(posedge clk)
begin
  s_data_joint_hold <= i_usr_clk_en ? s_data_joint : s_data_joint_hold;
end

//[LP_FSM_DW]
always@(posedge clk)
begin
  s_fsm_cur <= s_fsm_nxt;
end

always @(*) 
begin
  case(s_fsm_cur)

    S0:
    begin
      if(s_e4[0])
      begin
        s_fsm_nxt = S3;
      end
      else if(s_e4[3])
      begin
        s_fsm_nxt = S1;
      end
      else begin
        s_fsm_nxt = S0;
      end
    end

    S1:
    begin
      if(s_e4[1])
      begin
        s_fsm_nxt = S0;
      end
      else if(s_e4[0])
      begin
        s_fsm_nxt = S2;
      end
      else begin
        s_fsm_nxt = S1;
      end
    end

    S2:
    begin
      if(s_e4[2])
      begin
        s_fsm_nxt = S1;
      end
      else if(s_e4[1])
      begin
        s_fsm_nxt = S3;
      end
      else begin
        s_fsm_nxt = S2;
      end
    end

    S3:
    begin
      if(s_e4[3])
      begin
        s_fsm_nxt = S2;
      end
      else if(s_e4[2])
      begin
        s_fsm_nxt = S0;
      end
      else begin
        s_fsm_nxt = S3;
      end
    end

    default :
    begin
      s_fsm_nxt = S0;
    end
  endcase
end

//[3]
//s_fsm_cur和s_adjust_polar不同步??????????
always@(posedge clk)
begin
  case(s_fsm_cur)
    S0 : s_smp_sel <= {s_adjust7_d1 ,s_adjust_polar[0] ,s_adjust_polar[4]};
    S1 : s_smp_sel <= {s_adjust7_d1 ,s_adjust_polar[1] ,s_adjust_polar[5]};
    S2 : s_smp_sel <= {s_adjust7_d1 ,s_adjust_polar[2] ,s_adjust_polar[6]};
    S3 : s_smp_sel <= {s_adjust7_d1 ,s_adjust_polar[3] ,s_adjust_polar[7]};
//    S0 : s_smp_sel <= {s_adjust7_d1 ,s_adjust_polar_d1[0] ,s_adjust_polar_d1[4]};
//    S1 : s_smp_sel <= {s_adjust7_d1 ,s_adjust_polar_d1[1] ,s_adjust_polar_d1[5]};
//    S2 : s_smp_sel <= {s_adjust7_d1 ,s_adjust_polar_d1[2] ,s_adjust_polar_d1[6]};
//    S3 : s_smp_sel <= {s_adjust7_d1 ,s_adjust_polar_d1[3] ,s_adjust_polar_d1[7]};
    default : s_smp_sel <= 'd0;
  endcase
end

//[1]
//跨越时钟域的s_clk_div_advance信号是为了确保s_data_joint_d1采到的是{s_data_joint[2:0] ,s_smp_sel[1:0]}
//而不是{2'b00 ,s_smp_sel}的时刻
//否则clk自己2分频一样可以生成s_data_joint信号
always@(posedge clk)
begin
  s_clkdiv_adv_d1 <= s_clk_div_advance;
  s_clkdiv_adv_d2 <= s_clkdiv_adv_d1;
end

//------clk divide

////[1]
always@(posedge clkdiv)
begin
  s_clk_div_advance <= ~s_clk_div_advance;
end

//use fast to slow multicycle constraint:
//set_multicycle_path 2 -setup -start -from clk -to clkdiv
//set_multicycle_path 1 -hold -from clk -to clkdiv
//[3]
always@(posedge clkdiv)
begin
  s_crossover_code_tmp_d1 <= s_crossover_code_hold;
end

//[5]
always@(posedge clkdiv)
begin
  s_data_joint_d1 <= s_data_joint_hold;
end

//[9]
always@(posedge clkdiv)
begin
  case(s_crossover_code_tmp_d1)
    //剔除了第一次采数出现跨界的情况,此时s_rx_shift写入的点是无重复且完整的
    //一组中第二次出问题的话，当前采到的点仅有3个被s_data_joint_d1送到这
    //一组中第一次出问题的话，当前采到的点4个都会送到这，但最高（重复的）会被剔除
    //即是说一组中出现左跨界，无论出现在哪，s_data_joint_d1中仅有3个点是有效的
    3'b011 : s_rx_shift <= {s_rx_shift[5:0] ,s_data_joint_d1[2:0]};//其中有一次左跨

    3'b100 : s_rx_shift <= {s_rx_shift[4:0] ,s_data_joint_d1[3:0]};//两次都正常
    3'b101 : s_rx_shift <= {s_rx_shift[3:0] ,s_data_joint_d1[4:0]};//其中有一次右跨
    default : s_rx_shift <= 'd0;
  endcase
end

//[1]
assign  s_3bit = (s_crossover_code_tmp_d1 == 3'b011);
assign  s_4bit = (s_crossover_code_tmp_d1 == 3'b100);
assign  s_5bit = (s_crossover_code_tmp_d1 == 3'b101);

always@(posedge clkdiv)
begin
  s_3bit_d1 <= s_3bit;
  s_5bit_d1 <= s_5bit;
end

//[3]
always@(posedge clkdiv)
begin
  s_divfsm_cur    <= s_divfsm_nxt;
  s_divfsm_cur_d1 <= s_divfsm_cur;
end

always @(*) 
begin
  case(s_divfsm_cur)

    RESI4:
    begin
      if(s_3bit)
      begin
        s_divfsm_nxt = RESI2;
      end
      else if(s_4bit)
      begin
        s_divfsm_nxt = RESI3;
      end
      else
      begin
        s_divfsm_nxt = RESI4;
      end
    end

    RESI3:
    begin
      if(s_3bit)
      begin
        s_divfsm_nxt = RESI1;
      end
      else if(s_4bit)
      begin
        s_divfsm_nxt = RESI2;
      end
      else
      begin
        s_divfsm_nxt = RESI3;
      end
    end

    RESI2:
    begin
      if(s_3bit)
      begin
        s_divfsm_nxt = RESI0;
      end
      else if(s_4bit)
      begin
        s_divfsm_nxt = RESI1;
      end
      else
      begin
        s_divfsm_nxt = RESI2;
      end
    end

    RESI1:
    begin
      if(s_3bit)
      begin
        s_divfsm_nxt = RESI4;
      end
      else if(s_4bit)
      begin
        s_divfsm_nxt = RESI0;
      end
      else
      begin
        s_divfsm_nxt = RESI1;
      end
    end

    RESI0:
    begin
      if(s_3bit)
      begin
        s_divfsm_nxt = RESI3;
      end
      else if(s_4bit)
      begin
        s_divfsm_nxt = RESI4;
      end
      else
      begin
        s_divfsm_nxt = RESI0;
      end
    end

    default :
    begin
      s_divfsm_nxt = RESI4;
    end
  endcase
end

//[1]
always@(posedge clkdiv)
begin
//  s_rx_dat_vld <= s_5bit_d1 ? 'd1 : ((s_3bit_d1 && (s_divfsm_cur == RESI3)) || (s_divfsm_cur == RESI4)) ? 'd0 : 'd1;
  s_rx_dat_vld <= (((!s_5bit_d1) && (s_divfsm_cur_d1 == RESI0)) || (s_3bit_d1 && (s_divfsm_cur_d1 == RESI1))) ? 'd0 : 'd1;
end

//[5]
always@(posedge clkdiv)
begin
  case(s_divfsm_cur)

    RESI4 : 
    begin
      s_rx_dat <= s_rx_shift[8:4];
    end

    RESI3 : 
    begin
      s_rx_dat <= s_rx_shift[7:3];
    end

    RESI2 : 
    begin
      s_rx_dat <= s_rx_shift[6:2];
    end

    RESI1 : 
    begin
      s_rx_dat <= s_rx_shift[5:1];
    end

    RESI0 : 
    begin
      s_rx_dat <= s_rx_shift[4:0];
    end

    default : 
    begin
      s_rx_dat <= 'd0;
    end
  endcase
end

oversamp4x_dru_align
#(
     .P_SYNC_DW   ( P_SYNC_DW   ),
     .P_DATAWIDTH ( P_DATAWIDTH ) 
)
u_oversamp4x_dru_align
(
     .clkdiv              ( clkdiv              ),//[ I] ,           1-bit
     .clkdiv_rst          ( clkdiv_rst          ),//[ I] , 1-bit
     .i_unlock            ( i_unlock            ),//[ I] ,           1-bit
     .i_sync_code         ( i_sync_code         ),//[ I] ,   P_SYNC_DW-bit
     .i_rx_dat_vld        ( s_rx_dat_vld        ),//[ I] ,           1-bit
     .i_rx_dat            ( s_rx_dat            ),//[ I] ,           5-bit
     .o_align_lock        ( o_align_lock        ),//[ O] ,           1-bit
     .o_deserialz_out_vld ( o_deserialz_out_vld ),//[ O] ,           1-bit
     .o_deserialz_out     ( o_deserialz_out     ) //[ O] , P_DATAWIDTH-bit
);

endmodule 
