module soc_top (
    input wire clk,
    input wire rstn,
    input wire irq_timer, 
    input wire csr_irq_software, 
    input wire csr_irq_external
);

    // core <---> imem
    wire [31:0] imem_addr;
    wire [31:0] imem_rdata;
    wire imem_addr_oob;

    // core <---> dmem
    wire dmem_we;
    wire [3:0] dmem_wmask;
    wire [31:0] dmem_addr;
    wire [31:0] dmem_wdata;
    wire [31:0] dmem_rdata;
    wire dmem_addr_oob;

    core u_core (
        .clk(clk),
        .rstn(rstn),
        .imem_addr(imem_addr),
        .imem_rdata(imem_rdata),
        .imem_addr_oob(imem_addr_oob),
        .dmem_we(dmem_we),
        .dmem_wmask(dmem_wmask),
        .dmem_addr(dmem_addr),
        .dmem_wdata(dmem_wdata),
        .dmem_rdata(dmem_rdata),
        .dmem_addr_oob(dmem_addr_oob),
        .irq_timer(irq_timer),
        .csr_irq_software(csr_irq_software),
        .csr_irq_external(csr_irq_external)
    );

    instr_memory #(
        .ADDR_WIDTH(14)
    ) u_imem (
        .addr(imem_addr),
        .rdata(imem_rdata),
        .addr_oob(imem_addr_oob)
    );

    data_memory #(
        .ADDR_WIDTH(14)
    ) u_dmem (
        .clk(clk),
        .mem_we(dmem_we),
        .wmask(dmem_wmask),
        .addr(dmem_addr),
        .wdata(dmem_wdata),
        .rdata(dmem_rdata),
        .addr_oob(dmem_addr_oob)
    );
    
endmodule