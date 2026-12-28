module axi_master_write(
    input wire          clk,
    input wire          rstn,
    // BIU interface
    input wire [31:0]   wr_addr,
    input wire [31:0]   wr_data,
    input wire [3:0]    wr_strb,
    input wire          wr_valid,
    output wire         wr_ready,
    output reg [1:0]    wr_resp,
    output reg          wr_done,
    // AXI AW channel
    output reg          awvalid,
    output reg [31:0]   awaddr,
    input wire          awready,
    // AXI W channel
    output reg          wvalid,
    output reg [31:0]   wdata,
    output reg [3:0]    wstrb,
    input wire          wready,
    // AXI B channel
    input wire          bvalid,
    input wire [1:0]    bresp,
    output wire         bready
);

    localparam [1:0]
        S_IDLE      = 2'h0,
        S_WRITE     = 2'h1,
        S_WAIT_B    = 2'h2;

    reg [1:0] ns, cs;
    wire wr_fire, aw_fire, w_fire, b_fire;
    wire aw_done, w_done;

    assign wr_fire = wrvalid && wrready;
    assign aw_fire = awvalid && awready;
    assign w_fire  = wvalid && wready;
    assign b_fire  = bvalid && bready;
    assign aw_done = aw_fire || !awvalid;
    assign w_done  = w_fire || !wvalid;

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            cs <= S_IDLE;
        end
        else begin
            cs <= ns;
        end
    end

    always @(*) begin
        ns = cs;

        case (cs)
            S_IDLE: begin
                if (wr_fire) begin
                    ns = S_WRITE;
                end
            end

            S_WRITE: begin
                if (aw_done && w_done) begin
                    ns = S_WAIT_B;
                end
            end

            S_WAIT_B: begin
                if (b_fire) begin
                    ns = S_IDLE;
                end
            end

            default: ns = S_IDLE;

        endcase
    end

    assign wr_ready = (cs == S_IDLE);
    assign bready   = (cs == S_WAIT_B);

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            awvalid <= 1'h0;
            wvalid  <= 1'h0;
            awaddr  <= 32'h0;
            wdata   <= 32'h0;
            wstrb   <= 4'h0;
        end
        else if (wr_fire) begin
            awvalid <= 1'h1;
            wvalid  <= 1'h1;
            awaddr  <= wr_addr;
            wdata   <= wr_data;
            wstrb   <= wr_strb;
        end
        else begin
            if (aw_fire) begin
                awvalid <= 1'h0;
            end
            if (w_fire) begin
                wvalid <= 1'h0;
            end 
        end
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            wr_resp <= 2'h0;
            wr_done <= 1'h0;
        end
        else begin
            wr_done <= b_fire;
            if (b_fire) begin
                wr_resp <= bresp;
            end
        end
    end



endmodule