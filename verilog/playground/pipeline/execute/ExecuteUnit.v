`include "mycpu.h"

module ExecuteUnit(
         input [`ID_EXE_WID - 1: 0] executeStage,
         output [`EXE_MEM_WID - 1: 0] memoryStage,
         output data_sram_en,
         output [7: 0] data_sram_wen,
         output [31: 0] data_sram_addr,
         output [63: 0] data_sram_wdata
       );

wire valid;
wire [`XLEN - 1: 0] pc;
wire [`FU_OP_TYPE_WID - 1: 0] op;
wire reg_wen;
wire [4: 0] reg_waddr;
wire [`XLEN - 1: 0] src1_data;
wire [`XLEN - 1: 0] src2_data;

// 直接解包，这里的 src1/src2 已经是 Decode 处理好的“最终操作数”
assign {valid, pc, op, reg_wen, reg_waddr, src1_data, src2_data} = executeStage;

wire [`XLEN - 1: 0] reg_wdata;

Alu u_Alu(
      .op ( op ),
      .src1_data ( src1_data ),
      .src2_data ( src2_data ),
      .result ( reg_wdata )
    );

assign data_sram_en = 1'b0;
assign data_sram_wen = 8'b0;
assign data_sram_addr = 32'b0;
assign data_sram_wdata = 64'b0;

assign memoryStage = {
    valid,
    pc,
    reg_wen,
    reg_waddr,
    reg_wdata
};

endmodule