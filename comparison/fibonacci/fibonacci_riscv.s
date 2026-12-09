# a0 holds n on entry and F(n) on return. Benchmark: F(15) = 610.
    .text
    .globl fibonacci
fibonacci:
    sltiu t0, a0, 2
    bne   t0, zero, fib_base
    addi  sp, sp, -16
    sw    ra, 12(sp)
    sw    s0, 8(sp)
    addi  s0, a0, -2     # Keep n - 2 across the first call.
    addi  a0, a0, -1
    jal   ra, fibonacci
    mv    t0, a0
    mv    a0, s0
    mv    s0, t0         # Keep F(n - 1) across the second call.
    jal   ra, fibonacci
    add   a0, a0, s0
    lw    s0, 8(sp)
    lw    ra, 12(sp)
    addi  sp, sp, 16
fib_base:
    ret
