`include "mycpu.h"

module DecodeUnit(
         input [`IF_ID_WID - 1: 0] decodeStage,
         output [4: 0] src1_raddr,
         input [`XLEN - 1: 0] src1_rdata,
         output [4: 0] src2_raddr,
         input [`XLEN - 1: 0] src2_rdata,
         output [`ID_EXE_WID - 1: 0] executeStage
       );

wire valid;
wire [`XLEN - 1: 0] pc;
wire [`XLEN - 1: 0] inst;
assign {valid, pc, inst} = decodeStage;

wire [`INFO_WID - 1: 0] info;

// 额外的连线，接收 Decoder 的新输出
wire [`XLEN - 1: 0] imm;
wire alu_src1_sel;
wire alu_src2_sel;

Decoder u_Decoder(
    .inst(inst),
    .info(info),
    // 连接新端口
    .imm_out(imm),
    .alu_src1_sel_out(alu_src1_sel),
    .alu_src2_sel_out(alu_src2_sel)
);

wire [`FU_OP_TYPE_WID - 1: 0] op;
wire reg_wen;
wire [4: 0] reg_waddr;

// 解包 info (info 格式完全没变，符合 mycpu.h)
assign {src1_raddr, src2_raddr, op, reg_wen, reg_waddr} = info;

// --- 关键逻辑：在译码级进行操作数选择 ---

// 准备传给 EX 级的最终操作数
wire [`XLEN - 1: 0] final_src1;
wire [`XLEN - 1: 0] final_src2;

// 如果是 AUIPC，Src1 替换为 PC；否则用寄存器值
assign final_src1 = alu_src1_sel ? pc : src1_rdata;

// 如果是 I/U 型指令，Src2 替换为立即数；否则用寄存器值
assign final_src2 = alu_src2_sel ? imm : src2_rdata;

// 打包发送到 EX 级
// 注意：我们将 final_src1/2 放入了原本 src1/2_data 的位置
// 这样不需要修改 ID_EXE_WID 的位宽
assign executeStage = {
         valid,
         pc,
         op,
         reg_wen,
         reg_waddr,
         final_src1, // 可能是寄存器值，也可能是 PC
         final_src2  // 可能是寄存器值，也可能是 Imm
       };

endmodule