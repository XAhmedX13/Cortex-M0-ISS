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

ldr r0, =values @ 

ldmia r0, {r0, r2, r5} 

ldr r3, =0x11223344
cmp r0, r3
bne failed

ldr r3, =0x55667788
cmp r2, r3
bne failed

ldr r3, =0x12345678
cmp r5, r3
bne failed

passed:
    movs r0, #0
    svc #0x00

failed:
    movs r0, #1
    svc #0x00


.data
.align 2
values:
    .word 0x11223344
    .word 0x55667788
    .word 0x12345678
