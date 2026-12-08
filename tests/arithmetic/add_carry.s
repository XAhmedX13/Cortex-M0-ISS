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
    @ 0xFFFFFFFF + 1 wraps to zero and sets carry.
    ldr r0, =0xFFFFFFFF
    movs r1, #1
    adds r0, r1
    bne failed
    movs r2, #0
    adcs r2, r2
    cmp r2, #1
    bne failed

    @ Positive signed overflow: 0x7FFFFFFF + 1 = 0x80000000.
    ldr r0, =0x7FFFFFFF
    movs r1, #1
    adds r0, r1
    bvc failed
    bcs failed
    ldr r2, =0x80000000
    cmp r0, r2
    bne failed

    @ Negative signed overflow: 0x80000000 + 0xFFFFFFFF = 0x7FFFFFFF.
    ldr r0, =0x80000000
    ldr r1, =0xFFFFFFFF
    adds r0, r1
    bvc failed
    bcc failed
    ldr r2, =0x7FFFFFFF
    cmp r0, r2
    bne failed

passed:
    movs r0, #0
    svc #0
failed:
    movs r0, #1
    svc #0
