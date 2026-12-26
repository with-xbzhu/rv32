module uart #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 115200
)(
    input wire          clk,
    input wire          rstn,
    input wire          req,
    input wire [31:0]   addr,
    input wire          we,
    input wire [3:0]    wmask,
    input wire [31:0]   wdata,
    output wire [31:0]  rdata,
    output wire         error,
    output wire         uart_tx
);
    // uart是8位的，因此写入tx只有低8位有效，高位不用管

    localparam [31:0]
        UART_ADDR_TXDATA    = 32'h0000_0000,
        UART_ADDR_STATUS    = 32'h0000_0004;

    localparam BAUD_DIV = CLK_FREQ / BAUD_RATE;

    // status = {31'h0, tx_busy}
    reg         tx_busy;
    reg [9:0]   tx_sequence;
    reg [31:0]  baud_cnt;
    reg [3:0]   bit_cnt;

    wire [31:0] addr_word;
    wire        addr_legal;
    wire        sel_status;
    wire        sel_tx;
    wire        write_fire;
    wire        read_fire;
    wire        tx_start;

    assign addr_word    = {addr[31:2], 2'h0};
    assign sel_status   = (addr_word == UART_ADDR_STATUS);
    assign sel_tx       = (addr_word == UART_ADDR_TXDATA);
    assign addr_legal   = sel_tx || sel_status;
    assign write_fire   = rstn && we && addr_legal && req;
    assign read_fire    = rstn && !we && addr_legal && req;
    assign error        = req && !addr_legal;
    assign tx_start     = sel_tx && wmask[0] && write_fire && !tx_busy;

    // 串行输出
    assign uart_tx = tx_busy ? tx_sequence[0] : 1'h1;
    
    // 读操作
    assign rdata = (read_fire && sel_status) ? {31'h0, tx_busy} : 32'h0; 

    // UART发送逻辑
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            baud_cnt    <= 32'h0;
            tx_sequence <= 10'h3FF;
            bit_cnt     <= 4'h0;
            tx_busy     <= 1'b0;
        end
        // 请求发送，装载数据
        else if (tx_start) begin
            tx_sequence <= {1'b1, wdata[7:0], 1'b0};
            baud_cnt    <= 32'h0;
            bit_cnt     <= 4'h0;
            tx_busy     <= 1'h1;
        end
        // UART正在发送
        else if (tx_busy) begin
            // 当前bit发送完成
            if (baud_cnt == BAUD_DIV - 1) begin
                baud_cnt <= 32'h0;
                bit_cnt  <= bit_cnt + 4'h1;
                // 最后一位已经发送完成
                if (bit_cnt == 4'h9) begin
                    tx_busy <= 1'b0;
                end
                // 还有数据需要发送
                else begin
                    tx_sequence <= {1'b1, tx_sequence[9:1]};
                end
            end
            // 当前bit尚未发送完成
            else begin
                baud_cnt <= baud_cnt + 32'h1;
            end
        end
    end

endmodule