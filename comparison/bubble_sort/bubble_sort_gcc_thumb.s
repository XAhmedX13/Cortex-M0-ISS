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
	.file	"bubble_sort.c"
	.text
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
@ 16 "comparison/bubble_sort/bubble_sort.c" 1
	svc #0x00
1: b 1b
@ 0 "" 2
	.thumb
	.syntax unified
	.size	iss_exit, .-iss_exit
	.align	1
	.p2align 2,,3
	.global	bubbleSort
	.syntax unified
	.code	16
	.thumb_func
	.type	bubbleSort, %function
bubbleSort:
	@ args = 0, pretend = 0, frame = 0
	@ frame_needed = 0, uses_anonymous_args = 0
	push	{r4, r5, lr}
	cmp	r1, #1
	ble	.L3
	movs	r5, r1
	subs	r4, r0, #4
	lsls	r3, r1, #2
	adds	r4, r4, r3
.L5:
	movs	r3, r0
	cmp	r5, #1
	ble	.L19
.L7:
	ldr	r2, [r3]
	ldr	r1, [r3, #4]
	cmp	r2, r1
	ble	.L6
	str	r1, [r3]
	str	r2, [r3, #4]
.L6:
	adds	r3, r3, #4
	cmp	r3, r4
	bne	.L7
	subs	r5, r5, #1
	subs	r4, r4, #4
	cmp	r5, #1
	bne	.L5
.L3:
	@ sp needed
	pop	{r4, r5, pc}
.L19:
	subs	r5, r5, #1
	subs	r4, r4, #4
	b	.L5
	.size	bubbleSort, .-bubbleSort
	.section	.text.startup,"ax",%progbits
	.align	1
	.p2align 2,,3
	.global	main
	.syntax unified
	.code	16
	.thumb_func
	.type	main, %function
main:
	@ args = 0, pretend = 0, frame = 40
	@ frame_needed = 0, uses_anonymous_args = 0
	push	{r4, r5, lr}
	sub	sp, sp, #44
	mov	r0, sp
	movs	r2, r0
	ldr	r3, .L21
	ldmia	r3!, {r1, r4, r5}
	stmia	r2!, {r1, r4, r5}
	ldmia	r3!, {r1, r4, r5}
	stmia	r2!, {r1, r4, r5}
	ldmia	r3!, {r1, r4, r5}
	stmia	r2!, {r1, r4, r5}
	ldr	r3, [r3]
	movs	r1, #10
	str	r3, [r2]
	bl	bubbleSort
	movs	r0, #0
	add	sp, sp, #44
	@ sp needed
	pop	{r4, r5, pc}
.L22:
	.align	2
.L21:
	.word	.LANCHOR0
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
	ldr	r3, .L27
	ldr	r2, .L27+4
	push	{r4, lr}
	cmp	r3, r2
	bcs	.L24
	movs	r1, #0
.L25:
	strb	r1, [r3]
	adds	r3, r3, #1
	cmp	r3, r2
	bne	.L25
.L24:
	bl	main
	bl	iss_exit
.L28:
	.align	2
.L27:
	.word	__bss_start__
	.word	__bss_end__
	.size	_start, .-_start
	.section	.rodata
	.align	2
	.set	.LANCHOR0,. + 0
.LC0:
	.word	1
	.word	20
	.word	0
	.word	3
	.word	6
	.word	5
	.word	9
	.word	10
	.word	2
	.word	2
	.section	.vectors,"a"
	.align	2
	.type	vectors, %object
	.size	vectors, 8
vectors:
	.word	537133056
	.word	_start
	.ident	"GCC: (15:13.2.rel1-2) 13.2.1 20231009"
