`timescale 1ns / 1ps

module rv32i_control_unit
    import rv32i_pkg::*;
 (
    input  logic [6:0] opcode,
    input  logic [2:0] funct3,
    input  logic [6:0] funct7,
    output logic       rf_we,       // register file write enable
    output logic       alusrc,      // control to alu source2 mux
    output logic [4:0] alu_control, // alu control
    output logic [2:0] itype,       // data memory command for Stype, Ltype
    output logic       dwe          // data memory write enable
);

`ifdef SIM_DEBUG
    opcode_e opcode_dbg;
    rtype_e rtype_dbg;
    stype_e stype_dbg;
    assign opcode_dbg = opcode_e'(opcode);
    assign rtype_dbg = rtype_e'(alu_control);
    assign stype_dbg = stype_e'(funct3);
`endif

    always_comb begin
        rf_we       = 1'b0;
        alusrc      = 1'b0;
        alu_control = 4'b0_000; // default : funct7[5], funct3 : ADD
        itype       = 3'b000;
        dwe         = 1'b0;

        case (opcode) 
            OP_RTYPE : begin // R-type
                rf_we       = 1'b1;
                alusrc      = 1'b0;
                alu_control = {funct7[5], funct3};
                itype       = 3'b000;
                dwe         = 1'b0; // rtype
            end

            OP_STYPE : begin // S-type
                rf_we       = 1'b0;
                alusrc      = 1'b1;
                alu_control = ADD;
                itype       = funct3;  // SB, SH, SW
                dwe         = 1'b1;    // stype
            end
        endcase
    end
endmodule
