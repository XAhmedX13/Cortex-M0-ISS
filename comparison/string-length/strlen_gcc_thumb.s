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
	.file	"strlen.c"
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
@ 10 "comparison/string-length/strlen.c" 1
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
@ 16 "comparison/string-length/strlen.c" 1
	svc #0x00
1: b 1b
@ 0 "" 2
	.thumb
	.syntax unified
	.size	iss_exit, .-iss_exit
	.align	1
	.p2align 2,,3
	.global	my_strlen
	.syntax unified
	.code	16
	.thumb_func
	.type	my_strlen, %function
my_strlen:
	@ args = 0, pretend = 0, frame = 0
	@ frame_needed = 0, uses_anonymous_args = 0
	@ link register save eliminated.
	ldrb	r3, [r0]
	cmp	r3, #0
	beq	.L7
	movs	r3, r0
.L6:
	ldrb	r2, [r3, #1]
	adds	r3, r3, #1
	cmp	r2, #0
	bne	.L6
	subs	r0, r3, r0
.L4:
	@ sp needed
	bx	lr
.L7:
	movs	r0, #0
	b	.L4
	.size	my_strlen, .-my_strlen
	.section	.rodata.str1.4,"aMS",%progbits,1
	.align	2
.LC0:
	.ascii	"It is already 3:00 AM!\000"
	.section	.text.startup,"ax",%progbits
	.align	1
	.p2align 2,,3
	.global	main
	.syntax unified
	.code	16
	.thumb_func
	.type	main, %function
main:
	@ args = 0, pretend = 0, frame = 0
	@ frame_needed = 0, uses_anonymous_args = 0
	ldr	r2, .L12
	push	{r4, lr}
	movs	r0, r2
.L10:
	ldrb	r3, [r0, #1]
	adds	r0, r0, #1
	cmp	r3, #0
	bne	.L10
	@ sp needed
	subs	r0, r0, r2
	bl	iss_puthex
	movs	r0, #0
	pop	{r4, pc}
.L13:
	.align	2
.L12:
	.word	.LC0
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
	.section	.vectors,"a"
	.align	2
	.type	vectors, %object
	.size	vectors, 8
vectors:
	.word	537133056
	.word	_start
	.ident	"GCC: (15:13.2.rel1-2) 13.2.1 20231009"
