`include "mycpu.h"

module ExecuteStage(
         input clock,
         input reset,
         input [`ID_EXE_WID - 1: 0] decodeUnit,
         output [`ID_EXE_WID - 1: 0] executeUnit
       );

reg [`ID_EXE_WID - 1: 0] data;

always @(posedge clock) begin
    if (reset) begin
        data <= 0;
    end
    else begin
        // 每个时钟上升沿，将 ID 阶段传来的信号传递给 EX 阶段
        data <= decodeUnit;
    end
end

assign executeUnit = data;

endmodule