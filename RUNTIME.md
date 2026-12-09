# Runtime integration

The root-level `iss.c` is the simulator entry point. See [README.md](README.md)
for build, run, and test commands.

## Interfaces

- `load_dump()` populates ROM and RAM. `text_start` and the exclusive
  `text_end` describe the loaded `.text` extent. `--disasm` calls `decode()`
  and `disassemble()` without resetting or executing the machine. A final
  complete halfword that resembles a wide prefix is printed as `.short` if
  the second halfword is missing from `.text`. Execution fetches the second
  halfword normally.
- During `step()`, `r[15]` holds the current instruction address. PC operands
  read that address plus four. Branches set local `next`, and the shared
  retirement path updates `r[15]`. Reset and instruction writes to SP clear
  its bottom two bits.
- `read_mem(addr, size)` and `write_mem(addr, value, size)` handle 1-, 2-, and
  4-byte data accesses. They check alignment before mapping and protection.
  Instruction writes through `write_mem` are captured for tracing, including
  writes that leave the value unchanged.
- `fetch_halfword()` reports the attempted address if a fetch fails.
  Instruction faults report the current instruction address and exit with
  status 255 before retirement or trace output.
- The shared end of `step()` updates the PC, increments `instret`, writes the
  trace, and adds the instruction's cycles to the total. Each retired
  instruction costs one cycle, plus one per data transfer, the taken-branch
  penalty where applicable, and one extra for BL. The branch penalty is two
  cycles on M0 and one on M0+.
- `svc()` preserves flags. `INSTRET` and `CYCLES` return 64-bit counts in
  `r0` (low) and `r1` (high), including the current SVC. Every SVC costs one
  cycle, and service memory writes are excluded from the instruction trace.
  `EXIT` requests termination after retirement.
- The trace logs changed r0-r12, SP, and LR, followed by address-sorted memory
  writes and NZCV. BL encodings print the first halfword first. With
  `--trace FILE`, `TRACE_ON` includes its own line and `TRACE_OFF` omits its
  own line. Without a trace file, both services produce no trace output.
