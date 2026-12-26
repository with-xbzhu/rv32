`include "soc_config.vh"

module soc_top #(
    parameter        CLK_FREQ_HZ            = `SOC_CLK_FREQ_HZ,
    parameter [31:0] RESET_ADDR             = `SOC_RESET_ADDR,
    parameter        BOOT_ROM_SIZE_BYTES    = `BOOT_ROM_SIZE_BYTES,
    parameter        SRAM0_SIZE_BYTES       = `SRAM0_SIZE_BYTES,
    parameter        UART_BAUD_RATE         = `UART_BAUD_RATE

)(
    input wire  clk,
    input wire  rstn,
    input wire  irq_software, 
    input wire  irq_external,
    output wire uart_tx
);

    // core <---> instr_interconnect
    wire        ibus_req;
    wire [31:0] ibus_addr;
    wire [31:0] ibus_rdata;
    wire        ibus_error;

    // core <---> data_interconnect
    wire        dbus_req;
    wire        dbus_we;
    wire [3:0]  dbus_wmask;
    wire [31:0] dbus_addr;
    wire [31:0] dbus_wdata;
    wire [31:0] dbus_rdata;
    wire        dbus_error;

    // core <---> timer
    wire        irq_timer;

    // instr_interconnect <---> boot rom
    wire        ibus_boot_rom_req;
    wire [31:0] ibus_boot_rom_addr;
    wire [31:0] ibus_boot_rom_rdata;
    wire        ibus_boot_rom_error;

    // instr_interconnect <---> sram0
    wire        ibus_sram0_req;
    wire [31:0] ibus_sram0_addr;
    wire [31:0] ibus_sram0_rdata;
    wire        ibus_sram0_error;

    // data_interconnect <---> boot rom
    wire        dbus_boot_rom_req;
    wire [31:0] dbus_boot_rom_addr;
    wire [31:0] dbus_boot_rom_rdata;
    wire        dbus_boot_rom_error;

    // data_interconnect <---> sram0
    wire        dbus_sram0_req;
    wire [31:0] dbus_sram0_addr; 
    wire        dbus_sram0_we;
    wire [3:0]  dbus_sram0_wmask;     
    wire [31:0] dbus_sram0_wdata;
    wire [31:0] dbus_sram0_rdata;
    wire        dbus_sram0_error;

    // data_bus <---> timer
    wire        dbus_timer_req;
    wire [31:0] dbus_timer_addr;
    wire        dbus_timer_we;
    wire [3:0]  dbus_timer_wmask;
    wire [31:0] dbus_timer_wdata;
    wire [31:0] dbus_timer_rdata;
    wire        dbus_timer_error;

    // data_bus <---> uart
    wire        dbus_uart_req;
    wire [31:0] dbus_uart_addr;
    wire        dbus_uart_we;
    wire [3:0]  dbus_uart_wmask;
    wire [31:0] dbus_uart_wdata;
    wire [31:0] dbus_uart_rdata;
    wire        dbus_uart_error;



    rv32_core #(
        .RESET_ADDR(RESET_ADDR)
    ) u_core (
        .clk(clk),
        .rstn(rstn),
        .ibus_req(ibus_req),
        .ibus_addr(ibus_addr),
        .ibus_rdata(ibus_rdata),
        .ibus_error(ibus_error),
        .dbus_req(dbus_req),
        .dbus_we(dbus_we),
        .dbus_wmask(dbus_wmask),
        .dbus_addr(dbus_addr),
        .dbus_wdata(dbus_wdata),
        .dbus_rdata(dbus_rdata),
        .dbus_error(dbus_error),
        .irq_timer(irq_timer),
        .irq_software(irq_software),
        .irq_external(irq_external)
    );

    instr_interconnect u_instr_interconnect(
        .ibus_req(ibus_req),
        .ibus_addr(ibus_addr),
        .ibus_rdata(ibus_rdata),
        .ibus_error(ibus_error),
        .boot_rom_req(ibus_boot_rom_req),
        .boot_rom_addr(ibus_boot_rom_addr),
        .boot_rom_rdata(ibus_boot_rom_rdata),
        .boot_rom_error(ibus_boot_rom_error),
        .sram0_req(ibus_sram0_req),
        .sram0_addr(ibus_sram0_addr),
        .sram0_rdata(ibus_sram0_rdata),
        .sram0_error(ibus_sram0_error)
    );

    data_interconnect u_data_interconnect(
        .dbus_req(dbus_req),
        .dbus_we(dbus_we),
        .dbus_addr(dbus_addr),
        .dbus_wdata(dbus_wdata),
        .dbus_wmask(dbus_wmask),
        .dbus_rdata(dbus_rdata),
        .dbus_error(dbus_error),
        .boot_rom_req(dbus_boot_rom_req),
        .boot_rom_addr(dbus_boot_rom_addr),
        .boot_rom_rdata(dbus_boot_rom_rdata),
        .boot_rom_error(dbus_boot_rom_error),
        .sram0_req(dbus_sram0_req),
        .sram0_we(dbus_sram0_we),
        .sram0_addr(dbus_sram0_addr),
        .sram0_wdata(dbus_sram0_wdata),
        .sram0_wmask(dbus_sram0_wmask),
        .sram0_rdata(dbus_sram0_rdata),
        .sram0_error(dbus_sram0_error),
        .timer_req(dbus_timer_req),
        .timer_we(dbus_timer_we),
        .timer_addr(dbus_timer_addr),
        .timer_wdata(dbus_timer_wdata),
        .timer_wmask(dbus_timer_wmask),
        .timer_rdata(dbus_timer_rdata),
        .timer_error(dbus_timer_error),
        .uart_req(dbus_uart_req),
        .uart_we(dbus_uart_we),
        .uart_addr(dbus_uart_addr),
        .uart_wdata(dbus_uart_wdata),
        .uart_wmask(dbus_uart_wmask),
        .uart_rdata(dbus_uart_rdata),
        .uart_error(dbus_uart_error)
    );

    boot_rom #(
        .SIZE_BYTES(BOOT_ROM_SIZE_BYTES)
    ) u_boot_rom (
        .clk(clk),
        .rstn(rstn),
        .ibus_req(ibus_boot_rom_req),
        .ibus_addr(ibus_boot_rom_addr),
        .ibus_rdata(ibus_boot_rom_rdata),
        .ibus_error(ibus_boot_rom_error),
        .dbus_req(dbus_boot_rom_req),
        .dbus_addr(dbus_boot_rom_addr),
        .dbus_rdata(dbus_boot_rom_rdata),
        .dbus_error(dbus_boot_rom_error)
    );

    sram #(
        .SIZE_BYTES(SRAM0_SIZE_BYTES)
    ) u_sram0 (
        .clk(clk),
        .rstn(rstn),
        .ibus_req(ibus_sram0_req),
        .ibus_addr(ibus_sram0_addr),
        .ibus_rdata(ibus_sram0_rdata),
        .ibus_error(ibus_sram0_error),
        .dbus_req(dbus_sram0_req),
        .dbus_addr(dbus_sram0_addr),
        .dbus_we(dbus_sram0_we),
        .dbus_wmask(dbus_sram0_wmask),
        .dbus_wdata(dbus_sram0_wdata),
        .dbus_rdata(dbus_sram0_rdata),
        .dbus_error(dbus_sram0_error)
    );
    
    machine_timer u_machine_timer(
        .clk(clk),
        .rstn(rstn),
        .req(dbus_timer_req),
        .addr(dbus_timer_addr),
        .we(dbus_timer_we),
        .wmask(dbus_timer_wmask),
        .wdata(dbus_timer_wdata),
        .rdata(dbus_timer_rdata),
        .error(dbus_timer_error),
        .irq_timer(irq_timer)
    );

    uart # (
        .CLK_FREQ(CLK_FREQ_HZ),
        .BAUD_RATE(UART_BAUD_RATE)
    ) u_uart(
        .clk(clk),
        .rstn(rstn),
        .req(dbus_uart_req),
        .addr(dbus_uart_addr),
        .we(dbus_uart_we),
        .wmask(dbus_uart_wmask),
        .wdata(dbus_uart_wdata),
        .rdata(dbus_uart_rdata),
        .error(dbus_uart_error),
        .uart_tx(uart_tx)
    );

endmodule