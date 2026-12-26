localparam [6:0]
    OP_R        = 7'h33,
    OP_IMM      = 7'h13,
    OP_LOAD     = 7'h03,
    OP_JALR     = 7'h67,
    OP_S        = 7'h23,
    OP_B        = 7'h63,
    OP_LUI      = 7'h37,
    OP_AUIPC    = 7'h17,
    OP_J        = 7'h6f,
    OP_MISC_MEM = 7'h0F,
    OP_SYSTEM   = 7'h73;

localparam [31:0]
    INSTR_ECALL  = 32'h0000_0073,
    INSTR_EBREAK = 32'h0010_0073,
    INSTR_MRET   = 32'h3020_0073;