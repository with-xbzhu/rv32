module decode (
    input wire [31:0] instr,
    output reg [3:0] alu_ctrl,
    output reg alu_src1,
    output reg alu_src2,
    output reg reg_write,
    output reg mem_write,
    output reg [2:0] reg_src,
    output reg instr_legal,
    output reg rs1_used,
    output reg rs2_used,
    output reg csr_src,
    output reg csr_write,
    output reg csr_read
);

    `include "../include/alu.vh"
    `include "../include/decode.vh"

    wire [6:0] opcode   = instr[6:0];
    wire [2:0] funct3   = instr[14:12];
    wire [6:0] funct7   = instr[31:25];
    wire [4:0] rd       = instr[11:7];
    wire [4:0] rs1      = instr[19:15];
    wire [4:0] imm_csr  = instr[19:15];

    always@(*) begin
        reg_write = 1'h0; 
        mem_write = 1'h0;
        rs1_used  = 1'h0;
        rs2_used  = 1'h0;
        alu_ctrl  = ALU_UNUSED;
        alu_src1  = ALU_SRC1_RS1;   // 0:rs1, 1:pc
        alu_src2  = ALU_SRC2_RS2;   // 0:rs2, 1:imm
        reg_src   = REG_SRC_ALU;    // 0:alu_result, 1:memory, 2:pc+4, 3:imm
        csr_write = 1'h0;
        csr_src   = CSR_SRC_RS1;    // 0:rs1, 1:imm

        case(opcode)

            OP_R: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                rs1_used  = 1'h1;
                rs2_used  = 1'h1;
                alu_src1  = ALU_SRC1_RS1;
                alu_src2  = ALU_SRC2_RS2; 
                reg_src   = REG_SRC_ALU; 
                csr_write = 1'h0;
                csr_read  = 1'h0;
                csr_src   = 1'h0;
                case (funct3)
                    3'b000: alu_ctrl = (funct7 == 7'h0) ? ALU_ADD : ((funct7 == 7'h20) ? ALU_SUB : ALU_UNUSED);
                    3'b001: alu_ctrl = ALU_SLL;
                    3'b010: alu_ctrl = ALU_SLT;
                    3'b011: alu_ctrl = ALU_SLTU;
                    3'b100: alu_ctrl = ALU_XOR;
                    3'b101: alu_ctrl = (funct7 == 7'h0) ? ALU_SRL : ((funct7 == 7'h20) ? ALU_SRA : ALU_UNUSED);
                    3'b110: alu_ctrl = ALU_OR;
                    3'b111: alu_ctrl = ALU_AND;
                    default: alu_ctrl = ALU_UNUSED;
                endcase
            end

            OP_IMM: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                rs1_used  = 1'h1;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_RS1;
                alu_src2  = ALU_SRC2_IMM; 
                reg_src   = REG_SRC_ALU; 
                csr_write = 1'h0;
                csr_read  = 1'h0;
                csr_src   = 1'h0;
                case (funct3)
                    3'b000: alu_ctrl = ALU_ADD;
                    3'b001: alu_ctrl = ALU_SLL;
                    3'b010: alu_ctrl = ALU_SLT;
                    3'b011: alu_ctrl = ALU_SLTU;
                    3'b100: alu_ctrl = ALU_XOR;
                    3'b101: alu_ctrl = (funct7 == 7'h0) ? ALU_SRL : ((funct7 == 7'h20) ? ALU_SRA : ALU_UNUSED);
                    3'b110: alu_ctrl = ALU_OR;
                    3'b111: alu_ctrl = ALU_AND;
                    default: alu_ctrl = ALU_UNUSED;
                endcase
            end    

            OP_LOAD: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                rs1_used  = 1'h1;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_RS1;
                alu_src2  = ALU_SRC2_IMM; 
                reg_src   = REG_SRC_MEM; 
                alu_ctrl  = ALU_ADD;
                csr_write = 1'h0;
                csr_read  = 1'h0;
                csr_src   = 1'h0;
            end

            OP_JALR: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                rs1_used  = 1'h1;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_RS1;  // x
                alu_src2  = ALU_SRC2_RS2;  // x 
                reg_src   = REG_SRC_PC4; 
                alu_ctrl  = ALU_UNUSED;
                csr_write = 1'h0;
                csr_read  = 1'h0;
            end

            OP_S: begin
                reg_write = 1'h0;
                mem_write = 1'h1;
                rs1_used  = 1'h1;
                rs2_used  = 1'h1;
                alu_src1  = ALU_SRC1_RS1;
                alu_src2  = ALU_SRC2_IMM; 
                reg_src   = REG_SRC_ALU;  // x
                alu_ctrl  = ALU_ADD;
                csr_write = 1'h0;
                csr_read  = 1'h0;
                csr_src   = 1'h0;
            end

            OP_B: begin
                reg_write = 1'h0;
                mem_write = 1'h0;
                rs1_used  = 1'h1;
                rs2_used  = 1'h1;
                alu_src1  = ALU_SRC1_RS1;  // x
                alu_src2  = ALU_SRC2_RS2;  // x 
                reg_src   = REG_SRC_ALU; // x
                alu_ctrl  = ALU_UNUSED;
                csr_write = 1'h0;
                csr_read  = 1'h0;
                csr_src   = 1'h0;
            end

            OP_LUI: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                rs1_used  = 1'h0;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_RS1; // x
                alu_src2  = ALU_SRC2_RS2; // x
                reg_src   = REG_SRC_IMM; 
                alu_ctrl  = ALU_UNUSED; // x
                csr_write = 1'h0;
                csr_read  = 1'h0;
                csr_src   = 1'h0;
            end

            OP_AUIPC: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                rs1_used  = 1'h0;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_PC;
                alu_src2  = ALU_SRC2_IMM;
                reg_src   = REG_SRC_ALU; 
                alu_ctrl  = ALU_ADD;
                csr_write = 1'h0;
                csr_read  = 1'h0;
                csr_src   = 1'h0;
            end

            OP_J: begin
                reg_write = 1'h1;
                mem_write = 1'h0;
                rs1_used  = 1'h0;
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_RS1;  // x
                alu_src2  = ALU_SRC2_RS2;  // x
                reg_src   = REG_SRC_PC4; 
                alu_ctrl  = ALU_UNUSED;
                csr_write = 1'h0;
                csr_read  = 1'h0;
                csr_src   = 1'h0;
            end

            OP_SYSTEM:
                reg_write = 1'h1;
                mem_write = 2'h0;
                rs1_used  = (funct3[3] == 1'h0);
                rs2_used  = 1'h0;
                alu_src1  = ALU_SRC1_RS1;  // x
                alu_src2  = ALU_SRC2_RS2;  // x
                reg_src   = REG_SRC_CSR; 
                alu_src   = ALU_UNUSED;
                csr_src   = !rs1_used;
                case(funct3)
                    3'b001: begin
                        csr_write   = 1'h1;
                        csr_read    = (rd != 5'h0);
                    end
                    3'b010: begin
                        csr_write   = (rs1 != 5'h0);
                        csr_read    = 1'h1;
                    end
                    3'b011: begin
                        csr_write  = 1'h1;
                        csr_read   = 1'h1;
                    end
                    3'b101: begin
                        csr_write  = 1'h1;
                        csr_read   = (rd != 5'h0);
                    end
                    3'b110: begin
                        csr_write  = (imm_csr != 5'h0);
                        csr_read   = 1'h1;
                    end
                    3'b111: begin
                        csr_write  = (imm_csr != 5'h0);
                        csr_read   = 1'h1;
                    end
                    default: begin
                        csr_write  = 1'h0;
                        csr_read   = 1'h0;
                    end
                endcase
            default: ;

        endcase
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
            OP_SYSTEM: (funct3 != 3'b000 || funct3 != 3'b100 );
            default: instr_legal = 1'h0;
        endcase
    end

endmodule