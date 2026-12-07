`timescale 1ns / 1ps
import rv32i_pkg::*;
module rv32i_datapath
 (
    input  logic        clk,
    input  logic        rst,
    input  logic [31:0] instr,
    input  logic        rf_we,          // from control unit
    input  logic        alusrc,         // ""
    input  logic [ 3:0] alu_control,    // ""
    input  logic        wbsrc,          // ""
    input  logic [31:0] drdata,         // from data memory
    output logic [31:0] daddr,          // to data memory
    output logic [31:0] dwdata,         // to data memory
    output logic [31:0] pc
);
    logic [31:0] rd1, rd2;
    logic [31:0] alu_result, imm_ext, alusrc_mux, wb_mux;

    rtype_e rtpye_dbg;
    assign rtpye_dbg = rtype_e'(alu_control);

    // datapath to data memory
    assign daddr = alu_result;
    assign dwdata = rd2;

    register_file U_REG_FILE (
        .clk  (clk),
				.rst	(rst),
        .rf_we(rf_we),         // register file write enable
        .ra1  (instr[19:15]),  // register source1 address : rs1
        .ra2  (instr[24:20]),  // register source2 address : rs2
        .wa   (instr[11:7]),   // register destination address : rd
        .wd   (wb_mux),        // write back data from alu
        .rd1  (rd1),           // output rs1 data
        .rd2  (rd2)            // output rs2 data
    );

    imm_extends U_IMM_EXT (
        .instr  (instr),
        .imm_ext(imm_ext)
    );

    mux_2x1 U_ALUSRC_MUX(
        .sel(alusrc),
        .in0(rd2),
        .in1(imm_ext),
        .mux_out(alusrc_mux)
    );

    alu U_ALU (
        .in1        (rd1),
        .in2        (alusrc_mux),
        .alu_control(alu_control),
        .alu_result (alu_result)
    );

    mux_wb U_WB_MUX (
        .sel    (wbsrc),
        .in0    (alu_result),
        .in1    (drdata),
        .mux_out(wb_mux)
    );

    program_counter U_PC (
        .clk(clk),
        .rst(rst),
        .pc (pc)    // program counter
    );
endmodule

module register_file (
    input  logic        clk,
		input	 logic				rst,
    input  logic        rf_we,  // register file write enable
    input  logic [ 4:0] ra1,    // register source1 address : rs1
    input  logic [ 4:0] ra2,    // register source2 address : rs2
    input  logic [ 4:0] wa,     // register destination address : rd
    input  logic [31:0] wd,
    output logic [31:0] rd1,    // output rs1 data
    output logic [31:0] rd2     // output rs2 data
);

    logic [31:0] register_file[1:31];
    // to Initial for testbench
    // init register x1~x31 : write 1 ~ 31
	`ifdef SIM_DEBUG
		`ifdef VIVADO
			integer i;
			initial begin
					for (i = 1; i<32; i = i + 1) begin
            register_file [i] = i;
					end
			end
		`endif
	`endif
	always_ff @(posedge clk) begin
	`ifdef VCS
		if(rst) begin
			for(int i = 1; i<32; i++)
					register_file[i] <= i;
		end
		else
		`endif
      if (rf_we) begin
				if(wa!=0)
          register_file[wa] <= wd; // rd
        end
    end

    // output combinational
    assign rd1 = (ra1 == 0) ? 32'd0 : register_file[ra1];  // rs1
    assign rd2 = (ra2 == 0) ? 32'd0 : register_file[ra2];  // rs2
endmodule

module alu
 (
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    input  logic [ 3:0] alu_control,
    output logic [31:0] alu_result
);

    always_comb begin
        alu_result = 32'd0;
        case (alu_control)
            // funct7[5] , funct3
            // 1bit, 3bit
            ADD : begin  // ADD
                alu_result = in1 + in2;
            end

            SUB : begin  // SUB
                alu_result = in1 - in2;
            end

            XOR : begin  // XOR
                alu_result = in1 ^ in2;
            end

            OR : begin  // OR
                alu_result = in1 | in2;
            end

            AND : begin  // AND
                alu_result = in1 & in2;
            end

            SLL : begin  // SLL
                alu_result = in1 << in2[4:0];
            end

            SRL: begin  // SRL
                alu_result = in1 >> in2[4:0];
            end

            SRA : begin  // SRA
                alu_result = $signed(in1) >>> in2[4:0]; // msb-extends
            end

            SLT : begin  // SLT
                alu_result = ($signed(in1) < $signed(in2)) ? 1 : 0; 
            end

            SLTU : begin  // SLTU
                alu_result = (in1 < in2) ? 1 : 0;  // zero-extends
            end

        endcase
    end
endmodule

module imm_extends (
    input   logic [31:0] instr,
    output logic [31:0] imm_ext
);

    always_comb begin
        imm_ext = 32'd0;
        case (instr[6:0])
            OP_STYPE : begin
                imm_ext = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            end
            OP_ILTYPE, OP_ITYPE : begin
                imm_ext = {{20{instr[31]}}, instr[31:20]};
            end
        endcase
    end
endmodule

module mux_2x1 (
    input  logic         sel,
    input  logic [31:0]  in0,
    input  logic [31:0] in1,
    output logic [31:0] mux_out
);

    assign mux_out = (sel) ? in1 : in0;
endmodule

module mux_wb (
    input  logic         sel,
    input  logic [31:0]  in0,
    input  logic [31:0]  in1,
    output logic [31:0]  mux_out
);

    always_comb begin
        mux_out = 32'd0;
        case(sel)
        1'b0 : mux_out = in0;
        1'b1 : mux_out = in1;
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
