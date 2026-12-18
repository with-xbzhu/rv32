module data_memory #(
    parameter ADDR_WIDTH = 14
)(
    input wire          clk,
    input wire          rstn,
    input wire          req,
    input wire          we,
    input wire [31:0]   addr,
    input wire [31:0]   wdata,
    input wire [3:0]    wmask,
    output wire [31:0]  rdata,
    output wire         error
);

    localparam DEPTH = 2**ADDR_WIDTH;

    reg [31:0] memory [0:DEPTH-1];
    wire [ADDR_WIDTH-1:0] mem_addr;
    wire write_fire;
    wire read_fire;

    assign error     = 1'h0;
    assign mem_addr  = addr[ADDR_WIDTH+1:2];
    assign write_fire = req && we && rstn;
    assign read_fire  = req && !we && rstn;

    // 读数据
    assign rdata     = read_fire ? memory[mem_addr] : 32'h0;

    // 写数据
    integer i;
    always @(posedge clk) begin
        if (write_fire) begin
            for (i=0; i<4; i=i+1) begin
                if (wmask[i])
                    memory[mem_addr][i*8+:8] <= wdata[i*8+:8];
            end
        end
    end

endmodule