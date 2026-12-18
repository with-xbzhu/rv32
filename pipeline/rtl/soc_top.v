module soc_top (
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
    wire        ram_req;
    wire [31:0] ram_addr;
    wire        ram_we;
    wire [3:0]  ram_wmask;
    wire [31:0] ram_wdata;
    wire [31:0] ram_rdata;
    wire        ram_error;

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

    core u_core (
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

    instr_memory #(
        .ADDR_WIDTH(14)
    ) u_imem (
        .addr(imem_addr),
        .rdata(imem_rdata),
        .addr_oob(imem_addr_oob)
    );

    data_bus u_data_bus(
        .req(data_req),
        .we(data_we),
        .addr(data_addr),
        .wdata(data_wdata),
        .wmask(data_wmask),
        .rdata(data_rdata),
        .error(data_error),
        .ram_req(ram_req),
        .ram_we(ram_we),
        .ram_addr(ram_addr),
        .ram_wdata(ram_wdata),
        .ram_wmask(ram_wmask),
        .ram_rdata(ram_rdata),
        .ram_error(ram_error),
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

    data_memory #(
        .ADDR_WIDTH(14)
    ) u_dmem (
        .clk(clk),
        .rstn(rstn),
        .req(ram_req),
        .we(ram_we),
        .wmask(ram_wmask),
        .addr(ram_addr),
        .wdata(ram_wdata),
        .rdata(ram_rdata),
        .error(ram_error)
    );
    
    timer u_timer(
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
        .CLK_FREQ(50_000_000),
        .BAUD_RATE(115200)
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