module data_memory #(
    parameter ADDR_WIDTH = 14
)(
    input wire clk,
    input wire mem_we,
    input wire [3:0] wmask,
    input wire [31:0] addr,
    input wire [31:0] wdata,
    output wire [31:0] rdata,
    output wire addr_oob
);

    localparam DEPTH = 2**ADDR_WIDTH;

    reg [31:0] memory [0:DEPTH-1];
    wire [ADDR_WIDTH-1:0] mem_addr = addr[ADDR_WIDTH+1:2];
    
    assign addr_oob = ((addr >> (ADDR_WIDTH+2)) != 'h0);
    assign rdata = addr_oob ? 32'h0 : memory[mem_addr];

    integer i;
    always @(posedge clk) begin
        if (!addr_oob && mem_we) begin
            for (i=0; i<4; i=i+1) begin
                if (wmask[i])
                    memory[mem_addr][i*8+:8] <= wdata[i*8+:8];
            end  
        end
    end

endmodule