`ifndef ADDR_MAP_VH
`define ADDR_MAP_VH

// ============================================================
// Boot ROM, 64KB address window
// ============================================================

`define BOOT_ROM_ADDR_BASE  32'h0000_0000
`define BOOT_ROM_ADDR_SIZE  32'h0001_0000
`define BOOT_ROM_ADDR_MASK  (~(`BOOT_ROM_ADDR_SIZE - 32'd1))

// ============================================================
// Machine Timer, 64KB address window
// ============================================================

`define TIMER_ADDR_BASE     32'h0200_0000
`define TIMER_ADDR_SIZE     32'h0001_0000
`define TIMER_ADDR_MASK     (~(`TIMER_ADDR_SIZE - 32'd1))

// ============================================================
// UART, 4KB address window
// ============================================================

`define UART_ADDR_BASE      32'h1000_0000
`define UART_ADDR_SIZE      32'h0000_1000
`define UART_ADDR_MASK      (~(`UART_ADDR_SIZE - 32'd1))

// ============================================================
// GPIO (Reserved for V2), 4KB address window
// ============================================================

`define GPIO_ADDR_BASE      32'h1000_1000
`define GPIO_ADDR_SIZE      32'h0000_1000
`define GPIO_ADDR_MASK      (~(`GPIO_ADDR_SIZE - 32'd1))

// ============================================================
// DMA (Reserved for V2), 4KB address window
// ============================================================

`define DMA_ADDR_BASE       32'h1001_0000
`define DMA_ADDR_SIZE       32'h0000_1000
`define DMA_ADDR_MASK       (~(`DMA_ADDR_SIZE - 32'd1))

// ============================================================
// SRAM0, 1MB address window
// ============================================================

`define SRAM0_ADDR_BASE     32'h8000_0000
`define SRAM0_ADDR_SIZE     32'h0010_0000
`define SRAM0_ADDR_MASK     (~(`SRAM0_ADDR_SIZE - 32'd1))

// ============================================================
// SRAM1 (Reserved for V2), 1MB address window
// ============================================================

`define SRAM1_ADDR_BASE     32'h8010_0000
`define SRAM1_ADDR_SIZE     32'h0010_0000
`define SRAM1_ADDR_MASK     (~(`SRAM1_ADDR_SIZE - 32'd1))

`endif