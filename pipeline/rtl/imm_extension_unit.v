module imm_extension_unit (
    input wire [31:0] instr,
    output reg [31:0] imm_extend
);

    `include "../include/decode.vh"

    wire [6:0] opcode = instr[6:0];

    always@(*) begin
        imm_extend = 32'h0;
        case(opcode)
            OP_R                        : imm_extend = 32'h0 ; 
            OP_IMM, OP_LOAD, OP_JALR    : imm_extend = {{20{instr[31]}}, instr[31:20]}; 
            OP_S                        : imm_extend = {{20{instr[31]}}, instr[31:25], instr[11:7]}; 
            OP_B                        : imm_extend = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'h0}; 
            OP_LUI, OP_AUIPC            : imm_extend = {instr[31:12], 12'b0}; 
            OP_J                        : imm_extend = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0}; 
            OP_SYSTEM                   : imm_extend = {27'h0, instr[19:15]};
            default: ;
        endcase
    end

endmodule