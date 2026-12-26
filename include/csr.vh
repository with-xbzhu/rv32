localparam [11:0]
    CSR_ADDR_MSTATUS    = 12'h300,
    CSR_ADDR_MISA       = 12'h301,
    CSR_ADDR_MIE        = 12'h304,
    CSR_ADDR_MTVEC      = 12'h305,
    CSR_ADDR_MSCRATCH   = 12'h340,
    CSR_ADDR_MEPC       = 12'h341,
    CSR_ADDR_MCAUSE     = 12'h342,
    CSR_ADDR_MTVAL      = 12'h343,
    CSR_ADDR_MIP        = 12'h344;

localparam [2:0]
    CSR_OP_CSRRW        = 3'b001,
    CSR_OP_CSRRS        = 3'b010,
    CSR_OP_CSRRC        = 3'b011,
    CSR_OP_CSRRWI       = 3'b101,
    CSR_OP_CSRRSI       = 3'b110,
    CSR_OP_CSRRCI       = 3'b111;

localparam [31:0]
    MSTATUS_WMASK = 32'h0000_0088,
    MSTATUS_FIXED = 32'h0000_1800,
    MIE_WMASK     = 32'h0000_0888,
    MTVEC_WMASK   = 32'hFFFF_FFFC,
    MEPC_WMASK    = 32'hFFFF_FFFC;

localparam [31:0]
    EXC_INSTR_ADDR_UNALIGNED = 32'd0,
    EXC_INSTR_ACCESS_FAULT   = 32'd1,
    EXC_ILLEGAL_INSTR        = 32'd2,
    EXC_BREAKPOINT           = 32'd3,
    EXC_LOAD_ADDR_UNALIGNED  = 32'd4,
    EXC_LOAD_ACCESS_FAULT    = 32'd5,
    EXC_STORE_ADDR_UNALIGNED = 32'd6,
    EXC_STORE_ACCESS_FAULT   = 32'd7,
    EXC_ECALL_M              = 32'd11;

localparam [31:0]
    IRQ_CAUSE_SOFTWARE = 32'h8000_0003,
    IRQ_CAUSE_TIMER    = 32'h8000_0007,
    IRQ_CAUSE_EXTERNAL = 32'h8000_000B;

localparam [1:0]
    TRAP_CAUSE_SRC_EXCEPTION = 2'd0,
    TRAP_CAUSE_SRC_EXTERNAL  = 2'd1,
    TRAP_CAUSE_SRC_SOFTWARE  = 2'd2,
    TRAP_CAUSE_SRC_TIMER     = 2'd3;