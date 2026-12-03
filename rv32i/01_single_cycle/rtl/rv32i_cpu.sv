`timescale 1ns / 1ps

module rv32i_cpu (
    input         clk,
    input         rst,
    input  [31:0] instr,
    output [31:0] instr_addr
);

    logic rf_we;
    logic [9:0] alu_control;

    rv32i_control_unit U_RV32I_UNIT(
        .opcode     (instr[6:0]),
        .funct3     (instr[14:12]),
        .funct7     (instr[31:25]),
        .*
        // .rf_we      (),  // register file write enable
        // .alu_control()  // alu control
    );

rv32i_datapath U_RV32I_DATAPATH (
    .clk        (clk),
    .rst        (rst),
    .instr      (instr),
    .pc         (instr_addr),
    // .rf_we      (),
    // .alu_control(),
    .*
);

endmodule
