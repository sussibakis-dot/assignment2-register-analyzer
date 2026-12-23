# Register and Memory Operations Analyzer

This NASM x86-64 program shows how register width changes a value, how five array reads use different addresses, and how arithmetic and logic affect flags. Results stay in registers and memory, so the console is blank.

## Build and run

1. In SASM settings select NASM and x64, with the standard Windows 64-bit assembler and linker settings.
2. Open [src/register_analyzer.asm](src/register_analyzer.asm). Choose Build, then Run. The program returns 0.
3. For inspection, click the gutter beside the lines below and start debugging. Open the register and memory views. Continue to each stop. A breakpoint pauses **before** its line executes.
4. Read RAX in hexadecimal and check EFLAGS after each arithmetic instruction. At line 76, inspect the five qwords starting at `direct` and the four bytes starting at `and_result`.

The screenshots below show the SASM register and flag values. The separate [execution trace](docs/trace.txt) shows the same instructions running in Unicorn, including the final memory values. Addresses and unrelated flag bits can differ between runs.

| Stop at line | What to inspect |
|---|---|
| 27, 31, 34 | RIP, RSP, register loads and the original variables |
| 35, 36, 37, 39 | RAX before and after each smaller write |
| 43, 46, 50, 52, 54, 56 | Immediate values, array base, selected elements and five stored qwords |
| 58, 60, 63 | Capture RAX and RFLAGS (often shown as EFLAGS) at each stop |
| 65, 68, 71, 74 | Low byte of RAX after each logic instruction |
| 76, 77 | Four stored bytes and RSP before and after POP |

## Register organization

General-purpose registers hold numbers, addresses and intermediate results. Each row below shows overlapping parts of one register. The last two columns split the low 16 bits into two bytes.

| 64 bits | Low 32 | Low 16 | Bits 15–8 | Bits 7–0 |
|---|---|---|---|---|
| RAX | EAX | AX | AH | AL |
| RBX | EBX | BX | BH | BL |
| RCX | ECX | CX | CH | CL |
| RDX | EDX | DX | DH | DL |

The first three loads give RAX = 100, RBX = 250 and RCX = 500. Loading AL changes 100 (0x64) to 0x3A. DX becomes 0x1234, so DH = 0x12 and DL = 0x34. At that point BX = 0x00FA and CX = 0x01F4, so CH = 1 and CL = 0xF4.

| Write | RAX | EAX | AX | AH | AL |
|---|---|---|---|---|---|
| Initial | 123456789ABCDEF0 | 9ABCDEF0 | DEF0 | DE | F0 |
| AL ← 55 | 123456789ABCDE55 | 9ABCDE55 | DE55 | DE | 55 |
| AX ← 1122 | 123456789ABC1122 | 9ABC1122 | 1122 | 11 | 22 |
| EAX ← AABBCCDD | 00000000AABBCCDD | AABBCCDD | CCDD | CC | DD |

All entries are hexadecimal. Byte and word writes preserve higher bits. In 64-bit mode x86 defines a 32-bit general register write to zero-extend its result. This lets the processor determine all of RAX without reading its previous upper half.

| Register | Role |
|---|---|
| RIP | Points to the next instruction. In straight-line code it advances by the instruction length. A jump or return can redirect it. |
| RFLAGS | Holds status and control bits, including the four arithmetic flags below. |
| RSP | Points to the top of the stack. Saving RBX lowers RSP by 8 bytes and restoring it raises RSP by 8. |
| RBP | General-purpose register often used as a stable reference for a stack frame. |
| CS | Selects the code segment and helps determine execution mode. |
| DS | Default segment for most data accesses. |
| SS | Stack segment for stack operations. |
| ES | Extra data segment traditionally used for string destinations. |

In 64-bit mode DS, SS and ES use a zero base. The program leaves segment registers alone. In the trace RIP advances from 0x10002D to 0x10002F for the two-byte AL write. RSP stays at 0x10EA58 until POP restores 0x10EA60.

### RAX after each write

| Experiment | SASM capture |
|---|---|
| Initial value | ![Initial value](docs/screenshots/rax.png) |
| After writing AL | ![After writing AL](docs/screenshots/al.png) |
| After writing AX | ![After writing AX](docs/screenshots/ax.png) |
| After writing EAX | ![After writing EAX](docs/screenshots/eax.png) |

## Addressing modes

NASM puts the destination first. In `mov rax, rbx`, RBX supplies its current value, 250, to RAX. In `mov rcx, 100` and `mov rdx, 0x1234`, the sources are constants encoded in the instructions. RCX and RDX receive those constants.

The array contains 10, 20, 30, 40 and 50. LEA puts the address of the first element in RBX. Brackets on a MOV read or write memory. The effective address is **base + index × scale + displacement**. RCX holds index 2 and each qword takes 8 bytes.

| Access | Operand | Byte offset | Stored result |
|---|---|---:|---|
| Direct label, RIP-relative encoding | `[numbers]` | 0 | direct = 10 |
| Register indirect | `[rbx]` | 0 | indirect = 10 |
| Displacement | `[rbx + 8]` | 8 | second = 20 |
| Base and scaled index | `[rbx + rcx*8]` | 16 | third = 30 |
| Index plus displacement | `[rbx + rcx*8 + 16]` | 32 | fifth = 50 |

For example, the trace gives RBX = 0x100100. Adding 2 × 8 + 16 bytes reaches 0x100120, where the fifth value is 50.

### Array values in RAX

| Experiment | SASM capture |
|---|---|
| Label, 10 | ![Label, 10](docs/screenshots/direct.png) |
| Register indirect, 10 | ![Register indirect, 10](docs/screenshots/indirect.png) |
| Second element, 20 | ![Second element, 20](docs/screenshots/second.png) |
| Third element, 30 | ![Third element, 30](docs/screenshots/third.png) |
| Fifth element, 50 | ![Fifth element, 50](docs/screenshots/fifth.png) |

## Processor flags

| Operation | Result | ZF | CF | SF | OF |
|---|---|---:|---:|---:|---:|
| 25 − 25 | RAX = 0 | 1 | 0 | 0 | 0 |
| 3 − 5 | AX = 0xFFFE | 0 | 1 | 1 | 0 |
| 127 + 1 | AL = 0x80 | 0 | 0 | 1 | 1 |

- **ZF** detects zero. Subtracting equal numbers leaves every result bit clear.
- **CF** records unsigned carry or borrow. Subtracting 5 from 3 needs a borrow and wraps to 65534 in 16 bits.
- **SF** copies the top bit of the selected width. Bit 15 of 0xFFFE is 1. The signed result is −2, which fits in 16 bits.
- **OF** detects signed overflow. An 8-bit signed value ends at 127. Adding one produces 0x80, interpreted as −128. Unsigned 128 fits in a byte, so CF stays clear.

MOV preserves these flags. The final XOR changes them, so inspecting only the end would miss the arithmetic results.

### EFLAGS after arithmetic

| Experiment | SASM capture |
|---|---|
| 25 - 25, 0x246 | ![25 - 25, 0x246](docs/screenshots/zf.png) |
| 3 - 5, 0x293 | ![3 - 5, 0x293](docs/screenshots/cf_sf.png) |
| 127 + 1, 0xA92 | ![127 + 1, 0xA92](docs/screenshots/of.png) |

## Bitwise operations

Bits are numbered from 0 at the right. Each instruction works on AL, so only eight bits participate.

| Operation | A | B | Result | Set bits |
|---|---|---|---|---|
| AND | 0x3C · 00111100 | 0x0F · 00001111 | 0x0C · 00001100 | 2, 3 |
| OR | 0x3C · 00111100 | 0x0F · 00001111 | 0x3F · 00111111 | 0–5 |
| XOR | 0x3C · 00111100 | 0x0F · 00001111 | 0x33 · 00110011 | 0, 1, 4, 5 |
| NOT | 0x3C · 00111100 | — | 0xC3 · 11000011 | 0, 1, 6, 7 |

AND keeps shared ones. OR keeps a one from either input. XOR marks positions where the inputs differ. NOT flips every bit of A. The x86 definition of NOT leaves flags unchanged, so earlier conditions survive the inversion. AND, OR and XOR clear CF and OF and update ZF and SF from the result.

### Bitwise results in the low byte

| Experiment | SASM capture |
|---|---|
| AND, AL = 0x0C | ![AND, AL = 0x0C](docs/screenshots/and.png) |
| OR, AL = 0x3F | ![OR, AL = 0x3F](docs/screenshots/or.png) |
| XOR, AL = 0x33 | ![XOR, AL = 0x33](docs/screenshots/xor.png) |
| NOT, AL = 0xC3 | ![NOT, AL = 0xC3](docs/screenshots/not.png) |

The last two hexadecimal digits show AL. The FF in AH remains from the 16-bit subtraction. The four stored bytes are `0C 3F 33 C3`.

## Reflection

The easiest mistake in this experiment was reading the whole register after a byte operation. After adding one to 127, the trace shows 0xFF80 in AX. The FF came from the previous subtraction. Looking at AL alone explains why the result is 0x80 and why bit 7 determines the sign.

The array example made the difference between an index and a byte offset clear. The fifth value is four positions away but 32 bytes from the start. Flags let a program branch on zero or detect overflow without saving another result. The same bit operations can check permissions with AND, enable options with OR, toggle switches with XOR and invert a mask with NOT.

