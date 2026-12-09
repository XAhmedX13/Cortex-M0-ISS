	.cpu cortex-m0
	.arch armv6s-m
	.fpu softvfp
	.eabi_attribute 20, 1
	.eabi_attribute 21, 1
	.eabi_attribute 23, 3
	.eabi_attribute 24, 1
	.eabi_attribute 25, 1
	.eabi_attribute 26, 1
	.eabi_attribute 30, 2
	.eabi_attribute 34, 0
	.eabi_attribute 18, 4
	.file	"64bit_sum.c"
	.text
	.align	1
	.p2align 2,,3
	.syntax unified
	.code	16
	.thumb_func
	.type	iss_puthex, %function
iss_puthex:
	@ Naked Function: prologue and epilogue provided by programmer.
	@ args = 0, pretend = 0, frame = 0
	@ frame_needed = 0, uses_anonymous_args = 0
	.syntax divided
@ 10 "comparison/16-64bit-sum/64bit_sum.c" 1
	svc #0x13
 bx lr
@ 0 "" 2
	.thumb
	.syntax unified
	.size	iss_puthex, .-iss_puthex
	.align	1
	.p2align 2,,3
	.syntax unified
	.code	16
	.thumb_func
	.type	iss_exit, %function
iss_exit:
	@ Naked Function: prologue and epilogue provided by programmer.
	@ Volatile: function does not return.
	@ args = 0, pretend = 0, frame = 0
	@ frame_needed = 0, uses_anonymous_args = 0
	.syntax divided
@ 16 "comparison/16-64bit-sum/64bit_sum.c" 1
	svc #0x00
1: b 1b
@ 0 "" 2
	.thumb
	.syntax unified
	.size	iss_exit, .-iss_exit
	.align	1
	.p2align 2,,3
	.global	sum_sixteen
	.syntax unified
	.code	16
	.thumb_func
	.type	sum_sixteen, %function
sum_sixteen:
	@ args = 0, pretend = 0, frame = 0
	@ frame_needed = 0, uses_anonymous_args = 0
	ldr	r3, .L7
	movs	r0, #0
	movs	r2, r3
	movs	r1, #0
	push	{r4, r5, lr}
	adds	r2, r2, #128
.L5:
	ldmia	r3!, {r4, r5}
	adds	r0, r0, r4
	adcs	r1, r1, r5
	cmp	r3, r2
	bne	.L5
	@ sp needed
	pop	{r4, r5, pc}
.L8:
	.align	2
.L7:
	.word	values.0
	.size	sum_sixteen, .-sum_sixteen
	.section	.text.startup,"ax",%progbits
	.align	1
	.p2align 2,,3
	.global	main
	.syntax unified
	.code	16
	.thumb_func
	.type	main, %function
main:
	main:
    push    {r4, r5, r6, lr}

    svc     #0x31              @ First CYCLES sample
    movs    r4, r0             @ Save low 32 bits of the counter
    bl      sum_sixteen
    movs    r5, r0             @ Save sum low word
    movs    r6, r1             @ Save sum high word
    svc     #0x31              @ Second CYCLES sample

    subs    r0, r0, r4         @ Raw cycle delta
    bl      iss_puthex
    movs    r0, #10
    svc     #0x10              @ Print newline

    movs    r0, r6
    bl      iss_puthex         @ Sum high word
    movs    r0, #32
    svc     #0x10              @ Print space
    movs    r0, r5
    bl      iss_puthex         @ Sum low word
    movs    r0, #10
    svc     #0x10              @ Print newline

    movs    r0, #0
    pop     {r4, r5, r6, pc}
    .size   main, .-main
.L10:
	ldmia	r3!, {r0, r1}
	adds	r4, r4, r0
	adcs	r5, r5, r1
	cmp	r3, r2
	bne	.L10
	movs	r0, r5
	@ sp needed
	bl	iss_puthex
	movs	r0, r4
	bl	iss_puthex
	movs	r0, #0
	pop	{r4, r5, r6, pc}
.L13:
	.align	2
.L12:
	.word	values.0
	.size	main, .-main
	.text
	.align	1
	.p2align 2,,3
	.global	_start
	.syntax unified
	.code	16
	.thumb_func
	.type	_start, %function
_start:
	@ Volatile: function does not return.
	@ args = 0, pretend = 0, frame = 0
	@ frame_needed = 0, uses_anonymous_args = 0
	ldr	r3, .L18
	ldr	r2, .L18+4
	push	{r4, lr}
	cmp	r3, r2
	bcs	.L15
	movs	r1, #0
.L16:
	strb	r1, [r3]
	adds	r3, r3, #1
	cmp	r3, r2
	bne	.L16
.L15:
	bl	main
	bl	iss_exit
.L19:
	.align	2
.L18:
	.word	__bss_start__
	.word	__bss_end__
	.size	_start, .-_start
	.section	.rodata
	.align	3
	.type	values.0, %object
	.size	values.0, 128
values.0:
	.word	-1
	.word	0
	.word	1
	.word	0
	.word	3
	.word	0
	.word	4
	.word	0
	.word	5
	.word	0
	.word	6
	.word	0
	.word	7
	.word	0
	.word	8
	.word	0
	.word	9
	.word	0
	.word	10
	.word	0
	.word	11
	.word	0
	.word	12
	.word	0
	.word	13
	.word	0
	.word	14
	.word	0
	.word	15
	.word	0
	.word	16
	.word	0
	.section	.vectors,"a"
	.align	2
	.type	vectors, %object
	.size	vectors, 8
vectors:
	.word	537133056
	.word	_start
	.ident	"GCC: (15:13.2.rel1-2) 13.2.1 20231009"
