`include "mycpu.h"

module FetchUnit(
         input clock,
         input reset,
         output [`IF_ID_WID - 1: 0] decodeStage,
         // inst sram interface
         output inst_sram_en,
         output [ 3: 0] inst_sram_wen,
         output [31: 0] inst_sram_addr,
         output [31: 0] inst_sram_wdata,
         input [31: 0] inst_sram_rdata
       );

// 状态机定义
reg [1: 0] state;
parameter boot = 0;    // 复位态
parameter send = 1;    // 发送第一个请求（隐藏SRAM延迟）
parameter receive = 2; // 正常接收/工作态

always @(posedge clock)
  begin
    if (reset)
      begin
        state <= boot;
      end
    else
      begin
        case (state)
          boot:
            state <= send;
          send:
            state <= receive;
          receive:
            state <= receive; // 保持在接收状态
        endcase
      end
  end
 
reg [`XLEN - 1: 0] pc;
wire [`XLEN - 1: 0] pc_next = pc + 4;

always @(posedge clock)
  begin
    if (reset)
      begin
        // 复位时 PC 设为 -4，这样下一个周期的 pc_next 刚好是 0 (0x80000000)
        pc <= 64'h80000000 - 4;
      end
    else
      begin
        // 只有当状态不是 boot 时（即从 send 状态开始），PC 才会更新
        // 在 send 状态结束进入 receive 状态的瞬间，PC 从 -4 变为 0
        if (state != boot)
          pc <= pc_next;
      end
  end

// SRAM 接口控制
assign inst_sram_en = !reset;
assign inst_sram_wen = 4'b0;      // 取指只读，不写
assign inst_sram_wdata = 32'b0;
assign inst_sram_addr = pc_next[31: 0]; // 预取下一个 PC 的指令

// 输出到 Decode 阶段的接口
assign decodeStage = {
         state == receive,        // valid: 只有在 receive 状态数据才有效
         pc,                      // 当前指令对应的 PC
         {32'b0, inst_sram_rdata} // 取出的指令 (32位扩展至64位)
       };

endmodule