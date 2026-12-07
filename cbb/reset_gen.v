module reset_gen
#(
parameter  P_SRC_ACTIVE = "HIGH" ,//support "LOW","HIGH"
parameter  P_DST_ACTIVE = "HIGH"  //support "LOW","HIGH"
)
(
  input                           i_dest_clk   , 
  input                           i_src_rst    , 
  output                          o_dest_rst    
);

//-----------------------------------------------------------------------------------//
//Logic Design
//-----------------------------------------------------------------------------------//
localparam LP_SYNC_LEN = 2 ;

(* shreg_extract = "no", ASYNC_REG = "TRUE" *)reg           [LP_SYNC_LEN-1 :0]          sync_reg    ; 

generate
if((P_SRC_ACTIVE == "LOW") && (P_DST_ACTIVE == "LOW"))
begin

  always@(posedge i_dest_clk or negedge i_src_rst)
  begin
    if(!i_src_rst)
    begin
      sync_reg <= 'd0;
    end
    else begin
      sync_reg <= {sync_reg[0 +: (LP_SYNC_LEN-1)] ,1'b1};
    end
  end

end
else if((P_SRC_ACTIVE == "HIGH") && (P_DST_ACTIVE == "LOW"))
begin

  always@(posedge i_dest_clk or posedge i_src_rst)
  begin
    if(i_src_rst)
    begin
      sync_reg <= 'd0;
    end
    else begin
      sync_reg <= {sync_reg[0 +: (LP_SYNC_LEN-1)] ,1'b1};
    end
  end

end
else if((P_SRC_ACTIVE == "LOW") && (P_DST_ACTIVE == "HIGH"))
begin

  always@(posedge i_dest_clk or negedge i_src_rst)
  begin
    if(!i_src_rst)
    begin
      sync_reg <= {LP_SYNC_LEN{1'b1}};
    end
    else begin
      sync_reg <= {sync_reg[0 +: (LP_SYNC_LEN-1)] ,1'b0};
    end
  end

end
else if((P_SRC_ACTIVE == "HIGH") && (P_DST_ACTIVE == "HIGH"))
begin

  always@(posedge i_dest_clk or posedge i_src_rst)
  begin
    if(i_src_rst)
    begin
      sync_reg <= {LP_SYNC_LEN{1'b1}};
    end
    else begin
      sync_reg <= {sync_reg[0 +: (LP_SYNC_LEN-1)] ,1'b0};
    end
  end

end
endgenerate

assign  o_dest_rst = sync_reg[LP_SYNC_LEN-1];

endmodule 


