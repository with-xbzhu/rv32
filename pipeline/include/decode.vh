localparam [6:0]
    OP_R     = 7'h33,
    OP_IMM   = 7'h13,
    OP_LOAD  = 7'h03,
    OP_JALR  = 7'h67,
    OP_S     = 7'h23,
    OP_B     = 7'h63,
    OP_LUI   = 7'h37,
    OP_AUIPC = 7'h17,
    OP_J     = 7'h6f,
    OP_SYSTEM = 7'h73;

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

localparam [31:0]
    INSTR_ECALL  = 32'h0000_0073,
    INSTR_EBREAK = 32'h0010_0073,
    INSTR_MRET   = 32'h3020_0073;