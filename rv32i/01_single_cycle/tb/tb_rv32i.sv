`timescale 1ns / 1ps

module tb_rv32i();
    logic clk = 0, rst = 1;
    rv32i_top dut(
        .clk(clk),
        .rst(rst)
    );

    always #5 clk = ~clk;

    initial begin
        #10;
        rst = 0;

        #150;
        $stop;
    end
endmodule
