`include "addr_map.vh"

module data_interconnect(
    // master interface
    input wire          req,
    input wire          we,
    input wire [31:0]   addr,
    input wire [31:0]   wdata,
    input wire [3:0]    wmask,
    output reg [31:0]   rdata,
    output reg          error,
    // RAM interface
    output wire         dmem_req,
    output wire         dmem_we,
    output wire [31:0]  dmem_addr,
    output wire [31:0]  dmem_wdata,
    output wire [3:0]   dmem_wmask,
    input wire [31:0]   dmem_rdata,
    input wire          dmem_error,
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

    wire dmem_hit;
    wire timer_hit;
    wire uart_hit;

    // address decode
    assign dmem_hit     = ((addr & `DMEM_ADDR_MASK) == `DMEM_ADDR_BASE);
    assign timer_hit    = ((addr & `TIMER_ADDR_MASK) == `TIMER_ADDR_BASE);
    assign uart_hit     = ((addr & `UART_ADDR_MASK) == `UART_ADDR_BASE);

    // request routing
    assign dmem_req     = req && dmem_hit;
    assign timer_req    = req && timer_hit;
    assign uart_req     = req && uart_hit;

    // write/read enable
    assign dmem_we      = we;
    assign timer_we     = we;
    assign uart_we      = we;

    // local address
    assign dmem_addr    = addr - `DMEM_ADDR_BASE;
    assign timer_addr   = addr - `TIMER_ADDR_BASE;
    assign uart_addr    = addr - `UART_ADDR_BASE;

    // wdata routing
    assign dmem_wdata   = wdata;
    assign dmem_wmask   = wmask;
    assign timer_wdata  = wdata;
    assign timer_wmask  = wmask;
    assign uart_wdata   = wdata;
    assign uart_wmask   = wmask;

    // respond routing
    always @(*) begin
        rdata = 32'h0;
        error = 1'h0;
        if (req) begin
            if (dmem_hit) begin
                rdata = dmem_rdata;
                error = dmem_error;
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