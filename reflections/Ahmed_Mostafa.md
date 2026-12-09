# Reflection

Ahmed Mostafa

## Q1

On Cortex-M0, for 64 bit addition, the numbers are split into two 32 bit parts. The addition is produced by adds r0, r0, r2 for the lower part and then adcs r1, r3 for the upper part (Here r1-r0 contain the first number and r3-r2 contain the second number and the answer is returned in r1-r0).

In RV32I there are no carry flags so the carry must be calculated explicitly using SLTU then another addition. Making ARM version shorter with 2 instructions only compared to four in RV32I. (add a0, a0, a2 sltu t0, a0, a2 add a1, a1, a3 add a1, a1, t0).

The carry flag is useful as it reduces the number of instructions but it creates dependency between instructions as adcs must use the flag produced by adds. In a pipelined processor, this may cause delay if the flag is not ready and it limits instruction scheduling. RV32I avoids this by keeping the carry in a normal register making dependencies more explicit to the processor.

## Q3

In RV32I, x0 is used in addi t0, x0, 0 to initialize t0 to zero, in ARM sum_even code, movs r2, #0 and movs r3, #0 for the same purpose. Another use of x0 is to compare register with zero such as beq, t0, x0, done. In Thumb, we use cmp r3, #0 then beq done, which checks the zero flags. Another example is jal, x0, outer_loop to branch without storing a return address. While in arm, i used b loop. So Thumb handles these cases using immediate, condition, and direct branches instead of using a zero register.

## Q4

In Thumb, loading 0x12345678 we can do it using one ldr instruction which reads the value from a literal pool. The instruction is 2 bytes and the constant itself is 4 bytes so the total is 6 bytes and it requires one memory read. While in RV32I, lui loads 0x12345 and addi adds 0x678 to get the value we wanted. Those are 2\*4 =8 bytes but without an extra memory read. So Thumb uses fewer instructions and takes less space while RV32I avoids the additional memory access. (Example from ldm base test : ldr r3, =0x11223344)

## Q5

In my ARM bubble sort, I used push {r4, r5, r6, lr} at the beginning and pop {r4, r5, r6, pc} before returning, which takes 2\*2 bytes. While in RV32I, saving and restoring the same number of registers would require separate sw and lw instructions along with stack pointer updates and return. This is 11 instructions which are 44 bytes. In our Cortex model, it uses 5 cycles for push and 7 for pop including the branch penalty so the total is 12 cycles. While in Riscv, an ideal five stage pipeline is N+4 so it is 11+4= 15 before considering branch penalties. Therefore Thumb is smaller and faster under these simplified assumptions but the actual performance depends on the pipeline and memory behaviour.
