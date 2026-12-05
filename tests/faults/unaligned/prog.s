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
    ldr r0, =0x20000000
    movs r1, #1
    ldrh r2, [r0, r1]      @ The halfword lies in RAM but starts at an odd address.
    movs r0, #0
    svc #0x00
    .ltorg
