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
    @ Negating a positive value produces its two's-complement negative.
    movs r0, #7
    rsbs r0, r0, #0
    ldr r1, =0xFFFFFFF9
    cmp r0, r1
    bne failed

    @ Negating INT_MIN leaves the bit pattern unchanged and sets overflow.
    ldr r0, =0x80000000
    rsbs r0, r0, #0
    bvc failed
    bcs failed
    ldr r1, =0x80000000
    cmp r0, r1
    bne failed

    @ CMN 0xFFFFFFFF, 1 produces zero with carry set.
    ldr r0, =0xFFFFFFFF
    movs r1, #1
    cmn r0, r1
    bne failed
    bcc failed

    @ CMN detects signed overflow for 0x7FFFFFFF + 1.
    ldr r0, =0x7FFFFFFF
    cmn r0, r1
    bvc failed
    bcs failed

passed:
    movs r0, #0
    svc #0
failed:
    movs r0, #1
    svc #0
