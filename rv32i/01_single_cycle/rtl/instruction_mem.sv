`timescale 1ns / 1ps

module instruction_mem (
    input  logic [31:0] instr_addr,
    output logic [31:0] instr
);

    logic [31:0] instr_rom [0:15];

    initial begin
        // for testbench stimuls
        // instruction
        //R-type
        // x7 = x5 + x6
        // funct7  : rs2  : rs1 :funct3:rd:opcoed
        // 0000000, 00110, 00101, 000, 00111, 0110011
        instr_rom[0] = 32'h006283b3;
        // x8 = x5 - x6
        // 0100000 : 00110 : 00101 : 000 : 01000 : 0110011
        instr_rom[1] = 32'h40628433;
        // x9 = x2 ^ x8
        // 0000000 : 01000 : 00010 : 100 : 01001 : 0110011
        instr_rom[2] = 32'h008144B3;
        // x10 = x2 << x31
        instr_rom[3] = 32'h01f09533;
        // x11 = x10 >>> x4
        instr_rom[4] = 32'h404555b3;
        // x12 = x4 >>> x2
        instr_rom[5] = 32'h40225633;

        // stype
        // M[x3 + 9] = x11, mem addr : 12
        instr_rom[6] = 32'h00b1a4a3;


        // IL type LW
        // rd = M[rs1+imm][31:0] rd = x12, r1 = x3, imm = 9
        instr_rom[7] = 32'h0091a603;        

        // x13 = x8 >> x2  (SRL)
        // 0000000 : 00010 : 01000 : 101 : 01101 : 0110011
        //instr_rom[6] = 32'h002456B3;
        // x14 = x8 >>> x2  (SRA)
        // 0100000 : 00010 : 01000 : 101 : 01110 : 0110011
        //instr_rom[7] = 32'h40245733;
        // x15 = (x8 < x5) ? 1 : 0  (SLT, signed)
        // 0000000 : 00101 : 01000 : 010 : 01111 : 0110011
        //instr_rom[8] = 32'h005427B3;
        // x16 = (x8 < x5) ? 1 : 0  (SLTU, unsigned)
        // 0000000 : 00101 : 01000 : 011 : 10000 : 0110011
        //instr_rom[9] = 32'h00543833;
    end

    assign instr = instr_rom[instr_addr[31:2]];
endmodule
