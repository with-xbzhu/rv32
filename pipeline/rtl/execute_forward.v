module execute_forward(
    input wire [4:0] id_ex_rs1,
    input wire [4:0] id_ex_rs2,
    input wire [11:0] csr_raddr,
    // ex-mem
    input wire [4:0] ex_mem_rd1,
    input wire ex_mem_reg_write,
    input wire mem_result_ready,
    input wire [11:0] ex_mem_csr_waddr,
    input wire ex_mem_csr_write,
    // mem-wb
    input wire [4:0] mem_wb_rd1,
    input wire mem_wb_reg_write,
    input wire [11:0] mem_wb_csr_waddr,
    input wire mem_wb_csr_write,
    // output src
    output reg [1:0] reg_rdata1_forward_src,
    output reg [1:0] reg_rdata2_forward_src,
    output reg [1:0] csr_rdata_forward_src
);

    `include "../include/execute_forward.vh"

    wire rs1_match_mem = (id_ex_rs1 == ex_mem_rd1) && ex_mem_reg_write && (ex_mem_rd1 != 5'h0);
    wire rs1_match_wb  = (id_ex_rs1 == mem_wb_rd1) && mem_wb_reg_write && (mem_wb_rd1 != 5'h0);
    wire rs2_match_mem = (id_ex_rs2 == ex_mem_rd1) && ex_mem_reg_write && (ex_mem_rd1 != 5'h0);
    wire rs2_match_wb  = (id_ex_rs2 == mem_wb_rd1) && mem_wb_reg_write && (mem_wb_rd1 != 5'h0);
    wire csr_match_mem = (csr_raddr == ex_mem_csr_waddr) && ex_mem_csr_write;
    wire csr_match_wb  = (csr_raddr == mem_wb_csr_waddr) && mem_wb_csr_write;

    always @(*) begin
        reg_rdata1_forward_src = EX_FWD_SRC_NONE;
        if (rs1_match_mem) begin
            if (mem_result_ready) begin
                reg_rdata1_forward_src = EX_FWD_SRC_MEM;
            end
        end
        else if (rs1_match_wb) begin
            reg_rdata1_forward_src = EX_FWD_SRC_WB;
        end
    end

    always @(*) begin
        reg_rdata2_forward_src = EX_FWD_SRC_NONE;
        if (rs2_match_mem) begin
            if (mem_result_ready) begin
                reg_rdata2_forward_src = EX_FWD_SRC_MEM;
            end
        end
        else if (rs2_match_wb) begin
            reg_rdata2_forward_src = EX_FWD_SRC_WB;
        end
    end

    always @(*) begin
        csr_rdata_forward_src = EX_FWD_SRC_NONE;
        if (csr_match_mem) begin
            csr_rdata_forward_src = EX_FWD_SRC_MEM;
        end
        else if (csr_match_wb) begin
            csr_rdata_forward_src = EX_FWD_SRC_WB;
        end
    end

endmodule