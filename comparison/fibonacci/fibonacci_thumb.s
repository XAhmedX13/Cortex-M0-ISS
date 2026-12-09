@ r0 holds n on entry and F(n) on return. Benchmark: F(15) = 610.
    .syntax unified
    .cpu cortex-m0
    .thumb
    .text
    .global fibonacci
    .thumb_func
fibonacci:
    cmp  r0, #1
    bls  fib_base
    push {r4, lr}
    subs r4, r0, #2      @ Keep n - 2 across the first call.
    subs r0, r0, #1
    bl   fibonacci
    movs r1, r0
    movs r0, r4
    movs r4, r1          @ Keep F(n - 1) across the second call.
    bl   fibonacci
    adds r0, r0, r4
    pop  {r4, pc}
fib_base:
    bx   lr
