# Contributions

## Ahmed Mostafa (XAhmedX13)

- Implemented and refined the Thumb decoder and disassembler.
- Ported `sum_even` to Thumb and wrote the bubble-sort comparison in C, Thumb, and RV32I.
- Added instruction tests for BLX through a function pointer, LDM with the base register in the list, register-shift boundaries, and undefined instructions.
- Implemented cycle accounting in `step()` for Cortex-M0 and Cortex-M0+, including memory transfers and taken branches.

## Hazem Nasr (HazeMOONium)

- Implemented Thumb instruction execution in `step()`, including arithmetic, logic, shifts, flags, branches and calls, loads and stores, multiple transfers, and stack operations.
- Ported `count_char` to Thumb and assembled homework programs and runnable harnesses.
- Wrote arithmetic tests for addition carry, subtraction borrow, ADC and SBC, NEG, and CMN.
- Wrote the string-length comparison in C, Thumb, and RV32I. Prepared comparison builds, linked Thumb dumps, disassemblies, object files for code-size measurements, and execution traces.

## Ali Hosny (Ali-Hosny)

- Implemented the dump loader, memory map and access checks, reset, fault reporting, command-line handling, disassembly driver, and instruction tracing.
- Implemented the core SVCs and the extended SVC handlers for `CYCLES`, `RAND`, `DUMP_MEM`, `TRACE_ON`, and `TRACE_OFF`.
- Ported `population_count` to Thumb and corrected simulator behavior for register and shift operands, SP and PC handling, and extend and reverse instructions.
- Added READ boundary tests and tests for undefined-instruction, unaligned-access, and invalid-state faults.
- Wrote the comparison program that sums sixteen 64-bit integers in C, Thumb, and RV32I, and collected M0 and M0+ cycle measurements for all four comparison programs.

## Yusif Abood (YUSIFABOOD)

- Built the Python Thumb assembler, including source parsing, symbol resolution, section layout, directives, instruction encoding, literal pools, and dump and listing output.
- Added assembler encoding tests, a factorial reference dump test, and negative command-line tests.
- Ported `range_count_sum` to Thumb and wrote the recursive Fibonacci comparison in C, Thumb, and RV32I.
