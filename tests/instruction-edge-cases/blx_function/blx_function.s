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
ldr r3, =function
blx r3
cmp r0, #33
bne failed 

passed:
    movs r0, #0
    svc #0x00
failed:
    movs r0, #1
    svc #0x00

.thumb_func
function:
movs r0, #33
bx lr
