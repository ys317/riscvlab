`include "mycpu.h"

module MemoryStage(
         input clock,
         input reset,
         input [`EXE_MEM_WID - 1: 0] executeUnit,
         output [`EXE_MEM_WID - 1: 0] memoryUnit
       );

reg [`EXE_MEM_WID - 1: 0] data;

always @(posedge clock) begin
    if (reset) begin
        data <= 0;
    end
    else begin
        // 简单的流水线锁存逻辑
        data <= executeUnit;
    end
end

assign memoryUnit = data;

endmodule