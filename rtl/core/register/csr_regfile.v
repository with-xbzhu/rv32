module csr_regfile(
    input wire          clk,
    input wire          rstn,
    // 读端口
    input wire [11:0]   raddr,
    output reg [31:0]   rdata,
    output reg          raddr_legal,
    // 写端口
    input wire we,
    input wire [11:0]   waddr,
    input wire [31:0]   wdata,
    output reg          waddr_legal,
    // 中断
    input wire irq_timer,
    input wire irq_software,
    input wire irq_external,
    // 硬件可写的内部寄存器
    input wire trap_valid,
    input wire mret_valid,
    input wire [31:0] mepc_in,
    input wire [31:0] mcause_in,
    input wire [31:0] mtval_in,
    // 硬件可读的内部寄存器
    output reg [31:0] mstatus_out,
    output reg [31:0] mie_out,
    output wire [31:0] mip_out,
    output reg [31:0] mtvec_out,
    output reg [31:0] mepc_out
);

    `include "csr.vh"

    // reg [31:0] mstatus_out;     // bit[3]:mstatus_mie, bit[7]:mstatus_mpie, 其余位暂时不用, bit[12:11]:mstatus_mpp, 固定为11
    wire [31:0] misa;        // bit[25:0]:extentions, bit[31:30]:mxl, 其余位reserved, 当前设计定死mxl=01表示RV32, extensions[8]=1表示I扩展, 软件不可修改
    // reg [31:0] mie_out;         // bit[3]:MSIE,软件中断使能, bit[7]:MTIE,定时器, bit[11]:MEIE,外部中断
    // reg [31:0] mtvec_out;       // bit[1:0]:MODE,固定为00, 表示BASE地址不做处理, bit[31:2]:BASE地址, TRAP入口基地址
    reg [31:0] mscratch;    // 临时存储空间
    // reg [31:0] mepc_out;        // bit[31:2]:Exception PC,保存异常指令地址, bit[1:0]:reserved, 固定为00
    reg [31:0] mcause;      // bit[31]:TRAP原因, 0表示同步异常, 1表示中断, bit[30:0]:具体原因
    reg [31:0] mtval;       // 保存与异常相关的附加信息
    // wire [31:0] mip_out;         // 哪些中断需要处理, bit[3]:MSIP, 软件中断, bit[7]:MTIP,定时器中断, bit[11]: MEIP,外部中断

    assign misa = 32'h4000_0100;
    assign mip_out = {20'h0, irq_external, 3'h0, irq_timer, 3'h0, irq_software, 3'h0}; // 软件不能清除挂起

    always @(*) begin
        rdata = 32'h0;
        raddr_legal = 1'h1;
        case (raddr)
            CSR_ADDR_MSTATUS: rdata = mstatus_out;
            CSR_ADDR_MISA: rdata = misa;
            CSR_ADDR_MIE: rdata = mie_out;
            CSR_ADDR_MTVEC: rdata = mtvec_out;
            CSR_ADDR_MSCRATCH: rdata = mscratch;
            CSR_ADDR_MEPC: rdata = mepc_out;
            CSR_ADDR_MCAUSE: rdata = mcause;
            CSR_ADDR_MTVAL:  rdata = mtval;
            CSR_ADDR_MIP: rdata = mip_out;
            default: raddr_legal = 1'h0;
        endcase
    end

    always @(*) begin
        waddr_legal = 1'h1;
        case (waddr)
            CSR_ADDR_MSTATUS: ;
            CSR_ADDR_MISA: ;
            CSR_ADDR_MIE: ;
            CSR_ADDR_MTVEC: ;
            CSR_ADDR_MSCRATCH: ;
            CSR_ADDR_MEPC: ;
            CSR_ADDR_MCAUSE: ;
            CSR_ADDR_MTVAL:  ;
            CSR_ADDR_MIP: ;
            default: waddr_legal = 1'h0;
        endcase
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            mstatus_out <= MSTATUS_FIXED;
            mie_out <= 32'h0;
            mtvec_out   <= 32'h0;
            mscratch <= 32'h0;
            mepc_out <= 32'h0;
            mcause <= 32'h0;
            mtval <= 32'h0;
        end
        else if (trap_valid) begin
            mepc_out <= mepc_in & MEPC_WMASK;
            mcause <= mcause_in;
            mtval <= mtval_in;
            mstatus_out[7] <= mstatus_out[3];
            mstatus_out[3] <= 1'h0;
            mstatus_out[12:11] <= 2'b11;
        end
        else if (mret_valid) begin
            mstatus_out[3] <= mstatus_out[7];
            mstatus_out[7] <= 1'h1;
            mstatus_out[12:11] <= 2'b11;
        end
        else if (we) begin
            case (waddr)
                CSR_ADDR_MSTATUS: mstatus_out <= (wdata & MSTATUS_WMASK) | MSTATUS_FIXED; // 理论上复位后为11, wmask如果把mpp屏蔽掉使得mpp不会写入也可达到固定作用
                CSR_ADDR_MIE: mie_out <= wdata & MIE_WMASK;
                CSR_ADDR_MTVEC: mtvec_out <= wdata & MTVEC_WMASK;
                CSR_ADDR_MSCRATCH: mscratch <= wdata;
                CSR_ADDR_MEPC: mepc_out <= wdata & MEPC_WMASK;
                CSR_ADDR_MCAUSE: mcause <= wdata;
                CSR_ADDR_MTVAL: mtval <= wdata;
                default: ;
            endcase
        end
    end

endmodule