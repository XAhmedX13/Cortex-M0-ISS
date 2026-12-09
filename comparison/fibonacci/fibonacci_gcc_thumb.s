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
	.file	"fibonacci.c"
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
@ 10 "comparison/fibonacci/fibonacci.c" 1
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
@ 16 "comparison/fibonacci/fibonacci.c" 1
	svc #0x00
1: b 1b
@ 0 "" 2
	.thumb
	.syntax unified
	.size	iss_exit, .-iss_exit
	.align	1
	.p2align 2,,3
	.global	fibonacci
	.syntax unified
	.code	16
	.thumb_func
	.type	fibonacci, %function
fibonacci:
	@ args = 0, pretend = 0, frame = 88
	@ frame_needed = 0, uses_anonymous_args = 0
	push	{r4, r5, r6, r7, lr}
	mov	lr, fp
	mov	r7, r10
	mov	r6, r9
	mov	r5, r8
	push	{r5, r6, r7, lr}
	sub	sp, sp, #92
	cmp	r0, #1
	bhi	.LCB30
	b	.L40	@long jump
.LCB30:
	subs	r3, r0, #1
	movs	r2, #1
	movs	r1, r3
	bics	r1, r2
	subs	r2, r0, r1
	mov	r10, r2
	movs	r2, #0
	mov	r9, r2
	adds	r2, r2, #1
	mov	r5, r9
	movs	r7, r0
	movs	r6, r3
	str	r2, [sp, #4]
	cmp	r7, r10
	bne	.LCB45
	b	.L49	@long jump
.LCB45:
.L6:
	subs	r7, r7, #2
	movs	r3, r7
	ldr	r2, [sp, #4]
	bics	r3, r2
	subs	r3, r6, r3
	str	r3, [sp, #84]
	movs	r3, #0
	mov	r8, r3
	mov	r3, r10
	movs	r2, r6
	str	r3, [sp, #48]
	movs	r3, r7
	movs	r6, r5
	mov	r7, r8
	movs	r5, r2
	mov	r8, r3
.L12:
	ldr	r3, [sp, #84]
	subs	r4, r5, #1
	cmp	r5, r3
	bne	.LCB70
	b	.L50	@long jump
.LCB70:
.L9:
	subs	r5, r5, #2
	movs	r3, r5
	ldr	r2, [sp, #4]
	str	r7, [sp, #52]
	bics	r3, r2
	movs	r2, #0
	mov	r9, r2
	subs	r3, r4, r3
	str	r3, [sp, #80]
	str	r5, [sp, #56]
.L16:
	ldr	r3, [sp, #80]
	subs	r5, r4, #1
	cmp	r4, r3
	bne	.LCB87
	b	.L51	@long jump
.LCB87:
	subs	r4, r4, #2
	movs	r1, r4
	ldr	r3, [sp, #4]
	mov	r10, r8
	bics	r1, r3
	subs	r3, r5, r1
	movs	r1, #0
	str	r3, [sp, #76]
	mov	r3, r9
	str	r6, [sp, #60]
	mov	r8, r1
	movs	r6, r5
	str	r3, [sp, #64]
	str	r4, [sp, #68]
.L20:
	ldr	r3, [sp, #76]
	subs	r4, r6, #1
	cmp	r6, r3
	bne	.LCB107
	b	.L52	@long jump
.LCB107:
	subs	r6, r6, #2
	movs	r5, r6
	ldr	r3, [sp, #4]
	bics	r5, r3
	subs	r3, r4, r5
	str	r3, [sp, #36]
	movs	r3, #0
	mov	r9, r3
	mov	r3, r8
	mov	r8, r6
	mov	r6, r9
	str	r3, [sp, #72]
.L24:
	ldr	r3, [sp, #36]
	subs	r7, r4, #1
	cmp	r4, r3
	bne	.LCB125
	b	.L53	@long jump
.LCB125:
	movs	r5, #0
	subs	r4, r4, #2
	movs	r3, r4
	mov	ip, r5
	mov	r9, r4
	ldr	r2, [sp, #4]
	bics	r3, r2
	subs	r3, r7, r3
	str	r3, [sp, #32]
.L28:
	ldr	r3, [sp, #32]
	subs	r4, r7, #1
	cmp	r7, r3
	bne	.LCB140
	b	.L54	@long jump
.LCB140:
	subs	r3, r7, #3
	subs	r7, r7, #2
	str	r3, [sp, #16]
	movs	r3, r7
	ldr	r2, [sp, #4]
	bics	r3, r2
	subs	r3, r4, r3
	str	r3, [sp, #44]
	movs	r3, #0
	str	r3, [sp, #8]
.L32:
	ldr	r3, [sp, #44]
	subs	r5, r4, #1
	cmp	r4, r3
	beq	.L55
	ldr	r3, [sp, #16]
	ldr	r2, [sp, #4]
	str	r4, [sp, #40]
	bics	r3, r2
	subs	r3, r5, r3
	str	r3, [sp, #24]
	movs	r3, #0
	movs	r4, r5
	mov	r5, ip
	str	r3, [sp, #12]
.L36:
	subs	r3, r4, #1
	mov	fp, r3
	ldr	r3, [sp, #24]
	cmp	r4, r3
	beq	.L56
	mov	r3, fp
	str	r3, [sp, #28]
	movs	r3, #0
	str	r3, [sp, #20]
.L33:
	ldr	r3, [sp, #28]
	subs	r0, r3, #1
	bl	fibonacci
	ldr	r2, [sp, #20]
	ldr	r3, [sp, #28]
	mov	ip, r2
	add	ip, ip, r0
	mov	r2, ip
	subs	r3, r3, #2
	str	r3, [sp, #28]
	str	r2, [sp, #20]
	cmp	r3, #1
	bhi	.L33
	ldr	r3, [sp, #12]
	subs	r2, r4, #3
	lsrs	r2, r2, #1
	subs	r3, r3, #2
	lsls	r2, r2, #1
	add	r3, r3, fp
	subs	r3, r3, r2
	ldr	r2, [sp, #20]
	subs	r4, r4, #2
	mov	ip, r2
	add	ip, ip, r3
	mov	r3, ip
	str	r3, [sp, #12]
	cmp	r4, #1
	bne	.L36
	mov	ip, r5
	ldr	r3, [sp, #12]
	ldr	r4, [sp, #40]
	adds	r3, r3, #1
.L34:
	ldr	r2, [sp, #8]
	subs	r4, r4, #2
	mov	fp, r2
	add	fp, fp, r3
	mov	r3, fp
	str	r3, [sp, #8]
	ldr	r3, [sp, #16]
	subs	r3, r3, #2
	str	r3, [sp, #16]
	cmp	r4, #1
	bne	.L32
	ldr	r3, [sp, #8]
	adds	r3, r3, #1
.L30:
	add	ip, ip, r3
	cmp	r7, #1
	bhi	.L28
	mov	r5, ip
	mov	r4, r9
	adds	r5, r5, r7
.L26:
	adds	r6, r6, r5
	cmp	r4, #1
	bhi	.L24
	ldr	r3, [sp, #72]
	mov	r9, r6
	mov	r6, r8
	mov	r8, r3
	add	r4, r4, r9
.L22:
	add	r8, r8, r4
	cmp	r6, #1
	bls	.LCB253
	b	.L20	@long jump
.LCB253:
	ldr	r3, [sp, #64]
	mov	r1, r8
	movs	r5, r6
	mov	r9, r3
	mov	r8, r10
	ldr	r4, [sp, #68]
	ldr	r6, [sp, #60]
	adds	r1, r1, r5
.L18:
	add	r9, r9, r1
	cmp	r4, #1
	bls	.LCB266
	b	.L16	@long jump
.LCB266:
	mov	r2, r9
	ldr	r7, [sp, #52]
	ldr	r5, [sp, #56]
	adds	r2, r2, r4
	adds	r7, r7, r2
	cmp	r5, #1
	bls	.LCB273
	b	.L12	@long jump
.LCB273:
.L58:
	ldr	r3, [sp, #48]
	movs	r2, r5
	mov	r10, r3
	mov	r3, r8
	mov	r8, r7
	movs	r7, r3
	movs	r3, r2
	movs	r5, r6
	add	r3, r3, r8
	adds	r5, r5, r3
	cmp	r7, #1
	bhi	.L57
.L41:
	mov	r9, r5
	movs	r0, r7
	add	r0, r0, r9
	b	.L40
.L54:
	mov	r3, r9
	mov	r5, ip
	mov	r9, r4
	movs	r4, r3
	add	r5, r5, r9
	b	.L26
.L55:
	ldr	r3, [sp, #8]
	adds	r3, r5, r3
	b	.L30
.L56:
	ldr	r2, [sp, #12]
	mov	r3, fp
	mov	fp, r2
	mov	ip, r5
	ldr	r4, [sp, #40]
	add	r3, r3, fp
	b	.L34
.L53:
	mov	r9, r6
	movs	r4, r7
	ldr	r3, [sp, #72]
	mov	r6, r8
	add	r4, r4, r9
	mov	r8, r3
	b	.L22
.L52:
	mov	r1, r8
	movs	r7, r4
	ldr	r3, [sp, #64]
	mov	r8, r10
	mov	r9, r3
	ldr	r6, [sp, #60]
	ldr	r4, [sp, #68]
	adds	r1, r7, r1
	b	.L18
.L51:
	movs	r3, r5
	mov	r2, r9
	ldr	r7, [sp, #52]
	ldr	r5, [sp, #56]
	adds	r2, r3, r2
	adds	r7, r7, r2
	cmp	r5, #1
	bls	.L58
	ldr	r3, [sp, #84]
	subs	r4, r5, #1
	cmp	r5, r3
	beq	.LCB356
	b	.L9	@long jump
.LCB356:
.L50:
	ldr	r2, [sp, #48]
	movs	r3, r4
	mov	r10, r2
	mov	r2, r8
	mov	r8, r7
	movs	r5, r6
	add	r3, r3, r8
	movs	r7, r2
	adds	r5, r5, r3
	cmp	r7, #1
	bls	.L41
.L57:
	subs	r3, r7, #1
	movs	r6, r3
	cmp	r7, r10
	beq	.LCB374
	b	.L6	@long jump
.LCB374:
.L49:
	mov	r9, r5
	add	r3, r3, r9
	movs	r0, r3
.L40:
	add	sp, sp, #92
	@ sp needed
	pop	{r4, r5, r6, r7}
	mov	fp, r7
	mov	r10, r6
	mov	r9, r5
	mov	r8, r4
	pop	{r4, r5, r6, r7, pc}
	.size	fibonacci, .-fibonacci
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
	push	{r4, lr}
	movs	r0, #15
	@ sp needed
	bl	fibonacci
	bl	iss_puthex
	movs	r0, #0
	pop	{r4, pc}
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
	ldr	r3, .L64
	ldr	r2, .L64+4
	push	{r4, lr}
	cmp	r3, r2
	bcs	.L61
	movs	r1, #0
.L62:
	strb	r1, [r3]
	adds	r3, r3, #1
	cmp	r3, r2
	bne	.L62
.L61:
	bl	main
	bl	iss_exit
.L65:
	.align	2
.L64:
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
