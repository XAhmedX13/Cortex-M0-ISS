# Cortex-M0 Instruction Set Simulator

This CSCE 2303 project is a C simulator for the course's 43-instruction ARMv6-M
Thumb subset. It loads readelf-style section dumps, disassembles code, and runs
Thumb assembly and freestanding C programs. It supports the core SVCs, Cortex-M0
and Cortex-M0+ cycle counting, and the debugging SVCs for seeded random words,
memory dumps, and trace control.

## Build and run

From the repository root on Linux or WSL, use a host C compiler:

```sh
cc -std=c11 -O2 -Wall -Wextra -Werror -o iss iss.c decoder.c disassembler.c
./iss examples/fact.dump
./iss --disasm public-tests/cp1/allinsn/prog.dump
./iss --trace trace.txt --cpu m0plus examples/fact.dump
```

| Option | Behavior |
| --- | --- |
| `--disasm` | Print the `.text` disassembly without executing the program. |
| `--trace FILE` | Write the instruction trace to a file. |
| `--max-instr N` | Stop after `N` retired instructions. The default is 100,000,000. |
| `--seed N` | Set the starting state for `RAND`. The default is 2463534242. |
| `--cpu m0\|m0plus` | Select the timing model used by `CYCLES`. The default is `m0`. |

See [BUILDING.md](BUILDING.md) for guest program templates and build instructions,
and [RUNTIME.md](RUNTIME.md) for simulator internals.

## Programs and comparison study

- [cp1-programs/](cp1-programs/) contains Thumb and RV32I versions of `count_char`,
  `sum_even`, `population_count`, and `range_count_sum`, plus their Thumb dumps.
  The first three dumps contain only `.text` and can be disassembled directly.
  To run those functions, link them with a caller and vector table using the
  assembly template in [BUILDING.md](BUILDING.md). The `range_count_sum` dump
  already includes startup code.
- [comparison/](comparison/) contains string length, bubble sort, recursive
  Fibonacci, and the sum of sixteen 64-bit integers. It includes C and assembly
  sources, compiler-generated assembly for both architectures, runnable Thumb
  dumps, and saved M0 and M0+ traces under each program's `cycles_counting/`
  directory.
- [tools/asm/](tools/asm/README.md) contains the Python Thumb assembler, which
  generates readelf-style dumps and optional listings.

## Tests

Run the public simulator suite, the original READ and fault fixtures, and the
Python assembler suite from the repository root:

```sh
python3 public-tests/run_tests.py --iss ./iss all
bash tests/read-boundary/run.sh ./iss
python3 public-tests/run_tests.py --iss ./iss ../tests/faults ../tests/instruction-edge-cases
python3 -m unittest discover tools/asm/tests
```

The public suite covers disassembly, instruction execution, faults, SVCs, cycle
timing on both cores, and trace controls. Additional fixtures live in
[tests/](tests/), including arithmetic edge cases, instruction edge cases,
[faults](tests/faults/README.md), and [READ boundaries](tests/read-boundary/README.md).

See [CONTRIBUTIONS.md](CONTRIBUTIONS.md) for each team member's work.
