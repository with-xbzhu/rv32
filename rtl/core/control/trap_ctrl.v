module trap_ctrl (
    input wire          rstn,
    // 同步异常
    input wire          wb_valid,
    input wire          wb_exception_valid,
    // mret
    input wire          wb_is_mret,
    // replay
    input wire          wb_csr_we,
    input wire [11:0]   wb_csr_waddr,
    input wire [31:0]   wb_csr_wdata,
    input wire          mem_valid,
    input wire          ex_valid,
    input wire          id_valid,
    // 异步中断
    input wire [31:0]   mstatus,
    input wire [31:0]   mie,
    input wire [31:0]   mip,
    // output
    output wire         trap_valid,
    // output wire      exception_valid,
    output wire         mret_valid,
    // output wire      interrupt_valid,
    output reg [1:0]    trap_cause_src,
    output wire         redirect_valid,
    output reg [2:0]    redirect_addr_src
);

    `include "core.vh"
    `include "csr.vh"

    // 重定位优先级: exception > mret > replay > interrupt
    wire exception_valid;
    wire replay_valid;
    wire interrupt_valid;
    wire irq_pending_external, irq_pending_software, irq_pending_timer;
    wire irq_pending;
    wire csr_we_valid;
    wire [31:0] mstatus_next;
    wire [31:0] mie_next;
    wire irq_pending_next;
    

    // 同步异常
    assign exception_valid      = rstn && wb_valid && wb_exception_valid;
    // mret
    assign mret_valid           = rstn && wb_valid && !exception_valid && wb_is_mret;
    // replay，预先算好mstatus和mie会怎么变化，如果会响应中断，则replay
    assign csr_we_valid   = rstn && wb_valid && !exception_valid && !mret_valid && wb_csr_we;
    assign mstatus_next         = (csr_we_valid && wb_csr_waddr == CSR_ADDR_MSTATUS) ? wb_csr_wdata : mstatus;
    assign mie_next             = (csr_we_valid && wb_csr_waddr == CSR_ADDR_MIE) ? wb_csr_wdata : mie;
    assign irq_pending_next     = mstatus_next[3] && ((mie_next[11] && mip[11]) || (mie_next[3] && mip[3]) || (mie_next[7] && mip[7]));
    assign replay_valid         = csr_we_valid && irq_pending_next;
    // 中断
    assign irq_pending_external = mstatus[3] && mie[11] && mip[11];
    assign irq_pending_software = mstatus[3] && mie[3] && mip[3];
    assign irq_pending_timer    = mstatus[3] && mie[7] && mip[7];
    assign irq_pending          = irq_pending_external || irq_pending_software || irq_pending_timer;
    // 当前WB阶段存在有效CSR写入时，本周期不直接响应普通中断，而是根据更新后的CSR状态判断是否需要Replay。当WB为空时，也允许在指令边界响应中断
    assign interrupt_valid      = rstn && !exception_valid && !mret_valid && !csr_we_valid  && irq_pending;  // WB是气泡时，处理器同样可以在合适的指令边界响应中断

    assign trap_valid           = exception_valid || interrupt_valid;
    assign redirect_valid       = trap_valid || mret_valid || replay_valid;

    always @(*) begin
        trap_cause_src = 2'h0;
        if (exception_valid) begin
            trap_cause_src = TRAP_CAUSE_SRC_EXCEPTION;
        end
        // 中断优先级: external > software > timer
        else if (interrupt_valid) begin
            if (irq_pending_external) begin
                trap_cause_src = TRAP_CAUSE_SRC_EXTERNAL;
            end
            else if (irq_pending_software) begin
                trap_cause_src = TRAP_CAUSE_SRC_SOFTWARE;
            end
            else if (irq_pending_timer) begin
                trap_cause_src = TRAP_CAUSE_SRC_TIMER;
            end
        end
    end

    always @(*) begin
        redirect_addr_src = REDIRECT_ADDR_SRC_CURRENT_PC;

        if (trap_valid) begin
            redirect_addr_src = REDIRECT_ADDR_SRC_MTVEC;
        end
        else if (mret_valid) begin
            redirect_addr_src = REDIRECT_ADDR_SRC_MEPC;
        end
        else if (replay_valid) begin
            if (mem_valid) begin
                redirect_addr_src = REDIRECT_ADDR_SRC_MEM_PC;
            end
            else if (ex_valid) begin
                redirect_addr_src = REDIRECT_ADDR_SRC_EX_PC;
            end

            else if (id_valid) begin
                redirect_addr_src = REDIRECT_ADDR_SRC_ID_PC;
            end
            else begin
                redirect_addr_src = REDIRECT_ADDR_SRC_CURRENT_PC;
            end
        end
    end

endmodule