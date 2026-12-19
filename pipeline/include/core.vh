localparam
    ALU_SRC1_RS1 = 1'h0,
    ALU_SRC1_PC  = 1'h1;

localparam
    ALU_SRC2_RS2 = 1'h0,
    ALU_SRC2_IMM = 1'h1;

localparam [2:0]
    REG_SRC_ALU = 3'h0,
    REG_SRC_MEM = 3'h1,
    REG_SRC_PC4 = 3'h2,
    REG_SRC_IMM = 3'h3,
    REG_SRC_CSR = 3'h4;

localparam [1:0]
    EX_FWD_SRC_NONE = 2'h0,
    EX_FWD_SRC_MEM   = 2'h1,
    EX_FWD_SRC_WB  = 2'h2;