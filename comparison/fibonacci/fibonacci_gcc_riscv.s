	.file	"fibonacci.c"
	.option nopic
	.attribute arch, "rv32i2p1"
	.attribute unaligned_access, 0
	.attribute stack_align, 16
	.text
	.align	2
	.type	iss_exit, @function
iss_exit:
 #APP
# 16 "comparison/fibonacci/fibonacci.c" 1
	svc #0x00
1: b 1b
# 0 "" 2
 #NO_APP
	.size	iss_exit, .-iss_exit
	.align	2
	.globl	fibonacci
	.type	fibonacci, @function
fibonacci:
	addi	sp,sp,-144
	sw	s9,100(sp)
	sw	ra,140(sp)
	li	a5,1
	mv	s9,a0
	bleu	a0,a5,.L39
	addi	a5,a0,-1
	andi	a4,a5,-2
	sw	s3,124(sp)
	sub	s3,a0,a4
	sw	s0,136(sp)
	sw	s1,132(sp)
	sw	s6,112(sp)
	sw	s7,108(sp)
	mv	s0,s3
	li	s1,0
	li	s6,1
	mv	s7,a5
	beq	s9,s0,.L48
.L5:
	addi	s9,s9,-2
	sw	s8,104(sp)
	andi	a5,s9,-2
	li	s8,0
	sw	s2,128(sp)
	sw	s10,96(sp)
	sw	s4,120(sp)
	sw	s5,116(sp)
	sw	s11,92(sp)
	sub	s2,s7,a5
	mv	s10,s8
.L11:
	addi	s4,s7,-1
	beq	s7,s2,.L49
.L8:
	addi	s7,s7,-2
	andi	a5,s7,-2
	mv	a3,s1
	sub	s11,s4,a5
	li	s3,0
	mv	a4,s10
	mv	s1,s0
.L15:
	addi	s5,s4,-1
	beq	s4,s11,.L50
	addi	s4,s4,-2
	andi	a5,s4,-2
	sub	a2,s5,a5
	mv	a6,a3
	mv	a1,a4
	mv	a5,s2
	mv	a4,s11
	mv	a3,s9
	li	s10,0
	mv	s9,s7
	mv	s2,s1
	mv	s7,a2
	mv	s11,s4
	mv	a2,s3
	mv	s3,s5
.L19:
	addi	s8,s3,-1
	beq	s3,s7,.L51
	addi	s3,s3,-2
	andi	s4,s3,-2
	sub	s4,s8,s4
	mv	t4,a6
	mv	t3,a1
	mv	a7,a2
	mv	a1,s2
	mv	a2,s3
	mv	s2,s11
	li	s1,0
	mv	s11,s9
	mv	a6,s7
	mv	s3,s4
.L23:
	addi	s0,s8,-1
	beq	s8,s3,.L52
	addi	s8,s8,-2
	andi	s9,s8,-2
	sub	s9,s0,s9
	li	s4,0
	mv	s5,s9
.L27:
	addi	t1,s0,-1
	beq	s0,s5,.L53
	addi	t2,s0,-3
	addi	s0,s0,-2
	andi	a0,s0,-2
	sub	a0,t1,a0
	sw	a0,20(sp)
	li	t5,0
.L31:
	lw	a0,20(sp)
	addi	s7,t1,-1
	beq	t1,a0,.L54
	andi	a0,t2,-2
	sub	a0,s7,a0
	mv	t6,s3
	mv	t0,s5
	mv	s3,s2
	sw	a0,12(sp)
	li	s9,0
	sw	a5,16(sp)
	mv	s2,s1
	mv	s5,s0
.L35:
	lw	a5,12(sp)
	addi	s0,s7,-1
	beq	s7,a5,.L55
	mv	s1,s0
	li	a5,0
.L32:
	addi	a0,s1,-1
	sw	a3,76(sp)
	sw	t2,72(sp)
	sw	t0,68(sp)
	sw	t6,64(sp)
	sw	a6,60(sp)
	sw	a4,56(sp)
	sw	a1,52(sp)
	sw	a2,48(sp)
	sw	a5,44(sp)
	sw	t5,40(sp)
	sw	t1,36(sp)
	sw	a7,32(sp)
	sw	t3,28(sp)
	sw	t4,24(sp)
	call	fibonacci
	lw	a5,44(sp)
	addi	s1,s1,-2
	lw	t4,24(sp)
	lw	t3,28(sp)
	lw	a7,32(sp)
	lw	t1,36(sp)
	lw	t5,40(sp)
	lw	a2,48(sp)
	lw	a1,52(sp)
	lw	a4,56(sp)
	lw	a6,60(sp)
	lw	t6,64(sp)
	lw	t0,68(sp)
	lw	t2,72(sp)
	lw	a3,76(sp)
	add	a5,a5,a0
	bgtu	s1,s6,.L32
	addi	a0,s7,-3
	addi	s9,s9,-2
	andi	a0,a0,-2
	add	s9,s9,s0
	sub	s9,s9,a0
	addi	s7,s7,-2
	add	s9,a5,s9
	bne	s7,s6,.L35
	lw	a5,16(sp)
	mv	s1,s2
	mv	s0,s5
	mv	s2,s3
	mv	s5,t0
	mv	s3,t6
	addi	a0,s9,1
.L33:
	addi	t1,t1,-2
	add	t5,t5,a0
	addi	t2,t2,-2
	bne	t1,s6,.L31
	addi	s7,t5,1
.L29:
	add	s4,s4,s7
	bgtu	s0,s6,.L27
	add	s0,s4,s0
.L25:
	add	s1,s1,s0
	bgtu	s8,s6,.L23
	mv	s9,s11
	mv	s3,a2
	mv	s11,s2
	mv	s7,a6
	mv	s2,a1
	mv	a2,a7
	mv	a1,t3
	mv	a6,t4
	add	s0,s1,s8
.L21:
	add	s10,s10,s0
	bgtu	s3,s6,.L19
	mv	s5,s3
	mv	s7,s9
	mv	s4,s11
	mv	s1,s2
	mv	s11,a4
	mv	s9,a3
	mv	s3,a2
	mv	s2,a5
	mv	a4,a1
	mv	a3,a6
	add	s5,s10,s5
.L17:
	add	s3,s3,s5
	bgtu	s4,s6,.L15
	mv	s10,a4
	add	s4,s3,s4
	mv	s0,s1
	add	s10,s10,s4
	mv	s1,a3
	bgtu	s7,s6,.L11
.L57:
	add	s4,s10,s7
	add	s1,s1,s4
	bgtu	s9,s6,.L56
.L40:
	lw	s0,136(sp)
	lw	ra,140(sp)
	add	s9,s9,s1
	lw	s2,128(sp)
	lw	s1,132(sp)
	lw	s3,124(sp)
	lw	s4,120(sp)
	lw	s5,116(sp)
	lw	s6,112(sp)
	lw	s7,108(sp)
	lw	s8,104(sp)
	lw	s10,96(sp)
	lw	s11,92(sp)
	mv	a0,s9
	lw	s9,100(sp)
	addi	sp,sp,144
	jr	ra
.L53:
	add	s0,t1,s4
	j	.L25
.L54:
	add	s7,s7,t5
	j	.L29
.L55:
	mv	a0,s0
	mv	s1,s2
	mv	s0,s5
	mv	s2,s3
	lw	a5,16(sp)
	mv	s3,t6
	mv	s5,t0
	add	a0,a0,s9
	j	.L33
.L52:
	mv	s9,s11
	mv	s3,a2
	mv	s11,s2
	mv	s7,a6
	mv	s2,a1
	mv	a2,a7
	mv	a1,t3
	mv	a6,t4
	add	s0,s0,s1
	j	.L21
.L51:
	mv	s7,s9
	mv	s4,s11
	mv	s1,s2
	mv	s11,a4
	mv	s9,a3
	mv	s3,a2
	mv	s2,a5
	mv	a4,a1
	mv	a3,a6
	add	s5,s8,s10
	j	.L17
.L50:
	mv	s10,a4
	add	s4,s5,s3
	mv	s0,s1
	add	s10,s10,s4
	mv	s1,a3
	bleu	s7,s6,.L57
	addi	s4,s7,-1
	bne	s7,s2,.L8
.L49:
	add	s4,s4,s10
	add	s1,s1,s4
	bleu	s9,s6,.L40
.L56:
	addi	a5,s9,-1
	lw	s2,128(sp)
	lw	s4,120(sp)
	lw	s5,116(sp)
	lw	s8,104(sp)
	lw	s10,96(sp)
	lw	s11,92(sp)
	mv	s7,a5
	bne	s9,s0,.L5
.L48:
	add	s9,a5,s1
	lw	s0,136(sp)
	lw	s1,132(sp)
	lw	s3,124(sp)
	lw	s6,112(sp)
	lw	s7,108(sp)
.L39:
	lw	ra,140(sp)
	mv	a0,s9
	lw	s9,100(sp)
	addi	sp,sp,144
	jr	ra
	.size	fibonacci, .-fibonacci
	.align	2
	.globl	_start
	.type	_start, @function
_start:
	addi	sp,sp,-16
	lui	a5,%hi(__bss_start__)
	lui	a4,%hi(__bss_end__)
	sw	ra,12(sp)
	addi	a3,a5,%lo(__bss_start__)
	addi	a4,a4,%lo(__bss_end__)
	bgeu	a3,a4,.L59
	addi	a5,a5,%lo(__bss_start__)
.L60:
	sb	zero,0(a5)
	addi	a5,a5,1
	bne	a5,a4,.L60
.L59:
	li	a0,15
	call	fibonacci
	li	a0,0
	call	iss_exit
	.size	_start, .-_start
	.section	.text.startup,"ax",@progbits
	.align	2
	.globl	main
	.type	main, @function
main:
	addi	sp,sp,-16
	li	a0,15
	sw	ra,12(sp)
	call	fibonacci
	lw	ra,12(sp)
	li	a0,0
	addi	sp,sp,16
	jr	ra
	.size	main, .-main
	.section	.vectors,"a"
	.align	2
	.type	vectors, @object
	.size	vectors, 8
vectors:
	.word	537133056
	.word	_start
	.ident	"GCC: (13.2.0-11ubuntu1+12) 13.2.0"
