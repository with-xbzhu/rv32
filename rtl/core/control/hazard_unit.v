module hazard_unit (
    input  wire        rstn,
    // ID: GPR consumer
    input  wire        id_exec_valid,
    input  wire [4:0]  id_rs1_addr,
    input  wire        id_rs1_used,
    input  wire [4:0]  id_rs2_addr,
    input  wire        id_rs2_used,
    // EX: GPR/CSR consumer and load producer
    input  wire        ex_valid,
    input  wire [4:0]  ex_rs1_addr,
    input  wire        ex_rs1_used,
    input  wire [4:0]  ex_rs2_addr,
    input  wire        ex_rs2_used,
    input  wire [11:0] ex_csr_addr,
    input  wire        ex_is_csr,
    input  wire [4:0]  ex_rd1_addr,
    input  wire        ex_is_load,
    // MEM: GPR/CSR producer
    input  wire        mem_valid,
    input  wire [4:0]  mem_rd1_addr,
    input  wire        mem_reg_forward_en,
    input  wire [11:0] mem_csr_addr,
    input  wire        mem_csr_write,
    // WB: GPR/CSR producer
    input  wire        wb_valid,
    input  wire [4:0]  wb_rd1_addr,
    input  wire        wb_reg_we,
    input  wire [11:0] wb_csr_addr,
    input  wire        wb_csr_we,
    // Forwarding control
    output wire        id_rs1_src,
    output wire        id_rs2_src,
    output wire [1:0]  ex_rs1_src,
    output wire [1:0]  ex_rs2_src,
    output wire [1:0]  ex_csr_src,
    // Stall control
    output wire        load_use_hazard
);

    `include "core.vh"

    wire match_valid_id_wb, match_valid_id_ex, match_valid_ex_mem, match_valid_ex_wb;
    wire id_wb_rs1_matched, id_wb_rs2_matched;
    wire ex_mem_rs1_matched, ex_mem_rs2_matched, ex_mem_csr_matched;
    wire ex_wb_rs1_matched, ex_wb_rs2_matched, ex_wb_csr_matched;
    wire id_ex_rs1_load_use, id_ex_rs2_load_use;

    assign match_valid_id_ex  = rstn && id_exec_valid && ex_valid;
    assign match_valid_id_wb  = rstn && id_exec_valid && wb_valid;
    assign match_valid_ex_mem = rstn && ex_valid && mem_valid;
    assign match_valid_ex_wb  = rstn && ex_valid && wb_valid;

    // wb要写回的reg数据bypass到id阶段
    assign id_wb_rs1_matched = match_valid_id_wb && id_rs1_used && wb_reg_we && (id_rs1_addr == wb_rd1_addr) && (wb_rd1_addr != 5'h0);
    assign id_wb_rs2_matched = match_valid_id_wb && id_rs2_used && wb_reg_we && (id_rs2_addr == wb_rd1_addr) && (wb_rd1_addr != 5'h0);
    
    // ex阶段要在wb阶段写回的reg数据bypass到ex阶段
    assign ex_mem_rs1_matched = match_valid_ex_mem && ex_rs1_used && mem_reg_forward_en && (ex_rs1_addr == mem_rd1_addr) && (mem_rd1_addr != 5'h0);
    assign ex_mem_rs2_matched = match_valid_ex_mem && ex_rs2_used && mem_reg_forward_en && (ex_rs2_addr == mem_rd1_addr) && (mem_rd1_addr != 5'h0);
    
    // ex阶段要在wb阶段写回的csr数据bypass到ex阶段
    assign ex_mem_csr_matched = match_valid_ex_mem && ex_is_csr && mem_csr_write && (ex_csr_addr == mem_csr_addr);
    
    // wb阶段要写回的reg数据bypass到ex阶段
    assign ex_wb_rs1_matched = match_valid_ex_wb && ex_rs1_used && wb_reg_we && (ex_rs1_addr == wb_rd1_addr) && (wb_rd1_addr != 5'h0);
    assign ex_wb_rs2_matched = match_valid_ex_wb && ex_rs2_used && wb_reg_we && (ex_rs2_addr == wb_rd1_addr) && (wb_rd1_addr != 5'h0);
    
    // wb阶段要写回的csr数据bypass到ex阶段
    assign ex_wb_csr_matched = match_valid_ex_wb && ex_is_csr && wb_csr_we && (ex_csr_addr == wb_csr_addr);
    
    // id阶段判断ex阶段的指令是不是load并且目标是id阶段指令的rs1/rs2
    assign id_ex_rs1_load_use = match_valid_id_ex && id_rs1_used && ex_is_load && (id_rs1_addr == ex_rd1_addr) && (ex_rd1_addr != 5'h0);
    assign id_ex_rs2_load_use = match_valid_id_ex && id_rs2_used && ex_is_load && (id_rs2_addr == ex_rd1_addr) && (ex_rd1_addr != 5'h0);

    
    // id阶段数据选择：wb > 本阶段
    assign id_rs1_src =
        id_wb_rs1_matched ?
        ID_FWD_SRC_WB :
        ID_FWD_SRC_NONE;

    assign id_rs2_src =
        id_wb_rs2_matched ?
        ID_FWD_SRC_WB :
        ID_FWD_SRC_NONE;

    // ex阶段数据选择：mem > wb > 本阶段
    assign ex_rs1_src =
        ex_mem_rs1_matched ? EX_FWD_SRC_MEM :
        ex_wb_rs1_matched  ? EX_FWD_SRC_WB  :
        EX_FWD_SRC_NONE;

    assign ex_rs2_src =
        ex_mem_rs2_matched ? EX_FWD_SRC_MEM :
        ex_wb_rs2_matched  ? EX_FWD_SRC_WB  :
        EX_FWD_SRC_NONE;

    assign ex_csr_src =
        ex_mem_csr_matched ? EX_FWD_SRC_MEM :
        ex_wb_csr_matched  ? EX_FWD_SRC_WB  :
        EX_FWD_SRC_NONE;

    // load use hazard，只要有一个rs存在
    assign load_use_hazard = id_ex_rs1_load_use || id_ex_rs2_load_use;

endmodule