`timescale 1ns / 1ps

module rv32i_datapath (
    input  logic        clk,
    input  logic        rst,
    input  logic [31:0] instr,
    input  logic        rf_we,
    input  logic [ 9:0] alu_control,
    output logic [31:0] pc
);

    logic [31:0] rd1, rd2, alu_result;

    register_file U_REG_FILE (
        .clk  (clk),
        .rf_we(rf_we),         // register file write enable
        .ra1  (instr[19:15]),  // register source1 address : rs1
        .ra2  (instr[24:20]),  // register source2 address : rs2
        .wa   (instr[11:7]),   // register destination address : rd
        .wd   (alu_result),    // write back data from alu
        .rd1  (rd1),           // output rs1 data
        .rd2  (rd2)            // output rs2 data
    );

    alu u_ALU (
        .in1        (rd1),
        .in2        (rd2),
        .alu_control(alu_control),
        .alu_result (alu_result)
    );

    program_counter U_PC (
        .clk(clk),
        .rst(rst),
        .pc (pc)    // program counter
    );
endmodule

module register_file (
    input  logic        clk,
    input  logic        rf_we,  // register file write enable
    input  logic [ 4:0] ra1,    // register source1 address : rs1
    input  logic [ 4:0] ra2,    // register source2 address : rs2
    input  logic [ 4:0] wa,     // register destination address : rd
    input  logic [31:0] wd,
    output logic [31:0] rd1,    // output rs1 data
    output logic [31:0] rd2     // output rs2 data
);

    logic [31:0] register_file[0:31];
    // to Initial for testbench
    // init register x1~x31 : write 1 ~ 31
    integer i;
    initial begin
        for (i = 1; i<31; i++) begin
            register_file [i] = i;
        end
    end

    always_ff @(posedge clk) begin
        if (rf_we) begin
            register_file[wa] <= wd; // rd
        end
    end

    // output combinational
    assign rd1 = (ra1 == 0) ? 32'd0 : register_file[ra1];  // rs1
    assign rd2 = (ra2 == 0) ? 32'd0 : register_file[ra2];  // rs2
endmodule

module alu (
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    input  logic [ 9:0] alu_control,
    output logic [31:0] alu_result
);

    always_comb begin
        alu_result = 32'd0;
        case (alu_control)
            // funct3 : funct7
            10'b000_000_0000: begin  // ADD
                alu_result = in1 + in2;
            end

            10'b000_010_0000: begin  // SUB
                alu_result = in1 - in2;
            end

            10'b100_000_0000: begin  // XOR
                alu_result = in1 ^ in2;
            end

            10'b110_000_0000: begin  // OR
                alu_result = in1 | in2;
            end

            10'b111_000_0000: begin  // AND
                alu_result = in1 & in2;
            end

            10'b001_000_0000: begin  // SLL
                alu_result = in1 << in2;
            end

            10'b101_000_0000: begin  // SRL
                alu_result = in1 >> in2;
            end

            10'b101_010_0000: begin  // SRA
                alu_result = $signed(in1) >>> in2; // msb-extends
            end

            10'b010_000_0000: begin  // SLT
                alu_result = ($signed(in1) < $signed(in2)) ? 1 : 0; 
            end

            10'b011_000_0000: begin  // SLTU
                alu_result = (in1 < in2) ? 1 : 0;  // zero-extends
            end

        endcase
    end
endmodule

// program counter logic
module program_counter (
    input  logic        clk,
    input  logic        rst,
    output logic [31:0] pc
);

    logic [31:0] pc_next;

    pc_alu U_PC_ALU (
        .in1      (pc),
        .in2      (32'd4),
        .pc_result(pc_next)
    );

    register_pc U_PC (
        .clk (clk),
        .rst (rst),
        .pc_d(pc_next),
        .pc_q(pc)
    );

endmodule

module register_pc (
    input  logic        clk,
    input  logic        rst,
    input  logic [31:0] pc_d,
    output logic [31:0] pc_q
);

    always_ff @(posedge clk, posedge rst) begin
        if (rst) pc_q <= 32'd0;
        else pc_q <= pc_d;
    end
endmodule

module pc_alu (
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    output logic [31:0] pc_result
);

    assign pc_result = in1 + in2;
endmodule
