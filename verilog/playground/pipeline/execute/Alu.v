`include "mycpu.h"

module Alu(
         input [`FU_OP_TYPE_WID - 1: 0] op,
         input [`XLEN - 1: 0] src1_data,
         input [`XLEN - 1: 0] src2_data,
         output [`XLEN - 1: 0] result
       );

reg [`XLEN - 1: 0] res;

// --- 基础运算辅助 ---
wire [31: 0] addw_res = src1_data[31: 0] + src2_data[31: 0];
wire [31: 0] subw_res = src1_data[31: 0] - src2_data[31: 0];
wire [31: 0] sllw_res = src1_data[31: 0] << src2_data[4: 0];
wire [31: 0] srlw_res = src1_data[31: 0] >> src2_data[4: 0];
wire [31: 0] sraw_res = $signed(src1_data[31: 0]) >>> src2_data[4: 0];

// --- 乘法辅助 (128位中间结果) ---
// 有符号 x 有符号
wire [127:0] mul_ss = $signed(src1_data) * $signed(src2_data);
// 无符号 x 无符号
wire [127:0] mul_uu = src1_data * src2_data;
// 有符号 x 无符号 (src2 补0扩展为正数)
wire [127:0] mul_su = $signed(src1_data) * $signed({1'b0, src2_data});

// --- 除法辅助变量 ---
wire div_by_zero = (src2_data == 0);
wire div_overflow = (src1_data == 64'h8000000000000000) && (src2_data == 64'hFFFFFFFFFFFFFFFF);
wire divw_by_zero = (src2_data[31:0] == 0);
wire divw_overflow = (src1_data[31:0] == 32'h80000000) && (src2_data[31:0] == 32'hFFFFFFFF);

always @(*) begin
    case(op)
        // Base Integer
        5'd1: res = src1_data + src2_data;
        5'd2: res = src1_data - src2_data;
        5'd3: res = src1_data << src2_data[5: 0];
        5'd4: res = ($signed(src1_data) < $signed(src2_data)) ? 64'd1 : 64'd0;
        5'd5: res = (src1_data < src2_data) ? 64'd1 : 64'd0;
        5'd6: res = src1_data ^ src2_data;
        5'd7: res = src1_data >> src2_data[5: 0];
        5'd8: res = $signed(src1_data) >>> src2_data[5: 0];
        5'd9: res = src1_data | src2_data;
        5'd10:res = src1_data & src2_data;
        
        // Word Integer
        5'd11: res = {{32{addw_res[31]}}, addw_res};
        5'd12: res = {{32{subw_res[31]}}, subw_res};
        5'd13: res = {{32{sllw_res[31]}}, sllw_res};
        5'd14: res = {{32{srlw_res[31]}}, srlw_res};
        5'd15: res = {{32{sraw_res[31]}}, sraw_res};
        5'd16: res = src2_data; // LUI

        // --- M Extension (Multiplication) ---
        5'd17: res = mul_ss[63:0];   // MUL
        5'd18: res = mul_ss[127:64]; // MULH (signed x signed)
        5'd19: res = mul_su[127:64]; // MULHSU (signed x unsigned)
        5'd20: res = mul_uu[127:64]; // MULHU (unsigned x unsigned)

        // --- M Extension (Division) ---
        // DIV: Signed divide
        5'd21: begin 
            if (div_by_zero) res = 64'hFFFFFFFFFFFFFFFF; // -1
            else if (div_overflow) res = 64'h8000000000000000;
            else res = $signed(src1_data) / $signed(src2_data);
        end
        // DIVU: Unsigned divide
        5'd22: begin
            if (div_by_zero) res = 64'hFFFFFFFFFFFFFFFF; // Max value
            else res = src1_data / src2_data;
        end
        // REM: Signed remainder
        5'd23: begin
            if (div_by_zero) res = src1_data;
            else if (div_overflow) res = 64'h0;
            else res = $signed(src1_data) % $signed(src2_data);
        end
        // REMU: Unsigned remainder
        5'd24: begin
            if (div_by_zero) res = src1_data;
            else res = src1_data % src2_data;
        end

        // --- M Extension (Word Ops) ---
        // MULW: 32-bit mul, sign-extended
        5'd25: begin
            res = {{32{mul_ss[31]}}, mul_ss[31:0]}; // Truncate to 32 then sext
        end
        // DIVW
        5'd26: begin
            if (divw_by_zero) res = 64'hFFFFFFFFFFFFFFFF; // -1 (sext)
            else if (divw_overflow) res = 64'hFFFFFFFF80000000; // -2^31 (sext)
            else res = {{32{1'b0}}, $signed(src1_data[31:0]) / $signed(src2_data[31:0])}; // Result is typically sext, but let's be safe: Verilog / result is 32 bit here
            // Correct way for DIVW: result is 32-bit signed, then sign-extend to 64
            if (!divw_by_zero && !divw_overflow) begin
                reg [31:0] temp_divw = $signed(src1_data[31:0]) / $signed(src2_data[31:0]);
                res = {{32{temp_divw[31]}}, temp_divw};
            end
        end
        // DIVUW
        5'd27: begin
            if (divw_by_zero) res = 64'hFFFFFFFFFFFFFFFF;
            else begin
                reg [31:0] temp_divuw = src1_data[31:0] / src2_data[31:0];
                res = {{32{temp_divuw[31]}}, temp_divuw}; // DIVUW result is sign-extended 32-bit
            end
        end
        // REMW
        5'd28: begin
            if (divw_by_zero) res = {{32{src1_data[31]}}, src1_data[31:0]};
            else if (divw_overflow) res = 64'h0;
            else begin
                reg [31:0] temp_remw = $signed(src1_data[31:0]) % $signed(src2_data[31:0]);
                res = {{32{temp_remw[31]}}, temp_remw};
            end
        end
        // REMUW
        5'd29: begin
            if (divw_by_zero) res = {{32{src1_data[31]}}, src1_data[31:0]};
            else begin
                reg [31:0] temp_remuw = src1_data[31:0] % src2_data[31:0];
                res = {{32{temp_remuw[31]}}, temp_remuw};
            end
        end

        default: res = 64'd0;
    endcase
end

assign result = res;
endmodule