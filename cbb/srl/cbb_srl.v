module cbb_srl
#(
  parameter          P_SRL_NUM = 1, 
  parameter          P_SRL_DW  = 1 
)
(
  input                                         clk     , 
  input                [P_SRL_DW -1:0]          i_src   , 
  output               [P_SRL_DW -1:0]          o_dst    
);

// support:
// "register" :The tool does not infer an SRL, but instead only uses registers.
// "srl" :The tool infers an SRL without any registers before or after.
// "srl_reg" :The tool infers an SRL and leaves one register after the SRL.
// "reg_srl" :The tool infers an SRL and leaves one register before the SRL.
// "reg_srl_reg" :The tool infers an SRL and leaves one register before and one register after the SRL.
// "block" :The tool infers the SRL inside a block RAM.
localparam   LP_SRL_TYPE = "srl_reg" ;//recommand

generate
  if(P_SRL_NUM == 0) begin
    assign  o_dst = i_src;
  end
  else if(P_SRL_NUM == 1) begin

    reg [P_SRL_DW -1:0] s_srl_reg = 'd0;

    always@(posedge clk) begin
      s_srl_reg <= i_src;
    end 

    assign  o_dst = s_srl_reg;

  end
  else begin
    
    if(P_SRL_DW == 1) begin

      (* srl_style = LP_SRL_TYPE *)reg [P_SRL_NUM -1:0] s_srl_reg = 'd0;

      always@(posedge clk) begin
        s_srl_reg <= {s_srl_reg[0 +: P_SRL_NUM-1] ,i_src};
      end 

      assign  o_dst = s_srl_reg[P_SRL_NUM-1];

    end
    else begin

      (* srl_style = LP_SRL_TYPE *)reg [P_SRL_DW*P_SRL_NUM -1:0] s_srl_reg = 'd0;

      always@(posedge clk) begin
        s_srl_reg <= {s_srl_reg[0 +: P_SRL_DW*(P_SRL_NUM-1)] ,i_src};
      end
      
      assign  o_dst = s_srl_reg[P_SRL_DW*P_SRL_NUM-1 -: P_SRL_DW];

    end

  end
endgenerate

endmodule
