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
    EX_FWD_SRC_MEM  = 2'h1,
    EX_FWD_SRC_WB   = 2'h2;

localparam [2:0]
    REDIRECT_ADDR_SRC_CURRENT_PC = 3'h0,
    REDIRECT_ADDR_SRC_ID_PC      = 3'h1,
    REDIRECT_ADDR_SRC_EX_PC      = 3'h2,
    REDIRECT_ADDR_SRC_MEM_PC     = 3'h3,
    REDIRECT_ADDR_SRC_MTVEC      = 3'h4,
    REDIRECT_ADDR_SRC_MEPC       = 3'h5,
    REDIRECT_ADDR_SRC_BRANCH     = 3'h6;

localparam [2:0]
    IMM_SRC_R     = 3'h0,
    IMM_SRC_I     = 3'h1,
    IMM_SRC_S     = 3'h2,
    IMM_SRC_B     = 3'h3,
    IMM_SRC_U     = 3'h4,
    IMM_SRC_J     = 3'h5,
    IMM_SRC_SYS   = 3'h6;  