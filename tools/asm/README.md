# Python Thumb Assembler

A standard-library Python assembler for the Cortex-M0 43-instruction course
subset. It emits the readelf-style section dumps consumed by this repository's
`iss.c` loader and disassembler. No third-party tools are required to assemble.

## Assemble

```sh
python3 tools/asm/asm.py INPUT.s -o OUTPUT.dump
python3 tools/asm/asm.py INPUT.s -o OUTPUT.dump --listing OUTPUT.lst
python3 tools/asm/asm.py INPUT.s -o OUTPUT.dump --no-ascii
python3 tools/asm/asm.py INPUT.s -o OUTPUT.dump --section-addr .text=0x100
```

Run `python3 tools/asm/asm.py --help` for the full argument list. With no `-o`,
the output path is `INPUT.dump`. `--no-ascii` omits the dump's printable-character
column. `--section-addr NAME=ADDR` overrides a section base and may be repeated.
Failed assemblies print diagnostics to stderr, exit with status 1, and leave no
output file.

## Source syntax

Source is UTF-8 text with one statement per line. Labels use `name:`. Comments
start with `@` or `//`, except inside quoted strings. Statements use a mnemonic
followed by comma-separated operands; register lists use `{r0, r2-r4, lr}`.
Numeric local labels such as `1:` and branches to `1f`/`1b` are supported.

Expressions use decimal, `0x` hexadecimal, `0b` binary, character literals such
as `'A'` and `'\n'`, symbols, the location counter `.`, parentheses, and the
operators `+`, `-`, `*`, `<<`, `>>`, `&`, and `|`. Precedence is bitwise OR,
bitwise AND, shifts, addition/subtraction, multiplication, then unary `+`/`-`.
Expressions are evaluated by the assembler's own parser; user text is never
passed to `eval` or `exec`.

## Directives

Supported directives:

- Sections: `.text`, `.data`, `.bss`, `.section NAME[,FLAGS]`, `.end`.
- Symbol declarations: `.global`, `.globl`, `.thumb_func`, `.equ`, `.set`.
- Data: `.word`, `.long`, `.4byte`, `.hword`, `.short`, `.2byte`, `.byte`,
  `.ascii`, `.asciz`, `.string`, `.space`, `.skip`, `.zero`, `.align`,
  `.balign`, `.p2align`.
- Literal pools: `.ltorg`, `.pool`.
- Accepted and ignored for GNU compatibility: `.syntax`, `.cpu`, `.arch`,
  `.thumb`, `.fpu`, `.type`, `.size`, `.file`, `.eabi_attribute`.

`.align N` and `.p2align N` align to `2**N` bytes; `.balign N` aligns to `N`
bytes. `.ascii` emits bytes exactly as quoted, while `.asciz` and `.string` add
a terminating NUL byte. `.space`, `.skip`, and `.zero` accept an optional fill
value.

Default section bases are `.vectors` at `0x00000000`, `.text` at `0x00000100`,
and `.data` at `0x20000000`. Other ROM sections follow the previous ROM section,
4-byte aligned. NOBITS sections (`.bss` or `.section name,"aw",%nobits`) are
placed after RAM sections and are omitted from the dump.

## Instructions

The supported mnemonics are:

- Arithmetic/move/compare: `movs`, `mov`, `adds`, `add`, `subs`, `sub`, `cmp`.
- Shifts: `lsls`, `lsrs`, `asrs`.
- Register data processing: `ands`, `eors`, `orrs`, `bics`, `rors`, `adcs`,
  `sbcs`, `tst`, `cmn`, `muls`, `mvns`, `rsbs`, `negs`.
- Load/store: `ldr`, `str`, `ldrh`, `strh`, `ldrb`, `strb`, `ldrsb`, `ldrsh`.
- Address/stack: `adr`, `push`, `pop`, `stm`/`stmia`, `ldm`/`ldmia`.
- Extend/reverse/misc: `sxth`, `sxtb`, `uxth`, `uxtb`, `rev`, `nop`.
- Branches/calls/SVCs: `b`, `bl`, `blx`, `bx`, `svc`, and conditional branches
  `beq`, `bne`, `bcs`/`bhs`, `bcc`/`blo`, `bmi`, `bpl`, `bvs`, `bvc`, `bhi`,
  `bls`, `bge`, `blt`, `bgt`, `ble`.

Common forms include `movs Rd,#imm`, `movs Rd,Rm`, `adds Rd,Rm,#imm`,
`adds Rd,Rm,Rn`, `subs Rd,#imm`, `cmp Rd,Rm`, `lsls Rd,Rm,#imm`,
`muls Rd,Rm,Rn`, `ldr Rd,[Rn,#imm]`, `ldr Rd,[Rn,Rm]`, `str Rd,[sp,#imm]`,
`ldr Rd,label`, `ldr Rd,=expr`, `adr Rd,label`, `push {r4,lr}`, `pop {r4,pc}`,
`stm r1!,{r0,r2}`, `ldm r1,{r0,r1}`, `b label`, `bl label`, and `svc #imm`.

`ldr Rd, =expr` and `ldr Rd, label` allocate literal-pool words. Pool entries
are de-duplicated within a section, emitted at `.ltorg`/`.pool` or the end of
input, and checked for PC-relative reach. `ldrsb` and `ldrsh` support register
offsets only. `stm` requires `Rn!`; `ldm` forbids `!` when `Rn` is in the list
and requires it when `Rn` is not. High registers (`r8`-`r12`, `sp`, `lr`, `pc`)
are only accepted in the encoding forms that allow them.

## Output

The dump is a readelf-style section dump. Each emitted section has a blank line,
a `Hex dump of section 'NAME':` header, 16-byte lines grouped as four 4-byte
little-endian words, and a trailing blank line:

```text
Hex dump of section '.text':
  0x00000100 094811df 0a2000f0 03f812df 002000df  H...............
```

Empty lines in the hex field are padded with spaces so the field stays fixed
width. With `--listing`, the listing contains address, hex bytes, source line
number and text, then a symbol table. The dump matches the repository's existing
dump files: blank lines surround each section header and data lines start with
two spaces before `0x`.

## Verify

```sh
python3 -m unittest discover tools/asm/tests -v
cc -std=c11 -O2 -Wall -Wextra -Werror -o /tmp/iss iss.c decoder.c disassembler.c
/tmp/iss --disasm OUTPUT.dump
```

The tests cover the encoding tables, factorial golden dump, and every required
negative CLI case. `tests/golden/factorial.dump` is compared byte-for-byte with
a fresh assembly of `tests/golden/factorial.s`.

Out of scope: macros, conditional assembly, `.include`, multiple input files,
ELF output, linking, Thumb-2 instructions, instructions outside the course
subset, and `bal`/`b.w` variants.
