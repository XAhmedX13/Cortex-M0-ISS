# CSCE 2303 RV32I assembly for the comparison template: paste your RARS function here.
# Use only the code (no ecall-based main); the readelf pane shows the size of .text.
            .text
    .globl sum_sixteen
sum_sixteen:
    la   t0, values
    li   t1, 16
    li   a0, 0              # Sum, low word
    li   a1, 0              # Sum, high word

sum_loop:
    lw   t2, 0(t0)          # Input low word
    lw   t3, 4(t0)          # Input high word
    add  t4, a0, t2
    sltu t5, t4, a0         # Carry from the low-word addition
    mv   a0, t4
    add  a1, a1, t3
    add  a1, a1, t5
    addi t0, t0, 8
    addi t1, t1, -1
    bnez t1, sum_loop
    ret

    .data
    .align 2
values:
    # Each pair holds one 64-bit integer, low word first.
    .word 0xffffffff, 0, 1, 0, 3, 0, 4, 0
    .word 5, 0, 6, 0, 7, 0, 8, 0
    .word 9, 0, 10, 0, 11, 0, 12, 0
    .word 13, 0, 14, 0, 15, 0, 16, 0