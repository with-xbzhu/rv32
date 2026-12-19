module data_mem #(
    parameter SIZE_BYTES = 64 * 1024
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

    localparam DEPTH = SIZE_BYTES / 4;

    reg [31:0]    memory [0:DEPTH-1];
    
    wire          addr_legal;
    wire [29:0]   mem_addr;
    wire          write_fire;
    wire          read_fire;

    assign addr_legal = (addr < SIZE_BYTES);
    assign mem_addr   = addr[31:2];
    assign write_fire = req && we && rstn && addr_legal;
    assign read_fire  = req && !we && rstn && addr_legal;
    assign error      = req && !addr_legal && rstn;
    
    // 读数据
    assign rdata = read_fire ? memory[mem_addr] : 32'h0;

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