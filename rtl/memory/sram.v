module sram #(
    parameter SIZE_BYTES = 64 * 1024
)(
    input wire          clk,
    input wire          rstn,
    // ibus, read only
    input wire          ibus_req,
    input wire [31:0]   ibus_addr,
    output wire [31:0]  ibus_rdata,
    output wire         ibus_error,
    // dbus, read/write
    input wire          dbus_req,
    input wire [31:0]   dbus_addr,
    input wire          dbus_we,
    input wire [3:0]    dbus_wmask,
    input wire [31:0]   dbus_wdata,
    output wire [31:0]  dbus_rdata,
    output wire         dbus_error
);

    localparam DEPTH = SIZE_BYTES / 4;

    reg [31:0] memory [0:DEPTH-1];

    wire        addr_legal_ibus, addr_legal_dbus;
    wire        write_fire;
    wire        read_fire_ibus, read_fire_dbus;

    assign addr_legal_ibus  = (ibus_addr < SIZE_BYTES);
    assign addr_legal_dbus  = (dbus_addr < SIZE_BYTES);
    assign ibus_error       = rstn && ibus_req && !addr_legal_ibus;
    assign dbus_error       = rstn && dbus_req && !addr_legal_dbus;
    assign write_fire       = rstn && dbus_req && !dbus_error && dbus_we;
    assign read_fire_dbus   = rstn && dbus_req && !dbus_error && !dbus_we;
    assign read_fire_ibus   = rstn && ibus_req && !ibus_error;
    assign ibus_rdata       = read_fire_ibus ? memory[ibus_addr[31:2]] : 32'h0;
    assign dbus_rdata       = read_fire_dbus ? memory[dbus_addr[31:2]] : 32'h0;
    
    integer i;
    always @(posedge clk) begin
        if (write_fire) begin
            for (i=0; i<4; i=i+1) begin
                if (dbus_wmask[i]) begin
                    memory[dbus_addr[31:2]][i*8 +: 8] <= dbus_wdata[i*8 +: 8];
                end
            end
        end
    end

endmodule