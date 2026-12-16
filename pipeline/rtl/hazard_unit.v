module hazard_unit (
    // ID
    input wire [4:0] rs1,
    input wire [4:0] rs2,
    input wire rs1_used,
    input wire rs2_used,
    // EXE
    input wire [4:0] id_ex_rd1,
    input wire id_ex_reg_write,
    input wire ex_mem_read,
    // output
    output wire load_use_hazard
);
    wire hazard_possible = (id_ex_rd1 != 5'h0) && id_ex_reg_write && ex_mem_read;
    wire rs1_hazard = rs1_used && (rs1 == id_ex_rd1) && hazard_possible;
    wire rs2_hazard = rs2_used && (rs2 == id_ex_rd1) && hazard_possible;
    assign load_use_hazard = rs1_hazard || rs2_hazard;

endmodule