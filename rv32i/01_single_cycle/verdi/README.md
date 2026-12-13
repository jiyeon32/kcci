# C 프로그램 (main + adder) 영역별 설명 · 파형 캡처 가이드

`rtl/rv32i_instr.rom` = 아래 C 코드를 ASM → hex로 바꾼 것 (41 word).
설정: `rv32i_pkg.sv`에서 `SIM_ROM`, `VCS` ON / `SIM_DEBUG` OFF. 실행 260사이클 (5 ~ 2605ns), tb는 2710ns에서 종료.

> 표의 값은 RTL 동작대로 스크립트로 계산한 **예상값**이다. 실제 파형과 다르면 그 부분이 확인 포인트다.

## 발표 흐름 (교수님 포인트)

1. 메모리 구조 (ROM / RAM / Stack)
2. C 코드 ↔ ASM 영역별 비교
3. 영역별 시뮬레이션 설명. 설명 포인트:
   - stack frame과 sp / s0 관리
   - 지역 변수 ↔ CPU 레지스터
   - 함수 call / return
   - branch / jump
   - 포인터(offset) 주소 ↔ 절대 주소

---

## 1. 메모리 구조

| 영역 | 우리 RTL | 내용 |
|---|---|---|
| ROM (Text) | `instruction_mem` : `instr_rom[0:63]` (64 word = 256B), `instr_addr[31:2]`로 접근 | 명령어 41개 (0x00 ~ 0xA0) |
| RAM | `data_mem` : `data_ram[0:255]` (**byte 단위 256B**), 리틀엔디안 | 스택만 사용 (전역 변수 / heap 없음) |
| Stack | RAM 꼭대기 0x100에서 시작 → **아래로 자람** | 시작 코드 `addi sp,zero,256`이 sp = 0x100으로 설정 |

### 스택 메모리 맵 (byte 주소)

| 주소 | 내용 | 값 |
|---|---|---|
| 0x100 (256) | main s0 (프레임 포인터) = 스택 시작 | — |
| 0xFC (252) | main : 이전 ra 저장 | X (시작 코드에 `jal ra, main`이 없음) |
| 0xF8 (248) | main : 이전 s0 저장 | X |
| 0xEC (236) | main 변수 `a` = s0 - 20 | 0 → 10 |
| 0xE8 (232) | main 변수 `sum` = s0 - 24 | 0 → 0x37 (55) |
| 0xE4 (228~231) | main 변수 `lui` = s0 - 28 | 0 → 0x12345678 |
| **0xE0 (224)** | **main sp / adder s0** (main 프레임 하단) | |
| 0xDC (220) | adder : ra 저장 (복귀 주소) | 0x3C |
| 0xD8 (216) | adder : main의 s0 저장 | 0x100 |
| 0xCC (204) | adder 매개변수 `a` = s0 - 20 | a0 |
| 0xC8 (200) | adder 매개변수 `b` (= sum) = s0 - 24 | a1 |
| **0xC0 (192)** | **adder sp** (adder 프레임 하단) | |

> **offset 주소 ↔ 절대 주소** : 같은 `-20(s0)`이라도 main에서는 s0 = 0x100 → **0xEC**, adder에서는 s0 = 0xE0 → **0xCC**이다. 컴파일러는 s0 기준 offset만 쓰고, 실제 주소(daddr)는 ALU가 `rs1 + imm`으로 계산한다.

### 레지스터 역할

| 레지스터 | ABI | 역할 |
|---|---|---|
| x1 | ra | 함수 복귀 주소 |
| x2 | sp | 스택 포인터 |
| x8 | s0 | 프레임 포인터 |
| x10 | a0 | 1번째 인자 + 리턴값 |
| x11 | a1 | 2번째 인자 |
| x14 / x15 | a4 / a5 | 임시 (계산용) |

---

## 2. C ↔ ASM 영역

| 영역 | C 코드 | PC | ASM | cyc (1회차) |
|---|---|---|---|---|
| ⓐ 시작 코드 | (없음, 직접 추가) | 00 | `addi sp,zero,256` | 0 |
| ⓑ main 프롤로그 | `void main(void) {` | 04~10 | `addi sp,sp,-32` / `sw ra,28(sp)` / `sw s0,24(sp)` / `addi s0,sp,32` | 1~4 |
| ⓒ 변수 초기화 | `int a=0; sum=0; lui=0;` | 14~1C | `sw zero,-20/-24/-28(s0)` | 5~7 |
| ⓓ while 진입 | `while (` | 20 | `j .L2` (= `jal x0, 32`) | 8 |
| ⓔ 조건 검사 | `a < 10)` | 40~48 | `lw a4,-20(s0)` / `li a5,9` / `ble a4,a5,.L3` (= `bge a5,a4`) | 9~11 |
| ⓕ a = a + 1 | `a = a + 1;` | 24~2C | `lw a5` / `addi a5,a5,1` / `sw a5,-20(s0)` | 12~14 |
| ⓖ 함수 호출 | `adder(a, sum)` | 30~38 | `lw a1,-24(s0)` / `lw a0,-20(s0)` / `call adder` (= `jal ra, 52`) | 15~17 |
| ⓗ adder 프롤로그 | `int adder(int a, int b) {` | 6C~78 | `addi sp,sp,-32` / `sw ra` / `sw s0` / `addi s0,sp,32` | 18~21 |
| ⓘ adder 본문 | `return a + b;` | 7C~90 | `sw a0` / `sw a1` / `lw a4` / `lw a5` / `add a5,a4,a5` / `mv a0,a5` | 22~27 |
| ⓙ adder 에필로그 | `}` | 94~A0 | `lw ra` / `lw s0` / `addi sp,sp,32` / `jr ra` (= `jalr x0,0(ra)`) | 28~31 |
| ⓚ 리턴값 저장 | `sum = ` | 3C | `sw a0,-24(s0)` | 32 |
| ⓛ lui 대입 | `lui = 0x12345678;` | 4C~54 | `lui a5,0x12345` / `addi a5,a5,1656` (0x678) / `sw a5,-28(s0)` | 252~254 |
| ⓜ main 에필로그 | `}` | 58~68 | `nop` / `lw ra` / `lw s0` / `addi sp,sp,32` / `jr ra` | 255~259 |

**의사 명령어(pseudo instruction) 정리**

| 의사 명령어 | 실제 명령어 |
|---|---|
| `li a5,9` | `addi a5,zero,9` |
| `mv a0,a5` | `addi a0,a5,0` |
| `nop` | `addi x0,x0,0` |
| `j` | `jal x0` |
| `call` | `jal ra` |
| `jr ra` | `jalr x0,0(ra)` |
| `ble a4,a5` | `bge a5,a4` (피연산자 순서를 바꿈) |
| `li 0x12345678` | `lui` + `addi` |

**반복 구조** : 루프 1회 = ⓕⓖⓗⓘⓙⓚⓔ = **24사이클**. a = 1 ~ 10까지 10회 반복 (cyc 12 ~ 251).

---

## 3. 영역별 캡처

- 시간 기준 : `cyc n` = **(5+10n) ~ (15+10n) ns**. 레지스터·메모리 쓰기는 구간 **끝 상승엣지**에서 반영된다.
- 박스 색 : 노랑 = 제어·데이터패스 신호 / 주황 = 레지스터·메모리에 기록된 값.
- 신호 파일 : Verdi에서 `wave.fsdb`를 열고 **File > Restore Signal**로 아래 `.rc` 선택. 배열이 보이려면 tb의 `+mda`가 필요하다.

### 캡처 ① cyc 0~7 (5~85ns) : 시작 코드 · main 스택 프레임 · 지역 변수 초기화 — `c1_main_prologue.rc`

| cyc | PC | ASM | 결과 |
|---|---|---|---|
| 0 | 00 | addi sp,zero,256 | sp = 0x100 |
| 1 | 04 | addi sp,sp,-32 | sp = 0xE0 |
| 2 | 08 | sw ra,28(sp) | M[0xFC] ← X |
| 3 | 0C | sw s0,24(sp) | M[0xF8] ← X |
| 4 | 10 | addi s0,sp,32 | s0 = 0x100 |
| 5 | 14 | sw zero,-20(s0) | a = 0 |
| 6 | 18 | sw zero,-24(s0) | sum = 0 |
| 7 | 1C | sw zero,-28(s0) | lui = 0 |

① addi sp,zero,256 : alusrc = 1, imm_ext = 0x100 → register_file[2] (sp) X → 0x100 (RAM 꼭대기)
② addi sp,sp,-32 : imm_ext = 0xFFFF_FFE0 → sp 0x100 → 0xE0 (main 스택 프레임 32B 확보)
③ sw ra,28(sp) : dwe = 1, stype = SW, daddr = 0xFC → data_ram[252] ← ra (X, 호출한 쪽이 없음)
④ sw s0,24(sp) : daddr = 0xF8 → data_ram[248] ← s0 (X)
⑤ addi s0,sp,32 : register_file[8] (s0) X → 0x100 (프레임 포인터)
⑥ sw zero,-20(s0) : imm_ext = 0xFFFF_FFEC (-20), daddr = 0xEC, dwdata = 0 → data_ram[236] = 0 (`a = 0`)
⑦ sw zero,-24(s0) : daddr = 0xE8 → data_ram[232] = 0 (`sum = 0`)
⑧ sw zero,-28(s0) : daddr = 0xE4 → data_ram[228] = 0 (`lui = 0`)

### 캡처 ② cyc 8~17 (85~185ns) : while 진입 · 조건 분기 · a = a + 1 · 인자 전달 · call — `c2_loop_call.rc`

| cyc | PC | ASM | 결과 |
|---|---|---|---|
| 8 | 20 | j .L2 | PC → 0x40 |
| 9 | 40 | lw a4,-20(s0) | a4 = 0 |
| 10 | 44 | li a5,9 | a5 = 9 |
| 11 | 48 | ble a4,a5,.L3 | taken → 0x24 |
| 12 | 24 | lw a5,-20(s0) | a5 = 0 |
| 13 | 28 | addi a5,a5,1 | a5 = 1 |
| 14 | 2C | sw a5,-20(s0) | a = 1 |
| 15 | 30 | lw a1,-24(s0) | a1 = sum = 0 |
| 16 | 34 | lw a0,-20(s0) | a0 = a = 1 |
| 17 | 38 | call adder | ra = 0x3C, PC → 0x6C |

① j .L2 (jal x0, 32) : jal = 1, imm_ext = 0x20 → PC 0x20 → 0x40 (조건 검사로 점프), rd = x0 → 링크 안 함
② lw a4,-20(s0) : daddr = 0xEC, wbsrc = 1 (메모리), drdata = 0 → register_file[14] (a4) = 0
③ li a5,9 : register_file[15] (a5) = 9
④ ble a4,a5 (bge a5,a4) : branch = 1, b_taken = 1 (9 ≥ 0), imm_ext = 0xFFFF_FFDC (-36) → PC 0x48 → 0x24
⑤ lw a5 → addi a5,a5,1 → sw a5,-20(s0) : a5 0 → 1, data_ram[236] 0 → 1 (`a = a + 1`)
⑥ lw a1,-24(s0) : drdata = 0 → register_file[11] (a1) = sum = 0 (2번째 인자)
⑦ lw a0,-20(s0) : drdata = 1 → register_file[10] (a0) = a = 1 (1번째 인자)
⑧ call adder (jal ra, 52) : jal = 1, imm_ext = 0x34, wbsrc = 4 (PC+4) → register_file[1] (ra) = 0x3C, PC 0x38 → 0x6C

### 캡처 ③ cyc 17~31 (175~325ns) : adder 함수 — `c3_adder.rc`

| cyc | PC | ASM | 결과 |
|---|---|---|---|
| 18 | 6C | addi sp,sp,-32 | sp 0xE0 → 0xC0 |
| 19 | 70 | sw ra,28(sp) | M[0xDC] ← 0x3C |
| 20 | 74 | sw s0,24(sp) | M[0xD8] ← 0x100 |
| 21 | 78 | addi s0,sp,32 | s0 = 0xE0 |
| 22 | 7C | sw a0,-20(s0) | M[0xCC] ← 1 |
| 23 | 80 | sw a1,-24(s0) | M[0xC8] ← 0 |
| 24 | 84 | lw a4,-20(s0) | a4 = 1 |
| 25 | 88 | lw a5,-24(s0) | a5 = 0 |
| 26 | 8C | add a5,a4,a5 | a5 = 1 |
| 27 | 90 | mv a0,a5 | a0 = 1 (리턴값) |
| 28 | 94 | lw ra,28(sp) | ra = 0x3C |
| 29 | 98 | lw s0,24(sp) | s0 = 0x100 |
| 30 | 9C | addi sp,sp,32 | sp = 0xE0 |
| 31 | A0 | jr ra | PC → 0x3C |

① addi sp,sp,-32 : register_file[2] (sp) 0xE0 → 0xC0 (adder 스택 프레임 생성)
② sw ra,28(sp) : daddr = 0xDC, dwdata = 0x3C → data_ram[220] = 0x3C (복귀 주소 보존)
③ sw s0,24(sp) : daddr = 0xD8, dwdata = 0x100 → data_ram[216~217] = 00, 01 (main의 s0 보존)
④ addi s0,sp,32 : register_file[8] (s0) 0x100 → 0xE0 (adder 프레임 포인터)
⑤ sw a0,-20(s0) / sw a1,-24(s0) : daddr = **0xCC / 0xC8** (main과 같은 offset인데 주소가 다름) → data_ram[204] = 1, data_ram[200] = 0
⑥ lw a4 / lw a5 : a4 = 1, a5 = 0
⑦ add a5,a4,a5 : R-type, alusrc = 0, alu_result = 1 → register_file[15] = 1
⑧ mv a0,a5 (addi a0,a5,0) : register_file[10] (a0) = 1 (리턴값은 a0로 전달)
⑨ lw ra,28(sp) / lw s0,24(sp) : drdata = 0x3C / 0x100 → ra = 0x3C, s0 0xE0 → 0x100 (main 값 복구)
⑩ addi sp,sp,32 : sp 0xC0 → 0xE0 (adder 프레임 해제)
⑪ jr ra (jalr x0,0(ra)) : jal = 1, jalr = 1 → PC = ra + 0 = 0x3C (call 다음 명령어로 복귀)

### 캡처 ④ cyc 31~35 (315~365ns) : 복귀 · sum 저장 · 다음 조건 검사 — `c4_return.rc`

| cyc | PC | ASM | 결과 |
|---|---|---|---|
| 31 | A0 | jr ra | PC → 0x3C |
| 32 | 3C | sw a0,-24(s0) | sum = 1 |
| 33 | 40 | lw a4,-20(s0) | a4 = 1 |
| 34 | 44 | li a5,9 | a5 = 9 |
| 35 | 48 | ble a4,a5 | taken → 0x24 |

① jr ra : jalr = 1 → PC 0xA0 → 0x3C
② sw a0,-24(s0) : s0 = 0x100으로 복구됐으므로 daddr = 0xE8, dwdata = a0 = 1 → data_ram[232] = 1 (`sum = adder(a, sum)`)
③ lw a4 / li a5,9 / ble : 1 ≤ 9 → b_taken = 1 → PC 0x24 (2회차 반복)

### 캡처 ⑤ cyc 0~259 (0~2610ns) : 전체 개요 (축소) — `c5_overview.rc`

① sp : 0xE0 ↔ 0xC0 왕복 10회 (adder 호출할 때마다 프레임 생성·해제)
② s0 : 0x100 ↔ 0xE0 왕복
③ data_ram[236] (a) : 0 → 1 → … → 0x0A
④ data_ram[232] (sum) : 0 → 1 → 3 → 6 → 0xA → 0xF → 0x15 → 0x1C → 0x24 → 0x2D → **0x37 (= 55)**
   - 갱신 시각 : 335, 575, 815 … 2495ns (240ns = 24사이클 간격)
⑤ b_taken : 마지막 ble (cyc 251, 2515~2525ns)에서만 0

### 캡처 ⑥ cyc 247~260 (2475~2615ns) : 마지막 복귀 · 루프 탈출 · lui 대입 · main 종료 — `c6_main_end.rc`

| cyc | PC | ASM | 결과 |
|---|---|---|---|
| 247 | A0 | jr ra | PC → 0x3C |
| 248 | 3C | sw a0,-24(s0) | sum = 0x37 |
| 249 | 40 | lw a4,-20(s0) | a4 = 0xA |
| 250 | 44 | li a5,9 | a5 = 9 |
| 251 | 48 | ble a4,a5 | **not taken** → 0x4C |
| 252 | 4C | lui a5,0x12345 | a5 = 0x12345000 |
| 253 | 50 | addi a5,a5,1656 | a5 = 0x12345678 |
| 254 | 54 | sw a5,-28(s0) | lui = 0x12345678 |
| 255 | 58 | nop | — |
| 256 | 5C | lw ra,28(sp) | ra = X |
| 257 | 60 | lw s0,24(sp) | s0 = X |
| 258 | 64 | addi sp,sp,32 | sp = 0x100 |
| 259 | 68 | jr ra | PC → X |

① sw a0,-24(s0) : dwdata = 0x37 → data_ram[232] = 0x37 (sum = 55)
② ble a4,a5 : a4 = 10 > 9 → branch = 1, **b_taken = 0** → PC 0x48 → 0x4C (PC+4, while 탈출)
③ lui a5,0x12345 : U-type, wbsrc = 2, imm_ext = 0x1234_5000 → a5 = 0x1234_5000
④ addi a5,a5,1656 : imm_ext = 0x678 → a5 = 0x1234_5678 (32bit 상수 = lui + addi)
⑤ sw a5,-28(s0) : daddr = 0xE4 → data_ram[228~231] = 78, 56, 34, 12 (**리틀엔디안**)
⑥ nop (addi x0,x0,0) : rf_we = 1이지만 rd = x0 → 변화 없음
⑦ lw ra / lw s0 : 캡처 ①에서 X를 저장했기 때문에 ra, s0 = X
⑧ addi sp,sp,32 : sp 0xE0 → 0x100 (스택 원위치)
⑨ jr ra : PC = X → 이후 instr X

> ⑨가 X인 이유 : ROM에 `main`만 있고 `main`을 부르는 시작 코드(`jal ra, main`)가 없어서 ra가 처음부터 X다. CPU 버그가 아니다. adder 복귀(ra = 0x3C)는 정상 동작하는 것으로 call/return 동작은 확인된다.
