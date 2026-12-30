module axi_slave(
    input wire          clk,
    input wire          rstn,
    // SLAVE request interface
    output wire         req_valid,
    input wire          req_ready,
    output wire [31:0]  req_addr,
    output wire [31:0]  req_wdata,
    output wire [3:0]   req_wstrb,
    output wire         req_write,
    // SLAVE response interface
    input wire          rsq_valid,
    output wire         rsq_ready,
    input wire [31:0]   rsq_rdata,
    input wire [1:0]    rsq_resp,
    // AXI AR channel
    input wire          arvalid,
    output wire         arready,
    input wire [31:0]   araddr,
    // AXI R channel
    output wire         rvalid,
    input wire          rready,
    output wire [31:0]  rdata,
    output wire [1:0]   rresp,
    // AXI AW channel
    input wire          awvalid,
    output wire         awready,
    input wire [31:0]   waddr,
    // AXI W channel
    input wire          wvalid,
    output wire         wready,
    input wire [31:0]   wdata,
    input wire [3:0]    wstrb,
    // AXI B channel
    output wire         bvalid,
    input wire          bready,
    output wire [1:0]   bresp
);

    wire aw_fire, w_fire, ar_fire, req_fire;
    wire rsp_fire, r_fire;

    assign aw_fire  = awvalid && awready;
    assign w_fire   = wvalid && wready;
    assign ar_fire  = arvalid && arready;
    assign req_fire = req_valid && req_ready;
    assign rsp_fire = rsp_valid && rsp_ready;
    assign r_fire   = rvalid && rready;

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            arready <= 1'h1;
        end
        else if (ar_fire) begin
            arready <= 1'h0;
        end
        else if (req_fire) begin
            arready <= 1'h1;
        end
    end


endmodule