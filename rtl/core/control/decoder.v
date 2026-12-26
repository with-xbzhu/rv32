module decoder(
    input wire [31:0]   instr,
    output reg          reg_write,
    output reg          mem_write,
    output reg          csr_write,
    output reg          rs1_used,
    output reg          rs2_used,
    output reg [3:0]    alu_ctrl,
    output reg          alu_src1,
    output reg          alu_src2,
    output reg [2:0]    reg_src,
    output reg [2:0]    imm_src,
    output reg          is_ecall,
    output reg          is_ebreak,
    output reg          is_mret,
    output reg          instr_legal
);

    `include "isa.vh"
    `include "core.vh"
    `include "csr.vh"

    wire [6:0] opcode   = instr[6:0];
    wire [2:0] funct3   = instr[14:12];
    wire [6:0] funct7   = instr[31:25];
    wire [4:0] rd1_addr = instr[11:7];
    wire [4:0] rs1_addr = instr[19:15];
    wire [4:0] imm_csr  = instr[19:15];

    always@(*) begin
        reg_write = 1'h0; 
        mem_write = 1'h0;
        csr_write = 1'h0;
        rs1_used  = 1'h0;
        rs2_used  = 1'h0;
        alu_ctrl  = ALU_UNUSED;
        alu_src1  = ALU_SRC1_RS1;           // 0:rs1, 1:pc
        alu_src2  = ALU_SRC2_RS2;           // 0:rs2, 1:imm
        reg_src   = REG_SRC_ALU;            // 0:alu_result, 1:memory, 2:pc+4, 3:imm
        imm_src   = IMM_SRC_R;    // 0:R, 1:I, 2:S, 3:B, 4:U, 5:J, 6:SYS

        case(opcode)

            OP_R: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                rs1_used  = 1'h1;
                rs2_used  = 1'h1;
                csr_write = 1'h0;
                alu_src1  = ALU_SRC1_RS1;
                alu_src2  = ALU_SRC2_RS2; 
                reg_src   = REG_SRC_ALU; 
                imm_src   = IMM_SRC_R;
                case (funct3)
                    3'b000: alu_ctrl = (funct7 == 7'h0) ? ALU_ADD : ((funct7 == 7'h20) ? ALU_SUB : ALU_UNUSED);
                    3'b001: alu_ctrl = ALU_SLL;
                    3'b010: alu_ctrl = ALU_SLT;
                    3'b011: alu_ctrl = ALU_SLTU;
                    3'b100: alu_ctrl = ALU_XOR;
                    3'b101: alu_ctrl = (funct7 == 7'h0) ? ALU_SRL : ((funct7 == 7'h20) ? ALU_SRA : ALU_UNUSED);
                    3'b110: alu_ctrl = ALU_OR;
                    3'b111: alu_ctrl = ALU_AND;
                endcase
            end

            OP_IMM: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                csr_write = 1'h0;
                rs1_used  = 1'h1;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_RS1;
                alu_src2  = ALU_SRC2_IMM; 
                reg_src   = REG_SRC_ALU; 
                imm_src   = IMM_SRC_I;
                case (funct3)
                    3'b000: alu_ctrl = ALU_ADD;
                    3'b001: alu_ctrl = ALU_SLL;
                    3'b010: alu_ctrl = ALU_SLT;
                    3'b011: alu_ctrl = ALU_SLTU;
                    3'b100: alu_ctrl = ALU_XOR;
                    3'b101: alu_ctrl = (funct7 == 7'h0) ? ALU_SRL : ((funct7 == 7'h20) ? ALU_SRA : ALU_UNUSED);
                    3'b110: alu_ctrl = ALU_OR;
                    3'b111: alu_ctrl = ALU_AND;
                endcase
            end    

            OP_LOAD: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                csr_write = 1'h0;
                rs1_used  = 1'h1;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_RS1;
                alu_src2  = ALU_SRC2_IMM; 
                reg_src   = REG_SRC_MEM; 
                alu_ctrl  = ALU_ADD;
                imm_src   = IMM_SRC_I;
            end

            OP_JALR: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                csr_write = 1'h0;
                rs1_used  = 1'h1;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_RS1;  // x
                alu_src2  = ALU_SRC2_RS2;  // x 
                reg_src   = REG_SRC_PC4; 
                alu_ctrl  = ALU_UNUSED;
                imm_src   = IMM_SRC_I;
            end

            OP_S: begin
                reg_write = 1'h0;
                mem_write = 1'h1;
                csr_write = 1'h0;
                rs1_used  = 1'h1;
                rs2_used  = 1'h1;
                alu_src1  = ALU_SRC1_RS1;
                alu_src2  = ALU_SRC2_IMM; 
                reg_src   = REG_SRC_ALU;  // x
                alu_ctrl  = ALU_ADD;
                imm_src   = IMM_SRC_S;
            end

            OP_B: begin
                reg_write = 1'h0;
                mem_write = 1'h0;
                csr_write = 1'h0;
                rs1_used  = 1'h1;
                rs2_used  = 1'h1;
                alu_src1  = ALU_SRC1_RS1;  // x
                alu_src2  = ALU_SRC2_RS2;  // x 
                reg_src   = REG_SRC_ALU; // x
                alu_ctrl  = ALU_UNUSED;
                imm_src   = IMM_SRC_B;
            end

            OP_LUI: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                csr_write = 1'h0;
                rs1_used  = 1'h0;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_RS1; // x
                alu_src2  = ALU_SRC2_RS2; // x
                reg_src   = REG_SRC_IMM; 
                alu_ctrl  = ALU_UNUSED; // x
                imm_src   = IMM_SRC_U;
            end

            OP_AUIPC: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                csr_write = 1'h0;
                rs1_used  = 1'h0;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_PC;
                alu_src2  = ALU_SRC2_IMM;
                reg_src   = REG_SRC_ALU; 
                alu_ctrl  = ALU_ADD;
                imm_src   = IMM_SRC_U;
            end

            OP_J: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                csr_write = 1'h0;
                rs1_used  = 1'h0;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_RS1;  // x
                alu_src2  = ALU_SRC2_RS2;  // x
                reg_src   = REG_SRC_PC4; 
                alu_ctrl  = ALU_UNUSED;
                imm_src   = IMM_SRC_J;
            end

            OP_MISC_MEM: begin
                reg_write = 1'b0;
                mem_write = 1'b0;
                csr_write = 1'b0;
                rs1_used  = 1'b0;
                rs2_used  = 1'b0;
                alu_ctrl  = ALU_UNUSED;
            end

            OP_SYSTEM: begin
                reg_write = 1'h0;
                mem_write = 1'h0;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_RS1;  // x
                alu_src2  = ALU_SRC2_RS2;  // x
                reg_src   = REG_SRC_ALU; 
                alu_ctrl  = ALU_UNUSED;
                imm_src   = IMM_SRC_SYS;
                if (funct3 != 3'b000 && funct3 != 3'b100) begin
                    rs1_used  = !funct3[2];
                    reg_write = 1'h1;
                    reg_src   = REG_SRC_CSR;
                    case(funct3)
                        CSR_OP_CSRRW  : csr_write = 1'h1;
                        CSR_OP_CSRRS  : csr_write = (rs1_addr != 5'h0);
                        CSR_OP_CSRRC  : csr_write = (rs1_addr != 5'h0);
                        CSR_OP_CSRRWI : csr_write = 1'h1;
                        CSR_OP_CSRRSI : csr_write = (imm_csr != 5'h0);
                        CSR_OP_CSRRCI : csr_write = (imm_csr != 5'h0);
                    endcase
                end
                else begin
                    rs1_used  = 1'h0;
                    csr_write = 1'h0;
                end
            end
        endcase
    end

    always @(*) begin
        is_ecall  = 1'h0;
        is_ebreak = 1'h0;
        is_mret   = 1'h0;
        if ((opcode == OP_SYSTEM) && (funct3 == 3'h0)) begin
            case (instr)
                INSTR_ECALL:  is_ecall  = 1'h1;
                INSTR_EBREAK: is_ebreak = 1'h1;
                INSTR_MRET:   is_mret   = 1'h1;
            endcase
        end
    end

    always @(*) begin
        instr_legal = 1'h0;
        case (opcode)
            OP_R: begin
                case(funct3)
                    3'b000, 3'b101: 
                        instr_legal = (funct7 == 7'h0 || funct7 == 7'h20);
                    3'b001, 3'b010, 3'b011, 3'b100, 3'b110, 3'b111: 
                        instr_legal = (funct7 == 7'h0);
                    default: instr_legal = 1'h0;
                endcase
            end
            OP_IMM: begin
                case(funct3)
                    3'b001:
                        instr_legal = (funct7 == 7'h00);
                    3'b101: 
                        instr_legal = (funct7 == 7'h0 || funct7 == 7'h20);
                    3'b000, 3'b010,  3'b011, 3'b100, 3'b110, 3'b111:
                        instr_legal = 1'h1;
                    default: instr_legal = 1'h0;
                endcase
            end
            OP_LOAD: begin
                instr_legal = 
                    (funct3 == 3'b000) ||
                    (funct3 == 3'b001) ||
                    (funct3 == 3'b010) ||
                    (funct3 == 3'b100) ||
                    (funct3 == 3'b101);
            end
            OP_S: begin
                instr_legal = 
                    (funct3 == 3'b000) ||
                    (funct3 == 3'b001) ||
                    (funct3 == 3'b010);
            end
            OP_B: begin
                instr_legal = 
                    (funct3 != 3'b010) &&
                    (funct3 != 3'b011);
            end
            OP_JALR: instr_legal = (funct3 == 3'b000);
            OP_LUI, OP_AUIPC, OP_J: instr_legal = 1'h1;
            OP_MISC_MEM: instr_legal = (funct3 == 3'b000);
            OP_SYSTEM: begin
                if (funct3 == 3'b000) begin
                    instr_legal =
                        (instr == INSTR_ECALL)  ||
                        (instr == INSTR_EBREAK) ||
                        (instr == INSTR_MRET);
                end
                else if (funct3 != 3'b100) begin
                    instr_legal = 1'h1;
                end
            end
            default: instr_legal = 1'h0;
        endcase
    end

endmodule