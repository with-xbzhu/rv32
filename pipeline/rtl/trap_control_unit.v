module trap_control_unit (
    input wire rstn,
    input wire mem_wb_valid,
    input wire mem_wb_exception_valid,
    input wire mem_wb_csr_write,
    input wire mem_wb_mret,
    
    input wire [31:0] mtvec,
    input wire [31:0] mepc,
    input wire [31:0] mstatus,
    input wire [31:0] mie,
    input wire [31:0] mip,

    input wire [31:0] irq_resume_pc,

    output wire trap_valid,
    output wire mret_valid,

    output wire interrupt_valid,
    output wire [31:0] interrupt_cause,

    output wire csr_irq_replay,

    output wire redirect_valid,
    output wire [31:0] redirect_addr,
    
    output wire trap_flush
);

    `include "../include/exception.vh"

    wire exception_valid;
    wire irq_pending_external, irq_pending_timer, irq_pending_software;
    wire wb_csr_write;
    wire irq_request;
    wire irq_raw_pending;

    assign irq_raw_pending = mip[3] || mip[7] || mip[11];

    // 同步异常
    assign exception_valid = rstn && mem_wb_valid && mem_wb_exception_valid;
    
    // 中断异常
    assign irq_pending_external = mstatus[3] && mie[11] && mip[11];
    assign irq_pending_timer = mstatus[3] && mie[7] && mip[7];
    assign irq_pending_software = mstatus[3] && mie[3] && mip[3];
    assign irq_request = irq_pending_external || irq_pending_timer || irq_pending_software;
    assign interrupt_valid = rstn && irq_request && !exception_valid && !mret_valid && !wb_csr_write;
    
    // 中断原因
    assign interrupt_cause = 
        irq_pending_external ? IRQ_CAUSE_EXTERNAL :
        irq_pending_software ? IRQ_CAUSE_SOFTWARE :
        irq_pending_timer ? IRQ_CAUSE_TIMER :
        32'h0;

    // 同步or中断导致trap
    assign trap_valid = exception_valid || interrupt_valid;
    
    // MRET
    assign mret_valid = rstn && mem_wb_valid && !mem_wb_exception_valid && mem_wb_mret;

    // 有效csr写入且中断导致中断replay
    assign wb_csr_write = rstn && mem_wb_valid && !mem_wb_exception_valid && mem_wb_csr_write;
    assign csr_irq_replay = rstn && irq_raw_pending && wb_csr_write && !exception_valid && !mret_valid;

    // trap or mret导致重定向
    assign redirect_valid = trap_valid || mret_valid || csr_irq_replay;
    assign redirect_addr =
        trap_valid ? {mtvec[31:2], 2'h0} :
        mret_valid ? mepc :
        csr_irq_replay ? irq_resume_pc :
        32'h0;

    // 全流水线flush
    assign trap_flush = redirect_valid;


    



endmodule