`ifndef BUS_VH
`define BUS_VH

// RAM: 64 KiB
`define BASE_ADDR_RAM    32'h0000_0000
`define ADDR_MASK_RAM    32'hFFFF_0000

// Timer: 64 KiB address space
`define BASE_ADDR_TIMER  32'h0200_0000
`define ADDR_MASK_TIMER  32'hFFFF_0000

// UART: 4 KiB address space
`define BASE_ADDR_UART   32'h1000_0000
`define ADDR_MASK_UART   32'hFFFF_F000

// Timer local register addresses
`define MTIMECMP_LOW     32'h0000_4000
`define MTIMECMP_HIGH    32'h0000_4004

`define MTIME_LOW        32'h0000_BFF8
`define MTIME_HIGH       32'h0000_BFFC

`endif