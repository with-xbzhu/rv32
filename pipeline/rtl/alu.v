module alu (
    input wire [3:0] alu_ctrl,
    input wire [31:0] op1,
    input wire [31:0] op2,
    output reg [31:0] result
);
    `include "../include/alu.vh"

    always@(*) begin 
        case(alu_ctrl)
            ALU_UNUSED : result = 32'h0;
            ALU_ADD    : result = op1 + op2;
            ALU_SUB    : result = op1 - op2;
            ALU_SLL    : result = op1 << op2[4:0];
            ALU_SLT    : result = ($signed(op1) < $signed(op2)) ? 32'h1 : 32'h0;
            ALU_SLTU   : result = op1 < op2 ? 32'h1 : 32'h0;
            ALU_XOR    : result = op1 ^ op2;
            ALU_SRL    : result = op1 >> op2[4:0];
            ALU_SRA    : result = $signed(op1) >>> op2[4:0];
            ALU_OR     : result = op1 | op2;
            ALU_AND    : result = op1 & op2;
            default    : result = 32'h0;
        endcase
    end

endmodule