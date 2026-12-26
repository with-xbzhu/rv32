module boot_rom #(
    parameter SIZE_BYTES = 4 * 1024
)(
    input wire          clk,
    input wire          rstn,
    // ibus, read only
    input wire          ibus_req,
    input wire [31:0]   ibus_addr,
    output wire [31:0]  ibus_rdata,
    output wire         ibus_error,
    // dbus, read only
    input wire          dbus_req,
    input wire [31:0]   dbus_addr,
    output wire [31:0]  dbus_rdata,
    output wire         dbus_error
);

    localparam DEPTH = SIZE_BYTES / 4;

    reg [31:0] memory [0:DEPTH-1];

    wire ibus_addr_legal, dbus_addr_legal;
    wire ibus_read_fire, dbus_read_fire;

    assign ibus_addr_legal   = (ibus_addr < SIZE_BYTES);
    assign dbus_addr_legal   = (dbus_addr < SIZE_BYTES);
    assign ibus_read_fire    = rstn && ibus_req && ibus_addr_legal;
    assign dbus_read_fire    = rstn && dbus_req && dbus_addr_legal;
    assign ibus_error        = rstn && ibus_req && !ibus_addr_legal;
    assign dbus_error        = rstn && dbus_req && !dbus_addr_legal;
    assign ibus_rdata        = ibus_read_fire ? memory[ibus_addr[31:2]] : 32'h0;
    assign dbus_rdata        = dbus_read_fire ? memory[dbus_addr[31:2]] : 32'h0;

endmodule