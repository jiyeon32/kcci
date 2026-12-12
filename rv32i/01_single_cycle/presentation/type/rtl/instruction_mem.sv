`timescale 1ns / 1ps

module instruction_mem (
    input  logic [31:0] instr_addr,
    output logic [31:0] instr
);

    logic [31:0] instr_rom [0:63];

    initial begin
			//`ifdef SIM_DEBUG
        // for testbench stimuls
        // instruction

        //R-type
        // add : x7 = x5 + x6
        // funct7  : rs2  : rs1 :funct3:rd:opcoed
        // 0000000, 00110, 00101, 000, 00111, 0110011
        instr_rom[0] = 32'h006283b3;

        // sub : x8 = x5 - x6
        // 0100000 : 00110 : 00101 : 000 : 01000 : 0110011
        instr_rom[1] = 32'h40628433;

        // sll : x10 = x1 << x31
        instr_rom[2] = 32'h01f09533;

        // slt : x13 = (x8 < x1) signed : -1 < 1 -> 1
        instr_rom[3] = 32'h001426B3;

        // sltu : x14 = (x8 < x1) unsigned : 0xFFFFFFFF < 1 -> 0
        instr_rom[4] = 32'h00143733;

        // xor : x9 = x2 ^ x8
        instr_rom[5] = 32'h008144B3;

        // srl : x12 = x10 >> x4 = 0x08000000
        instr_rom[6] = 32'h00455633;

        // sra : x11 = x10 >>> x4
        instr_rom[7] = 32'h404555b3;

        // or : x15 = x5 | x6 = 0x00000007
        instr_rom[8] = 32'h0062E7B3;

        // and : x16 = x5 & x6 = 0x00000004
        instr_rom[9] = 32'h0062F833;

        //I-type
        // addi : x17 = x0 + (-5) = 0xFFFFFFFB
        instr_rom[10] = 32'hFFB00893;

        // slti : x18 = (x17 < 1) signed : -5 < 1 -> 1
        instr_rom[11] = 32'h0018A913;

        // sltiu : x19 = (x17 < 1) unsigned : 0xFFFFFFFB < 1 -> 0
        instr_rom[12] = 32'h0018B993;

        // xori : x20 = x5 ^ -1 = 0xFFFFFFFA (~5)
        instr_rom[13] = 32'hFFF2CA13;

        // ori : x21 = x5 | 0xF0 = 0x000000F5
        instr_rom[14] = 32'h0F02EA93;

        // andi : x22 = x17 & 0xFF = 0x000000FB
        instr_rom[15] = 32'h0FF8FB13;

        // slli : x23 = x5 << 4 = 0x00000050
        instr_rom[16] = 32'h00429B93;

        // srli : x24 = x17 >> 1 = 0x7FFFFFFD
        instr_rom[17] = 32'h0018DC13;

        // srai : x25 = x17 >>> 1 = 0xFFFFFFFD
        instr_rom[18] = 32'h4018DC93;


        // stype
        // sw : M[x0 + 12] = x11 -> M[12~15] = 00 00 00 F8
        instr_rom[19] = 32'h00B02623;

        // sh : M[x0 + 12] = x5[15:0] -> M[12~13] = 05 00
        instr_rom[20] = 32'h00501623;

        // sb : M[x0 + 13] = x6[7:0] -> M[13] = 06
        instr_rom[21] = 32'h006006A3;


        // IL type
        // lw : x26 = M[x0 + 12] = 0xF8000605
        instr_rom[22] = 32'h00C02D03;

        // lh : x27 = M[x0 + 14] = 0xFFFFF800
        instr_rom[23] = 32'h00E01D83;

        // lhu : x28 = M[x0 + 14] = 0x0000F800
        instr_rom[24] = 32'h00E05E03;

        // lb : x29 = M[x0 + 15] = 0xFFFFFFF8
        instr_rom[25] = 32'h00F00E83;

        // lbu : x30 = M[x0 + 15] = 0x000000F8 
        instr_rom[26] = 32'h00F04F03;

				// U type 
        // lui : x31 = 0x12345 << 12 = 0x12345000
        instr_rom[27] = 32'h12345FB7;

				// B type 
        // beq : if(x5 == x5) PC += 8 -> taken
        instr_rom[28] = 32'h00528463;
        // NOP
        instr_rom[29] = 32'h00000013;

        // bne : if(x5 != x5) PC += 8 -> not taken
        instr_rom[30] = 32'h00529463;
        // NOP (not taken 이라 실행)
        instr_rom[31] = 32'h00000013;

        // blt : if(x8 < x5) signed : -1 < 5 -> taken
        instr_rom[32] = 32'h00544463;
        // NOP (taken 이면 건너뜀)
        instr_rom[33] = 32'h00000013;

        // bltu : if(x8 < x5) unsigned : 0xFFFFFFFF < 5 -> not taken
        instr_rom[34] = 32'h00546463;
        // NOP (not taken 이라 실행)
        instr_rom[35] = 32'h00000013;

        // bge : if(x5 >= x8) signed : 5 >= -1 -> taken
        instr_rom[36] = 32'h0082D463;
        // NOP (taken 이면 건너뜀)
        instr_rom[37] = 32'h00000013;

        // bgeu : if(x5 >= x8) unsigned : 5 >= 0xFFFFFFFF -> not taken
        instr_rom[38] = 32'h0082F463;
        // NOP (not taken 이라 실행)
        instr_rom[39] = 32'h00000013;

        // halt : beq x0, x0, 0 -> 제자리 루프
        instr_rom[40] = 32'h00000063;

			//`endif
			//`ifdef SIM_ROM
			//$readmemh("./rtl/rv32i_instr.rom", instr_rom);
			//`endif

    end

    assign instr = instr_rom[instr_addr[31:2]];
endmodule
