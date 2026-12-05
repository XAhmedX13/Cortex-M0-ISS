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
    adr r0, target         @ The target address has bit 0 clear.
    blx r0
target:
    movs r0, #0
    svc #0x00
