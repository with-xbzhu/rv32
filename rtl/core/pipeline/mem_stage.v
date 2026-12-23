module mem_stage (
    input wire          clk,
    input wire          rstn,
    // 上一级流水线寄存器
    input wire          ex_mem_reg_write,
    input wire          ex_mem_mem_write,
    input wire [2:0]    ex_mem_reg_src,
    input wire [4:0]    ex_mem_rd1_addr,
    input wire [31:0]   ex_mem_alu_result,
    input wire [2:0]    ex_mem_funct3,
    input wire [31:0]   ex_mem_reg_rdata1,
    input wire [31:0]   ex_mem_reg_rdata2,
    input wire [31:0]   ex_mem_imm_extend,
    input wire [31:0]   ex_mem_pc,
    input wire          ex_mem_valid,
    input wire          ex_mem_exception_valid,
    input wire [31:0]   ex_mem_exception_cause,
    input wire [31:0]   ex_mem_exception_tval,
    input wire [11:0]   ex_mem_csr_addr,
    input wire [31:0]   ex_mem_csr_rdata,
    input wire [31:0]   ex_mem_csr_wdata,
    input wire          ex_mem_csr_write,
    input wire          ex_mem_is_mret,
    // dbus
    output wire         dbus_we,
    output wire         dbus_addr,
    output wire [31:0]  dbus_wdata,
    output wire [3:0]   dbus_wmask,
    input wire [31:0]   dbus_rdata,
    output wire         dbus_req,
    input wire          dbus_error,
    // hazard
    input wire          mem_wb_flush,
    // 下一级流水线
    output reg [31:0]      mem_wb_lsu_load_data,
    output reg             mem_wb_reg_write,
    output reg [2:0]       mem_wb_reg_src,
    output reg [4:0]       mem_wb_rd1_addr,
    output reg [31:0]      mem_wb_reg_rdata1,
    output reg [31:0]      mem_wb_alu_result,
    output reg [31:0]      mem_wb_imm_extend,
    output reg [31:0]      mem_wb_pc,
    output reg             mem_wb_valid,
    output reg             mem_wb_exception_valid,
    output reg [31:0]      mem_wb_exception_cause,
    output reg [31:0]      mem_wb_exception_tval,
    output reg [11:0]      mem_wb_csr_addr,
    output reg [31:0]      mem_wb_csr_rdata,
    output reg [31:0]      mem_wb_csr_wdata,
    output reg             mem_wb_csr_write,
    output reg             mem_wb_is_mret
);

    wire [1:0] lsu_addr_offset;
    wire [31:0] lsu_store_data;
    wire [31:0] lsu_load_data;
    wire data_load_misaligned;
    wire data_store_misaligned;
    wire mem_is_load;
    wire mem_is_store;
    reg             mem_exception_valid;
    reg [31:0]      mem_exception_cause;
    reg [31:0]      mem_exception_tval;

    assign lsu_addr_offset = ex_mem_alu_result[1:0];
    assign lsu_store_data   = ex_mem_reg_rdata2;
    assign dbus_we = rstn && ex_mem_valid && !mem_exception_valid && ex_mem_mem_write;
    assign dbus_addr = ex_mem_alu_result;
    assign mem_is_load      = (ex_mem_reg_src == REG_SRC_MEM);
    assign mem_is_store     = ex_mem_mem_write;
    assign dbus_req         = rstn && ex_mem_valid && !ex_mem_exception_valid && !ex_mem_flush && ((mem_is_load && !data_load_misaligned) || (mem_is_store && !data_store_misaligned));

    load_store_unit u_lsu(
        .funct3(ex_mem_funct3),
        .addr_offset(lsu_addr_offset),
        .store_data(lsu_store_data),
        .mem_wdata(dbus_wdata),
        .wmask(dbus_wmask),
        .mem_rdata(dbus_rdata),
        .load_data(lsu_load_data),
        .load_misaligned(data_load_misaligned),
        .store_misaligned(data_store_misaligned)
    );

    // 异常检测
    always @(*) begin
        mem_exception_valid = 1'h0;
        mem_exception_cause = 32'h0;
        mem_exception_tval  = 32'h0;
        if (ex_mem_valid) begin
            if (ex_mem_exception_valid) begin
                mem_exception_valid = ex_mem_exception_valid;
                mem_exception_cause = ex_mem_exception_cause;
                mem_exception_tval  = ex_mem_exception_tval;
            end
            else if (mem_is_load) begin
                // 假设地址未对齐优先级高于读写地址错误
                if (!data_load_aligned) begin
                    mem_exception_valid = 1'h1;
                    mem_exception_cause = EXC_LOAD_ADDR_UNALIGNED;
                    mem_exception_tval  = dbus_addr;
                end
                else if (dbus_req && dbus_error) begin
                    mem_exception_valid = 1'h1;
                    mem_exception_cause = EXC_LOAD_ACCESS_FAULT;
                    mem_exception_tval  = dbus_addr;
                end
            end
            else if (mem_is_store) begin
                if (!data_store_aligned) begin
                    mem_exception_valid = 1'h1;
                    mem_exception_cause = EXC_STORE_ADDR_UNALIGNED;
                    mem_exception_tval  = dbus_addr;
                end
                else if (dbus_req && dbus_error) begin
                    mem_exception_valid = 1'h1;
                    mem_exception_cause = EXC_STORE_ACCESS_FAULT;
                    mem_exception_tval  = dbus_addr;
                end
            end
        end
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            mem_wb_lsu_load_data    <= 32'h0;
            mem_wb_reg_write        <= 1'h0;
            mem_wb_reg_src          <= 3'h0;
            mem_wb_rd1              <= 5'h0;
            mem_wb_alu_result       <= 32'h0;
            mem_wb_reg_rdata1       <= 32'h0;
            mem_wb_imm_extend       <= 32'h0;
            mem_wb_pc               <= 32'h0;
            mem_wb_valid            <= 1'h0;
            mem_wb_exception_valid  <= 1'h0;
            mem_wb_exception_cause  <= 32'h0;
            mem_wb_exception_tval   <= 32'h0;
            mem_wb_csr_addr         <= 12'h0;
            mem_wb_csr_rdata        <= 32'h0;
            mem_wb_csr_wdata        <= 32'h0;
            mem_wb_csr_write        <= 1'h0;
            mem_wb_mret             <= 1'h0;
        end
        else if (mem_flush) begin
            mem_wb_lsu_load_data    <= 32'h0;
            mem_wb_reg_write        <= 1'h0;
            mem_wb_reg_src          <= 3'h0;
            mem_wb_rd1              <= 5'h0;
            mem_wb_alu_result       <= 32'h0;
            mem_wb_reg_rdata1       <= 32'h0;
            mem_wb_imm_extend       <= 32'h0;
            mem_wb_pc               <= 32'h0;
            mem_wb_valid            <= 1'h0;
            mem_wb_exception_valid  <= 1'h0;
            mem_wb_exception_cause  <= 32'h0;
            mem_wb_exception_tval   <= 32'h0;
            mem_wb_csr_addr         <= 12'h0;
            mem_wb_csr_rdata        <= 32'h0;
            mem_wb_csr_wdata        <= 32'h0;
            mem_wb_csr_write        <= 1'h0;
            mem_wb_mret             <= 1'h0;
        end
        else begin
            mem_wb_lsu_load_data    <= lsu_load_data;
            mem_wb_reg_write        <= ex_mem_reg_write;
            mem_wb_reg_src          <= ex_mem_reg_src;
            mem_wb_rd1              <= ex_mem_rd1_addr;
            mem_wb_alu_result       <= ex_mem_alu_result;
            mem_wb_reg_rdata1       <= ex_mem_reg_rdata1;
            mem_wb_imm_extend       <= ex_mem_imm_extend;
            mem_wb_pc               <= ex_mem_pc;
            mem_wb_valid            <= ex_mem_valid;
            mem_wb_exception_valid  <= mem_exception_valid;
            mem_wb_exception_cause  <= mem_exception_cause;
            mem_wb_exception_tval   <= mem_exception_tval;
            mem_wb_csr_addr         <= ex_mem_csr_addr;
            mem_wb_csr_rdata        <= ex_mem_csr_rdata;
            mem_wb_csr_wdata        <= ex_mem_csr_wdata;
            mem_wb_csr_write        <= ex_mem_csr_write;
            mem_wb_mret             <= ex_mem_is_mret;
        end
    end


endmodule