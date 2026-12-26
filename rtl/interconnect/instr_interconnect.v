`include "addr_map.vh"

module instr_interconnect(
    // Master interface
    input wire          ibus_req,
    input wire [31:0]   ibus_addr,
    output reg [31:0]   ibus_rdata,
    output reg          ibus_error,
    // Boot ROM interface
    output wire         boot_rom_req,
    output wire [31:0]  boot_rom_addr,
    input wire [31:0]   boot_rom_rdata,
    input wire          boot_rom_error,
    // SRAM0 interface
    output wire         sram0_req,
    output wire [31:0]  sram0_addr,
    input wire [31:0]   sram0_rdata,
    input wire          sram0_error
);

    wire boot_rom_hit;
    wire sram0_hit;

    // address decode
    assign boot_rom_hit     = ((ibus_addr & `BOOT_ROM_ADDR_MASK) == `BOOT_ROM_ADDR_BASE);
    assign sram0_hit        = ((ibus_addr & `SRAM0_ADDR_MASK) == `SRAM0_ADDR_BASE);

    // request routing
    assign boot_rom_req     = ibus_req && boot_rom_hit;
    assign sram0_req        = ibus_req && sram0_hit;

    // local address
    assign boot_rom_addr    = ibus_addr - `BOOT_ROM_ADDR_BASE;
    assign sram0_addr       = ibus_addr - `SRAM0_ADDR_BASE;

    // respond routing
    always @(*) begin
        ibus_rdata = 32'h0;
        ibus_error = 1'h0;
        if (ibus_req) begin
            if (boot_rom_hit) begin
                ibus_rdata = boot_rom_rdata;
                ibus_error = boot_rom_error;
            end
            else if (sram0_hit) begin
                ibus_rdata = sram0_rdata;
                ibus_error = sram0_error;
            end
            else begin
                ibus_rdata = 32'h0;
                ibus_error = 1'h1;
            end
        end
    end

endmodule