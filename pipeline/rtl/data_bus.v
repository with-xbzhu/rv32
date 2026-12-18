`include "../include/bus.vh"

module data_bus(
    // master interface
    input wire          req,
    input wire          we,
    input wire [31:0]   addr,
    input wire [31:0]   wdata,
    input wire [3:0]    wmask,
    output reg [31:0]   rdata,
    output reg          error,
    // RAM interface
    output wire         ram_req,
    output wire         ram_we,
    output wire [31:0]  ram_addr,
    output wire [31:0]  ram_wdata,
    output wire [3:0]   ram_wmask,
    input wire [31:0]   ram_rdata,
    input wire          ram_error,
    // timer interface
    output wire         timer_req,
    output wire         timer_we,
    output wire [31:0]  timer_addr,
    output wire [31:0]  timer_wdata,
    output wire [3:0]   timer_wmask,
    input wire [31:0]   timer_rdata,
    input wire          timer_error,
    // uart interface
    output wire         uart_req,
    output wire         uart_we,
    output wire [31:0]  uart_addr,
    output wire [31:0]  uart_wdata,
    output wire [3:0]   uart_wmask,
    input wire [31:0]   uart_rdata,
    input wire          uart_error
);

    wire ram_hit;
    wire timer_hit;
    wire uart_hit;

    // address decode
    assign ram_hit      = ((addr & `ADDR_MASK_RAM) == `BASE_ADDR_RAM);
    assign timer_hit    = ((addr & `ADDR_MASK_TIMER) == `BASE_ADDR_TIMER);
    assign uart_hit     = ((addr & `ADDR_MASK_UART) == `BASE_ADDR_UART);

    // request routing
    assign ram_req      = req && ram_hit;
    assign timer_req    = req && timer_hit;
    assign uart_req     = req && uart_hit;

    // write/read enable
    assign ram_we       = we;
    assign timer_we     = we;
    assign uart_we      = we;

    // local address
    assign ram_addr     = addr - `BASE_ADDR_RAM;
    assign timer_addr   = addr - `BASE_ADDR_TIMER;
    assign uart_addr    = addr - `BASE_ADDR_UART;

    // wdata routing
    assign ram_wdata    = wdata;
    assign ram_wmask    = wmask;
    assign timer_wdata  = wdata;
    assign timer_wmask  = wmask;
    assign uart_wdata   = wdata;
    assign uart_wmask   = wmask;

    // respond routing
    always @(*) begin
        rdata = 32'h0;
        error = 1'h0;
        if (req) begin
            if (ram_hit) begin
                rdata = ram_rdata;
                error = ram_error;
            end
            else if (timer_hit) begin
                rdata = timer_rdata;
                error = timer_error;
            end
            else if (uart_hit) begin
                rdata = uart_rdata;
                error = uart_error;
            end
            else begin
                rdata = 32'h0;
                error = 1'h1;
            end
        end
    end

endmodule