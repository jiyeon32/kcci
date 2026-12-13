`timescale 1ns / 1ps

import rv32i_pkg::*;

module tb_rv32i();
    logic clk = 0, rst = 1;
    rv32i_top dut(
        .clk(clk),
        .rst(rst)
    );

    always #5 clk = ~clk;

        `ifdef VCS
                initial begin
                        $fsdbDumpfile("wave.fsdb");
                        $fsdbDumpvars(0,tb_rv32i,"+mda"); // +mda : register_file, data_ram 배열도 덤프
                end
        `endif

    initial begin
        #10;
        rst = 0;

        #2700;  // C 프로그램(main+adder) 260사이클 = ~2605ns

        $finish;
    end
endmodule
