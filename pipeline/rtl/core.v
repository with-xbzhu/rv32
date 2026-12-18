module core (
    input wire          clk,
    input wire          rstn,
    // imem
    output wire [31:0]  instr_addr,
    input wire [31:0]   instr_rdata,
    input wire          instr_addr_oob,
    // dmem
    output wire         data_req,
    output wire         data_we,
    output wire [3:0]   data_wmask,
    output wire [31:0]  data_addr,
    output wire [31:0]  data_wdata,
    input wire [31:0]   data_rdata,
    input wire          data_error,
    // irq
    input wire irq_timer, 
    input wire irq_software, 
    input wire irq_external
);

    `include "../include/alu.vh"
    `include "../include/decode.vh"
    `include "../include/csr.vh"
    `include "../include/execute_forward.vh"
    `include "../include/exception.vh"

    // ########## IF ##########
    wire        if_flush;
    wire        pc_en;
    wire        if_stall;
    wire        instr_addr_unaligned;
    reg [31:0]  pc_current, pc_next;
    reg         if_exception_valid;
    reg [31:0]  if_exception_cause;
    reg [31:0]  if_exception_tval;

    reg [31:0]  if_id_instr;
    reg [31:0]  if_id_pc;
    reg         if_id_valid;
    reg         if_id_exception_valid;
    reg [31:0]  if_id_exception_cause;
    reg [31:0]  if_id_exception_tval;

    assign instr_addr_unaligned = (pc_current[1:0] != 2'h0);
    assign instr_addr           = pc_current;
    // assign pc_en            = !load_use_hazard || branch_taken;
    assign pc_en               = redirect_valid || branch_taken || !if_stall; // 需要分析
    assign if_flush            = branch_taken || trap_flush ;
    assign if_stall            = load_use_hazard;

    always@(posedge clk or negedge rstn) begin
        if (!rstn) begin
            pc_current <= 32'h0;
        end
        // 发生load use hazard，不更新pc，防止下一条命令被跳过
        else if (pc_en) begin
            pc_current <= pc_next;
        end
    end

    always @(*) begin
        if (redirect_valid) begin
            pc_next = redirect_addr;
        end
        else if (branch_taken) begin // ID阶段直接旁路过来，不等存寄存器
            pc_next = bru_target_addr;
        end
        else begin
            pc_next = pc_current + 32'h4;
        end
    end

    // 异常检测
    always @(*) begin
        if_exception_valid = 1'h0;
        if_exception_cause = 32'h0;
        if_exception_tval  = 32'h0;
        // imem地址越界
        if (instr_addr_oob) begin
            if_exception_valid = 1'h1;
            if_exception_cause = EXC_INSTR_ACCESS_FAULT;
            if_exception_tval  = pc_current;
        end
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            if_id_instr <= 32'h0000_0013;
            if_id_pc    <= 32'h0;
            if_id_valid <= 1'h0;
            if_id_exception_valid <= 1'h0;
            if_id_exception_cause <= 32'h0;
            if_id_exception_tval  <= 32'h0;
        end
        else if (if_flush) begin
            if_id_instr <= 32'h0000_0013;
            if_id_pc    <= pc_current;
            if_id_valid <= 1'h0;
            if_id_exception_valid <= 1'h0;
            if_id_exception_cause <= 32'h0;
            if_id_exception_tval  <= 32'h0;
        end
        // 发生load use hazard，不更新if/id寄存器，即重新运行上一条指令
        else if (if_stall) begin
            if_id_instr <= if_id_instr;
            if_id_pc    <= if_id_pc;
            if_id_valid <= if_id_valid;
            if_id_exception_valid <= if_id_exception_valid;
            if_id_exception_cause <= if_id_exception_cause;
            if_id_exception_tval  <= if_id_exception_tval;
        end
        else begin
            if_id_instr <= if_exception_valid ? 32'h0000_0013 : instr_rdata;
            if_id_pc    <= pc_current;
            if_id_valid <= 1'h1;
            if_id_exception_valid <= if_exception_valid;
            if_id_exception_cause <= if_exception_cause;
            if_id_exception_tval  <= if_exception_tval;
        end
    end


    // ########## ID ##########
    wire [6:0]      opcode;
    wire [2:0]      funct3;
    wire [6:0]      funct7;
    wire [4:0]      rs1, rs2, rd1;
    wire [31:0]     imm_extend;
    wire [31:0]     reg_rdata1, reg_rdata2;
    wire [31:0]     reg_rdata1_bypass, reg_rdata2_bypass;
    wire            ex_mem_read;
    wire            load_use_hazard;
    wire            id_flush;
    reg             id_exception_valid;
    reg [31:0]      id_exception_cause;
    reg [31:0]      id_exception_tval;

    wire [3:0]      alu_ctrl;
    wire            alu_src1;
    wire            alu_src2;
    wire            reg_write;
    wire            mem_write;
    wire [2:0]      reg_src;
    wire            instr_legal; // to-do
    wire            illegal_instr;
    wire            rs1_used, rs2_used;
    wire            is_ecall, is_ebreak, is_mret;

    reg [3:0]       id_ex_alu_ctrl;
    reg             id_ex_reg_write;
    reg             id_ex_mem_write;
    reg [2:0]       id_ex_reg_src;
    reg [4:0]       id_ex_rd1;
    reg [31:0]      id_ex_reg_rdata1, id_ex_reg_rdata2;
    reg [31:0]      id_ex_imm_extend;
    reg             id_ex_alu_src1, id_ex_alu_src2;
    reg [31:0]      id_ex_pc;
    reg [2:0]       id_ex_funct3;
    reg [4:0]       id_ex_rs1, id_ex_rs2;
    reg [6:0]       id_ex_opcode;
    reg             id_ex_valid;
    reg             id_ex_exception_valid;
    reg [31:0]      id_ex_exception_cause;
    reg [31:0]      id_ex_exception_tval;
    reg [11:0]      id_ex_csr_addr;
    reg             id_ex_csr_write;
    reg             id_ex_mret;

    assign opcode       = if_id_instr[6:0];
    assign funct3       = if_id_instr[14:12];
    assign funct7       = if_id_instr[31:25];
    assign rs1          = if_id_instr[19:15];
    assign rs2          = if_id_instr[24:20];
    assign rd1          = if_id_instr[11:7];
    assign csr_addr     = if_id_instr[31:20];
    // WB-ID bypass，解决相差3个指令的RAW
    assign reg_rdata1_bypass = ((rs1 == mem_wb_rd1) && reg_we && (reg_waddr1 != 5'h0)) ? reg_wdata1 : reg_rdata1;
    assign reg_rdata2_bypass = ((rs2 == mem_wb_rd1) && reg_we && (reg_waddr1 != 5'h0)) ? reg_wdata1 : reg_rdata2;
    assign ex_mem_read       = (id_ex_reg_src == REG_SRC_MEM);
    assign id_flush          = load_use_hazard || branch_taken || trap_flush ;
    assign illegal_instr     = if_id_valid && !instr_legal;

    hazard_unit u_hazard_unit (
        .rs1(rs1),
        .rs2(rs2),
        .rs1_used(rs1_used && if_id_valid && !id_exception_valid),
        .rs2_used(rs2_used && if_id_valid && !id_exception_valid),
        .id_ex_rd1(id_ex_rd1),
        .id_ex_reg_write(id_ex_reg_write && id_ex_valid && !id_ex_exception_valid),
        .ex_mem_read(ex_mem_read),
        .load_use_hazard(load_use_hazard)
    );

    imm_extension_unit u_imm_extension_unit (
        .instr(if_id_instr),
        .imm_extend(imm_extend)
    );

    decode u_decode (
        .instr(if_id_instr),
        .alu_ctrl(alu_ctrl),
        .alu_src1(alu_src1),
        .alu_src2(alu_src2),
        .reg_write(reg_write),
        .mem_write(mem_write),
        .reg_src(reg_src),
        .instr_legal(instr_legal),
        .rs1_used(rs1_used),
        .rs2_used(rs2_used),
        .csr_write(csr_write),
        .is_ecall(is_ecall),
        .is_ebreak(is_ebreak),
        .is_mret(is_mret)
    );

    reg_file u_reg_file(
        .clk(clk),
        .reg_we(reg_we),
        .raddr1(rs1),
        .raddr2(rs2),
        .waddr1(reg_waddr1),
        .rdata1(reg_rdata1),
        .rdata2(reg_rdata2),
        .wdata1(reg_wdata1)
    );


    // 异常检测
    always @(*) begin
        id_exception_valid = 1'h0;
        id_exception_cause = 32'h0;
        id_exception_tval  = 32'h0;
        if (if_id_valid) begin
            if (if_id_exception_valid) begin
                id_exception_valid = if_id_exception_valid;
                id_exception_cause = if_id_exception_cause;
                id_exception_tval  = if_id_exception_tval;
            end
            else if (illegal_instr) begin
                id_exception_valid = 1'h1;
                id_exception_cause = EXC_ILLEGAL_INSTR;
                id_exception_tval  = if_id_instr;
            end
            else if (is_ecall) begin
                id_exception_valid = 1'h1;
                id_exception_cause = EXC_ECALL_M;
                id_exception_tval  = 32'h0;
            end
            else if (is_ebreak) begin
                id_exception_valid = 1'h1;
                id_exception_cause = EXC_BREAKPOINT;
                id_exception_tval  = 32'h0;
            end
        end
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            id_ex_alu_ctrl      <= 4'h0;
            id_ex_reg_write     <= 1'h0;
            id_ex_mem_write     <= 1'h0;
            id_ex_reg_src       <= 3'h0;
            id_ex_rd1           <= 5'h0;
            id_ex_reg_rdata1    <= 32'h0;
            id_ex_reg_rdata2    <= 32'h0;
            id_ex_imm_extend    <= 32'h0;
            id_ex_alu_src1      <= 1'h0;
            id_ex_alu_src2      <= 1'h0;
            id_ex_pc            <= 32'h0;
            id_ex_funct3        <= 3'h0;
            id_ex_rs1           <= 5'h0;
            id_ex_rs2           <= 5'h0;
            id_ex_opcode        <= 7'h0;
            id_ex_valid         <= 1'h0;
            id_ex_exception_valid <= 1'h0;
            id_ex_exception_cause <= 32'h0;
            id_ex_exception_tval  <= 32'h0;
            id_ex_csr_addr      <= 12'h0;
            id_ex_csr_write     <= 1'h0;
            id_ex_mret          <= 1'h0;
        end
        else if (id_flush) begin
            id_ex_alu_ctrl      <= 4'h0;
            id_ex_reg_write     <= 1'h0;
            id_ex_mem_write     <= 1'h0;
            id_ex_reg_src       <= 3'h0;
            id_ex_rd1           <= 5'h0;
            id_ex_reg_rdata1    <= 32'h0;
            id_ex_reg_rdata2    <= 32'h0;
            id_ex_imm_extend    <= 32'h0;
            id_ex_alu_src1      <= 1'h0;
            id_ex_alu_src2      <= 1'h0;
            id_ex_pc            <= 32'h0;
            id_ex_funct3        <= 3'h0;
            id_ex_rs1           <= 5'h0;
            id_ex_rs2           <= 5'h0;
            id_ex_opcode        <= 7'h0;
            id_ex_valid         <= 1'h0;
            id_ex_exception_valid <= 1'h0;
            id_ex_exception_cause <= 32'h0;
            id_ex_exception_tval  <= 32'h0;
            id_ex_csr_addr      <= 12'h0;
            id_ex_csr_write     <= 1'h0;
            id_ex_mret          <= 1'h0;
        end
        else begin
            id_ex_alu_ctrl      <= alu_ctrl;
            id_ex_reg_write     <= reg_write;
            id_ex_mem_write     <= mem_write;
            id_ex_reg_src       <= reg_src;
            id_ex_rd1           <= rd1;
            id_ex_reg_rdata1    <= reg_rdata1_bypass;
            id_ex_reg_rdata2    <= reg_rdata2_bypass;
            id_ex_imm_extend    <= imm_extend;
            id_ex_alu_src1      <= alu_src1;
            id_ex_alu_src2      <= alu_src2;
            id_ex_pc            <= if_id_pc;
            id_ex_funct3        <= funct3;
            id_ex_rs1           <= rs1;
            id_ex_rs2           <= rs2;
            id_ex_opcode        <= opcode;
            id_ex_valid         <= if_id_valid;
            id_ex_exception_valid <= id_exception_valid;
            id_ex_exception_cause <= id_exception_cause;
            id_ex_exception_tval  <= id_exception_tval;
            id_ex_csr_addr      <= csr_addr;
            id_ex_csr_write     <= csr_write;
            id_ex_mret          <= is_mret;
        end
    end

    // ########## EX ##########
    wire [31:0] alu_op1, alu_op2;
    wire [31:0] alu_result;
    wire [1:0]  reg_rdata1_forward_src, reg_rdata2_forward_src;
    wire        mem_result_ready;
    wire [31:0] ex_mem_reg_wdata1;
    wire [31:0] ex_reg_rdata1, ex_reg_rdata2;
    wire        bru_branch_taken, branch_taken;
    wire [31:0] bru_target_addr;
    wire        bru_addr_unaligned;
    reg         ex_exception_valid;
    reg [31:0]  ex_exception_cause;
    reg [31:0]  ex_exception_tval;
    wire        ex_flush;

    reg             ex_mem_reg_write;
    reg             ex_mem_mem_write;
    reg [2:0]       ex_mem_reg_src;
    reg [4:0]       ex_mem_rd1;
    reg [31:0]      ex_mem_alu_result;
    reg [2:0]       ex_mem_funct3;
    reg [31:0]      ex_mem_reg_rdata1;
    reg [31:0]      ex_mem_reg_rdata2;
    reg [31:0]      ex_mem_imm_extend;
    reg [31:0]      ex_mem_pc;
    reg             ex_mem_valid;
    reg             ex_mem_exception_valid;
    reg [31:0]      ex_mem_exception_cause;
    reg [31:0]      ex_mem_exception_tval;
    reg [11:0]      ex_mem_csr_addr;
    reg [31:0]      ex_mem_csr_rdata;
    reg [31:0]      ex_mem_csr_wdata;
    reg             ex_mem_csr_write;
    reg             ex_mem_mret;

    assign mem_result_ready = (ex_mem_reg_src != REG_SRC_MEM);
    assign ex_mem_reg_wdata1 =
        (ex_mem_reg_src == REG_SRC_ALU) ? ex_mem_alu_result :
        // (ex_mem_reg_src == REG_SRC_MEM) ? ex_mem_lsu_load_data :
        (ex_mem_reg_src == REG_SRC_PC4) ? ex_mem_pc + 4 :
        (ex_mem_reg_src == REG_SRC_IMM) ? ex_mem_imm_extend :
        (ex_mem_reg_src == REG_SRC_CSR) ? ex_mem_csr_rdata :
        32'h0;
    assign branch_taken = bru_branch_taken && id_ex_valid && !ex_exception_valid;
    assign bru_addr_unaligned = bru_branch_taken && ((bru_target_addr[1:0]) != 2'h0);
    assign ex_flush = trap_flush;

    wire        csr_write;
    wire        csr_we;
    wire [31:0] csr_wdata;
    wire [31:0] csr_mstatus, csr_mie, csr_mip, csr_mtvec, csr_mepc;
    wire        csr_addr_legal;
    wire [31:0] csr_rdata;
    wire [11:0] csr_addr;
    wire [11:0] csr_raddr, csr_waddr;
    wire [31:0] ex_csr_wdata;
    wire [1:0]  csr_rdata_forward_src;
    wire [31:0] ex_csr_rdata;
    wire [31:0] ex_csr_wdata_mask;

    assign csr_raddr = id_ex_csr_addr;
    assign ex_csr_rdata =
        (csr_rdata_forward_src == EX_FWD_SRC_MEM) ? ex_mem_csr_wdata :
        (csr_rdata_forward_src == EX_FWD_SRC_WB) ? csr_wdata :
        csr_rdata;

    assign ex_csr_wdata_mask =
        (csr_raddr == CSR_ADDR_MSTATUS) ? ((ex_csr_wdata & MSTATUS_WMASK) | MSTATUS_FIXED) :
        (csr_raddr == CSR_ADDR_MIE) ? (ex_csr_wdata & MIE_WMASK) :
        (csr_raddr == CSR_ADDR_MTVEC) ? (ex_csr_wdata & MTVEC_WMASK) :
        (csr_raddr == CSR_ADDR_MEPC) ? (ex_csr_wdata & MEPC_WMASK) :
        ex_csr_wdata;
    wire ex_csr_write_effective;

    assign ex_csr_write_effective =
        id_ex_valid &&
        id_ex_csr_write &&
        !ex_exception_valid &&
        (id_ex_csr_addr != CSR_ADDR_MISA) &&
        (id_ex_csr_addr != CSR_ADDR_MIP);

    wire ex_is_csr;
    wire csr_illegal_access;

    assign ex_is_csr =
        (id_ex_opcode == OP_SYSTEM) &&
        (id_ex_funct3 != 3'b000) &&
        (id_ex_funct3 != 3'b100);

    assign csr_illegal_access =
        ex_is_csr && (!csr_addr_legal || (id_ex_csr_write && (id_ex_csr_addr[11:10] == 2'b11)));

    csr_file u_csr_file (
        .clk(clk),
        .rstn(rstn),
        .raddr(csr_raddr),
        .rdata(csr_rdata),
        .addr_legal(csr_addr_legal),
        .we(csr_we),
        .waddr(csr_waddr),
        .wdata(csr_wdata),
        .irq_timer(irq_timer),
        .irq_software(irq_software),
        .irq_external(irq_external),
        .trap_valid(trap_valid),
        .mret_valid(mret_valid),
        .trap_mepc(trap_mepc),
        .trap_mcause(trap_mcause),
        .trap_mtval(trap_mtval),
        .mstatus(csr_mstatus),
        .mie(csr_mie),
        .mip(csr_mip),
        .mtvec(csr_mtvec),
        .mepc(csr_mepc)
    );

    csr_execute_unit u_csr_execute_unit (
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

    execute_forward u_execute_forward (
        .id_ex_rs1(id_ex_rs1),
        .id_ex_rs2(id_ex_rs2),
        .csr_raddr(csr_raddr),
        .ex_mem_rd1(ex_mem_rd1),
        .ex_mem_reg_write(ex_mem_reg_write && ex_mem_valid && !ex_mem_exception_valid),
        .mem_result_ready(mem_result_ready),
        .ex_mem_csr_waddr(ex_mem_csr_addr),
        .ex_mem_csr_write(ex_mem_csr_write && ex_mem_valid && !ex_mem_exception_valid),
        .mem_wb_rd1(mem_wb_rd1),
        .mem_wb_reg_write(reg_we),
        .mem_wb_csr_waddr(mem_wb_csr_addr),
        .mem_wb_csr_write(mem_wb_csr_write && mem_wb_valid && !mem_wb_exception_valid),
        .reg_rdata1_forward_src(reg_rdata1_forward_src),
        .reg_rdata2_forward_src(reg_rdata2_forward_src),
        .csr_rdata_forward_src(csr_rdata_forward_src)
    );

    assign ex_reg_rdata1 =
        (reg_rdata1_forward_src == EX_FWD_SRC_MEM) ? ex_mem_reg_wdata1 :
        (reg_rdata1_forward_src == EX_FWD_SRC_WB) ? reg_wdata1 :
        id_ex_reg_rdata1;

    assign ex_reg_rdata2 =
        (reg_rdata2_forward_src == EX_FWD_SRC_MEM) ? ex_mem_reg_wdata1 :
        (reg_rdata2_forward_src == EX_FWD_SRC_WB) ? reg_wdata1 :
        id_ex_reg_rdata2;

    assign alu_op1 =
        (id_ex_alu_src1 == ALU_SRC1_RS1) ? ex_reg_rdata1 :
        id_ex_pc;

    assign alu_op2 =
        (id_ex_alu_src2 == ALU_SRC2_RS2) ? ex_reg_rdata2 :
        id_ex_imm_extend;

    alu u_alu(
        .alu_ctrl(id_ex_alu_ctrl),
        .op1(alu_op1),
        .op2(alu_op2),
        .result(alu_result)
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
            else if (bru_addr_unaligned) begin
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
            ex_mem_rd1              <= 5'h0;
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
            ex_mem_mret             <= 1'h0;
        end
        else if (ex_flush) begin
            ex_mem_reg_write        <= 1'h0;
            ex_mem_mem_write        <= 1'h0;
            ex_mem_reg_src          <= 3'h0;
            ex_mem_rd1              <= 5'h0;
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
            ex_mem_mret             <= 1'h0;            
        end
        else begin
            ex_mem_reg_write        <= id_ex_reg_write;
            ex_mem_mem_write        <= id_ex_mem_write;
            ex_mem_reg_src          <= id_ex_reg_src;
            ex_mem_rd1              <= id_ex_rd1;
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
            ex_mem_mret             <= id_ex_mret;
        end
    end

    // ########## MEM ##########
    wire [1:0]      lsu_addr_offset;
    wire [31:0]     lsu_store_data, lsu_load_data;
    wire            data_load_aligned, data_store_aligned; // to-do
    wire            mem_is_load, mem_is_store;
    reg             mem_exception_valid;
    reg [31:0]      mem_exception_cause;
    reg [31:0]      mem_exception_tval;
    wire            mem_flush;

    reg [31:0]      mem_wb_lsu_load_data;
    reg             mem_wb_reg_write;
    reg [2:0]       mem_wb_reg_src;
    reg [4:0]       mem_wb_rd1;
    reg [31:0]      mem_wb_reg_rdata1;
    reg [31:0]      mem_wb_alu_result;
    reg [31:0]      mem_wb_imm_extend;
    reg [31:0]      mem_wb_pc;
    reg             mem_wb_valid;
    reg             mem_wb_exception_valid;
    reg [31:0]      mem_wb_exception_cause;
    reg [31:0]      mem_wb_exception_tval;
    reg [11:0]      mem_wb_csr_addr;
    reg [31:0]      mem_wb_csr_rdata;
    reg [31:0]      mem_wb_csr_wdata;
    reg             mem_wb_csr_write;
    reg             mem_wb_mret;

    assign lsu_addr_offset  = ex_mem_alu_result[1:0];
    assign lsu_store_data   = ex_mem_reg_rdata2;
    // assign data_we          = rstn && ex_mem_mem_write && ex_mem_valid && !mem_exception_valid && !mem_flush;
    assign data_we          = mem_is_store;
    assign data_addr        = ex_mem_alu_result;
    assign mem_is_load      = (ex_mem_reg_src == REG_SRC_MEM);
    assign mem_is_store     = ex_mem_mem_write;
    assign mem_flush        = trap_flush;
    assign data_req         = rstn && ex_mem_valid && !ex_mem_exception_valid && !trap_flush && ((mem_is_load && data_load_aligned) || (mem_is_store && data_store_aligned));

    load_store_unit u_lsu(
        .funct3(ex_mem_funct3),
        .addr_offset(lsu_addr_offset),
        .store_data(lsu_store_data),
        .mem_wdata(data_wdata),
        .wmask(data_wmask),
        .mem_rdata(data_rdata),
        .load_data(lsu_load_data),
        .load_aligned(data_load_aligned),
        .store_aligned(data_store_aligned)
    );

    // 异常检测
    always @(*) begin
        mem_exception_valid = 1'h0;
        mem_exception_cause = 32'h0;
        mem_exception_tval  = 32'h0;
        if (ex_mem_valid) begin
            if (ex_mem_exception_valid) begin
                mem_exception_valid = ex_mem_exception_valid;
                mem_exception_cause = ex_mem_exception_cause;
                mem_exception_tval  = ex_mem_exception_tval;
            end
            else if (mem_is_load) begin
                // 假设地址未对齐优先级高于读写地址错误
                if (!data_load_aligned) begin
                    mem_exception_valid = 1'h1;
                    mem_exception_cause = EXC_LOAD_ADDR_UNALIGNED;
                    mem_exception_tval  = data_addr;
                end
                else if (data_req && data_error) begin
                    mem_exception_valid = 1'h1;
                    mem_exception_cause = EXC_LOAD_ACCESS_FAULT;
                    mem_exception_tval  = data_addr;
                end
            end
            else if (mem_is_store) begin
                if (!data_store_aligned) begin
                    mem_exception_valid = 1'h1;
                    mem_exception_cause = EXC_STORE_ADDR_UNALIGNED;
                    mem_exception_tval  = data_addr;
                end
                else if (data_req && data_error) begin
                    mem_exception_valid = 1'h1;
                    mem_exception_cause = EXC_STORE_ACCESS_FAULT;
                    mem_exception_tval  = data_addr;
                end
            end
        end
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            mem_wb_lsu_load_data    <= 32'h0;
            mem_wb_reg_write        <= 1'h0;
            mem_wb_reg_src          <= 3'h0;
            mem_wb_rd1              <= 5'h0;
            mem_wb_alu_result       <= 32'h0;
            mem_wb_reg_rdata1       <= 32'h0;
            mem_wb_imm_extend       <= 32'h0;
            mem_wb_pc               <= 32'h0;
            mem_wb_valid            <= 1'h0;
            mem_wb_exception_valid  <= 1'h0;
            mem_wb_exception_cause  <= 32'h0;
            mem_wb_exception_tval   <= 32'h0;
            mem_wb_csr_addr         <= 12'h0;
            mem_wb_csr_rdata        <= 32'h0;
            mem_wb_csr_wdata        <= 32'h0;
            mem_wb_csr_write        <= 1'h0;
            mem_wb_mret             <= 1'h0;
        end
        else if (mem_flush) begin
            mem_wb_lsu_load_data    <= 32'h0;
            mem_wb_reg_write        <= 1'h0;
            mem_wb_reg_src          <= 3'h0;
            mem_wb_rd1              <= 5'h0;
            mem_wb_alu_result       <= 32'h0;
            mem_wb_reg_rdata1       <= 32'h0;
            mem_wb_imm_extend       <= 32'h0;
            mem_wb_pc               <= 32'h0;
            mem_wb_valid            <= 1'h0;
            mem_wb_exception_valid  <= 1'h0;
            mem_wb_exception_cause  <= 32'h0;
            mem_wb_exception_tval   <= 32'h0;
            mem_wb_csr_addr         <= 12'h0;
            mem_wb_csr_rdata        <= 32'h0;
            mem_wb_csr_wdata        <= 32'h0;
            mem_wb_csr_write        <= 1'h0;
            mem_wb_mret             <= 1'h0;
        end
        else begin
            mem_wb_lsu_load_data    <= lsu_load_data;
            mem_wb_reg_write        <= ex_mem_reg_write;
            mem_wb_reg_src          <= ex_mem_reg_src;
            mem_wb_rd1              <= ex_mem_rd1;
            mem_wb_alu_result       <= ex_mem_alu_result;
            mem_wb_reg_rdata1       <= ex_mem_reg_rdata1;
            mem_wb_imm_extend       <= ex_mem_imm_extend;
            mem_wb_pc               <= ex_mem_pc;
            mem_wb_valid            <= ex_mem_valid;
            mem_wb_exception_valid  <= mem_exception_valid;
            mem_wb_exception_cause  <= mem_exception_cause;
            mem_wb_exception_tval   <= mem_exception_tval;
            mem_wb_csr_addr         <= ex_mem_csr_addr;
            mem_wb_csr_rdata        <= ex_mem_csr_rdata;
            mem_wb_csr_wdata        <= ex_mem_csr_wdata;
            mem_wb_csr_write        <= ex_mem_csr_write;
            mem_wb_mret             <= ex_mem_mret;
        end
    end

    // ########## WB ##########
    wire        reg_we;
    wire [4:0]  reg_waddr1;
    wire [31:0] reg_wdata1;
    // wire        wb_exception_pending; // 临时解决问题
    wire        mret_valid;

    // reg写回本身就要消耗一个周期，这里必须使用组合逻辑
    // assign wb_exception_pending = mem_wb_valid && mem_wb_exception_valid;
    assign reg_we     = rstn && mem_wb_reg_write && mem_wb_valid && !mem_wb_exception_valid && !mret_valid;
    assign reg_waddr1 = mem_wb_rd1;
    assign reg_wdata1 =
        (mem_wb_reg_src == REG_SRC_ALU) ? mem_wb_alu_result :
        (mem_wb_reg_src == REG_SRC_MEM) ? mem_wb_lsu_load_data :
        (mem_wb_reg_src == REG_SRC_PC4) ? mem_wb_pc + 4 :
        (mem_wb_reg_src == REG_SRC_IMM) ? mem_wb_imm_extend :
        (mem_wb_reg_src == REG_SRC_CSR) ? mem_wb_csr_rdata :
        32'h0;
    assign csr_we = rstn && mem_wb_csr_write && mem_wb_valid && !mem_wb_exception_valid && !mret_valid;
    assign csr_waddr = mem_wb_csr_addr;
    assign csr_wdata = mem_wb_csr_wdata;

    wire [31:0] interrupt_cause;
    wire [31:0] irq_resume_pc;
    wire interrupt_valid;
    wire csr_irq_replay;

    trap_control_unit u_trap_control_unit(
        .rstn(rstn),
        .mem_wb_valid(mem_wb_valid),
        .mem_wb_exception_valid(mem_wb_exception_valid),
        .mem_wb_csr_write(mem_wb_csr_write),
        .mem_wb_mret(mem_wb_mret),
        .mtvec(csr_mtvec),
        .mepc(csr_mepc),
        .mstatus(csr_mstatus),
        .mie(csr_mie),
        .mip(csr_mip),
        .irq_resume_pc(irq_resume_pc),
        .trap_valid(trap_valid),
        .mret_valid(mret_valid),
        .interrupt_valid(interrupt_valid),
        .interrupt_cause(interrupt_cause),
        .csr_irq_replay(csr_irq_replay),
        .redirect_valid(redirect_valid),
        .redirect_addr(redirect_addr),
        .trap_flush(trap_flush)
    );

    wire trap_valid;
    wire [31:0] trap_mepc;
    wire [31:0] trap_mcause;
    wire [31:0] trap_mtval;
    wire redirect_valid;
    wire [31:0] redirect_addr;
    wire trap_flush;

    assign trap_mepc = interrupt_valid ? irq_resume_pc : mem_wb_pc;
    assign trap_mcause = interrupt_valid ? interrupt_cause : mem_wb_exception_cause;
    assign trap_mtval = interrupt_valid ? 32'h0 : mem_wb_exception_tval;

    assign irq_resume_pc = 
        ex_mem_valid ? ex_mem_pc :
        id_ex_valid ? id_ex_pc :
        if_id_valid ? if_id_pc :
        pc_current;


endmodule