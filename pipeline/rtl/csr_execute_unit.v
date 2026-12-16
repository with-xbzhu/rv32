module csr_execute_unit(
    input wire [31:0] reg_rdata1,
    input wire [31:0] imm,
    input wire [2:0] funct3,
    input wire [31:0] csr_rdata,
    output reg [31:0] csr_wdata
);

    `include "../include/csr.vh"

    always @(*) begin
        csr_wdata = csr_rdata;
        case (funct3)
            CSR_OP_CSRRW: csr_wdata = reg_rdata1;
            CSR_OP_CSRRS: csr_wdata = csr_rdata | reg_rdata1;
            CSR_OP_CSRRC: csr_wdata = csr_rdata & (~reg_rdata1);
            CSR_OP_CSRRWI: csr_wdata = imm;
            CSR_OP_CSRRSI: csr_wdata = csr_rdata | imm;
            CSR_OP_CSRRCI: csr_wdata = csr_rdata & (~imm);
            default: ;
        endcase
    end

endmodule