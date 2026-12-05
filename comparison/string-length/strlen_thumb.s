.syntax unified
.cpu cortex-m0
.thumb

.thumb_func
.global strlen
strlen:
    push {r4, r5}       @ store r4 and r5 in the stack
    movs r4, #0         @ r4 = x = 0
loop:
    ldrb r5, [r0, r4]   @ r5 = s[i]
    cmp r5, #0
    beq done
    adds r4, r4, #1     @ x++
    b loop
done:
    movs r0, r4         @ return x
    pop {r4, r5}        @ retrieve r4 and r5 from the stack
    bx lr