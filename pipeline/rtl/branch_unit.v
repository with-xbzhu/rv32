module branch_unit (
    input wire [6:0]    opcode,
    input wire [2:0]    funct3,
    input wire [31:0]   pc,
    input wire [31:0]   imm,
    input wire [31:0]   op1,
    input wire [31:0]   op2,
    output reg          branch_taken,
    output wire [31:0]  target_addr 
);

    `include "../include/decode.vh"

    wire equal          = (op1 == op2);
    wire less_signed    = ($signed(op1) < $signed(op2));
    wire less_unsigned  = (op1 < op2);

    always @(*) begin
        branch_taken = 1'h0;
        case(opcode)
            OP_B:
                case(funct3)
                    3'b000: branch_taken = equal;               // beq
                    3'b001: branch_taken = !equal;              // bne
                    3'b100: branch_taken = less_signed;         // blt
                    3'b101: branch_taken = !less_signed;        // bge
                    3'b110: branch_taken = less_unsigned;       // bltu
                    3'b111: branch_taken = !less_unsigned;      // bgeu
                    default: ;
                endcase
            
            OP_J, OP_JALR: branch_taken = 1'h1;
            
            default: ;
        endcase      
    end

    assign target_addr = 
        (opcode == OP_B || opcode == OP_J) ? pc + imm :
        (opcode == OP_JALR)                ? (op1 + imm) & 32'hFFFF_FFFE :
        32'h0;

endmodule