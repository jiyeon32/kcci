module dedicated_cpu1(
  input clk,
  input rst,
  output [31:0] out
);

  logic asrc_sel, aload, sload, sumsrc_sel, alusrc_sel, out_sel, lt;

  control_unit	U_CONTROL_UNIT(.*);
  data_path     U_DATAPATH    (.*);
endmodule

module control_unit(
  input			logic         clk,
  input			logic         rst,
  input			logic         lt,
	// register A
  output		logic         asrc_sel,
  output		logic         aload,
	// register SUM
	output		logic					sumsrc_sel,
	output		logic					sload,
	// ALU
	output		logic					alusrc_sel,
	// OUT
  output		logic         out_sel
);

  typedef enum logic [2:0] {S1,S2,S3,S4,S5} state_e;
  state_e c_state, n_state;

  always_ff@(posedge clk,posedge rst) begin
    if (rst) c_state <= S1;
    else     c_state <= n_state;
  end

  always_comb begin
		n_state			= c_state;
    asrc_sel		= 0;
    aload				= 0;
		sumsrc_sel	= 0;
		sload				= 0;
		alusrc_sel	= 0;
    out_sel			= 0;

    case (c_state)
      S1: begin // int a = 0
        asrc_sel		= 1'b0;
				aload				= 1'b1;
				sumsrc_sel	= 1'b0;
				sload				= 1'b1;
				alusrc_sel	= 1'b0;
        out_sel			= 1'b0;
        n_state			= S2;
      end
      S2: begin // while (a < 10)
        asrc_sel		= 1'b0;
        aload				= 1'b0;
				sumsrc_sel	= 1'b0;
				sload				= 1'b0;
				alusrc_sel	= 1'b0;
        out_sel			= 1'b0;
				if (lt)
					n_state   = S3;
				else
					n_state		= S5;
      end
      S3: begin // a = a + 1
        asrc_sel		= 1'b1;
        aload				= 1'b1;
				sumsrc_sel	= 1'b0;
				sload				= 1'b0;
				alusrc_sel	= 1'b0;
        out_sel			= 1'b0;
        n_state			= S4;
      end
      S4: begin // sum = sum + a
        asrc_sel		= 1'b0;
        aload				= 1'b0;
				sumsrc_sel	= 1'b1;
				sload				= 1'b1;
				alusrc_sel	= 1'b1;
        out_sel			= 1'b0;
        n_state			= S2;
      end

      S5: begin // out = sum
        asrc_sel		= 1'b0;
        aload				= 1'b0;
				sumsrc_sel	= 1'b0;
				sload				= 1'b0;
				alusrc_sel	= 1'b0;
        out_sel			= 1'b1;
        n_state			= S5; // halt
      end
    endcase
  end
endmodule

module data_path(
  input   logic         clk,
  input   logic         rst,
	// register A
  input   logic         asrc_sel,
  input   logic         aload,
	// register SUM
	input		logic					sumsrc_sel,
	input		logic					sload,
	// ALU
	input		logic					alusrc_sel,
	// OUT
  input   logic         out_sel,
  output  logic         lt,
  output  logic [31:0]  out
);

  logic [31:0] alu_result, asrc_mux,sum_mux, alu_mux ,sumreg_q, areg_q;

  assign out = (out_sel) ? sumreg_q:32'hz;

  mux_2x1 U_ASRC_MUX(
      .*,
			.sel			(asrc_sel),
      .in0			(32'd0),
      .in1			(alu_result),
      .mux_out	(asrc_mux)
  );

  mux_2x1 U_SUM_MUX(
      .*,
			.sel			(sumsrc_sel),
      .in0			(32'd0),
      .in1			(alu_result),
      .mux_out	(sum_mux)
  );

  mux_2x1 U_ALU_MUX(
      .*,
			.sel			(alusrc_sel),
      .in0			(32'd1),
      .in1			(sumreg_q),
      .mux_out	(alu_mux)
  );

  register   U_REG_A(
    .*,
		.load	(aload),
    .d		(asrc_mux),
    .q		(areg_q)
  );

  register   U_REG_SUM(
    .*,
		.load	(sload),
    .d		(sum_mux),
    .q		(sumreg_q)
  );

	lt10_comp U_LT_COMP(
		.a	(areg_q),
		.b	(32'd10),
		.lt	(lt) // brench
);

  alu     U_ALU(
    .a					(areg_q),
    .b					(alu_mux),
    .alu_result	(alu_result)
  );

endmodule

module lt10_comp(
	input		logic	[31:0]	a,
	input		logic	[31:0]	b,
	output	logic					lt // brench
);

	assign lt = (a < b);

endmodule

module mux_2x1(
  input   logic					sel,
  input   logic [31:0]  in0,
  input   logic [31:0]  in1,
  output  logic [31:0]  mux_out
);
  assign mux_out = (sel) ? in1:in0;
endmodule

module register(
  input   logic         clk,
  input   logic         rst,
  input   logic         load,
  input   logic [31:0]  d,
  output  logic [31:0]  q
);
  always_ff @(posedge clk or posedge rst) begin
        if (rst)        q <= 0;
        else if (load) q <= d;
    end
endmodule

module alu(
  input   logic [31:0] a,
  input   logic [31:0] b,
  output  logic [31:0] alu_result
);
  assign alu_result = a + b;
endmodule
