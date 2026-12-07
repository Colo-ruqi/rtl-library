`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company:        HIKVISION CO.,LTC
// Engineer:       LINKR
// 
// Create Date:    11:36:59 08/11/2011 
// Design Name: 
// Module Name:    shift_top 
// Project Name: 
// Target Devices: 
// Tool versions: 
// Description:   
// CYCLONE_V :   有两种方式，如果希望调用MLAB 模块 ，那么需要定义CYCLONE_V 和USE_MLAB ；否则使用触发器来实现移位。
// 使用XILINX 器件 ,则综合器会自动选择使用SRL 类型或者触发器实现。
// Dependencies: 
//
// Revision: 
// Revision 1.0 - File Created
// Revision 1.1 - 修改Cyclone V 使用MLAB 模式，最后一级采用REG 寄存输出，保证时序。
// Revision 1.2 - 修改注释，使用该模块延迟拍数必须大于4，增添LOGIC_HINT注释。
// Revision 1.3 - add USER_REG model for Xilinx DEVICE_FAMILY
// Revision 1.4 - 修改"Xilinx"部分代码，当使用Xilinx时，支持DLY>=0，并希望rst输入为常量0，因为既然输出端口无中间打拍结果，用REG实现毫无意义//
// Additional Comments: 
//
//////////////////////////////////////////////////////////////////////////////////
module shift_top 
#(  
  parameter DATA_PORT_SIZE = 12           ,
  parameter DLY            = 1           , // =延迟拍数 ，必须大于等于4 ; 
  parameter DEVICE_FAMILY  = "Xilinx"  ,  // else "Cyclone V"
  parameter LOGIC_HINT     = "USE_MLAB"     // else "USE_REG"
)
(    
  input                       clk ,
  input                       rst ,
  input  [DATA_PORT_SIZE-1:0] din ,
  output [DATA_PORT_SIZE-1:0] dout 
);
 
//  reg  [DATA_PORT_SIZE-1:0] data_dly[0:DLY-2];
  reg  [DATA_PORT_SIZE*(DLY-1) -1:0] data_dly ='d0;
  reg  [DATA_PORT_SIZE-1:0] dout_temp ='d0;
  wire [DATA_PORT_SIZE-1:0] dout_temp_taps;
  
  //兼容历史版本：输入rst但使用MLAB//
  wire  reset ;  
  generate
    case(LOGIC_HINT)
      "USE_MLAB": 
      begin
        assign  reset = rst ;
      end
      "USE_REG":
      begin
        assign  reset = rst ;
      end
    endcase
  endgenerate
  
  //LOGIC
  generate
    case(DEVICE_FAMILY)  
    "Cyclone V":
      begin
        case(LOGIC_HINT)
        "USE_MLAB":
          begin
            
            altshift_taps  ALTSHIFT_TAPS_component (
              .clock (clk),
              .shiftin (din),
              .shiftout (dout_temp_taps),
              .taps () 
              // synopsys translate_off
              ,
              .aclr (),
              .clken ()
              // synopsys translate_on
              );
            defparam
            ALTSHIFT_TAPS_component.intended_device_family = "Cyclone V",
            ALTSHIFT_TAPS_component.lpm_hint = "RAM_BLOCK_TYPE=MLAB",
            ALTSHIFT_TAPS_component.lpm_type = "altshift_taps",
            ALTSHIFT_TAPS_component.number_of_taps = 1,
            ALTSHIFT_TAPS_component.tap_distance = DLY-1,
            ALTSHIFT_TAPS_component.width = DATA_PORT_SIZE;
          
            always @(posedge clk)  // Last tap use register to improve timing 
            begin
              if(rst)
                begin
                  dout_temp <= {DATA_PORT_SIZE{1'b0}} ;
                end
              else 
                begin
                  dout_temp <= dout_temp_taps[DATA_PORT_SIZE-1:0] ;
                end
            end  
            
            assign dout = dout_temp[DATA_PORT_SIZE-1:0] ;
            
          end
        "USE_REG":
          begin     
            
            always @(posedge clk)
            begin
              if(rst)
                begin
                  data_dly[DATA_PORT_SIZE-1] <= {DATA_PORT_SIZE{1'b0}} ;
                end
              else 
                begin
                  data_dly[DATA_PORT_SIZE-1] <= din[DATA_PORT_SIZE-1:0] ;
                end
            end
            
              genvar i;
              for(i=1;i<=DLY-2;i=i+1)
                begin : DELAY_CELL
                  always @(posedge clk)
                    begin
                      if(rst)
                        begin 
                          data_dly[i*DATA_PORT_SIZE +: DATA_PORT_SIZE] <= {DATA_PORT_SIZE{1'b0}} ;
                        end
                      else
                        begin
                          data_dly[i*DATA_PORT_SIZE +: DATA_PORT_SIZE] <= data_dly[(i-1)*DATA_PORT_SIZE +: DATA_PORT_SIZE];
                        end
                    end
                end
        
            always @(posedge clk)  // Last tap use register to improve timing 
            begin
              if(rst)
                begin
                  dout_temp <= {DATA_PORT_SIZE{1'b0}} ;
                end
              else 
                begin
                  dout_temp <= data_dly[DATA_PORT_SIZE*(DLY-1)-1 -: DATA_PORT_SIZE] ;
                end
            end  
            
            assign dout = dout_temp[DATA_PORT_SIZE-1:0] ;
            
          end
          endcase
        end
        
      "Xilinx":  // xilinx device ,auto select user srl32e or srl16 
        begin
        
          //----DLY = 0
          if(DLY == 0)
          begin
            assign  dout = din ;
          end
          
          //----DLY = 1
          else if(DLY == 1)
          begin
            reg  [DATA_PORT_SIZE-1:0]   dout_tmp = 'd0;
            always@(posedge clk)
            begin
              if(reset)
              begin
                dout_tmp  <= {DATA_PORT_SIZE{1'b0}};
              end
              else
              begin
                dout_tmp  <= din;
              end
            end
  	        assign dout =dout_tmp;
          end
          
          //----DLY > 1
          else begin
            reg  [DLY*DATA_PORT_SIZE-1:0]  d_bus = 'd0;
            always@(posedge clk)
            begin
              if(reset) //当reset为变量时综合为REG；为常量0时综合为LUT，且最后级为REG//
              begin
                d_bus  <= {(DLY*DATA_PORT_SIZE){1'b0}};
              end
              else begin
                d_bus  <= {d_bus[(DLY-1)*DATA_PORT_SIZE-1:0],din};
              end
            end
            assign  dout = d_bus[DLY*DATA_PORT_SIZE-1:(DLY-1)*DATA_PORT_SIZE];
          end
        end
    endcase
  endgenerate


endmodule
