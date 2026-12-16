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

localparam 
    CSR_SRC_RS1         = 1'h0,
    CSR_SRC_IMM         = 1'h1;