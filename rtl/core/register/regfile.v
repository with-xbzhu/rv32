module regfile(
    input wire          clk,
    input wire          reg_we,
    input wire [4:0]    raddr1,
    input wire [4:0]    raddr2,
    input wire [4:0]    waddr,
    output wire [31:0]  rdata1,
    output wire [31:0]  rdata2,
    input wire [31:0]   wdata
);

    reg [31:0] reg_files [31:0];

    assign rdata1 = (raddr1 == 5'h0) ? 32'h0 : reg_files[raddr1];
    assign rdata2 = (raddr2 == 5'h0) ? 32'h0 : reg_files[raddr2];
    
    always@(posedge clk) begin
        if (reg_we & waddr != 5'h0)
            reg_files[waddr] <= wdata;
    end

endmodule