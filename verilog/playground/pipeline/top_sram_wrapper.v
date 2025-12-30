`include "mycpu.h"

// 不要修改此处的代码！！！
module top(
         input clock,
         input reset,
         // Interrupts
         input mei,      // to PLIC
         input msi,      // to CLINT
         input mti,      // to CLINT
         input sei,      // to PLIC
         // inst sram interface
         output inst_sram_en,
         output [ 3: 0] inst_sram_wen,
         output [31: 0] inst_sram_addr,
         output [31: 0] inst_sram_wdata,
         input [31: 0] inst_sram_rdata,
         // data sram interface
         output data_sram_en,
         output [ 7: 0] data_sram_wen,
         output [31: 0] data_sram_addr,
         output [63: 0] data_sram_wdata,
         input [63: 0] data_sram_rdata,
         // trace debug interface
         output debug_commit,
         output [63: 0] debug_pc,
         output [4: 0] debug_rf_wnum,
         output [63: 0] debug_rf_wdata
       );
// 不要修改上方的代码！！！

// -----------------------------------------------------------------------------
// Signal Definitions
// -----------------------------------------------------------------------------

// IF -> ID
wire [`IF_ID_WID - 1: 0] decodeStage; // FetchUnit output

// ID Stage Internal
wire [`IF_ID_WID - 1: 0] decodeUnit;  // DecoderStage output

// ID -> EX
wire [`ID_EXE_WID - 1: 0] executeStage; // DecodeUnit output

// RegFile Interface
wire [`XLEN - 1: 0] src1_rdata;
wire [`XLEN - 1: 0] src2_rdata;
wire [4: 0] src1_raddr;
wire [4: 0] src2_raddr;
wire reg_wen;
wire [4: 0] reg_waddr;
wire [`XLEN - 1: 0] reg_wdata;

// EX Stage Internal
wire [`ID_EXE_WID - 1: 0] executeUnit_wire; // ExecuteStage output

// EX -> MEM
wire [`EXE_MEM_WID - 1: 0] memoryStage_wire; // ExecuteUnit output

// MEM Stage Internal
wire [`EXE_MEM_WID - 1: 0] memoryUnit_wire; // MemoryStage output

// MEM -> WB
wire [`MEM_WB_WID - 1: 0] writeBackStage_wire; // MemoryUnit output

// WB Stage Internal
wire [`MEM_WB_WID - 1: 0] writeBackUnit_wire; // WriteBackStage output

// -----------------------------------------------------------------------------
// Module Instantiations
// -----------------------------------------------------------------------------

// 1. Fetch Stage
FetchUnit u_FetchUnit(
            .clock ( clock ),
            .reset ( reset ),
            .decodeStage ( decodeStage ),
            .inst_sram_en ( inst_sram_en ),
            .inst_sram_wen ( inst_sram_wen ),
            .inst_sram_addr ( inst_sram_addr ),
            .inst_sram_wdata ( inst_sram_wdata ),
            .inst_sram_rdata ( inst_sram_rdata )
          );

// 2. Decode Stage
DecoderStage u_DecoderStage(
               .clock ( clock ),
               .reset ( reset ),
               .fetchUnit ( decodeStage ),
               .decodeUnit ( decodeUnit )
             );

DecodeUnit u_DecodeUnit(
             .decodeStage ( decodeUnit ),
             .src1_raddr ( src1_raddr ),
             .src1_rdata ( src1_rdata ),
             .src2_raddr ( src2_raddr ),
             .src2_rdata ( src2_rdata ),
             .executeStage ( executeStage )
           );

// Register File (Connected to ID for read, WB for write)
ARegfile u_ARegfile(
    .clock ( clock ),
    .reset ( reset ),
    .src1_raddr ( src1_raddr ),
    .src1_rdata ( src1_rdata ),
    .src2_raddr ( src2_raddr ),
    .src2_rdata ( src2_rdata ),
    .reg_wen    ( reg_wen ),
    .reg_waddr  ( reg_waddr ),
    .reg_wdata  ( reg_wdata )
);

// 3. Execute Stage
ExecuteStage u_ExecuteStage(
    .clock ( clock ),
    .reset ( reset ),
    .decodeUnit ( executeStage ),    // Input from ID
    .executeUnit ( executeUnit_wire ) // Output to EX Unit
);

ExecuteUnit u_ExecuteUnit(
    .executeStage ( executeUnit_wire ),
    .memoryStage ( memoryStage_wire ), // Output to MEM Stage
    // SRAM Interface
    .data_sram_en ( data_sram_en ),
    .data_sram_wen ( data_sram_wen ),
    .data_sram_addr ( data_sram_addr ),
    .data_sram_wdata ( data_sram_wdata )
);

// 4. Memory Stage
MemoryStage u_MemoryStage(
    .clock ( clock ),
    .reset ( reset ),
    .executeUnit ( memoryStage_wire ), // Input from EX
    .memoryUnit ( memoryUnit_wire )    // Output to MEM Unit
);

MemoryUnit u_MemoryUnit(
    .memoryStage ( memoryUnit_wire ),
    .writeBackStage ( writeBackStage_wire ), // Output to WB Stage
    .data_sram_rdata ( data_sram_rdata )
);

// 5. WriteBack Stage
WriteBackStage u_WriteBackStage(
    .clock ( clock ),
    .reset ( reset ),
    .memoryUnit ( writeBackStage_wire ), // Input from MEM
    .writeBackUnit ( writeBackUnit_wire ) // Output to WB Unit
);

WriteBackUnit u_WriteBackUnit(
    .writeBackStage ( writeBackUnit_wire ),
    // Debug Interface (Outputs to top)
    .debug_commit ( debug_commit ),
    .debug_pc ( debug_pc ),
    .debug_rf_wnum ( debug_rf_wnum ),
    .debug_rf_wdata ( debug_rf_wdata ),
    // RegFile Write Interface (Internal)
    .reg_wen ( reg_wen ),
    .reg_waddr ( reg_waddr ),
    .reg_wdata ( reg_wdata )
);

endmodule