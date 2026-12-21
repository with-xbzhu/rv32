module if_stage (
    input wire          clk,
    input wire          rstn,
    // ibus
    input wire [31:0]   ibus_rdata,
    input wire          ibus_error,
    output wire         ibus_req,
    output wire [31:0]  ibus_addr,
    // controller
    input wire          pc_en,
    input wire          pc_redirect_valid,
    input wire [31:0]   pc_redirect_addr,
    input wire          if_id_stall,
    input wire          if_id_flush,
    // 流水线寄存器
    output reg [31:0]   if_id_instr,
    output reg [31:0]   if_id_pc,
    output reg          if_id_valid,
    output reg          if_id_exception_valid,
    output reg [31:0]   if_id_exception_cause,
    output reg [31:0]   if_id_exception_tval
);

    reg [31:0] pc_current, pc_next;
    wire instr_addr_misaligned;

    reg        if_exception_valid;
    reg [31:0] if_exception_cause;
    reg [31:0] if_exception_tval;

    always@(posedge clk or negedge rstn) begin
        if (!rstn) begin
            pc_current <= RESET_ADDR;
        end
        // 发生load use hazard，不更新pc，防止下一条命令被跳过
        else if (pc_en) begin
            pc_current <= pc_next;
        end
    end

    always @(*) begin
        if (pc_redirect_valid) begin
            pc_next = pc_redirect_addr;
        end
        else begin
            pc_next = pc_current + 32'h4;
        end
    end

    assign ibus_req  = rstn && !if_id_stall && !if_id_flush;
    assign ibus_addr = pc_current;
    assign instr_addr_misaligned = (pc_current[1:0] != 2'h0);

    // 异常检测
    always @(*) begin
        if_exception_valid = 1'h0;
        if_exception_cause = 32'h0;
        if_exception_tval  = 32'h0;

        if (ibus_req && instr_addr_misaligned) begin
            if_exception_valid = 1'b1;
            if_exception_cause = EXC_INSTR_ADDR_UNALIGNED;
            if_exception_tval  = pc_current;
        end

        else if (ibus_req && ibus_error) begin
            if_exception_valid = 1'b1;
            if_exception_cause = EXC_INSTR_ACCESS_FAULT;
            if_exception_tval  = pc_current;
        end
    end

    // 流水线寄存器
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            if_id_instr           <= 32'h0000_0013;
            if_id_pc              <= 32'h0;
            if_id_valid           <= 1'h0;
            if_id_exception_valid <= 1'h0;
            if_id_exception_cause <= 32'h0;
            if_id_exception_tval  <= 32'h0;
        end
        else if (if_id_flush) begin
            if_id_instr           <= 32'h0000_0013;
            if_id_pc              <= pc_current;
            if_id_valid           <= 1'h0;
            if_id_exception_valid <= 1'h0;
            if_id_exception_cause <= 32'h0;
            if_id_exception_tval  <= 32'h0;
        end
        // 发生load use hazard，不更新if/id寄存器，即重新运行上一条指令
        else if (if_id_stall) begin
            if_id_instr           <= if_id_instr;
            if_id_pc              <= if_id_pc;
            if_id_valid           <= if_id_valid;
            if_id_exception_valid <= if_id_exception_valid;
            if_id_exception_cause <= if_id_exception_cause;
            if_id_exception_tval  <= if_id_exception_tval;
        end
        else begin
            if_id_instr           <= if_exception_valid ? 32'h0000_0013 : ibus_rdata;
            if_id_pc              <= pc_current;
            if_id_valid           <= 1'h1;
            if_id_exception_valid <= if_exception_valid;
            if_id_exception_cause <= if_exception_cause;
            if_id_exception_tval  <= if_exception_tval;
        end
    end

endmodule