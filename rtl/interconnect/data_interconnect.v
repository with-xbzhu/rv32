`include "addr_map.vh"

module data_interconnect(
    // Master interface
    input wire          dbus_req,
    input wire          dbus_we,
    input wire [31:0]   dbus_addr,
    input wire [31:0]   dbus_wdata,
    input wire [3:0]    dbus_wmask,
    output reg [31:0]   dbus_rdata,
    output reg          dbus_error,
    // Boot ROM interface
    output wire         boot_rom_req,
    output wire [31:0]  boot_rom_addr,
    input wire [31:0]   boot_rom_rdata,
    input wire          boot_rom_error,
    // SRAM0 interface
    output wire         sram0_req,
    output wire         sram0_we,
    output wire [31:0]  sram0_addr,
    output wire [31:0]  sram0_wdata,
    output wire [3:0]   sram0_wmask,
    input wire [31:0]   sram0_rdata,
    input wire          sram0_error,
    // Timer interface
    output wire         timer_req,
    output wire         timer_we,
    output wire [31:0]  timer_addr,
    output wire [31:0]  timer_wdata,
    output wire [3:0]   timer_wmask,
    input wire [31:0]   timer_rdata,
    input wire          timer_error,
    // UART interface
    output wire         uart_req,
    output wire         uart_we,
    output wire [31:0]  uart_addr,
    output wire [31:0]  uart_wdata,
    output wire [3:0]   uart_wmask,
    input wire [31:0]   uart_rdata,
    input wire          uart_error
);

    wire boot_rom_hit;
    wire sram0_hit;
    wire timer_hit;
    wire uart_hit;

    // address decode
    assign boot_rom_hit = ((dbus_addr & `BOOT_ROM_ADDR_MASK) == `BOOT_ROM_ADDR_BASE);
    assign sram0_hit    = ((dbus_addr & `SRAM0_ADDR_MASK) == `SRAM0_ADDR_BASE);
    assign timer_hit    = ((dbus_addr & `TIMER_ADDR_MASK) == `TIMER_ADDR_BASE);
    assign uart_hit     = ((dbus_addr & `UART_ADDR_MASK) == `UART_ADDR_BASE);

    // request routing
    assign boot_rom_req = dbus_req && boot_rom_hit && !dbus_we;
    assign sram0_req    = dbus_req && sram0_hit;
    assign timer_req    = dbus_req && timer_hit;
    assign uart_req     = dbus_req && uart_hit;

    // write/read enable
    assign sram0_we     = dbus_we;
    assign timer_we     = dbus_we;
    assign uart_we      = dbus_we;

    // local address
    assign boot_rom_addr    = dbus_addr - `BOOT_ROM_ADDR_BASE;
    assign sram0_addr       = dbus_addr - `SRAM0_ADDR_BASE;
    assign timer_addr       = dbus_addr - `TIMER_ADDR_BASE;
    assign uart_addr        = dbus_addr - `UART_ADDR_BASE;

    // dbus_wdata routing
    assign sram0_wdata   = dbus_wdata;
    assign sram0_wmask   = dbus_wmask;
    assign timer_wdata  = dbus_wdata;
    assign timer_wmask  = dbus_wmask;
    assign uart_wdata   = dbus_wdata;
    assign uart_wmask   = dbus_wmask;

    // respond routing
    always @(*) begin
        dbus_rdata = 32'h0;
        dbus_error = 1'h0;
        if (dbus_req) begin
            if (boot_rom_hit) begin
                dbus_rdata = boot_rom_rdata;
                dbus_error = dbus_we || boot_rom_error;
            end
            else if (sram0_hit) begin
                dbus_rdata = sram0_rdata;
                dbus_error = sram0_error;
            end
            else if (timer_hit) begin
                dbus_rdata = timer_rdata;
                dbus_error = timer_error;
            end
            else if (uart_hit) begin
                dbus_rdata = uart_rdata;
                dbus_error = uart_error;
            end
            else begin
                dbus_rdata = 32'h0;
                dbus_error = 1'h1;
            end
        end
    end

endmodule