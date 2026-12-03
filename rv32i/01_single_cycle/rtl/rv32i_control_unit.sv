`timescale 1ns / 1ps

module rv32i_control_unit (
    input  logic [6:0] opcode,
    input  logic [2:0] funct3,
    input  logic [6:0] funct7,
    output logic       rf_we,       // register file write enable
    output logic [9:0] alu_control  // alu control
);

    always_comb begin
        rf_we       = 1'b0;
        alu_control = 10'b000_000_0000; // default
        case (opcode) 
            7'b011_0011 : begin // R-type
                rf_we       = 1'b1;
                alu_control = {funct3,funct7};
            end
        endcase
    end
endmodule
