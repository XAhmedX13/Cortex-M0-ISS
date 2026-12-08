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
    @ ADC with clear carry: 5 + 7 + 0 = 12.
    movs r3, #0
    movs r4, #1
    cmp r3, r4
    movs r0, #5
    movs r1, #7
    adcs r0, r1
    cmp r0, #12
    bne failed

    @ ADC with set carry: 5 + 7 + 1 = 13.
    cmp r3, r3
    movs r0, #5
    movs r1, #7
    adcs r0, r1
    cmp r0, #13
    bne failed

    @ SBC with clear carry subtracts an extra one: 9 - 3 - 1 = 5.
    cmp r3, r4
    movs r0, #9
    movs r1, #3
    sbcs r0, r1
    cmp r0, #5
    bne failed

    @ SBC with set carry subtracts no extra one: 9 - 3 = 6.
    cmp r3, r3
    movs r0, #9
    movs r1, #3
    sbcs r0, r1
    cmp r0, #6
    bne failed

passed:
    movs r0, #0
    svc #0
failed:
    movs r0, #1
    svc #0
