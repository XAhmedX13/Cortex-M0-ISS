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
    .hword 0xde00          @ UDF #0 is outside the supported subset.
    movs r0, #0
    svc #0x00
