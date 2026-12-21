module hazard_unit(
    input wire          rstn,
    // id, consumer: gpr/load
    input wire          id_valid,
    input wire [4:0]    id_rs1_addr,
    input wire          id_rs1_used,
    input wire [4:0]    id_rs2_addr,
    input wire          id_rs2_used,
    // ex, consumer: gpr/csr; producer: load
    input wire          ex_valid,
    input wire [4:0]    ex_rs1_addr,
    input wire          ex_rs1_used,
    input wire [4:0]    ex_rs2_addr,
    input wire          ex_rs2_used,
    input wire [11:0]   ex_csr_addr,
    input wire          ex_csr_used,
    input wire [4:0]    ex_rd1_addr,
    input wire          ex_is_load,
    // mem, producer: gpr/csr
    input wire          mem_valid,
    input wire [4:0]    mem_rd1_addr,
    input wire          mem_reg_write,
    input wire [11:0]   mem_csr_addr,
    input wire          mem_csr_write,
    // wb, producer: gpr/csr
    input wire          wb_valid,
    input wire [4:0]    wb_rd1_addr,
    input wire          wb_reg_write,
    input wire [11:0]   wb_csr_addr,
    input wire          wb_csr_write,
    // output
    output reg [1:0]    ex_rs1_src,
    output reg [1:0]    ex_rs2_src,
    output reg [1:0]    ex_csr_src,
    output reg          id_rs1_src,
    output reg          id_rs2_src,
    output reg          load_use_hazard
);

    wire match_valid_id_wb, match_valid_id_ex, match_valid_ex_mem, match_valid_ex_wb;
    wire id_wb_rs1_matched, id_wb_rs2_matched;
    wire ex_mem_rs1_matched, ex_mem_rs2_matched, ex_mem_csr_matched;
    wire ex_wb_rs1_matched, ex_wb_rs2_matched, ex_wb_csr_matched;
    wire id_ex_rs1_load_use, id_ex_rs2_load_use;

    assign match_valid_id_ex  = rstn && id_valid && ex_valid;
    assign match_valid_id_wb  = rstn && id_valid && wb_valid;
    assign match_valid_ex_mem = rstn && ex_valid && mem_valid;
    assign match_valid_ex_wb  = rstn && ex_valid && wb_valid;

    assign id_wb_rs1_matched = match_valid_id_wb && id_rs1_used && wb_reg_write && (id_rs1_addr == wb_rd1_addr) && (wb_rd1_addr != 5'h0);
    assign id_wb_rs2_matched = match_valid_id_wb && id_rs2_used && wb_reg_write && (id_rs2_addr == wb_rd1_addr) && (wb_rd1_addr != 5'h0);
    assign ex_mem_rs1_matched = match_valid_ex_mem && ex_rs1_used && mem_reg_write && (ex_rs1_addr == mem_rd1_addr) && (mem_rd1_addr != 5'h0);
    assign ex_mem_rs2_matched = match_valid_ex_mem && ex_rs2_used && mem_reg_write && (ex_rs2_addr == mem_rd1_addr) && (mem_rd1_addr != 5'h0);
    assign ex_mem_csr_matched = match_valid_ex_mem && ex_csr_used && mem_csr_write && (ex_csr_addr == mem_csr_addr);
    assign ex_wb_rs1_matched = match_valid_ex_wb && ex_rs1_used && wb_reg_write && (ex_rs1_addr == wb_rd1_addr) && (wb_rd1_addr != 5'h0);
    assign ex_wb_rs2_matched = match_valid_ex_wb && ex_rs2_used && wb_reg_write && (ex_rs2_addr == wb_rd1_addr) && (wb_rd1_addr != 5'h0);
    assign ex_wb_csr_matched = match_valid_ex_wb && ex_csr_used && wb_csr_write && (ex_csr_addr == wb_csr_addr);
    assign id_ex_rs1_load_use = match_valid_id_ex && id_rs1_used && ex_is_load && (id_rs1_addr == ex_rd1_addr) && (ex_rd1_addr != 5'h0);
    assign id_ex_rs2_load_use = match_valid_id_ex && id_rs2_used && ex_is_load && (id_rs2_addr == ex_rd1_addr) && (ex_rd1_addr != 5'h0);

    assign id_rs1_src =
        id_wb_rs1_matched ? ID_RS1_SRC_WB :
        1'h0;
    assign id_rs2_src =
        id_wb_rs2_matched ? ID_RS2_SRC_WB :
        1'h0;
    assign ex_rs1_src =
        ex_mem_rs1_matched ? EX_RS1_SRC_MEM :
        ex_wb_rs1_matched ? EX_RS1_SRC_WB :
        2'h0;
    assign ex_rs2_src =
        ex_mem_rs2_matched ? EX_RS2_SRC_MEM :
        ex_wb_rs2_matched ? EX_RS2_SRC_WB :
        2'h0;
    assign ex_csr_src =
        ex_mem_csr_matched ? EX_CSR_SRC_MEM :
        ex_wb_csr_matched ? EX_CSR_SRC_WB :
        2'h0;
    assign load_use_hazard = id_ex_rs1_load_use || id_ex_rs2_load_use;

endmodule