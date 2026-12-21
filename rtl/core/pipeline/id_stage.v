module id_stage (
    input wire          clk,
    input wire          rstn,
    // 上一级流水线寄存器
    input wire [31:0]   if_id_instr,
    input wire [31:0]   if_id_pc,
    input wire          if_id_valid,
    input wire          if_id_exception_valid,
    input wire [31:0]   if_id_exception_cause,
    input wire [31:0]   if_id_exception_tval,
    // controller
    input wire          id_ex_flush,
    // hazard
    input wire          id_rs1_src,
    input wire          id_rs2_src,
    // regfile wb
    input wire          reg_we,
    input wire [31:0]   reg_waddr1,
    input wire [31:0]   reg_wdata1,
    // 流水线寄存器
    output reg [3:0]    id_ex_alu_ctrl,
    output reg          id_ex_reg_write,
    output reg          id_ex_mem_write,
    output reg [2:0]    id_ex_reg_src,
    output reg [4:0]    id_ex_rd1_addr,
    output reg [31:0]   id_ex_reg_rdata1,
    output reg [31:0]   id_ex_reg_rdata2,
    output reg [31:0]   id_ex_imm_extend,
    output reg          id_ex_alu_src1, id_ex_alu_src2,
    output reg [31:0]   id_ex_pc,
    output reg [2:0]    id_ex_funct3,
    output reg [4:0]    id_ex_rs1_addr, id_ex_rs2_addr,
    output reg [6:0]    id_ex_opcode,
    output reg          id_ex_valid,
    output reg [11:0]   id_ex_csr_addr,
    output reg          id_ex_csr_write,
    output reg          id_ex_is_mret
    output reg          id_ex_exception_valid,
    output reg [31:0]   id_ex_exception_cause,
    output reg [31:0]   id_ex_exception_tval
);

    wire [6:0]      opcode;
    wire [2:0]      funct3;
    wire [6:0]      funct7;
    wire [4:0]      rs1_addr, rs2_addr, rd1_addr;
    wire [11:0]     csr_addr;
    wire [31:0]     imm_extend;
    wire            illegal_instr;
    reg             id_exception_valid;
    reg [31:0]      id_exception_cause;
    reg [31:0]      id_exception_tval;

    wire            reg_write;
    wire            mem_write;
    wire            csr_write;
    wire            rs1_used, rs2_used; 
    wire [3:0]      alu_ctrl;
    wire            alu_src1, alu_src2;
    wire [2:0]      reg_src;
    wire [2:0]      imm_src;
    wire            is_ecall, is_ebreak, is_mret;
    wire            instr_legal;

    assign opcode       = if_id_instr[6:0];
    assign funct3       = if_id_instr[14:12];
    assign funct7       = if_id_instr[31:25];
    assign rs1_addr     = if_id_instr[19:15];
    assign rs2_addr     = if_id_instr[24:20];
    assign rd1_addr     = if_id_instr[11:7];
    assign csr_addr     = if_id_instr[31:20];

    // WB-ID bypass，解决相差3个指令的RAW
    assign reg_rdata1_bypass = (id_rs1_src == ID_RS1_SRC_WB) ? reg_wdata1 : reg_rdata1;
    assign reg_rdata2_bypass = (id_rs2_src == ID_RS2_SRC_WB) ? reg_wdata1 : reg_rdata2;
    assign illegal_instr     = if_id_valid && !instr_legal;

    decoder u_decoder (
        .instr(if_id_instr),
        .reg_write(reg_write),
        .mem_write(mem_write),
        .csr_write(csr_write),
        .rs1_used(rs1_used),
        .rs2_used(rs2_used),
        .alu_ctrl(alu_ctrl),
        .alu_src1(alu_src1),
        .alu_src2(alu_src2),
        .reg_src(reg_src),
        .imm_src(imm_src),
        .is_ecall(is_ecall),
        .is_ebreak(is_ebreak),
        .is_mret(is_mret),
        .instr_legal(instr_legal)
    );

    regfile u_regfile(
        .clk(clk),
        .reg_we(reg_we),
        .raddr1(rs1_addr),
        .raddr2(rs2_addr),
        .waddr1(reg_waddr1),
        .rdata1(reg_rdata1),
        .rdata2(reg_rdata2),
        .wdata1(reg_wdata1)
    );
    always@(*) begin
        imm_extend = 32'h0;
        case(opcode)
            OP_R                        : imm_extend = 32'h0 ; 
            OP_IMM, OP_LOAD, OP_JALR    : imm_extend = {{20{instr[31]}}, instr[31:20]}; 
            OP_S                        : imm_extend = {{20{instr[31]}}, instr[31:25], instr[11:7]}; 
            OP_B                        : imm_extend = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'h0}; 
            OP_LUI, OP_AUIPC            : imm_extend = {instr[31:12], 12'b0}; 
            OP_J                        : imm_extend = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0}; 
            OP_SYSTEM                   : imm_extend = {27'h0, instr[19:15]};
            default: ;
        endcase
    end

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

    // 流水线寄存器
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            id_ex_alu_ctrl        <= 4'h0;
            id_ex_reg_write       <= 1'h0;
            id_ex_mem_write       <= 1'h0;
            id_ex_reg_src         <= 3'h0;
            id_ex_rd1_addr        <= 5'h0;
            id_ex_reg_rdata1      <= 32'h0;
            id_ex_reg_rdata2      <= 32'h0;
            id_ex_imm_extend      <= 32'h0;
            id_ex_alu_src1        <= 1'h0;
            id_ex_alu_src2        <= 1'h0;
            id_ex_pc              <= 32'h0;
            id_ex_funct3          <= 3'h0;
            id_ex_rs1_addr        <= 5'h0;
            id_ex_rs2_addr        <= 5'h0;
            id_ex_opcode          <= 7'h0;
            id_ex_valid           <= 1'h0;
            id_ex_csr_addr        <= 12'h0;
            id_ex_csr_write       <= 1'h0;
            id_ex_is_mret         <= 1'h0;
            id_ex_exception_valid <= 1'h0;
            id_ex_exception_cause <= 32'h0;
            id_ex_exception_tval  <= 32'h0;
        end
        else if (id_ex_flush) begin
            id_ex_alu_ctrl        <= 4'h0;
            id_ex_reg_write       <= 1'h0;
            id_ex_mem_write       <= 1'h0;
            id_ex_reg_src         <= 3'h0;
            id_ex_rd1_addr        <= 5'h0;
            id_ex_reg_rdata1      <= 32'h0;
            id_ex_reg_rdata2      <= 32'h0;
            id_ex_imm_extend      <= 32'h0;
            id_ex_alu_src1        <= 1'h0;
            id_ex_alu_src2        <= 1'h0;
            id_ex_pc              <= 32'h0;
            id_ex_funct3          <= 3'h0;
            id_ex_rs1_addr        <= 5'h0;
            id_ex_rs2_addr        <= 5'h0;
            id_ex_opcode          <= 7'h0;
            id_ex_valid           <= 1'h0;
            id_ex_csr_addr        <= 12'h0;
            id_ex_csr_write       <= 1'h0;
            id_ex_is_mret         <= 1'h0;
            id_ex_exception_valid <= 1'h0;
            id_ex_exception_cause <= 32'h0;
            id_ex_exception_tval  <= 32'h0;
        end
        else begin
            id_ex_alu_ctrl        <= alu_ctrl;
            id_ex_reg_write       <= reg_write;
            id_ex_mem_write       <= mem_write;
            id_ex_reg_src         <= reg_src;
            id_ex_rd1_addr        <= rd1_addr;
            id_ex_reg_rdata1      <= reg_rdata1_bypass;  // 若存在冒险，使用bypass数据
            id_ex_reg_rdata2      <= reg_rdata2_bypass;
            id_ex_imm_extend      <= imm_extend;
            id_ex_alu_src1        <= alu_src1;
            id_ex_alu_src2        <= alu_src2;
            id_ex_pc              <= if_id_pc;
            id_ex_funct3          <= funct3;
            id_ex_rs1_addr        <= rs1_addr;
            id_ex_rs2_addr        <= rs2_addr;
            id_ex_opcode          <= opcode;
            id_ex_valid           <= if_id_valid;
            id_ex_csr_addr        <= csr_addr;
            id_ex_csr_write       <= csr_write;
            id_ex_is_mret         <= is_mret;
            id_ex_exception_valid <= id_exception_valid;
            id_ex_exception_cause <= id_exception_cause;
            id_ex_exception_tval  <= id_exception_tval;

        end
    end

endmodule