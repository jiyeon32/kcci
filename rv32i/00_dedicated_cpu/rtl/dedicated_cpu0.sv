module dedicated_cpu0(
	input					clk,
	input					rst,
	output [31:0]	out
);

	logic asrc_sel,aload,out_sel;

	control_unit	U_CONTROL_UNIT(.*);
	data_path			U_DATA_PATH(.*);

endmodule




module control_unit(
	input			logic					clk,
	input			logic					rst,
	output		logic					asrc_sel,
	output		logic					aload,
	output		logic					out_sel
);

	typedef enum logic [1:0] {s1, s2, s3} state_e;
	state_e c_state, n_state;

	always_ff @(posedge clk, posedge rst) begin
		if(rst) c_state <= s1;
		else c_state <= n_state;
	end

	always_comb begin
		n_state		= c_state;
		asrc_sel	= 0;
		aload			= 0;
		out_sel		= 0;

		case (c_state)
			s1: begin
				asrc_sel	= 1'b0;
				aload			= 1'b1;
				out_sel		= 1'b0;
				n_state		= s2;
			end

			s2 : begin
				asrc_sel	= 1'b1;
				aload			= 1'b1;
				out_sel		= 1'b0;
				n_state		= s3;
			end

			s3 : begin
				asrc_sel	= 1'b0;
				aload			= 1'b0;
				out_sel		= 1'b1;
				n_state		= s3;
			end
		endcase
	end

endmodule





module data_path(
	input		logic					clk,
	input		logic					rst,
	input		logic					asrc_sel,
	input		logic					aload,
	input		logic					out_sel,
	output	logic	[31:0]	out
);

	logic [31:0] alu_result, asrc_mux, areg_q;

	assign out = (out_sel) ? areg_q : 32'hz;

	mux_2x1 U_ASRC_MUX(
		.*,
		.in0(32'd0),
		.in1(alu_result),
		.mux_out(asrc_mux)
	);

	reg_a		U_REG_A(
		.*,
		.d(asrc_mux),
		.q(areg_q)
	);

	alu			U_ALU(
		.a(areg_q),
		.b(32'd1),
		.alu_result(alu_result)
	);

endmodule

module mux_2x1(
	input		logic					asrc_sel,
	input		logic [31:0]	in0,
	input		logic [31:0]	in1,
	output	logic [31:0]	mux_out
);

	assign mux_out = (asrc_sel) ? in1:in0;
endmodule

module reg_a(
	input		logic					clk,
	input		logic					rst,
	input		logic					aload,
	input		logic [31:0]	d,
	output	logic [31:0]	q
);

	logic [31:0] reg_a;

	always_ff @(posedge clk, posedge rst) begin
		if(rst)			q <= 0;
		else begin
			if(aload) q <= d;
		end
	end

endmodule

module alu(
	input		logic [31:0] a,
	input		logic [31:0] b,
	output	logic [31:0] alu_result
);

assign alu_result = a + b;

endmodule
