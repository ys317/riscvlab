`include "mycpu.h"

module Decoder(
         input [`XLEN - 1: 0] inst,
         output [`INFO_WID - 1: 0] info,
         // 保持上一步增加的独立端口
         output [`XLEN - 1: 0] imm_out,
         output alu_src1_sel_out,
         output alu_src2_sel_out
       );

// 1. 基础字段
wire [6: 0] opcode = inst[6: 0];
wire [2: 0] funct3 = inst[14: 12];
wire [6: 0] funct7 = inst[31: 25];
wire [4: 0] rs     = inst[19: 15];
wire [4: 0] rt     = inst[24: 20];
wire [4: 0] rd     = inst[11: 7];

wire [4: 0] src1_raddr = rs;
wire [4: 0] src2_raddr = rt;
wire [4: 0] reg_waddr  = rd;

// 2. 指令类型识别
// R-Type Base
wire op_r   = (opcode == 7'b0110011) && (funct7 == 7'b0000000); // 普通运算
wire op_rw  = (opcode == 7'b0111011) && (funct7 == 7'b0000000); // 32位普通运算
// R-Type SUB/SRA Special
wire op_r_sub = (opcode == 7'b0110011) && (funct7 == 7'b0100000);
wire op_rw_sub= (opcode == 7'b0111011) && (funct7 == 7'b0100000);

// --- M-Extension (乘除法) ---
// Opcode 与 R-Type 相同，但 funct7 为 0x01
wire op_m   = (opcode == 7'b0110011) && (funct7 == 7'b0000001); 
wire op_mw  = (opcode == 7'b0111011) && (funct7 == 7'b0000001); 

// I-Type & U-Type
wire op_i   = (opcode == 7'b0010011); 
wire op_iw  = (opcode == 7'b0011011); 
wire inst_lui   = (opcode == 7'b0110111);
wire inst_auipc = (opcode == 7'b0010111);

// 3. 具体指令细分 (R-Base & Sub)
wire inst_add  = op_r && (funct3 == 3'b000);
wire inst_sub  = op_r_sub && (funct3 == 3'b000);
wire inst_sll  = op_r && (funct3 == 3'b001);
wire inst_slt  = op_r && (funct3 == 3'b010);
wire inst_sltu = op_r && (funct3 == 3'b011);
wire inst_xor  = op_r && (funct3 == 3'b100);
wire inst_srl  = op_r && (funct3 == 3'b101);
wire inst_sra  = op_r_sub && (funct3 == 3'b101);
wire inst_or   = op_r && (funct3 == 3'b110);
wire inst_and  = op_r && (funct3 == 3'b111);

wire inst_addw = op_rw && (funct3 == 3'b000);
wire inst_subw = op_rw_sub && (funct3 == 3'b000);
wire inst_sllw = op_rw && (funct3 == 3'b001);
wire inst_srlw = op_rw && (funct3 == 3'b101);
wire inst_sraw = op_rw_sub && (funct3 == 3'b101);

// I-Type 细分
wire inst_addi  = op_i && (funct3 == 3'b000);
wire inst_slti  = op_i && (funct3 == 3'b010);
wire inst_sltiu = op_i && (funct3 == 3'b011);
wire inst_xori  = op_i && (funct3 == 3'b100);
wire inst_ori   = op_i && (funct3 == 3'b110);
wire inst_andi  = op_i && (funct3 == 3'b111);
wire inst_slli  = op_i && (funct3 == 3'b001) && (funct7[6:1] == 6'b000000);
wire inst_srli  = op_i && (funct3 == 3'b101) && (funct7[6:1] == 6'b000000);
wire inst_srai  = op_i && (funct3 == 3'b101) && (funct7[6:1] == 6'b010000);

wire inst_addiw = op_iw && (funct3 == 3'b000);
wire inst_slliw = op_iw && (funct3 == 3'b001) && (funct7 == 7'b0000000);
wire inst_srliw = op_iw && (funct3 == 3'b101) && (funct7 == 7'b0000000);
wire inst_sraiw = op_iw && (funct3 == 3'b101) && (funct7 == 7'b0100000);

// --- M-Extension 指令 ---
wire inst_mul    = op_m && (funct3 == 3'b000);
wire inst_mulh   = op_m && (funct3 == 3'b001);
wire inst_mulhsu = op_m && (funct3 == 3'b010);
wire inst_mulhu  = op_m && (funct3 == 3'b011);
wire inst_div    = op_m && (funct3 == 3'b100);
wire inst_divu   = op_m && (funct3 == 3'b101);
wire inst_rem    = op_m && (funct3 == 3'b110);
wire inst_remu   = op_m && (funct3 == 3'b111);

wire inst_mulw   = op_mw && (funct3 == 3'b000);
wire inst_divw   = op_mw && (funct3 == 3'b100);
wire inst_divuw  = op_mw && (funct3 == 3'b101);
wire inst_remw   = op_mw && (funct3 == 3'b110);
wire inst_remuw  = op_mw && (funct3 == 3'b111);

// 4. 立即数与控制信号
wire [`XLEN - 1: 0] imm_i = {{52{inst[31]}}, inst[31:20]};
wire [`XLEN - 1: 0] imm_u = {{32{inst[31]}}, inst[31:12], 12'b0};

wire [`XLEN - 1: 0] imm = (op_i | op_iw)          ? imm_i :
                          (inst_lui | inst_auipc) ? imm_u : 
                          64'b0;

assign imm_out = imm;

wire alu_src1_sel = inst_auipc; 
assign alu_src1_sel_out = alu_src1_sel;

wire alu_src2_sel = op_i | op_iw | inst_lui | inst_auipc;
assign alu_src2_sel_out = alu_src2_sel;

// 5. ALU 操作码映射 (新增 17-29 号)
wire [`FU_OP_TYPE_WID - 1: 0] op = 
    // 基础运算
    (inst_add | inst_addi | inst_auipc) ? 5'd1  : 
    (inst_sub)                          ? 5'd2  : 
    (inst_sll | inst_slli)              ? 5'd3  : 
    (inst_slt | inst_slti)              ? 5'd4  : 
    (inst_sltu| inst_sltiu)             ? 5'd5  : 
    (inst_xor | inst_xori)              ? 5'd6  : 
    (inst_srl | inst_srli)              ? 5'd7  : 
    (inst_sra | inst_srai)              ? 5'd8  : 
    (inst_or  | inst_ori)               ? 5'd9  : 
    (inst_and | inst_andi)              ? 5'd10 : 
    (inst_addw| inst_addiw)             ? 5'd11 : 
    (inst_subw)                         ? 5'd12 : 
    (inst_sllw| inst_slliw)             ? 5'd13 : 
    (inst_srlw| inst_srliw)             ? 5'd14 : 
    (inst_sraw| inst_sraiw)             ? 5'd15 : 
    (inst_lui)                          ? 5'd16 : 
    // M 扩展指令
    (inst_mul)                          ? 5'd17 :
    (inst_mulh)                         ? 5'd18 :
    (inst_mulhsu)                       ? 5'd19 :
    (inst_mulhu)                        ? 5'd20 :
    (inst_div)                          ? 5'd21 :
    (inst_divu)                         ? 5'd22 :
    (inst_rem)                          ? 5'd23 :
    (inst_remu)                         ? 5'd24 :
    (inst_mulw)                         ? 5'd25 :
    (inst_divw)                         ? 5'd26 :
    (inst_divuw)                        ? 5'd27 :
    (inst_remw)                         ? 5'd28 :
    (inst_remuw)                        ? 5'd29 :
    5'd0;

// M 扩展指令也需要写回寄存器
wire reg_wen = op_r | op_rw | op_r_sub | op_rw_sub | op_i | op_iw | 
               inst_lui | inst_auipc | op_m | op_mw;

assign info = {
         src1_raddr,
         src2_raddr,
         op,
         reg_wen,
         reg_waddr
       };
endmodule