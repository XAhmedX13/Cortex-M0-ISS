    .syntax unified
    .cpu cortex-m0
    .thumb
    .section .vectors, "a"
    .word 0x20040000
    .word _start
    .text
    .thumb_func
    .global _start
_start: ldr r0, =msg
    svc #0x11
    movs r0, #10
    bl fact
    svc #0x12
    movs r0, #0
    svc #0x00
    .thumb_func
fact: push {r4, lr}
    movs r4, r0
    cmp r0, #1
    ble 1f
    subs r0, #1
    bl fact
    muls r0, r4, r0
    pop {r4, pc}
1:  movs r0, #1
    pop {r4, pc}
    .section .rodata
msg: .asciz "10! = "
