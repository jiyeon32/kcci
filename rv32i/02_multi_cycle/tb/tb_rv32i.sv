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

        #25000;

        $finish;
    end
endmodule
