# Section 3 fault tests

The programs take no input. Each produces empty stdout, one fault line on
stderr, and exit status 255.

| Test | Trigger | Expected stderr | Retired instructions |
| --- | --- | --- | ---: |
| `undefined` | `UDF #0`, an encoding outside the supported subset | `FAULT UNDEFINED at pc=0x00000100` | 0 |
| `unaligned` | Halfword load from `0x20000001` in RAM | `FAULT UNALIGNED at pc=0x00000104` | 2 |
| `invstate` | `BLX` to an even address in ROM | `FAULT INVSTATE at pc=0x00000102` | 1 |

The [READ out-boundary test](../read-boundary/README.md) covers `BUS`.

## Build and run

From the repository root, use the checked-in dumps with the public test runner.

```sh
gcc -std=c11 -O2 -Wall -Wextra -Werror -o /tmp/fault-iss iss.c decoder.c disassembler.c
python3 public-tests/run_tests.py --iss /tmp/fault-iss ../tests/faults
```

To rebuild the dumps with the repository assembler, run:

```sh
for name in undefined unaligned invstate; do
    dir="tests/faults/$name"
    python3 tools/asm/asm.py "$dir/prog.s" -o "$dir/prog.dump" --no-ascii
done
```

## Reference verification

The bundled refiss v1.1 produced the expected stdout, stderr, and exit status
for all three programs. Its traces are saved as `expected.trace` and end before
the faulting instruction. The observed results agree with handout section 3 for
these cases.
