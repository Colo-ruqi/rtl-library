// -----------------------------------------------------------------------------
// Copyright (c) 2000-2999 All rights reserved
// -----------------------------------------------------------------------------
// Author : Du Longxing, 1957158385@qq.com
// Version: 1.0
// Device : Xilinx Series
// File   : buf_wide_cvt_0
// wechat : 18233298376
// Create : 2023-11-12
// Revise : 2023-11-12
// Editor : Vscode, tab size (4), UTF-8
// Funcs  : buf_wide_cvt_0示例
//
// -----------------------------------------------------------------------------
module buf_wide_cvt_0 #(
    parameter simTdly      = 1,                           // 仿真延时参数
    parameter lcmDeepth    = 2**1,                        // 2^N并且N>0
    parameter mstdWidth    = 8,                           // 输入数据位宽
    parameter slvdWidth    = 16                           // 输出数据位宽
) (
    input  wire                                 clk,      // 时钟
    input  wire                                 reset,    // 复位，高有效
    input  wire  [mstdWidth-1:0]                m_tdata,  // 数据输入，高位数据放在高位
    input  wire                                 m_valid,  // 数据输入valid信号
    output wire                                 m_ready,  // 数据输入ready信号
    output wire  [slvdWidth-1:0]                s_tdata,  // 数据输出，高位数据放在高位
    output wire                                 s_valid,  // 数据输出valid信号
    input  wire                                 s_ready   // 数据输出ready信号
);
    // 计算最大公约数
    localparam GCD_WIDTH = func_gcd(mstdWidth, slvdWidth);
    // 计算最小公倍数
    localparam LCM_WIDTH = mstdWidth*slvdWidth/GCD_WIDTH;
    // 计算LCM缓存地址位宽
    localparam LCM_ADDRW = $clog2(lcmDeepth);
    // 获取二维指针内部指针的计数器位宽
    localparam WR_PTR_1_WID = ((LCM_WIDTH/mstdWidth) == 1) ? 1 : $clog2((LCM_WIDTH/mstdWidth));
    localparam RD_PTR_1_WID = ((LCM_WIDTH/slvdWidth) == 1) ? 1 : $clog2((LCM_WIDTH/slvdWidth));
    // 获取二维指针内部指针的最大计数值
    localparam WR_PTR_1_MAX = LCM_WIDTH/mstdWidth - 'd1;
    localparam RD_PTR_1_MAX = LCM_WIDTH/slvdWidth - 'd1;
 
    // 数据缓存
    reg   [LCM_WIDTH-1:0]                       lcmbuf_0 [lcmDeepth-1:0];
    // 二维写指针
    reg   [LCM_ADDRW:0]                         wr_ptr_0; // 外部指针
    reg   [WR_PTR_1_WID-1:0]                    wr_ptr_1; // 内部指针
    // 二维读指针
    reg   [LCM_ADDRW:0]                         rd_ptr_0; // 外部指针
    reg   [RD_PTR_1_WID-1:0]                    rd_ptr_1; // 内部指针
    // 二维写指针控制逻辑
    always @(posedge clk ) begin
        if (reset) begin
            wr_ptr_0 <= #simTdly 'd0;
            wr_ptr_1 <= #simTdly 'd0;
        end else begin
            if (m_valid && m_ready && wr_ptr_1 == WR_PTR_1_MAX) begin
                wr_ptr_0 <= #simTdly wr_ptr_0 + 'd1;
            end
            if (m_valid && m_ready && wr_ptr_1 == WR_PTR_1_MAX) begin
                wr_ptr_1 <= #simTdly 'd0;
            end else if (m_valid && m_ready) begin
                wr_ptr_1 <= #simTdly wr_ptr_1 + 'd1;
            end
        end
    end
    // 二维读指针控制逻辑
    always @(posedge clk ) begin
        if (reset) begin
            rd_ptr_0 <= #simTdly 'd0;
            rd_ptr_1 <= #simTdly 'd0;
        end else begin
            if (s_valid && s_ready && rd_ptr_1 == RD_PTR_1_MAX) begin
                rd_ptr_0 <= #simTdly rd_ptr_0 + 'd1;
            end
            if (s_valid && s_ready && rd_ptr_1 == RD_PTR_1_MAX) begin
                rd_ptr_1 <= #simTdly 'd0;
            end else if (s_valid && s_ready) begin
                rd_ptr_1 <= #simTdly rd_ptr_1 + 'd1;
            end
        end
    end
    // 数据缓存写入读出
    always @(posedge clk ) begin
        if (m_valid && m_ready) begin
            lcmbuf_0[wr_ptr_0[0 +: LCM_ADDRW]] <= #simTdly (lcmbuf_0[wr_ptr_0[0 +: LCM_ADDRW]] << mstdWidth) | m_tdata;
        end
        if (s_valid && s_ready) begin
            lcmbuf_0[rd_ptr_0[0 +: LCM_ADDRW]] <= #simTdly (lcmbuf_0[rd_ptr_0[0 +: LCM_ADDRW]] << slvdWidth);
        end
    end
    // 握手信号
    assign m_ready = (wr_ptr_0[LCM_ADDRW] != rd_ptr_0[LCM_ADDRW] && wr_ptr_0[0 +:LCM_ADDRW] == rd_ptr_0[0 +:LCM_ADDRW]) ?  1'b0 : 1'b1;
    assign s_valid = (wr_ptr_0 == rd_ptr_0) ? 1'b0 : 1'b1;
    // 数据输出
    assign s_tdata = lcmbuf_0[rd_ptr_0[0 +:LCM_ADDRW]][(LCM_WIDTH-slvdWidth) +: slvdWidth];
 
    // 辗转相减法计算最大公约数
    function automatic integer func_gcd;
        input integer A, B;
        begin
            if      (A > B) func_gcd = func_gcd(B, A-B);
            else if (A < B) func_gcd = func_gcd(A, B-A);
            else            func_gcd = A;
        end
    endfunction
 
    //
    /*
    buf_wide_cvt_0 #(
        .simTdly   (simTdly   ),
        .lcmDeepth (lcmDeepth ),
        .mstdWidth (mstdWidth ),
        .slvdWidth (slvdWidth )
    ) u_buf_wide_cvt_0(
    	.clk       (clk       ),
        .reset     (reset     ),
        .m_tdata   (m_tdata   ),
        .m_valid   (m_valid   ),
        .m_ready   (m_ready   ),
        .s_tdata   (s_tdata   ),
        .s_valid   (s_valid   ),
        .s_ready   (s_ready   )
    );
    */
 
endmodule
