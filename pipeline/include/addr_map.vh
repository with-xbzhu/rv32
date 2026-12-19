`ifndef ADDR_MAP_VH
`define ADDR_MAP_VH

// ########## 0x0000_0000 - 0x000F_FFFF ##########
// Instruction memory: 1 MB address window
`define IMEM_ADDR_BASE       32'h0000_0000
`define IMEM_ADDR_SIZE       32'h0010_0000
`define IMEM_ADDR_MASK       (~(`IMEM_ADDR_SIZE - 32'd1))

// ########## 0x0010_0000 - 0x01FF_FFFF, reserved ########## 

// ########## 0x0200_0000 - 0x0200_FFFF ########## 
// Machine Timer: 64 KB address window
`define TIMER_ADDR_BASE     32'h0200_0000
`define TIMER_ADDR_SIZE     32'h0001_0000
`define TIMER_ADDR_MASK     (~(`TIMER_ADDR_SIZE - 32'd1))

// ########## 0x0201_0000 - 0x0FFF_FFFF, reserved ########## 

// ########## 0x1000_0000 - 0x1000_0FFF ########## 
// UART: 4 KB address window
`define UART_ADDR_BASE      32'h1000_0000
`define UART_ADDR_SIZE      32'h0000_1000
`define UART_ADDR_MASK      (~(`UART_ADDR_SIZE - 32'd1))

// ########## 0x1000_1000 - 0x7FFF_FFFF, reserved ########## 

// ########## 0x8000_0000 - 0x800F_FFFF ########## 
// Data memory: 1 MB address window
`define DMEM_ADDR_BASE      32'h8000_0000
`define DMEM_ADDR_SIZE      32'h0010_0000
`define DMEM_ADDR_MASK      (~(`DMEM_ADDR_SIZE - 32'd1))

// ########## 0x8010_0000 - 0xFFFF_FFFF, reserved ########## 

`endif