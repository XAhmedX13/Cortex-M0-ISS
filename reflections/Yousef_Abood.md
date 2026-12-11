# Cortex-M0 ISS – Individual Reflection

CSCE2303 – Computer Organization and Assembly Language Programming  
Yousef A. Abood · ID 900248250 · December 2026

## Problem 1 – Carry in a 64-bit sum

The first two values in our sum are `0xFFFFFFFF` and 1. Their low words add to 0 with a carry of 1. On the M0, `adds r0, r0, r3` sets the carry and `adcs r1, r4` adds it to the high word. Our RV32I loop uses three `add` instructions and one `sltu`, plus a `mv` to copy the result back. The unsigned comparison detects the carry because 0 is smaller than `0xFFFFFFFF`.

The flag saves instructions, but a pipeline must forward it to `adcs` or stall. An out-of-order core must also track which instruction produced the carry that `adcs` needs.

## Problem 3 – Three uses of the zero register

Three places in my Thumb routine `calc_range` show how I would use `x0` on RV32I.

1. To start the sum at zero, I wrote `movs r3, #0`. On RV32I, `addi t0, x0, 0` gives the same initial value because reading `x0` always gives 0.
2. To test the sign of the step, I wrote `cmp r2, #0`. Both `bgt posloop` and `blt negloop` use its flags. On RV32I, `blt a2, x0, negloop` tests the negative case directly.
3. To repeat the positive loop, I wrote `b posloop`. RV32I can use `jal x0, posloop`. Writing the return address to `x0` discards it, which is exactly what this loop needs.

## Problem 4 – Loading `0x12345678`

The project disassembly shows `ldr r0, [pc, #84]` at `0x160`. It reads the constant from the pool at `0x164 + 84 = 0x1B8`. On RV32I, `lui t0, 0x12345` gives `0x12345000`, then `addi t0, t0, 0x678` completes the value.

| Method | Bytes for one use | Instructions executed | Data reads |
|---|---|---:|---:|
| M0 literal load | 2 + 4 = 6 (before padding) | 1 | 1 word |
| RV32I upper and lower parts | 4 + 4 = 8 | 2 | 0 |

In my assembler, two loads of the same constant can share one pool word. Each load still reads that word when it executes.

## Problem 5 – Saving registers in factorial

In my factorial test, `push {r4, lr}` saves the caller’s `r4` and the return address before the recursive call. On either exit, `pop {r4, pc}` restores `r4` and returns. For one entry and one exit, Thumb fetches 2 + 2 = 4 bytes. The equivalent RV32I sequence uses two stack adjustments, two `sw`, two `lw`, and a return, so it fetches 7 × 4 = 28 bytes.

On a five-stage pipeline with one word transfer per cycle, both need at least four data-memory cycles. Thumb can finish sooner if the stack instructions issue consecutive transfers with little overhead. RV32I can also pipeline its stores and loads, so the exact cycle difference depends on the implementation.
