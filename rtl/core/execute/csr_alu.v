module csr_alu (
    input  wire [31:0] reg_rdata1,
    input  wire [31:0] imm,
    input  wire [2:0]  funct3,
    input  wire [31:0] csr_rdata,
    output reg  [31:0] csr_wdata_raw
);

    `include "csr.vh"

    always @(*) begin
        csr_wdata_raw = csr_rdata;
        case (funct3)
            CSR_OP_CSRRW    : csr_wdata_raw = reg_rdata1;
            CSR_OP_CSRRS    : csr_wdata_raw = csr_rdata | reg_rdata1;
            CSR_OP_CSRRC    : csr_wdata_raw = csr_rdata & (~reg_rdata1);
            CSR_OP_CSRRWI   : csr_wdata_raw = imm;
            CSR_OP_CSRRSI   : csr_wdata_raw = csr_rdata | imm;
            CSR_OP_CSRRCI   : csr_wdata_raw = csr_rdata & (~imm);
            default: ;
        endcase
    end

endmodule