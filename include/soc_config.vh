`ifndef SOC_CONFIG_VH
`define SOC_CONFIG_VH

`include "addr_map.vh"

// ============================================================
// System Configuration
// ============================================================

`define SOC_CLK_FREQ_HZ      100_000_000
`define SOC_RESET_ADDR       `BOOT_ROM_ADDR_BASE

// ============================================================
// Memory Configuration
// ============================================================

`define BOOT_ROM_SIZE_BYTES  (4 * 1024)
`define SRAM0_SIZE_BYTES     (64 * 1024)

// ============================================================
// UART Configuration
// ============================================================

`define UART_BAUD_RATE      115_200

`endif