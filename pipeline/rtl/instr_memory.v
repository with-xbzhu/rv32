module instr_memory #(
    parameter ADDR_WIDTH = 14
)(
    input wire [31:0] addr,
    output wire [31:0] rdata,
    output wire addr_oob
);

    localparam DEPTH = 2**ADDR_WIDTH;

    reg [31:0] memory [0:DEPTH-1];

    wire [ADDR_WIDTH-1:0] mem_addr =
        addr[ADDR_WIDTH+1:2];

    assign addr_oob =
        ((addr >> (ADDR_WIDTH+2)) != 'h0);

    assign rdata =
        addr_oob ? 32'h0 : memory[mem_addr];

endmodule