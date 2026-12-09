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
    svc #0x99
