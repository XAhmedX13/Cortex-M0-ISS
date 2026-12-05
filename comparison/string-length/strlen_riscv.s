.text
.globl strlen
strlen:
    addi sp, sp, -4     # reserve space in the stack for s0
    sw s0, 0(sp)        # store s0 in the stack
    li s0, 0            # s0 = x = 0
loop:
    add t0, a0, s0      # t0 = address of s[i]
    lbu t0, 0(t0)       # t0 = s[i]
    beq t0, zero, done  # end the loop when s[i] = '\0'
    addi s0, s0, 1      # x++
    j loop
done:
    mv a0, s0           # return x
    lw s0, 0(sp)        # retrieve s0
    addi sp, sp, 4
    ret