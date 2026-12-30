module axi_master(
    input wire          clk,
    input wire          rstn,
    // Master request interface
    input wire          req_valid,
    output wire         req_ready,
    input wire [31:0]   req_addr,
    input wire          req_write,
    input wire [31:0]   req_wdata,
    input wire [3:0]    req_wstrb,
    // Master response interface
    output wire         rsp_valid,
    input wire          rsp_ready,
    output wire [31:0]  rsp_rdata,
    output wire [1:0]   rsp_resp,
    // AXI AR channel
    output wire         arvalid,
    input wire          arready,
    output wire [31:0]  araddr,
    // AXI R channel
    input wire          rvalid,
    output wire         rready,
    input wire [31:0]   rdata,
    input wire [1:0]    rresp,
    // AXI AW channel
    output wire         awvalid,
    input wire          awready,
    output wire [31:0]  awaddr,
    // AXI W channel
    output wire         wvalid,
    input wire          wready,
    output wire [31:0]  wdata,
    output wire [3:0]   wstrb,
    // AXI B channel
    input wire          bvalid,
    output wire         bready,
    input wire [1:0]    bresp
);

    reg [31:0]  addr_reg;
    reg         write_reg;
    reg [31:0]  wdata_reg;
    reg [3:0]   wstrb_reg;
    reg [31:0]  rdata_reg;
    reg [1:0]   resp_reg;

    wire req_fire;
    wire aw_fire;
    wire w_fire;
    wire ar_fire;
    wire r_fire;
    wire b_fire;
    wire rsp_fire;

    reg request_busy;

    assign req_ready = !request_busy;
    assign bready    = request_busy && write_reg && !rsp_valid;
    assign rready    = request_busy && !write_reg && !rsp_valid;

    assign req_fire = req_valid && req_ready;
    assign aw_fire  = awvalid && awready;
    assign w_fire   = wvalid && wready;
    assign ar_fire  = arvalid && arready;
    assign b_fire  = bvalid && bready;
    assign r_fire  = rvalid && rready;
    assign rsp_fire = rsp_valid && rsp_ready;

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            addr_reg  <= 32'h0;
            write_reg <= 1'h0;
            wdata_reg <= 32'h0;
            wstrb_reg <= 4'h0;
        end
        else if (req_fire) begin
            addr_reg  <= req_addr;
            write_reg <= req_write;
            wdata_reg <= req_wdata;
            wstrb_reg <= req_wstrb;
        end
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            rdata_reg <= 32'h0;
            resp_reg  <= 2'h0;
        end
        else if (r_fire) begin
            rdata_reg <= rdata;
            resp_reg  <= rresp;
        end
        else if (b_fire) begin
            resp_reg  <= bresp;
        end
    end 

    assign awaddr = addr_reg;
    assign araddr = addr_reg;
    assign wdata  = wdata_reg;
    assign wstrb  = wstrb_reg;
    assign rsp_rdata = rdata_reg;
    assign rsp_resp  = resp_reg;

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            awvalid <= 1'h0;
        end
        else if (req_fire && req_write) begin
            awvalid <= 1'h1;
        end
        else if (aw_fire) begin
            awvalid <= 1'h0;
        end
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            wvalid <= 1'h0;
        end
        else if (req_fire && req_write) begin
            wvalid <= 1'h1;
        end
        else if (w_fire) begin
            wvalid <= 1'h0;
        end
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            arvalid <= 1'h0;
        end
        else if (req_fire && !req_write) begin
            arvalid <= 1'h1;
        end
        else if (ar_fire) begin
            arvalid <= 1'h0;
        end
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            request_busy <= 1'h0;
        end
        else if (req_fire) begin
            request_busy <= 1'h1;
        end
        else if (rsp_fire) begin
            request_busy <= 1'h0;
        end
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            rsp_valid <= 1'h0;
        end
        else if (r_fire || b_fire) begin
            rsp_valid <= 1'h1;
        end
        else if (rsp_fire) begin
            rsp_valid <= 1'h0;
        end
    end

endmodule