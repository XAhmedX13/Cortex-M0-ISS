.syntax unified
.cpu cortex-m0
.thumb
.section .vectors, "a"
.word 0x20040000
.word _start
.text
.global _start
.thumb_func
_start:
    @ 0 - 1 wraps to 0xFFFFFFFF and clears carry (borrow).
    movs r0, #0
    movs r1, #1
    subs r0, r1
    bcs failed
    ldr r2, =0xFFFFFFFF
    cmp r0, r2
    bne failed

    @ Equal operands produce zero and set carry (no borrow).
    movs r0, #1
    subs r0, r0
    bcc failed
    bne failed

    @ 0x80000000 - 1 overflows signed arithmetic, without an unsigned borrow.
    ldr r0, =0x80000000
    movs r1, #1
    subs r0, r1
    bvc failed
    bcc failed
    ldr r2, =0x7FFFFFFF
    cmp r0, r2
    bne failed

    @ 0x7FFFFFFF - 0xFFFFFFFF overflows and borrows.
    ldr r0, =0x7FFFFFFF
    ldr r1, =0xFFFFFFFF
    subs r0, r1
    bvc failed
    bcs failed
    ldr r2, =0x80000000
    cmp r0, r2
    bne failed

passed:
    movs r0, #0
    svc #0
failed:
    movs r0, #1
    svc #0
