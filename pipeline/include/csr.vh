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