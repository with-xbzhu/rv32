module ex_stage (
    input wire          clk,
    input wire          rstn,
    // 上一级流水线寄存器
    input wire [3:0]    id_ex_alu_ctrl,
    input wire          id_ex_reg_write,
    input wire          id_ex_mem_write,
    input wire [2:0]    id_ex_reg_src,
    input wire [4:0]    id_ex_rd1_addr,
    input wire [31:0]   id_ex_reg_rdata1,
    input wire [31:0]   id_ex_reg_rdata2,
    input wire [31:0]   id_ex_imm_extend,
    input wire          id_ex_alu_src1, id_ex_alu_src2,
    input wire [31:0]   id_ex_pc,
    input wire [2:0]    id_ex_funct3,
    input wire [4:0]    id_ex_rs1_addr, id_ex_rs2_addr,
    input wire [6:0]    id_ex_opcode,
    input wire          id_ex_valid,
    input wire [11:0]   id_ex_csr_addr,
    input wire          id_ex_csr_write,
    input wire          id_ex_is_mret,
    input wire          id_ex_exception_valid,
    input wire [31:0]   id_ex_exception_cause,
    input wire [31:0]   id_ex_exception_tval,
    // controller
    output wire         branch_taken,
    output wire [31:0]  bru_target_addr,
    // hazard
    input wire [1:0]    ex_rs1_src,
    input wire [1:0]    ex_rs2_src,
    input wire [1:0]    ex_csr_src,
    input wire [31:0]   mem_reg_wdata1,
    input wire [31:0]   reg_wdata1,
    input wire [31:0]   mem_csr_wdata,
    input wire          ex_mem_flush,
    // trap
    input wire          trap_valid,
    input wire          mret_valid,
    output wire [31:0]  mstatus_out,
    output wire [31:0]  mie_out,
    output wire [31:0]  mip_out,
    output wire [31:0]  mtvec_out,
    output wire [31:0]  mepc_out,
    // csr wb
    input wire          csr_we,
    input wire [11:0]   csr_waddr,
    input wire [31:0]   csr_wdata,
    input wire [31:0]   mepc_in,
    input wire [31:0]   mcause_in,
    input wire [31:0]   mtval_in,
    // irq
    input wire          irq_external, 
    input wire          irq_software, 
    input wire          irq_timer,
    // 流水线寄存器
    output reg          ex_mem_reg_write,
    output reg          ex_mem_mem_write,
    output reg [2:0]    ex_mem_reg_src,
    output reg [4:0]    ex_mem_rd1_addr,
    output reg [31:0]   ex_mem_alu_result,
    output reg [2:0]    ex_mem_funct3,
    output reg [31:0]   ex_mem_reg_rdata1,
    output reg [31:0]   ex_mem_reg_rdata2,
    output reg [31:0]   ex_mem_imm_extend,
    output reg [31:0]   ex_mem_pc,
    output reg          ex_mem_valid,
    output reg          ex_mem_exception_valid,
    output reg [31:0]   ex_mem_exception_cause,
    output reg [31:0]   ex_mem_exception_tval,
    output reg [11:0]   ex_mem_csr_addr,
    output reg [31:0]   ex_mem_csr_rdata,
    output reg [31:0]   ex_mem_csr_wdata,
    output reg          ex_mem_csr_write,
    output reg          ex_mem_is_mret
);

    wire [31:0] ex_reg_rdata1, ex_reg_rdata2;
    wire [31:0] alu_op1, alu_op2;
    wire [31:0] alu_result;
    wire [31:0] csr_rdata;
    wire csr_raddr_legal, csr_waddr_legal;
    wire [31:0] ex_csr_rdata;
    wire branch_taken;
    wire bru_branch_taken;
    wire [31:0] bru_target_addr;
    wire        bru_addr_misaligned;
    wire        ex_is_csr;
    wire        csr_illegal_access;
    wire [31:0] ex_csr_wdata_mask;
    wire ex_csr_write_effective;
    reg         ex_exception_valid;
    reg [31:0]  ex_exception_cause;
    reg [31:0]  ex_exception_tval;

    assign ex_reg_rdata1 =
        (ex_rs1_src == EX_RS1_SRC_MEM) ? mem_reg_wdata1 :
        (ex_rs1_src == EX_RS1_SRC_WB) ? reg_wdata1 :
        id_ex_reg_rdata1;
    assign ex_reg_rdata2 =
        (ex_rs2_src == EX_RS2_SRC_MEM) ? mem_reg_wdata1 :
        (ex_rs2_src == EX_RS2_SRC_WB) ? reg_wdata1 :
        id_ex_reg_rdata2;
    assign ex_csr_rdata =
        (ex_csr_src == EX_RS2_SRC_MEM) ? mem_csr_wdata :
        (ex_csr_src == EX_CSR_SRC_WB) ? csr_wdata :
        csr_rdata;
    assign alu_op1 = (id_ex_alu_src1 == ALU_SRC1_RS1) ? ex_reg_rdata1 : id_ex_pc;
    assign alu_op2 = (id_ex_alu_src2 == ALU_SRC2_RS2) ? ex_reg_rdata2 : id_ex_imm_extend;
    assign branch_taken = bru_branch_taken && id_ex_valid && !ex_exception_valid;
    assign bru_addr_misaligned = bru_branch_taken && ((bru_target_addr[1:0]) != 2'h0);
    assign ex_is_csr = (id_ex_opcode == OP_SYSTEM) && (id_ex_funct3 != 3'b000) && (id_ex_funct3 != 3'b100);
    assign csr_illegal_access = ex_is_csr && (!csr_raddr_legal || !csr_waddr_legal);
    assign ex_csr_wdata_mask =
        (id_ex_csr_addr == CSR_ADDR_MSTATUS) ? ((ex_csr_wdata & MSTATUS_WMASK) | MSTATUS_FIXED) :
        (id_ex_csr_addr == CSR_ADDR_MIE) ? (ex_csr_wdata & MIE_WMASK) :
        (id_ex_csr_addr == CSR_ADDR_MTVEC) ? (ex_csr_wdata & MTVEC_WMASK) :
        (id_ex_csr_addr == CSR_ADDR_MEPC) ? (ex_csr_wdata & MEPC_WMASK) :
        ex_csr_wdata;
    assign ex_csr_write_effective =
        id_ex_valid &&
        id_ex_csr_write &&
        !ex_exception_valid &&
        (id_ex_csr_addr != CSR_ADDR_MISA) &&
        (id_ex_csr_addr != CSR_ADDR_MIP);

    alu u_alu(
        .alu_ctrl(id_ex_alu_ctrl),
        .op1(alu_op1),
        .op2(alu_op2),
        .result(alu_result)
    );

    csr_regfile u_csr_regfile (
        .clk(clk),
        .rstn(rstn),
        .raddr(id_ex_csr_addr),
        .rdata(csr_rdata),
        .raddr_legal(csr_raddr_legal),
        .we(csr_we),
        .waddr(csr_waddr),
        .wdata(csr_wdata),
        .waddr_legal(csr_waddr_legal),
        .irq_timer(irq_timer),
        .irq_software(irq_software),
        .irq_external(irq_external),
        .trap_valid(trap_valid),
        .mret_valid(mret_valid),
        .mepc_in(mepc_in),
        .mcause_in(mcause_in),
        .mtval_in(mtval_in),
        .mstatus_out(mstatus_out),
        .mie_out(mie_out),
        .mip_out(mip_out),
        .mtvec_out(mtvec_out),
        .mepc_out(mepc_out)
    );

    csr_alu u_csr_alu (
        .reg_rdata1(ex_reg_rdata1),
        .imm(id_ex_imm_extend),
        .funct3(id_ex_funct3),
        .csr_rdata(ex_csr_rdata),
        .csr_wdata(ex_csr_wdata)
    );

    branch_unit u_bru (
        .opcode(id_ex_opcode),
        .funct3(id_ex_funct3),
        .pc(id_ex_pc),
        .imm(id_ex_imm_extend),
        .op1(ex_reg_rdata1),
        .op2(ex_reg_rdata2),
        .branch_taken(bru_branch_taken),
        .target_addr(bru_target_addr)
    );

        // 异常检测
    always @(*) begin
        ex_exception_valid = 1'h0;
        ex_exception_cause = 32'h0;
        ex_exception_tval  = 32'h0;
        if (id_ex_valid) begin
            if (id_ex_exception_valid) begin
                ex_exception_valid = id_ex_exception_valid;
                ex_exception_cause = id_ex_exception_cause;
                ex_exception_tval  = id_ex_exception_tval;
            end
            else if (csr_illegal_access) begin
                ex_exception_valid = 1'h1;
                ex_exception_cause = EXC_ILLEGAL_INSTR;
                ex_exception_tval  = 32'h0;
            end
            else if (bru_addr_misaligned) begin
                ex_exception_valid = 1'h1;
                ex_exception_cause = EXC_INSTR_ADDR_UNALIGNED;
                ex_exception_tval  = bru_target_addr;
            end
        end
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            ex_mem_reg_write        <= 1'h0;
            ex_mem_mem_write        <= 1'h0;
            ex_mem_reg_src          <= 3'h0;
            ex_mem_rd1_addr         <= 5'h0;
            ex_mem_alu_result       <= 32'h0;
            ex_mem_funct3           <= 3'h0;
            ex_mem_reg_rdata1       <= 32'h0;
            ex_mem_reg_rdata2       <= 32'h0;
            ex_mem_imm_extend       <= 32'h0;
            ex_mem_pc               <= 32'h0;
            ex_mem_valid            <= 1'h0;
            ex_mem_exception_valid  <= 1'h0;
            ex_mem_exception_cause  <= 32'h0;
            ex_mem_exception_tval   <= 32'h0;
            ex_mem_csr_addr         <= 12'h0;
            ex_mem_csr_rdata        <= 32'h0;
            ex_mem_csr_wdata        <= 32'h0;
            ex_mem_csr_write        <= 1'h0;
            ex_mem_is_mret          <= 1'h0;
        end
        else if (ex_mem_flush) begin
            ex_mem_reg_write        <= 1'h0;
            ex_mem_mem_write        <= 1'h0;
            ex_mem_reg_src          <= 3'h0;
            ex_mem_rd1_addr         <= 5'h0;
            ex_mem_alu_result       <= 32'h0;
            ex_mem_funct3           <= 3'h0;
            ex_mem_reg_rdata1       <= 32'h0;
            ex_mem_reg_rdata2       <= 32'h0;
            ex_mem_imm_extend       <= 32'h0;
            ex_mem_pc               <= 32'h0;
            ex_mem_valid            <= 1'h0;
            ex_mem_exception_valid  <= 1'h0;
            ex_mem_exception_cause  <= 32'h0;
            ex_mem_exception_tval   <= 32'h0;
            ex_mem_csr_addr         <= 12'h0;
            ex_mem_csr_rdata        <= 32'h0;
            ex_mem_csr_wdata        <= 32'h0;
            ex_mem_csr_write        <= 1'h0;
            ex_mem_is_mret          <= 1'h0;            
        end
        else begin
            ex_mem_reg_write        <= id_ex_reg_write;
            ex_mem_mem_write        <= id_ex_mem_write;
            ex_mem_reg_src          <= id_ex_reg_src;
            ex_mem_rd1_addr         <= id_ex_rd1;
            ex_mem_alu_result       <= alu_result;
            ex_mem_funct3           <= id_ex_funct3;
            ex_mem_reg_rdata1       <= ex_reg_rdata1; // 使用前递数据
            ex_mem_reg_rdata2       <= ex_reg_rdata2; // 使用前递数据
            ex_mem_imm_extend       <= id_ex_imm_extend;
            ex_mem_pc               <= id_ex_pc;
            ex_mem_valid            <= id_ex_valid;
            ex_mem_exception_valid  <= ex_exception_valid;
            ex_mem_exception_cause  <= ex_exception_cause;
            ex_mem_exception_tval   <= ex_exception_tval;
            ex_mem_csr_addr         <= id_ex_csr_addr;
            ex_mem_csr_rdata        <= ex_csr_rdata;
            ex_mem_csr_wdata        <= ex_csr_wdata_mask;
            ex_mem_csr_write        <= ex_csr_write_effective;
            ex_mem_is_mret          <= id_ex_mret;
        end
    end

endmodule