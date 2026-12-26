module load_store_unit(
    input wire [2:0] funct3,
    input wire [1:0] addr_offset,
    input wire [31:0] store_data,
    output reg [31:0] mem_wdata,
    output reg [3:0] wmask,
    input wire [31:0] mem_rdata,
    output reg [31:0] load_data,
    output reg load_misaligned,
    output reg store_misaligned
);

    wire [7:0]  rdata_byte = mem_rdata[{addr_offset, 3'b000} +: 8];
    wire [15:0] rdata_half = mem_rdata[{addr_offset[1], 4'b0000} +: 16];

    // 输出应该读到的内存数据
    always @(*) begin
        load_data = 32'h0;
        case (funct3)
            3'b000: load_data = {{24{rdata_byte[7]}}, rdata_byte};
            3'b001: 
                if (!addr_offset[0])
                    load_data = {{16{rdata_half[15]}}, rdata_half};
            3'b010: 
                if (addr_offset == 2'h0)
                    load_data = mem_rdata;
            3'b100: load_data = {24'h0, rdata_byte};
            3'b101: 
                if (!addr_offset[0])
                    load_data = {16'h0, rdata_half};
            default: ;
        endcase
    end

    // 输出应该写到内存的数据
    always @(*) begin
        mem_wdata = 32'h0;
        wmask = 4'h0;

        case (funct3) 
            3'b000: begin
                mem_wdata = {4{store_data[7:0]}};
                wmask = 4'b0001 << addr_offset;
            end
            3'b001: begin
                if (!addr_offset[0]) begin
                    mem_wdata = {2{store_data[15:0]}};
                    wmask = addr_offset[1] ? 4'b1100 : 4'b0011; 
                end
            end
            3'b010: begin
                if (addr_offset == 2'h0) begin
                    mem_wdata = store_data;
                    wmask = 4'b1111;
                end
            end
            default: ;
        endcase
    end

    always @(*) begin
    load_misaligned  = 1'b0;
    store_misaligned = 1'b0;

    case (funct3)
        3'b000: begin
            load_misaligned  = 1'b0;
            store_misaligned = 1'b0;
        end
        3'b001: begin
            load_misaligned  = addr_offset[0];
            store_misaligned = addr_offset[0];
        end
        3'b010: begin
            load_misaligned  = (addr_offset != 2'b00);
            store_misaligned = (addr_offset != 2'b00);
        end
        3'b100:
            load_misaligned = 1'b0;
        3'b101:
            load_misaligned = addr_offset[0];
        default: ;
    endcase
end

endmodule