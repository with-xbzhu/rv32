`include "soc_config.vh"

module soc_top #(
    parameter        SOC_CLK_FREQ_HZ    = `SOC_CLK_FREQ_HZ,
    parameter        IMEM_SIZE_BYTES    = `IMEM_SIZE_BYTES,
    parameter        DMEM_SIZE_BYTES    = `DMEM_SIZE_BYTES,
    parameter        UART_BAUD_RATE     = `UART_BAUD_RATE,
    parameter [31:0] SOC_RESET_ADDR     = `SOC_RESET_ADDR
)(
    input wire  clk,
    input wire  rstn,
    input wire  irq_software, 
    input wire  irq_external,
    output wire uart_tx
);

    // core <---> imem
    wire [31:0] imem_addr;
    wire [31:0] imem_rdata;
    wire        imem_addr_oob;

    // core <---> data_bus
    wire        data_req;
    wire        data_we;
    wire [3:0]  data_wmask;
    wire [31:0] data_addr;
    wire [31:0] data_wdata;
    wire [31:0] data_rdata;
    wire        data_error;

    // core <---> timer
    wire        irq_timer;

    // data_bus <---> data_memory
    wire        dmem_req;
    wire [31:0] dmem_addr;
    wire        dmem_we;
    wire [3:0]  dmem_wmask;
    wire [31:0] dmem_wdata;
    wire [31:0] dmem_rdata;
    wire        dmem_error;

    // data_bus <---> timer
    wire        timer_req;
    wire [31:0] timer_addr;
    wire        timer_we;
    wire [3:0]  timer_wmask;
    wire [31:0] timer_wdata;
    wire [31:0] timer_rdata;
    wire        timer_error;

    // data_bus <---> uart
    wire        uart_req;
    wire [31:0] uart_addr;
    wire        uart_we;
    wire [3:0]  uart_wmask;
    wire [31:0] uart_wdata;
    wire [31:0] uart_rdata;
    wire        uart_error;

    rv32_core #(
        .RESET_ADDR(SOC_RESET_ADDR)
    ) u_core (
        .clk(clk),
        .rstn(rstn),
        .instr_addr(imem_addr),
        .instr_rdata(imem_rdata),
        .instr_addr_oob(imem_addr_oob),
        .data_req(data_req),
        .data_we(data_we),
        .data_wmask(data_wmask),
        .data_addr(data_addr),
        .data_wdata(data_wdata),
        .data_rdata(data_rdata),
        .data_error(data_error),
        .irq_timer(irq_timer),
        .irq_software(irq_software),
        .irq_external(irq_external)
    );

    instr_mem #(
        .SIZE_BYTES(IMEM_SIZE_BYTES)
    ) u_imem (
        .addr(imem_addr),
        .rdata(imem_rdata),
        .addr_oob(imem_addr_oob)
    );

    data_interconnect u_data_interconnect(
        .req(data_req),
        .we(data_we),
        .addr(data_addr),
        .wdata(data_wdata),
        .wmask(data_wmask),
        .rdata(data_rdata),
        .error(data_error),
        .dmem_req(dmem_req),
        .dmem_we(dmem_we),
        .dmem_addr(dmem_addr),
        .dmem_wdata(dmem_wdata),
        .dmem_wmask(dmem_wmask),
        .dmem_rdata(dmem_rdata),
        .dmem_error(dmem_error),
        .timer_req(timer_req),
        .timer_we(timer_we),
        .timer_addr(timer_addr),
        .timer_wdata(timer_wdata),
        .timer_wmask(timer_wmask),
        .timer_rdata(timer_rdata),
        .timer_error(timer_error),
        .uart_req(uart_req),
        .uart_we(uart_we),
        .uart_addr(uart_addr),
        .uart_wdata(uart_wdata),
        .uart_wmask(uart_wmask),
        .uart_rdata(uart_rdata),
        .uart_error(uart_error)
    );

    data_mem #(
        .SIZE_BYTES(DMEM_SIZE_BYTES)
    ) u_dmem (
        .clk(clk),
        .rstn(rstn),
        .req(dmem_req),
        .we(dmem_we),
        .wmask(dmem_wmask),
        .addr(dmem_addr),
        .wdata(dmem_wdata),
        .rdata(dmem_rdata),
        .error(dmem_error)
    );
    
    machine_timer u_machine_timer(
        .clk(clk),
        .rstn(rstn),
        .req(timer_req),
        .addr(timer_addr),
        .we(timer_we),
        .wmask(timer_wmask),
        .wdata(timer_wdata),
        .rdata(timer_rdata),
        .error(timer_error),
        .irq_timer(irq_timer)
    );

    uart # (
        .CLK_FREQ(SOC_CLK_FREQ_HZ),
        .BAUD_RATE(UART_BAUD_RATE)
    ) u_uart(
        .clk(clk),
        .rstn(rstn),
        .req(uart_req),
        .addr(uart_addr),
        .we(uart_we),
        .wmask(uart_wmask),
        .wdata(uart_wdata),
        .rdata(uart_rdata),
        .error(uart_error),
        .uart_tx(uart_tx)
    );

endmodule