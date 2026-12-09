.syntax unified
.cpu cortex-m0
.thumb
.global main
.thumb_func
.section .vectors, "a"
.word 0x20040000 @ Initial stack pointer
.word main       @ Thumb reset vector

.text
.thumb_func
main:
    @ LSRS by 0
    ldr r0, =0x80000000
    movs r1, #0
    lsrs r0, r1

    ldr r2, =0x80000000
    cmp r0, r2
    bne failed

    @ LSLS by 31
    movs r0, #1
    movs r1, #31
    lsls r0, r1

    ldr r2, =0x80000000
    cmp r0, r2
    bne failed

    @ ASRS by 32
    ldr r0, =0x80000000
    movs r1, #32
    asrs r0, r1

    ldr r2, =0xFFFFFFFF
    cmp r0, r2
    bne failed

    @ LSRS by 33
    ldr r0, =0x80000000
    movs r1, #33
    lsrs r0, r1

    cmp r0, #0
    bne failed

    @ LSLS by 255
    movs r0, #1
    movs r1, #255
    lsls r0, r1

    cmp r0, #0
    bne failed


passed:
    movs r0, #0
    svc #0x00
failed:
    movs r0, #1
    svc #0x00
