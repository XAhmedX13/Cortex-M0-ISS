    .syntax unified
    .cpu cortex-m
    .thumb0

    .section .vectors, "a"
    .word 0x20040000            @ Initial stack pointer
    .word _start                @ Reset handler

    .text
    .global _start
    .thumb_func
_start:
    adr  r2, values             @ Address of the first integer
    movs r5, #16                @ Integers remaining
    movs r0, #0                 @ Sum, low word
    movs r1, #0                 @ Sum, high word

sum_loop:
    ldr  r3, [r2, #0]           @ Input low word
    ldr  r4, [r2, #4]           @ Input high word

    adds r0, r0, r3             @ Add low words and set the carry flag
    adcs r1, r4                 @ r1 = r1 + r4 + carry

    adds r2, r2, #8             @ Advance to the next integer
    subs r5, r5, #1             @ Decrement the count and set the zero flag
    bne  sum_loop               @ Repeat while the count is nonzero

    svc  #0                     @ Exit in the Cortex-M0 ISS

    .balign 4
values:
    @ Each pair is one 64-bit integer, low word first.
    .word 0xffffffff, 0, 1, 0, 3, 0, 4, 0
    .word 5, 0, 6, 0, 7, 0, 8, 0
    .word 9, 0, 10, 0, 11, 0, 12, 0
    .word 13, 0, 14, 0, 15, 0, 16, 0