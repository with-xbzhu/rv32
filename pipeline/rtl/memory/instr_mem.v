module instr_mem #(
    parameter SIZE_BYTES = 64 * 1024
)(
    input wire [31:0] addr,
    output wire [31:0] rdata,
    output wire addr_oob
);

    localparam DEPTH = SIZE_BYTES / 4;

    reg [31:0] memory [0:DEPTH-1];

    wire [29:0] mem_addr;

    assign mem_addr = addr[31:2];
    assign addr_oob = (addr >= SIZE_BYTES);
    assign rdata    = addr_oob ? 32'h0 : memory[mem_addr];

endmodule