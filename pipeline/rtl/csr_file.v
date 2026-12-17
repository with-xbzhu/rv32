module csr_file (
    input wire clk,
    input wire rstn,
    // 读端口
    input wire [11:0] raddr,
    output reg [31:0] rdata,
    output reg addr_legal,
    // 写端口
    input wire we,
    input wire [11:0] waddr,
    input wire [31:0] wdata,
    // 中断
    input wire irq_timer,
    input wire irq_software,
    input wire irq_external,
    // 硬件可写的内部寄存器
    input wire trap_valid,
    input wire mret_valid,
    input wire [31:0] trap_mepc,
    input wire [31:0] trap_mcause,
    input wire [31:0] trap_mtval,
    // 硬件可读的内部寄存器
    output reg [31:0] mstatus,
    output reg [31:0] mie,
    output wire [31:0] mip,
    output reg [31:0] mtvec,
    output reg [31:0] mepc
);

    `include "../include/csr.vh"

    // reg [31:0] mstatus;     // bit[3]:mstatus_mie, bit[7]:mstatus_mpie, 其余位暂时不用, bit[12:11]:mstatus_mpp, 固定为11
    wire [31:0] misa;        // bit[25:0]:extentions, bit[31:30]:mxl, 其余位reserved, 当前设计定死mxl=01表示RV32, extensions[8]=1表示I扩展, 软件不可修改
    // reg [31:0] mie;         // bit[3]:MSIE,软件中断使能, bit[7]:MTIE,定时器, bit[11]:MEIE,外部中断
    // reg [31:0] mtvec;       // bit[1:0]:MODE,固定为00, 表示BASE地址不做处理, bit[31:2]:BASE地址, TRAP入口基地址
    reg [31:0] mscratch;    // 临时存储空间
    // reg [31:0] mepc;        // bit[31:2]:Exception PC,保存异常指令地址, bit[1:0]:reserved, 固定为00
    reg [31:0] mcause;      // bit[31]:TRAP原因, 0表示同步异常, 1表示中断, bit[30:0]:具体原因
    reg [31:0] mtval;       // 保存与异常相关的附加信息
    // wire [31:0] mip;         // 哪些中断需要处理, bit[3]:MSIP, 软件中断, bit[7]:MTIP,定时器中断, bit[11]: MEIP,外部中断

    assign misa = 32'h4000_0100;
    assign mip = {20'h0, irq_external, 3'h0, irq_timer, 3'h0, irq_software, 3'h0}; // 软件不能清除挂起

    always @(*) begin
        rdata = 32'h0;
        addr_legal = 1'h1;
        case (raddr)
            CSR_ADDR_MSTATUS: rdata = mstatus;
            CSR_ADDR_MISA: rdata = misa;
            CSR_ADDR_MIE: rdata = mie;
            CSR_ADDR_MTVEC: rdata = mtvec;
            CSR_ADDR_MSCRATCH: rdata = mscratch;
            CSR_ADDR_MEPC: rdata = mepc;
            CSR_ADDR_MCAUSE: rdata = mcause;
            CSR_ADDR_MTVAL:  rdata = mtval;
            CSR_ADDR_MIP: rdata = mip;
            default: addr_legal = 1'h0;
        endcase
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            mstatus <= MSTATUS_FIXED;
            mie <= 32'h0;
            mtvec   <= 32'h0;
            mscratch <= 32'h0;
            mepc <= 32'h0;
            mcause <= 32'h0;
            mtval <= 32'h0;
        end
        else if (trap_valid) begin
            mepc <= trap_mepc & MEPC_WMASK;
            mcause <= trap_mcause;
            mtval <= trap_mtval;
            mstatus[7] <= mstatus[3];
            mstatus[3] <= 1'h0;
            mstatus[12:11] <= 2'b11;
        end
        else if (mret_valid) begin
            mstatus[3] <= mstatus[7];
            mstatus[7] <= 1'h1;
            mstatus[12:11] <= 2'b11;
        end
        else if (we) begin
            case (waddr)
                CSR_ADDR_MSTATUS: mstatus <= (wdata & MSTATUS_WMASK) | MSTATUS_FIXED; // 理论上复位后为11, wmask如果把mpp屏蔽掉使得mpp不会写入也可达到固定作用
                CSR_ADDR_MIE: mie <= wdata & MIE_WMASK;
                CSR_ADDR_MTVEC: mtvec <= wdata & MTVEC_WMASK;
                CSR_ADDR_MSCRATCH: mscratch <= wdata;
                CSR_ADDR_MEPC: mepc <= wdata & MEPC_WMASK;
                CSR_ADDR_MCAUSE: mcause <= wdata;
                CSR_ADDR_MTVAL: mtval <= wdata;
                default: ;
            endcase
        end
    end

endmodule