module axi_slave_write(
    input wire          clk,
    input wire          rstn,
    // slave interface
    output reg [31:0]   wr_data,
    output reg [31:0]   wr_addr,
    output reg [3:0]    wr_strb,
    output reg          wr_valid,
    input wire          wr_ready,
    input wire [1:0]    wr_resp,
    input wire          wr_done,
    // AXI AW channel
    input wire          awvalid,
    input wire [31:0]   awaddr,
    output wire         awready,
    // AXI W channel
    input wire          wvalid,
    input wire [31:0]   wdata,
    input wire [3:0]    wstrb,
    output wire         wready,
    // AXI B channel
    output wire         bvalid,
    input wire          bready,
    output wire [1:0]   bresp
);

    localparam [1:0]
        S_IDLE      = 2'h0,
        S_WRITE     = 2'h1,
        S_WAIT_B    = 2'h2;

    reg [1:0] ns, cs;
    wire wr_fire, aw_fire, w_fire, b_fire;
    wire aw_done, w_done;
    wire aw_flag, w_flag;
    reg [31:0] wr_addr_reg;
    reg [31:0] wr_data_reg;
    reg [3:0] wr_strb_reg;


    assign wr_fire = wr_valid && wr_ready;
    assign aw_fire = aw_valid && aw_ready;
    assign w_fire  = w_valid && w_ready;
    assign b_fire  = b_valid && b_ready;
    assign aw_done = aw_fire || aw_flag;
    assign w_done  = w_fire || w_flag;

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

    assign awready = !aw_flag;
    assign wready  = !w_flag;

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            aw_flag     <= 1'h0;
            w_flag      <= 1'h0;
            wr_addr_reg <= 32'h0;
            wr_data_reg <= 32'h0;
            wr_strb_reg <= 32'h0;
            wr_data  <= 32'h0;
            wr_addr  <= 4'h0;
            wr_strb  <= 4'h0;
            wr_valid <= 1'h0;
            bvalid   <= 1'h0;
            bresp    <= 1'h0;
        end
        else begin
            if (aw_fire) begin
                wr_addr_reg <= awaddr;
                aw_flag     <= 1'h1;
            end
            if (w_fire) begin
                wr_strb_reg <= wstrb;
                wr_data_reg <= wdata;
                w_flag      <= 1'h1;
            end
            if (aw_flag && w_flag) begin
                wr_addr    <= wr_addr_reg;
                wr_data    <= wr_data_reg;
                aw_flag    <= 1'h0;
                w_flag     <= 1'h0;
                wr_valid   <= (aw_flag && w_flag);
                bvalid     <= 1'h1;
                bresp      <= wr_resp;
            end
        end
    end



endmodule