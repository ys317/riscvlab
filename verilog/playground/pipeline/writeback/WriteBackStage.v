`include "mycpu.h"

module WriteBackStage(
         input clock,
         input reset,
         input [`MEM_WB_WID - 1: 0] memoryUnit,
         output [`MEM_WB_WID - 1: 0] writeBackUnit
       );

reg [`MEM_WB_WID - 1: 0] data;

always @(posedge clock) begin
    if (reset) begin
        data <= 0;
    end
    else begin
        // 将 Memory 阶段的数据锁存并传递给 WriteBack 阶段
        data <= memoryUnit;
    end
end

assign writeBackUnit = data;

endmodule