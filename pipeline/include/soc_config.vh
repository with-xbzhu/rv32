`ifndef SOC_CONFIG_VH
`define SOC_CONFIG_VH

`include "addr_map.vh"

// Clock configuration
`define SOC_CLK_FREQ_HZ     50_000_000

// Core configuration
`define SOC_RESET_ADDR      `IMEM_ADDR_BASE

// Memory configuration
`define DMEM_SIZE_BYTES     (64 * 1024) // 64KB
`define IMEM_SIZE_BYTES     (64 * 1024) // 64KB

// UART configuration
`define UART_BAUD_RATE      115_200

// Timer configuration
`define TIMER_FREQ_HZ       `SOC_CLK_FREQ_HZ

`endif