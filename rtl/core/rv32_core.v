module rv32_core #(
    parameter [31:0] RESET_ADDR = 32'h0000_0000
)(
    input  wire         clk,
    input  wire         rstn,
    // 指令总线
    output wire         ibus_req,
    output wire [31:0]  ibus_addr,
    input  wire [31:0]  ibus_rdata,
    input  wire         ibus_error,
    // 数据总线
    output wire         dbus_req,
    output wire         dbus_we,
    output wire [3:0]   dbus_wmask,
    output wire [31:0]  dbus_addr,
    output wire [31:0]  dbus_wdata,
    input  wire [31:0]  dbus_rdata,
    input  wire         dbus_error,
    // 中断
    input  wire         irq_timer,
    input  wire         irq_software,
    input  wire         irq_external
);

    `include "isa.vh"
    `include "core.vh"
    `include "csr.vh"

    wire [1:0]  trap_cause_src;
    wire [2:0]  trap_redirect_src;
    wire [31:0] irq_resume_pc;
    wire        load_use_hazard;
    // IF
    reg  [31:0] pc_current;
    wire [31:0] pc_next;
    wire        pc_en;
    wire        pc_redirect_valid;
    wire [2:0]  pc_redirect_src;
    reg  [31:0] pc_redirect_addr;
    wire        if_id_stall;
    wire        if_id_flush;
    wire        instr_addr_misaligned;
    reg         if_exception_valid;
    reg  [31:0] if_exception_cause;
    reg  [31:0] if_exception_tval;
    // IF/ID
    reg [31:0]  if_id_instr;
    reg [31:0]  if_id_pc;
    reg         if_id_valid;
    reg         if_id_exception_valid;
    reg [31:0]  if_id_exception_cause;
    reg [31:0]  if_id_exception_tval;
    // ID
    wire [6:0]  id_opcode;
    wire [2:0]  id_funct3;
    wire [4:0]  id_rs1_addr;
    wire [4:0]  id_rs2_addr;
    wire [4:0]  id_rd1_addr;
    wire [11:0] id_csr_addr;
    wire        id_reg_write;
    wire        id_mem_write;
    wire        id_csr_write;
    wire        id_rs1_used;
    wire        id_rs2_used;
    wire [3:0]  id_alu_ctrl;
    wire        id_alu_src1;
    wire        id_alu_src2;
    wire [2:0]  id_reg_src;
    wire [2:0]  id_imm_src;
    wire        id_is_ecall;
    wire        id_is_ebreak;
    wire        id_is_mret;
    wire        id_instr_legal;
    reg  [31:0] id_imm_extend;
    wire [31:0] id_reg_rdata1;
    wire [31:0] id_reg_rdata2;
    wire        id_rs1_src;
    wire        id_rs2_src;
    wire [31:0] id_reg_rdata1_bypass;
    wire [31:0] id_reg_rdata2_bypass;
    reg         id_exception_valid;
    reg  [31:0] id_exception_cause;
    reg  [31:0] id_exception_tval;
    wire        id_exec_valid;
    // ID/EX
    wire        id_ex_flush;
    reg         id_ex_valid;
    reg  [31:0] id_ex_pc;
    reg  [6:0]  id_ex_opcode;
    reg  [2:0]  id_ex_funct3;
    reg  [4:0]  id_ex_rs1_addr;
    reg  [4:0]  id_ex_rs2_addr;
    reg  [4:0]  id_ex_rd1_addr;
    reg         id_ex_rs1_used;
    reg         id_ex_rs2_used;
    reg  [31:0] id_ex_reg_rdata1;
    reg  [31:0] id_ex_reg_rdata2;
    reg  [31:0] id_ex_imm_extend;
    reg  [3:0]  id_ex_alu_ctrl;
    reg         id_ex_alu_src1;
    reg         id_ex_alu_src2;
    reg         id_ex_mem_write;
    reg         id_ex_reg_write;
    reg  [2:0]  id_ex_reg_src;
    reg  [11:0] id_ex_csr_addr;
    reg         id_ex_csr_write;
    reg         id_ex_is_mret;
    reg         id_ex_exception_valid;
    reg  [31:0] id_ex_exception_cause;
    reg  [31:0] id_ex_exception_tval;
    // EX
    wire [1:0]  ex_rs1_src;
    wire [1:0]  ex_rs2_src;
    wire [1:0]  ex_csr_src;
    wire [31:0] mem_reg_wdata;
    wire [31:0] ex_reg_rdata1;
    wire [31:0] ex_reg_rdata2;
    wire [31:0] alu_op1;
    wire [31:0] alu_op2;
    wire [31:0] alu_result;
    wire        branch_taken_raw;
    wire        branch_taken;
    wire [31:0] bru_target_addr;
    wire        bru_addr_misaligned;
    wire [31:0] csr_rdata;
    wire        csr_raddr_legal;
    wire        wb_csr_we;
    wire [11:0] wb_csr_waddr;
    wire [31:0] wb_csr_wdata;
    wire [31:0] mstatus;
    wire [31:0] mie;
    wire [31:0] mip;
    wire [31:0] mtvec;
    wire [31:0] mepc;
    wire        trap_valid;
    wire        mret_valid;
    wire [31:0] mepc_in;
    wire [31:0] mcause_in;
    wire [31:0] mtval_in;
    wire        ex_is_csr;
    wire        csr_illegal_access;
    wire [31:0] ex_csr_rdata;
    wire [31:0] ex_csr_wdata_raw;
    reg  [31:0] ex_csr_wdata;
    wire        ex_csr_write_effective;
    reg         ex_exception_valid;
    reg  [31:0] ex_exception_cause;
    reg  [31:0] ex_exception_tval;
    wire        ex_exec_valid;
    wire        ex_is_load;
    // EX/MEM
    wire        ex_mem_flush;
    reg         ex_mem_valid;
    reg  [31:0] ex_mem_pc;
    reg  [2:0]  ex_mem_funct3;
    reg  [4:0]  ex_mem_rd1_addr;
    reg  [31:0] ex_mem_alu_result;
    reg  [31:0] ex_mem_reg_rdata2;
    reg  [31:0] ex_mem_imm_extend;
    reg         ex_mem_mem_write;
    reg         ex_mem_reg_write;
    reg  [2:0]  ex_mem_reg_src;
    reg  [11:0] ex_mem_csr_addr;
    reg  [31:0] ex_mem_csr_rdata;
    reg  [31:0] ex_mem_csr_wdata;
    reg         ex_mem_csr_write;
    reg         ex_mem_is_mret;
    reg         ex_mem_exception_valid;
    reg  [31:0] ex_mem_exception_cause;
    reg  [31:0] ex_mem_exception_tval;
    // MEM
    wire [31:0] lsu_load_data;
    wire        data_load_misaligned;
    wire        data_store_misaligned;
    wire        mem_is_load;
    wire        mem_is_store;
    wire        mem_access_valid;
    wire        trap_redirect_valid;
    reg         mem_exception_valid;
    reg  [31:0] mem_exception_cause;
    reg  [31:0] mem_exception_tval;
    wire        mem_exec_valid;
    wire        mem_reg_forward_en;
    // MEM/WB
    wire        mem_wb_flush;
    reg         mem_wb_valid;
    reg  [31:0] mem_wb_pc;
    reg  [4:0]  mem_wb_rd1_addr;
    reg  [31:0] mem_wb_alu_result;
    reg  [31:0] mem_wb_lsu_load_data;
    reg  [31:0] mem_wb_imm_extend;
    reg         mem_wb_reg_write;
    reg  [2:0]  mem_wb_reg_src;
    reg  [11:0] mem_wb_csr_addr;
    reg  [31:0] mem_wb_csr_rdata;
    reg  [31:0] mem_wb_csr_wdata;
    reg         mem_wb_csr_write;
    reg         mem_wb_is_mret;
    reg         mem_wb_exception_valid;
    reg  [31:0] mem_wb_exception_cause;
    reg  [31:0] mem_wb_exception_tval;
    // WB
    wire        wb_commit;
    wire        wb_reg_we;
    wire [4:0]  wb_reg_waddr;
    wire [31:0] wb_reg_wdata;


    // ------------------------------------------------------------
    // Control
    // ------------------------------------------------------------

    // 选择WB之后最老的尚未提交的有效指令地址
    // 优先级：MEM > EX > ID > 当前取指PC
    // 响应中断时将该地址保存到mepc
    assign irq_resume_pc =
        ex_mem_valid ? ex_mem_pc :
        id_ex_valid  ? id_ex_pc  :
        if_id_valid  ? if_id_pc  :
        pc_current;

    // 这些信号在发trap时硬件写入csr
    assign mepc_in =
        (trap_cause_src == TRAP_CAUSE_SRC_EXCEPTION) ?
        mem_wb_pc :
        irq_resume_pc;

    assign mcause_in =
        (trap_cause_src == TRAP_CAUSE_SRC_EXTERNAL) ? IRQ_CAUSE_EXTERNAL :
        (trap_cause_src == TRAP_CAUSE_SRC_SOFTWARE) ? IRQ_CAUSE_SOFTWARE :
        (trap_cause_src == TRAP_CAUSE_SRC_TIMER) ? IRQ_CAUSE_TIMER :
        mem_wb_exception_cause;

    assign mtval_in =
        (trap_cause_src == TRAP_CAUSE_SRC_EXCEPTION) ?
        mem_wb_exception_tval :
        32'b0;

    // 判断是否出现异常/中断/mret/replay，需要硬件读取csr寄存器文件
    trap_ctrl u_trap_ctrl (
        .rstn               (rstn),
        .wb_valid           (mem_wb_valid),
        .wb_exception_valid (mem_wb_exception_valid),
        .wb_is_mret         (mem_wb_is_mret),
        .wb_csr_we          (wb_csr_we),
        .wb_csr_waddr       (wb_csr_waddr),
        .wb_csr_wdata       (wb_csr_wdata),
        .mem_valid          (ex_mem_valid),
        .ex_valid           (id_ex_valid),
        .id_valid           (if_id_valid),
        .mstatus            (mstatus),
        .mie                (mie),
        .mip                (mip),
        .trap_valid         (trap_valid),
        .mret_valid         (mret_valid),
        .trap_cause_src     (trap_cause_src),
        .redirect_valid     (trap_redirect_valid),
        .redirect_addr_src  (trap_redirect_src)
    );

    // 判断是否有冒险
    // wb->id(reg), wb->ex(reg/csr), mem->ex(reg/csr)的raw(写后读)冒险
    // ex->id的load use冒险
    hazard_unit u_hazard_unit (
        .rstn               (rstn),
        .id_exec_valid      (id_exec_valid),
        .id_rs1_addr        (id_rs1_addr),
        .id_rs1_used        (id_rs1_used),
        .id_rs2_addr        (id_rs2_addr),
        .id_rs2_used        (id_rs2_used),
        .ex_valid           (id_ex_valid),
        .ex_rs1_addr        (id_ex_rs1_addr),
        .ex_rs1_used        (id_ex_rs1_used),
        .ex_rs2_addr        (id_ex_rs2_addr),
        .ex_rs2_used        (id_ex_rs2_used),
        .ex_csr_addr        (id_ex_csr_addr),
        .ex_is_csr          (ex_is_csr),
        .ex_rd1_addr        (id_ex_rd1_addr),
        .ex_is_load         (ex_is_load),
        .mem_valid          (ex_mem_valid),
        .mem_rd1_addr       (ex_mem_rd1_addr),
        .mem_reg_forward_en (mem_reg_forward_en),
        .mem_csr_addr       (ex_mem_csr_addr),
        .mem_csr_write      (ex_mem_csr_write),
        .wb_valid           (mem_wb_valid),
        .wb_rd1_addr        (wb_reg_waddr),
        .wb_reg_we          (wb_reg_we),
        .wb_csr_addr        (wb_csr_waddr),
        .wb_csr_we          (wb_csr_we),
        .id_rs1_src         (id_rs1_src),
        .id_rs2_src         (id_rs2_src),
        .ex_rs1_src         (ex_rs1_src),
        .ex_rs2_src         (ex_rs2_src),
        .ex_csr_src         (ex_csr_src),
        .load_use_hazard    (load_use_hazard)
    );

    // 结合trap ctrl产生的重定位+bru跳转，得到pc应该更新的地址
    // 结合trap ctrl产生的有效信号+hazard产生的load use冒险，决定对各级流水线寄存器stall/flush
    controller u_controller (
        .load_use_hazard     (load_use_hazard),
        .branch_taken        (branch_taken),
        .trap_redirect_valid (trap_redirect_valid),
        .trap_redirect_src   (trap_redirect_src),
        .pc_en               (pc_en),
        .pc_redirect_valid   (pc_redirect_valid),
        .pc_redirect_src     (pc_redirect_src),
        .if_id_stall         (if_id_stall),
        .if_id_flush         (if_id_flush),
        .id_ex_flush         (id_ex_flush),
        .ex_mem_flush        (ex_mem_flush),
        .mem_wb_flush        (mem_wb_flush)
    );

    // ============================================================
    // Instruction Fetch (IF)
    // ============================================================

    // 指令总线输出
    assign ibus_req  = rstn && !if_id_stall && !if_id_flush;
    assign ibus_addr = pc_current;

    assign pc_next = pc_redirect_valid ? pc_redirect_addr : pc_current + 32'h4;
    assign instr_addr_misaligned = (pc_current[1:0] != 2'b00);

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            pc_current <= RESET_ADDR;
        end
        else if (pc_en) begin       // pc_en由controller模块生成，仅在load use hazard时为0
            pc_current <= pc_next;
        end
    end

    // 跳转优先级：1.异常 > 2.mret > 3.replay > 4.中断> 5.分支
    // 在wb阶段，会做以下判断：
    // 1.是否有异常，有的话flush所有流水线寄存器，取消mem访存，硬件写csr（把mstatus.mie放到mstatus.mpie，置mstatus.mie=0，mepc放wb地址），pc跳转到mtvec（约定好的异常处理程序）
    // 2.是否是mret指令，是的话flush所有流水线寄存器，取消mem访存，硬件恢复csr（mstatus.mie<=mstatus.mpie，置mstatus.mpie=1），pc跳转到mepc（进入异常程序时保存的地址，如果是异常导致的进入，地址为wb的pc，中断则是最老的尚未提交的有效指令）
    // 3.是否写入csr并预判完成该指令后是否存在应该响应的中断，如果是发生replay，flush所有流水线寄存器，取消mem访存，下一周期把最老的有效pc填充到if（防止中断被撤除）并触发中断（如果中断没被撤除），再下一周期由于第4点的中断，pc又指向了异常程序
    // 4.是否存在中断，如果是flush所有流水线寄存器，取消mem访存，硬件写csr，mepc放最老的有效地址（如果中断不被中途撤出，replay后即发生中断并保存有效指令到mepc）
    always @(*) begin
        case (pc_redirect_src)
            REDIRECT_ADDR_SRC_CURRENT_PC    : pc_redirect_addr = pc_current;        // replay且MEM、EX、ID阶段均不存在有效指令
            REDIRECT_ADDR_SRC_ID_PC         : pc_redirect_addr = if_id_pc;          // replay且ID内的指令最老有效
            REDIRECT_ADDR_SRC_EX_PC         : pc_redirect_addr = id_ex_pc;          // replay且EX内的指令最老有效
            REDIRECT_ADDR_SRC_MEM_PC        : pc_redirect_addr = ex_mem_pc;         // replay且MEM内的指令最老有效     
            REDIRECT_ADDR_SRC_MTVEC         : pc_redirect_addr = mtvec;             // 异常程序进入
            REDIRECT_ADDR_SRC_MEPC          : pc_redirect_addr = mepc;              // 异常程序返回
            REDIRECT_ADDR_SRC_BRANCH        : pc_redirect_addr = bru_target_addr;   // 分支跳转
            default                         : pc_redirect_addr = pc_current;
        endcase
    end

    // 异常检测，if阶段检测两种异常：1.指令地址未对齐, 2.地址没有对应的位置
    always @(*) begin
        if_exception_valid = 1'b0;
        if_exception_cause = 32'b0;
        if_exception_tval  = 32'b0;

        if (ibus_req && instr_addr_misaligned) begin
            if_exception_valid = 1'b1;
            if_exception_cause = EXC_INSTR_ADDR_UNALIGNED;
            if_exception_tval  = pc_current;
        end
        else if (ibus_req && ibus_error) begin
            if_exception_valid = 1'b1;
            if_exception_cause = EXC_INSTR_ACCESS_FAULT;
            if_exception_tval  = pc_current;
        end
    end

    // ============================================================
    // IF/ID Pipeline Register
    // ============================================================

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            if_id_instr           <= 32'b0;
            if_id_pc              <= 32'b0;
            if_id_valid           <= 1'b0;
            if_id_exception_valid <= 1'b0;
            if_id_exception_cause <= 32'b0;
            if_id_exception_tval  <= 32'b0;
        end
        else if (if_id_flush) begin
            if_id_valid <= 1'b0;
        end
        else if (!if_id_stall) begin
            if_id_instr           <= ibus_rdata;
            if_id_pc              <= pc_current;
            if_id_valid           <= ibus_req;
            if_id_exception_valid <= if_exception_valid;
            if_id_exception_cause <= if_exception_cause;
            if_id_exception_tval  <= if_exception_tval;
        end
    end

    // ============================================================
    // Instruction Decode (ID)
    // ============================================================

    // Instruction Field Extraction
    assign id_opcode   = if_id_instr[6:0];
    assign id_funct3   = if_id_instr[14:12];
    assign id_rs1_addr = if_id_instr[19:15];
    assign id_rs2_addr = if_id_instr[24:20];
    assign id_rd1_addr = if_id_instr[11:7];
    assign id_csr_addr = if_id_instr[31:20];

    // valid表示流水线中存在有效指令，包括携带异常的指令
    // exec_valid表示有效且不存在当前阶段已检测到的异常的指令
    // 异常指令仍需沿流水线传递至WB阶段进行统一处理
    assign id_exec_valid = if_id_valid && !id_exception_valid;

    // 指令译码
    decoder u_decoder (
        .instr       (if_id_instr),
        .reg_write   (id_reg_write),
        .mem_write   (id_mem_write),
        .csr_write   (id_csr_write),
        .rs1_used    (id_rs1_used),
        .rs2_used    (id_rs2_used),
        .alu_ctrl    (id_alu_ctrl),
        .alu_src1    (id_alu_src1),
        .alu_src2    (id_alu_src2),
        .reg_src     (id_reg_src),
        .imm_src     (id_imm_src),
        .is_ecall    (id_is_ecall),
        .is_ebreak   (id_is_ebreak),
        .is_mret     (id_is_mret),
        .instr_legal (id_instr_legal)
    );

    // 根据指令类型生成不同的立即数
    always @(*) begin
        case (id_imm_src)
            IMM_SRC_R   : id_imm_extend = 32'b0;
            IMM_SRC_I   : id_imm_extend = {{20{if_id_instr[31]}}, if_id_instr[31:20]};
            IMM_SRC_S   : id_imm_extend = {{20{if_id_instr[31]}}, if_id_instr[31:25], if_id_instr[11:7]};
            IMM_SRC_B   : id_imm_extend = {{19{if_id_instr[31]}}, if_id_instr[31], if_id_instr[7], if_id_instr[30:25], if_id_instr[11:8], 1'b0};
            IMM_SRC_U   : id_imm_extend = {if_id_instr[31:12], 12'b0};
            IMM_SRC_J   : id_imm_extend = {{11{if_id_instr[31]}}, if_id_instr[31], if_id_instr[19:12], if_id_instr[20], if_id_instr[30:21], 1'b0};
            IMM_SRC_SYS : id_imm_extend = {27'b0, if_id_instr[19:15]};
            default     : id_imm_extend = 32'b0;
        endcase
    end

    // WB-ID Bypass, id_rs_src已由hazard单元得到
    assign id_reg_rdata1_bypass = (id_rs1_src == ID_FWD_SRC_WB) ? wb_reg_wdata : id_reg_rdata1;
    assign id_reg_rdata2_bypass = (id_rs2_src == ID_FWD_SRC_WB) ? wb_reg_wdata : id_reg_rdata2;

    // Decode有两类异常：1.取出来的指令格式不对 2.指令是ecall和ebreak
    always @(*) begin
        id_exception_valid = 1'b0;
        id_exception_cause = 32'b0;
        id_exception_tval  = 32'b0;

        if (if_id_valid) begin
            if (if_id_exception_valid) begin
                id_exception_valid = 1'b1;
                id_exception_cause = if_id_exception_cause;
                id_exception_tval  = if_id_exception_tval;
            end
            // 指令不合法
            else if (!id_instr_legal) begin
                id_exception_valid = 1'b1;
                id_exception_cause = EXC_ILLEGAL_INSTR;
                id_exception_tval  = if_id_instr;
            end
            // Environment call
            else if (id_is_ecall) begin
                id_exception_valid = 1'b1;
                id_exception_cause = EXC_ECALL_M;
                id_exception_tval  = 32'b0;
            end
            // Breakpoint
            else if (id_is_ebreak) begin
                id_exception_valid = 1'b1;
                id_exception_cause = EXC_BREAKPOINT;
                id_exception_tval  = 32'b0;
            end
        end
    end

    // regfile并不属于id阶段，它在id阶段异步读，在wb阶段同步写
    regfile u_regfile (
        .clk       (clk),
        .raddr1    (id_rs1_addr),
        .raddr2    (id_rs2_addr),
        .rdata1    (id_reg_rdata1),
        .rdata2    (id_reg_rdata2),
        .reg_we    (wb_reg_we),
        .waddr     (wb_reg_waddr),
        .wdata     (wb_reg_wdata)
    );

    // ============================================================
    // ID/EX Pipeline Register
    // ============================================================

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            id_ex_valid           <= 1'b0;
            id_ex_pc              <= 32'b0;
            id_ex_opcode          <= 7'b0;
            id_ex_funct3          <= 3'b0;
            id_ex_rs1_addr        <= 5'b0;
            id_ex_rs2_addr        <= 5'b0;
            id_ex_rd1_addr        <= 5'b0;
            id_ex_rs1_used        <= 1'b0;
            id_ex_rs2_used        <= 1'b0;
            id_ex_reg_rdata1      <= 32'b0;
            id_ex_reg_rdata2      <= 32'b0;
            id_ex_imm_extend      <= 32'b0;
            id_ex_alu_ctrl        <= 4'b0;
            id_ex_alu_src1        <= 1'b0;
            id_ex_alu_src2        <= 1'b0;
            id_ex_mem_write       <= 1'b0;
            id_ex_reg_write       <= 1'b0;
            id_ex_reg_src         <= 3'b0;
            id_ex_csr_addr        <= 12'b0;
            id_ex_csr_write       <= 1'b0;
            id_ex_is_mret         <= 1'b0;
            id_ex_exception_valid <= 1'b0;
            id_ex_exception_cause <= 32'b0;
            id_ex_exception_tval  <= 32'b0;

        end
        else if (id_ex_flush) begin
            id_ex_valid <= 1'b0;
        end
        else begin
            id_ex_valid           <= if_id_valid;
            id_ex_pc              <= if_id_pc;
            id_ex_opcode          <= id_opcode;
            id_ex_funct3          <= id_funct3;
            id_ex_rs1_addr        <= id_rs1_addr;
            id_ex_rs2_addr        <= id_rs2_addr;
            id_ex_rd1_addr        <= id_rd1_addr;
            id_ex_rs1_used        <= id_exec_valid && id_rs1_used;
            id_ex_rs2_used        <= id_exec_valid && id_rs2_used;
            id_ex_reg_rdata1      <= id_reg_rdata1_bypass;
            id_ex_reg_rdata2      <= id_reg_rdata2_bypass;
            id_ex_imm_extend      <= id_imm_extend;
            id_ex_alu_ctrl        <= id_alu_ctrl;
            id_ex_alu_src1        <= id_alu_src1;
            id_ex_alu_src2        <= id_alu_src2;
            id_ex_mem_write       <= id_exec_valid && id_mem_write;
            id_ex_reg_write       <= id_exec_valid && id_reg_write;
            id_ex_reg_src         <= id_reg_src;
            id_ex_csr_addr        <= id_csr_addr;
            id_ex_csr_write       <= id_exec_valid && id_csr_write;
            id_ex_is_mret         <= id_exec_valid && id_is_mret;
            id_ex_exception_valid <= id_exception_valid;
            id_ex_exception_cause <= id_exception_cause;
            id_ex_exception_tval  <= id_exception_tval;
        end
    end


    // ============================================================
    // Execute (EX)
    // ============================================================

    assign ex_exec_valid = id_ex_valid && !ex_exception_valid;

    // 判断EX是不是load，传给hazard unit作为判断load use hazard的前提
    // 没有在decode阶段专门定义一个寄存器流水线过来，如果会写reg并且来自mem，说明就是load指令
    assign ex_is_load =
        ex_exec_valid &&
        id_ex_reg_write &&
        (id_ex_reg_src == REG_SRC_MEM);

    // GPR前递优先级：MEM > WB > ID/EX寄存器原始数据。
    // MEM中的生产者比WB中的生产者年轻，其结果更新。
    assign ex_reg_rdata1 =
        (ex_rs1_src == EX_FWD_SRC_MEM) ? mem_reg_wdata :
        (ex_rs1_src == EX_FWD_SRC_WB)  ? wb_reg_wdata :
        id_ex_reg_rdata1;

    assign ex_reg_rdata2 =
        (ex_rs2_src == EX_FWD_SRC_MEM) ? mem_reg_wdata :
        (ex_rs2_src == EX_FWD_SRC_WB)  ? wb_reg_wdata :
        id_ex_reg_rdata2;

    // 根据decoder选择操作数
    assign alu_op1 =
        (id_ex_alu_src1 == ALU_SRC1_RS1) ?
        ex_reg_rdata1 :
        id_ex_pc;

    assign alu_op2 =
        (id_ex_alu_src2 == ALU_SRC2_RS2) ?
        ex_reg_rdata2 :
        id_ex_imm_extend;

    alu u_alu (
        .alu_ctrl (id_ex_alu_ctrl),
        .op1      (alu_op1),
        .op2      (alu_op2),
        .result   (alu_result)
    );

    branch_unit u_bru (
        .opcode           (id_ex_opcode),
        .funct3           (id_ex_funct3),
        .pc               (id_ex_pc),
        .imm              (id_ex_imm_extend),
        .op1              (ex_reg_rdata1),
        .op2              (ex_reg_rdata2),
        .branch_taken_raw (branch_taken_raw),
        .target_addr      (bru_target_addr)
    );

    // 注意：branch_taken_raw意味着并不一定跳转，还得判断指令有效且没有异常
    assign branch_taken = ex_exec_valid && branch_taken_raw;

    // 分支地址判断异常：branch确定taken了且字没对齐
    assign bru_addr_misaligned = branch_taken_raw && (bru_target_addr[1:0] != 2'b00);

    // 判断当前指令是不是csr，在该阶段会对csr寄存器文件读取
    assign ex_is_csr =
        id_ex_valid &&
        !id_ex_exception_valid &&
        (id_ex_opcode == OP_SYSTEM) &&
        (id_ex_funct3 != 3'b000) &&
        (id_ex_funct3 != 3'b100);

    // 只有在真的是csr指令的时候才判断csr的读地址是否合法
    // 同一条CSR指令的读地址与写地址相同，因此只需检查一次CSR地址是否已实现，在EX阶段检测非法CSR访问。
    assign csr_illegal_access = ex_is_csr && !csr_raddr_legal;

    // 和regfile一样，csr寄存器文件同样存在wb-ex和mem-ex的写后读（raw）问题
    assign ex_csr_rdata =
        (ex_csr_src == EX_FWD_SRC_MEM) ? ex_mem_csr_wdata :
        (ex_csr_src == EX_FWD_SRC_WB)  ? wb_csr_wdata :
        csr_rdata;

    // csr_alu负责把旧的csr(前递csr_rdata)和操作数结合，生成新的要写入csr的数据（raw表示没经过mask，mask位应该按照定义置1或者0）
    csr_alu u_csr_alu (
        .reg_rdata1    (ex_reg_rdata1),
        .imm           (id_ex_imm_extend),
        .funct3        (id_ex_funct3),
        .csr_rdata     (ex_csr_rdata),
        .csr_wdata_raw (ex_csr_wdata_raw)
    );

    // 对csr出来的wdata做mask处理：ex_csr_wdata_raw -> ex_csr_wdata
    always @(*) begin
        case (id_ex_csr_addr)
            CSR_ADDR_MSTATUS    : ex_csr_wdata = (ex_csr_wdata_raw & MSTATUS_WMASK) | MSTATUS_FIXED;
            CSR_ADDR_MIE        : ex_csr_wdata = ex_csr_wdata_raw & MIE_WMASK;
            CSR_ADDR_MTVEC      : ex_csr_wdata = ex_csr_wdata_raw & MTVEC_WMASK;
            CSR_ADDR_MEPC       : ex_csr_wdata = ex_csr_wdata_raw & MEPC_WMASK;
            default             : ex_csr_wdata = ex_csr_wdata_raw;
        endcase
    end

    // EX阶段的异常：1.csr读地址不对，2.bru地址没对齐
    always @(*) begin
        ex_exception_valid = 1'b0;
        ex_exception_cause = 32'b0;
        ex_exception_tval  = 32'b0;

        if (id_ex_valid) begin
            if (id_ex_exception_valid) begin
                ex_exception_valid = 1'b1;
                ex_exception_cause = id_ex_exception_cause;
                ex_exception_tval  = id_ex_exception_tval;
            end
            // csr读地址不对
            else if (csr_illegal_access) begin
                ex_exception_valid = 1'b1;
                ex_exception_cause = EXC_ILLEGAL_INSTR;
                ex_exception_tval  = 32'b0;
            end
            // bru地址没对齐
            else if (bru_addr_misaligned) begin
                ex_exception_valid = 1'b1;
                ex_exception_cause = EXC_INSTR_ADDR_UNALIGNED;
                ex_exception_tval  = bru_target_addr;
            end
        end
    end

    // CSR有效写使能：1. 当前指令有效且无异常；2. 当前指令为CSR指令；3. Decoder判断该指令需要更新CSR；4. 目标CSR在当前实现中允许软件写入。
    // CSR写入条件与rd是否为x0无关。
    assign ex_csr_write_effective =
        ex_exec_valid &&
        ex_is_csr &&
        id_ex_csr_write &&
        (id_ex_csr_addr != CSR_ADDR_MISA) &&
        (id_ex_csr_addr != CSR_ADDR_MIP);

    // csr regfile并不属于ex阶段，它在ex阶段异步读，在wb阶段同步写
    csr_regfile u_csr_regfile (
        .clk          (clk),
        .rstn         (rstn),
        .raddr        (id_ex_csr_addr),
        .rdata        (csr_rdata),
        .raddr_legal  (csr_raddr_legal),
        .we           (wb_csr_we),
        .waddr        (wb_csr_waddr),
        .wdata        (wb_csr_wdata),
        .irq_timer    (irq_timer),
        .irq_software (irq_software),
        .irq_external (irq_external),
        .trap_valid   (trap_valid),
        .mret_valid   (mret_valid),
        .mepc_in      (mepc_in),
        .mcause_in    (mcause_in),
        .mtval_in     (mtval_in),
        .mstatus_out  (mstatus),
        .mie_out      (mie),
        .mip_out      (mip),
        .mtvec_out    (mtvec),
        .mepc_out     (mepc)
    );

    // ============================================================
    // EX/MEM Pipeline Register
    // ============================================================

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            ex_mem_valid           <= 1'b0;
            ex_mem_pc              <= 32'b0;
            ex_mem_funct3          <= 3'b0;
            ex_mem_rd1_addr        <= 5'b0;
            ex_mem_alu_result      <= 32'b0;
            ex_mem_reg_rdata2      <= 32'b0;
            ex_mem_imm_extend      <= 32'b0;
            ex_mem_mem_write       <= 1'b0;
            ex_mem_reg_write       <= 1'b0;
            ex_mem_reg_src         <= 3'b0;
            ex_mem_csr_addr        <= 12'b0;
            ex_mem_csr_rdata       <= 32'b0;
            ex_mem_csr_wdata       <= 32'b0;
            ex_mem_csr_write       <= 1'b0;
            ex_mem_is_mret         <= 1'b0;
            ex_mem_exception_valid <= 1'b0;
            ex_mem_exception_cause <= 32'b0;
            ex_mem_exception_tval  <= 32'b0;
        end
        else if (ex_mem_flush) begin
            ex_mem_valid <= 1'b0;
        end
        else begin
            ex_mem_valid           <= id_ex_valid;
            ex_mem_pc              <= id_ex_pc;
            ex_mem_funct3          <= id_ex_funct3;
            ex_mem_rd1_addr        <= id_ex_rd1_addr;
            ex_mem_alu_result      <= alu_result;
            ex_mem_reg_rdata2      <= ex_reg_rdata2;
            ex_mem_imm_extend      <= id_ex_imm_extend;
            ex_mem_mem_write       <= ex_exec_valid && id_ex_mem_write;
            ex_mem_reg_write       <= ex_exec_valid && id_ex_reg_write;
            ex_mem_reg_src         <= id_ex_reg_src;
            ex_mem_csr_addr        <= id_ex_csr_addr;
            ex_mem_csr_rdata       <= ex_csr_rdata;
            ex_mem_csr_wdata       <= ex_csr_wdata;
            ex_mem_csr_write       <= ex_csr_write_effective;
            ex_mem_is_mret         <= ex_exec_valid && id_ex_is_mret;
            ex_mem_exception_valid <= ex_exception_valid;
            ex_mem_exception_cause <= ex_exception_cause;
            ex_mem_exception_tval  <= ex_exception_tval;
        end
    end

    // ============================================================
    // Memory Access (MEM)
    // ============================================================

    // LSU, 负责把从memory读出的数据扩展到32bit以写入reg（dbus_rdata -> lsu_load_data）
    // 以及把从reg读出的数据截断并生成mask（ex_mem_reg_rdata2 -> dbus_wdata+dbus_wmask）
    load_store_unit u_lsu (
        .funct3           (ex_mem_funct3),
        .addr_offset      (ex_mem_alu_result[1:0]),
        .store_data       (ex_mem_reg_rdata2),
        .mem_wdata        (dbus_wdata),
        .wmask            (dbus_wmask),
        .mem_rdata        (dbus_rdata),
        .load_data        (lsu_load_data),
        .load_misaligned  (data_load_misaligned),
        .store_misaligned (data_store_misaligned)
    );

    assign mem_exec_valid = ex_mem_valid && !mem_exception_valid;

    // 判断mem阶段有没有load/store
    assign mem_is_load = ex_mem_reg_write && (ex_mem_reg_src == REG_SRC_MEM);
    assign mem_is_store = ex_mem_mem_write;

    // 注意，如果此时wb发生trap/mret/replay，强制取消内存行为
    // 注意，这里不能使用mem_exception_valid，否则会出现组合逻辑环，因为mem_access_valid用来判断dbus_req,该信号有效时且dbus错误时会让mem_exception_valid置1
    // 可以理解成该信号会尝试访存，至于成不成功不考虑
    assign mem_access_valid = rstn && ex_mem_valid && !ex_mem_exception_valid && !trap_redirect_valid;

    // dbus接口
    assign dbus_req     = mem_access_valid && ((mem_is_load  && !data_load_misaligned) || (mem_is_store && !data_store_misaligned));
    assign dbus_we      = dbus_req && mem_is_store;
    assign dbus_addr    = ex_mem_alu_result;

    // 根据decode得出mem阶段的指令在wb阶段会写回reg的信号，用来前递到EX阶段
    // 这里src不会有mem数据，由于为了应对load use hazard插入了stall避免了这种情况
    assign mem_reg_wdata =
        (ex_mem_reg_src == REG_SRC_ALU) ? ex_mem_alu_result :
        (ex_mem_reg_src == REG_SRC_PC4) ? ex_mem_pc + 32'd4 :
        (ex_mem_reg_src == REG_SRC_IMM) ? ex_mem_imm_extend :
        (ex_mem_reg_src == REG_SRC_CSR) ? ex_mem_csr_rdata :
        32'b0;

    // MEM阶段GPR前递使能。只有有效、无异常、需要写回GPR且结果已经就绪的指令才能作为MEM-EX前递的数据生产者
    // 当前实现不支持Load结果从MEM直接前递到EX，Load-Use相关性通过Stall和WB-EX前递解决
    // assign mem_reg_forward_en = mem_exec_valid && ex_mem_reg_write && !mem_is_load;
    assign mem_reg_forward_en =
        ex_mem_valid &&
        !ex_mem_exception_valid &&
        ex_mem_reg_write &&
        !mem_is_load &&
        !mem_is_store;

    // MEM阶段异常：1.LOAD地址没对齐 2.STORE地址没对齐
    always @(*) begin
        mem_exception_valid = 1'b0;
        mem_exception_cause = 32'b0;
        mem_exception_tval  = 32'b0;

        if (ex_mem_valid) begin
            if (ex_mem_exception_valid) begin
                mem_exception_valid = 1'b1;
                mem_exception_cause = ex_mem_exception_cause;
                mem_exception_tval  = ex_mem_exception_tval;
            end
            // Load
            else if (mem_is_load) begin
                if (data_load_misaligned) begin
                    mem_exception_valid = 1'b1;
                    mem_exception_cause = EXC_LOAD_ADDR_UNALIGNED;
                    mem_exception_tval  = dbus_addr;
                end
                else if (dbus_req && dbus_error) begin
                    mem_exception_valid = 1'b1;
                    mem_exception_cause = EXC_LOAD_ACCESS_FAULT;
                    mem_exception_tval  = dbus_addr;
                end
            end
            // Store
            else if (mem_is_store) begin
                if (data_store_misaligned) begin
                    mem_exception_valid = 1'b1;
                    mem_exception_cause = EXC_STORE_ADDR_UNALIGNED;
                    mem_exception_tval  = dbus_addr;
                end
                else if (dbus_req && dbus_error) begin
                    mem_exception_valid = 1'b1;
                    mem_exception_cause = EXC_STORE_ACCESS_FAULT;
                    mem_exception_tval  = dbus_addr;
                end
            end
        end
    end


    // ============================================================
    // MEM/WB Pipeline Register
    // ============================================================

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            mem_wb_valid           <= 1'b0;
            mem_wb_pc              <= 32'b0;
            mem_wb_rd1_addr        <= 5'b0;
            mem_wb_alu_result      <= 32'b0;
            mem_wb_lsu_load_data   <= 32'b0;
            mem_wb_imm_extend      <= 32'b0;
            mem_wb_reg_write       <= 1'b0;
            mem_wb_reg_src         <= 3'b0;
            mem_wb_csr_addr        <= 12'b0;
            mem_wb_csr_rdata       <= 32'b0;
            mem_wb_csr_wdata       <= 32'b0;
            mem_wb_csr_write       <= 1'b0;
            mem_wb_is_mret         <= 1'b0;
            mem_wb_exception_valid <= 1'b0;
            mem_wb_exception_cause <= 32'b0;
            mem_wb_exception_tval  <= 32'b0;
        end
        else if (mem_wb_flush) begin
            mem_wb_valid <= 1'b0;
        end
        else begin
            mem_wb_valid           <= ex_mem_valid;
            mem_wb_pc              <= ex_mem_pc;
            mem_wb_rd1_addr        <= ex_mem_rd1_addr;
            mem_wb_alu_result      <= ex_mem_alu_result;
            mem_wb_lsu_load_data   <= lsu_load_data;
            mem_wb_imm_extend      <= ex_mem_imm_extend;
            mem_wb_reg_write       <= mem_exec_valid && ex_mem_reg_write;
            mem_wb_reg_src         <= ex_mem_reg_src;
            mem_wb_csr_addr        <= ex_mem_csr_addr;
            mem_wb_csr_rdata       <= ex_mem_csr_rdata;
            mem_wb_csr_wdata       <= ex_mem_csr_wdata;
            mem_wb_csr_write       <= mem_exec_valid && ex_mem_csr_write;
            mem_wb_is_mret         <= mem_exec_valid && ex_mem_is_mret;
            mem_wb_exception_valid <= mem_exception_valid;
            mem_wb_exception_cause <= mem_exception_cause;
            mem_wb_exception_tval  <= mem_exception_tval;
        end
    end

    // ============================================================
    // Write Back (WB)
    // ============================================================
    // 该阶段都必须是组合逻辑，因为写回寄存器正好占用该阶段的一个周期，不能额外还有一个周期

    // 这个信号用来替代wb_exec_valid
    assign wb_commit = rstn && mem_wb_valid && !mem_wb_exception_valid;

    // 可以提交并且确实写0以外的rd时使能
    assign wb_reg_we    = wb_commit && mem_wb_reg_write && (mem_wb_rd1_addr != 5'd0);
    assign wb_reg_waddr = mem_wb_rd1_addr;
    // load use hazard避免了指令距离1的mem前递情况，但是距离2的依然存在，所以这里的src相比mem阶段多了mem数据
    assign wb_reg_wdata =
        (mem_wb_reg_src == REG_SRC_ALU) ? mem_wb_alu_result :
        (mem_wb_reg_src == REG_SRC_MEM) ? mem_wb_lsu_load_data :
        (mem_wb_reg_src == REG_SRC_PC4) ? mem_wb_pc + 32'd4 :
        (mem_wb_reg_src == REG_SRC_IMM) ? mem_wb_imm_extend :
        (mem_wb_reg_src == REG_SRC_CSR) ? mem_wb_csr_rdata :
        32'b0;
    // CSR写回
    assign wb_csr_we = wb_commit && mem_wb_csr_write;
    assign wb_csr_waddr = mem_wb_csr_addr;
    assign wb_csr_wdata = mem_wb_csr_wdata;


endmodule
