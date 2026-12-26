module machine_timer(
    input wire          clk,
    input wire          rstn,
    input wire          req,
    input wire [31:0]   addr,
    input wire          we,
    input wire [3:0]    wmask,
    input wire [31:0]   wdata,
    output reg [31:0]   rdata,
    output wire         error,
    output wire         irq_timer
);

    // timer在触发中断后不清空mtime继续递增，直到软件发出请求修改mtime
    // 不考虑溢出处理,因为64bit在目前主流频率下几乎不可能溢出

    localparam [31:0]
        TIMER_ADDR_MTIMECMP_LOW  = 32'h0000_4000,
        TIMER_ADDR_MTIMECMP_HIGH = 32'h0000_4004,
        TIMER_ADDR_MTIME_LOW     = 32'h0000_BFF8,
        TIMER_ADDR_MTIME_HIGH    = 32'h0000_BFFC;

    reg [63:0] mtimecmp;
    reg [63:0] mtime;
    wire [31:0] addr_word;

    wire sel_mtimecmp_high;
    wire sel_mtimecmp_low;
    wire sel_mtime_high;
    wire sel_mtime_low;
    wire addr_legal;
    wire write_fire;
    wire read_fire;

    // 地址已由LSU处理为字地址+mask
    assign addr_word         = {addr[31:2], 2'b0};
    assign sel_mtimecmp_high = (addr_word == TIMER_ADDR_MTIMECMP_HIGH);
    assign sel_mtimecmp_low  = (addr_word == TIMER_ADDR_MTIMECMP_LOW);
    assign sel_mtime_high    = (addr_word == TIMER_ADDR_MTIME_HIGH);
    assign sel_mtime_low     = (addr_word == TIMER_ADDR_MTIME_LOW);
    assign addr_legal        = sel_mtimecmp_high || sel_mtimecmp_low || sel_mtime_high || sel_mtime_low;
    assign write_fire        = req && we && addr_legal && rstn;
    assign read_fire         = req && !we && addr_legal && rstn;
    assign error             = req && !addr_legal;
    assign irq_timer         = rstn && (mtime >= mtimecmp);

    // 读数据
    always @(*) begin
        rdata = 32'h0;
        if (read_fire) begin
            if (sel_mtimecmp_high) begin
                rdata = mtimecmp[63:32];
            end
            else if (sel_mtimecmp_low) begin
                rdata = mtimecmp[31:0];
            end
            else if (sel_mtime_high) begin
                rdata = mtime[63:32];
            end
            else if (sel_mtime_low) begin
                rdata = mtime[31:0];
            end
        end
    end

    // 写数据
    integer i;
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            mtime <= 64'h0;
        end
        else if (write_fire) begin
            if (sel_mtime_high) begin
                for (i=0; i<4; i=i+1) begin
                    if (wmask[i]) begin
                        mtime[(i*8+32) +: 8] <= wdata[i*8+:8];
                    end
                end
            end
            else if (sel_mtime_low) begin
                for (i=0; i<4; i=i+1) begin
                    if (wmask[i]) begin
                        mtime[i*8 +: 8] <= wdata[i*8+:8];
                    end
                end
            end
            else begin
                mtime <= mtime + 64'h1;
            end
        end
        else begin
            mtime <= mtime + 64'h1;
        end
    end

    integer j;
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            mtimecmp <= 64'hFFFF_FFFF_FFFF_FFFF;
        end
        else if (write_fire) begin
            if (sel_mtimecmp_high) begin
                for (j=0; j<4; j=j+1) begin
                    if (wmask[j]) begin
                        mtimecmp[(j*8+32) +: 8] <= wdata[j*8+:8];
                    end
                end
            end
            else if (sel_mtimecmp_low) begin
                for (j=0; j<4; j=j+1) begin
                    if (wmask[j]) begin
                        mtimecmp[(j*8) +: 8] <= wdata[j*8+:8];
                    end
                end
            end
        end
    end

endmodule