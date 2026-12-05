.syntax unified
.cpu cortex-m0
.thumb
.thumb_func
.global bubbleSort

bubbleSort:
@ r0 is the starting address r1 is n 
    push {r4, r5, r6, lr}


    cmp r1, #1      @if it contains only one or zero element 
    bls done
    subs r2, r1, #1    @ r2 = n - 1

outer_loop:
    cmp r2, #0 @ If r2 == 0, jump to done
    beq done 

    movs r3, r0          @ Start at arr[0]
    movs r4, r2          @ Comparisons remaining

inner_loop:

    ldr r5, [r3]        @ r5 = arr[j]
    ldr r6, [r3, #4]    @ r6 = arr[j+1]

    cmp r5, r6
    ble no_swap     @r5<= r6

    str r5, [r3, #4]        @ r5 = arr[j+1]
    str r6, [r3]    @ r6 = arr[j]

no_swap:
    adds r3, #4      @ increment r3 by 4
    subs r4, #1     @decrement r4 by 1 

    bne inner_loop       @ Continue if r4 != 0

    subs r2, #1          @ One fewer outer pass
    b outer_loop

done:
    pop {r4, r5, r6, pc}