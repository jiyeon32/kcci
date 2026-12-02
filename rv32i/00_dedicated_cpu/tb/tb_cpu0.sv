module tb_cpu0();

	logic clk = 0, rst = 1;
	logic [31:0] out;

	dedicated_cpu0 dut(
		.*
	);

	always #5 clk = ~clk;

	initial begin
		$fsdbDumpfile("wave.fsdb");
		$fsdbDumpvars(0,tb_cpu0);
	end

	initial begin
		#10;
		rst = 0;
		#220;
		$display("out = %d", out);
		$finish;
	end
endmodule
