module wb_stage (
    input wire              clk,
    input wire              rstn,
    // 上一级流水线
    input wire [31:0]      mem_wb_lsu_load_data,
    input wire             mem_wb_reg_write,
    input wire [2:0]       mem_wb_reg_src,
    input wire [4:0]       mem_wb_rd1_addr,
    input wire [31:0]      mem_wb_reg_rdata1,
    input wire [31:0]      mem_wb_alu_result,
    input wire [31:0]      mem_wb_imm_extend,
    input wire [31:0]      mem_wb_pc,
    input wire             mem_wb_valid,
    input wire             mem_wb_exception_valid,
    input wire [31:0]      mem_wb_exception_cause,
    input wire [31:0]      mem_wb_exception_tval,
    input wire [11:0]      mem_wb_csr_addr,
    input wire [31:0]      mem_wb_csr_rdata,
    input wire [31:0]      mem_wb_csr_wdata,
    input wire             mem_wb_csr_write,
    input wire             mem_wb_is_mret,
    // reg写回
    output wire             reg_we,
    output wire [31:0]      reg_waddr1,
    output wire [31:0]      reg_wdata1,
    // csr写回
    output wire             csr_we,
    output wire [31:0]      csr_waddr,
    output wire [31:0]      csr_wdata,
    output wire [31:0]      csr_mepc,
    output wire [31:0]      csr_mcause,
    output wire [31:0]      csr_mtval,    
    // trap
    input wire              mret_valid,
    input wire [1:0]        trap_cause_src
    output wire             mem_valid,
    output reg              wb_exception_valid,
    output reg [31:0]       wb_exception_cause,
    output reg [31:0]       wb_exception_tval,
    output wire             wb_is_mret,
    output wire             wb_is_csr

);

    assign mem_valid  = mem_wb_valid;
    assign wb_is_csr = mem_wb_csr_write;
    assign wb_is_mret = mem_wb_is_mret;
    assign reg_we     = rstn && mem_wb_reg_write && mem_valid && !mem_wb_exception_valid && !mret_valid;
    assign reg_waddr1 = mem_wb_rd1;
    assign reg_wdata1 =
        (mem_wb_reg_src == REG_SRC_ALU) ? mem_wb_alu_result :
        (mem_wb_reg_src == REG_SRC_MEM) ? mem_wb_lsu_load_data :
        (mem_wb_reg_src == REG_SRC_PC4) ? mem_wb_pc + 4 :
        (mem_wb_reg_src == REG_SRC_IMM) ? mem_wb_imm_extend :
        (mem_wb_reg_src == REG_SRC_CSR) ? mem_wb_csr_rdata :
        32'h0;

    assign csr_we = rstn && mem_wb_csr_write && mem_valid && !mem_wb_exception_valid && !mret_valid;
    assign csr_waddr = mem_wb_csr_addr;
    assign csr_wdata = mem_wb_csr_wdata;
    csr_mepc



    // 异常检测
    always @(*) begin
        wb_exception_valid = 1'h0;
        wb_exception_cause = 32'h0;
        wb_exception_tval  = 32'h0;
        if (mem_valid) begin
            if (mem_wb_exception_valid) begin
                wb_exception_valid = ex_mem_exception_valid;
                wb_exception_cause = ex_mem_exception_cause;
                wb_exception_tval  = ex_mem_exception_tval;
            end
    end


endmodule