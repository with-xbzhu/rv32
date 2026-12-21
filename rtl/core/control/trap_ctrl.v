module trap_ctrl (
    input wire          rstn,
    // 同步异常
    input wire          wb_valid,
    input wire          wb_exception_valid,
    // mret
    input wire          wb_is_mret,
    // replay
    input wire          wb_is_csr,
    input wire          mem_valid,
    input wire          ex_valid,
    input wire          id_valid,
    // 异步中断
    input wire [31:0]   mstatus,
    input wire [31:0]   mie,
    input wire [31:0]   mip,
    // output
    output reg          trap_valid,
    // output wire      exception_valid,
    // output wire      mret_valid,
    // output wire      interrupt_valid,
    output wire [1:0]   trap_cause_src,
    output wire         redirect_valid,
    output reg [2:0]    redirect_addr_src
);

    // 重定位优先级: exception > mret > replay > interrupt
    wire exception_valid;
    wire mret_valid;
    wire replay_valid;
    wire interrupt_valid;
    wire irq_raw_pending;
    wire irq_pending_external, irq_pending_software, irq_pending_timer;
    wire irq_pendingk;

    assign exception_valid  = rstn && wb_valid && wb_exception_valid;
    assign mret_valid       = rstn && wb_valid && !exception_valid && wb_is_mret;
    assign irq_raw_pending  = mip[3] && mip[7] && mip[11]; // 不判断使能,因为replay本身就可能会修改使能
    assign replay_valid     = rstn && wb_valid && !exception_valid && !mret_valid && wb_is_csr && irq_raw_pending;
    assign irq_pending_external = mstatus[3] && mie[11] && mip[11];
    assign irq_pending_software = mstatus[3] && mie[3] && mip[3];
    assign irq_pending_timer    = mstatus[3] && mie[7] && mip[7];
    assign irq_pending          = irq_pending_external || irq_pending_software || irq_pending_timer;
    assign interrupt_valid      = rstn && !exception_valid && !mret_valid && !replay_valid && irq_pending;

    assign trap_valid     = exception_valid || interrupt_valid;
    assign redirect_valid = trap_valid || mret_valid || replay_valid;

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
        redirect_addr_src = 2'h0;

        if (trap_valid) begin
            redirect_addr_src = REDIRECT_ADDR_SRC_MTVEC;
        end
        if (mret_valid) begin
            redirect_addr_src = REDIRECT_ADDR_SRC_MEPC;
        end
        if (replay_valid) begin
            if (ex_valid) begin
                redirect_addr_src = REDIRECT_ADDR_SRC_EX_PC;
            end
            else if (mem_valid) begin
                redirect_addr_src = REDIRECT_ADDR_SRC_MEM_PC;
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