`include "mycpu.h"

module MemoryUnit(
         // 来自MemoryStage的输入
         input [`EXE_MEM_WID - 1: 0] memoryStage,
         // 送往WriteBackStage的输出
         output [`MEM_WB_WID - 1: 0] writeBackStage,
         // 与memory sram的接口
         input [`XLEN - 1: 0] data_sram_rdata
       );

// 1. 定义信号用于解包
wire valid;
wire [`XLEN - 1: 0] pc;
wire reg_wen;
wire [4: 0] reg_waddr;
wire [`XLEN - 1: 0] reg_wdata; // 这里目前是 ALU 计算的结果

// 2. 解包：从流水线寄存器中取出信号
// 顺序参考 ExecuteUnit.v 中的打包顺序: {valid, pc, reg_wen, reg_waddr, reg_wdata}
assign {valid, pc, reg_wen, reg_waddr, reg_wdata} = memoryStage;

// TODO: 未来如果实现 Load 指令 (如 lw, ld)，需要根据 MemToReg 信号选择数据
// wire [`XLEN-1:0] final_wdata = mem_read ? data_sram_rdata : reg_wdata;
// 目前直接将 ALU 结果传给 WB 阶段

// 3. 打包：发送给 WriteBackStage
assign writeBackStage = {
    valid,
    pc,
    reg_wen,
    reg_waddr,
    reg_wdata   // 直接透传
};

endmodule