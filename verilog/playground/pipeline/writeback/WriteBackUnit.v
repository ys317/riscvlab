`include "mycpu.h"

module WriteBackUnit(
         input [`MEM_WB_WID - 1: 0] writeBackStage,
         //  输出至ARegfile
         output reg_wen,
         output [4: 0] reg_waddr,
         output [`XLEN - 1: 0] reg_wdata,
         //  debug
         output debug_commit,
         output [63: 0] debug_pc,
         output [4: 0] debug_rf_wnum,
         output [63: 0] debug_rf_wdata
       );

// 内部信号定义
wire valid;
wire [`XLEN - 1: 0] pc;
wire raw_reg_wen; // 来自流水线的原始写使能信号

// 1. 解包
// 顺序必须与 MemoryUnit.v 中的打包顺序一致: {valid, pc, reg_wen, reg_waddr, reg_wdata}
assign {valid, pc, raw_reg_wen, reg_waddr, reg_wdata} = writeBackStage;

// 2. 寄存器堆写接口
// 【重要】只有当指令有效(valid=1)且确实需要写寄存器时，才允许写入
// 否则在流水线气泡或复位期间可能会发生错误写入
assign reg_wen = raw_reg_wen && valid;


// 3. Debug / DiffTest 接口
// debug_commit 为高表示这条指令已经“提交/退休”，可以进行比对
assign debug_commit   = valid;
assign debug_pc       = pc;
assign debug_rf_wnum  = reg_waddr;
assign debug_rf_wdata = reg_wdata;

endmodule