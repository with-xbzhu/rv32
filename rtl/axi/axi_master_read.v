module axi_master_read(
    input wire          clk,
    input wire          rstn,
    // BIU interface
    input wire          rd_valid,
    input wire [31:0]   rd_addr,
    output reg [31:0]   rd_data,
    output reg [1:0]    rd_resp,
    output wire         rd_ready,
    output reg          rd_done,
    // AXI AR channel
    output reg [31:0]   araddr,
    output wire         arvalid,
    input wire          arready,
    // AXI R channel
    input wire [31:0]   rdata,
    input wire [1:0]    rresp,
    input wire          rvalid,
    output wire         rready
);

    localparam [1:0]
        S_IDLE      = 2'h0,
        S_SEND_ADDR = 2'h1,
        S_WAIT_R    = 2'h2;
    
    reg [1:0] ns, cs;
    wire rd_fire, ar_fire, r_fire;
    
    assign rd_fire  = rd_valid && rd_ready;
    assign ar_fire  = ar_valid && ar_ready;
    assign r_fire   = r_valid && r_ready;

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
        
        case(cs)
            S_IDLE: begin
                if (rd_fire) begin
                    ns = S_SEND_ADDR;
                end
           end

            S_SEND_ADDR: begin
                if (ar_fire) begin
                    ns = S_WAIT_R;
                end
           end

            S_WAIT_R: begin
                if (r_fire) begin
                    ns = S_IDLE;
                end
           end

           default: ns = S_IDLE;
        endcase
    end

    assign rd_ready = (cs == S_IDLE);
    assign arvalid  = (cs == S_SEND_ADDR);
    assign rready   = (cs == S_WAIT_R);

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            rd_data <= 32'h0;
            rd_resp <= 2'h0;
            rd_done <= 1'h0;
            araddr  <= 32'h0;
        end
        else begin
            rd_done <= r_fire;
            if (rd_fire) begin
                araddr <= rd_addr;
            end
            else if (r_fire) begin
                rd_data <= rdata;
                rd_resp <= rresp;
            end
        end
    end


endmodule