module controller(
    input wire          load_use_hazard,
    input wire          branch_taken,
    input wire          trap_redirect_valid,
    input wire [2:0]    trap_redirect_src,

    output reg          pc_en,
    output reg          pc_redirect_valid,
    output reg [2:0]    pc_redirect_src,
    output reg          if_id_stall,
    output reg          if_id_flush,
    output reg          id_ex_flush,
    output reg          ex_mem_flush,
    output reg          mem_wb_flush
);

    `include "core.vh"

    always @(*) begin
        if (trap_redirect_valid) begin
            pc_en             = 1'h1;
            pc_redirect_valid = 1'h1;
            pc_redirect_src   = trap_redirect_src;
            if_id_stall       = 1'h0;
            if_id_flush       = 1'h1;
            id_ex_flush       = 1'h1;
            ex_mem_flush      = 1'h1;
            mem_wb_flush      = 1'h1;
        end
        else if (branch_taken) begin
            pc_en             = 1'h1;
            pc_redirect_valid = 1'h1;
            pc_redirect_src   = REDIRECT_ADDR_SRC_BRANCH;
            if_id_stall       = 1'h0;
            if_id_flush       = 1'h1;
            id_ex_flush       = 1'h1;
            ex_mem_flush      = 1'h0;
            mem_wb_flush      = 1'h0;
        end
        else if (load_use_hazard) begin
            pc_en             = 1'h0;
            pc_redirect_valid = 1'h0;
            pc_redirect_src   = 3'h0;
            if_id_stall       = 1'h1;
            if_id_flush       = 1'h0;
            id_ex_flush       = 1'h1;
            ex_mem_flush      = 1'h0;
            mem_wb_flush      = 1'h0;
        end
        else begin
            pc_en             = 1'h1;
            pc_redirect_valid = 1'h0;
            pc_redirect_src   = 3'h0;
            if_id_stall       = 1'h0;
            if_id_flush       = 1'h0;
            id_ex_flush       = 1'h0;
            ex_mem_flush      = 1'h0;
            mem_wb_flush      = 1'h0;
        end
    end

endmodule