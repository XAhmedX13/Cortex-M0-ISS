	.file	"64bit_sum.c"
	.option nopic
	.attribute arch, "rv32i2p1"
	.attribute unaligned_access, 0
	.attribute stack_align, 16
	.text
	.align	2
	.type	iss_exit, @function
iss_exit:
 #APP
# 16 "comparison/16-64bit-sum/64bit_sum.c" 1
	svc #0x00
1: b 1b
# 0 "" 2
 #NO_APP
	.size	iss_exit, .-iss_exit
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
	bgeu	a3,a4,.L4
	addi	a5,a5,%lo(__bss_start__)
.L5:
	sb	zero,0(a5)
	addi	a5,a5,1
	bne	a5,a4,.L5
.L4:
	li	a0,0
	call	iss_exit
	.size	_start, .-_start
	.align	2
	.globl	sum_sixteen
	.type	sum_sixteen, @function
sum_sixteen:
	lui	a5,%hi(.LANCHOR0)
	addi	a5,a5,%lo(.LANCHOR0)
	addi	a6,a5,128
	li	a0,0
	li	a1,0
.L9:
	lw	a4,0(a5)
	lw	a2,4(a5)
	addi	a5,a5,8
	add	a4,a0,a4
	sltu	a3,a4,a0
	add	a1,a1,a2
	mv	a0,a4
	add	a1,a3,a1
	bne	a5,a6,.L9
	ret
	.size	sum_sixteen, .-sum_sixteen
	.section	.text.startup,"ax",@progbits
	.align	2
	.globl	main
	.type	main, @function
main:
	li	a0,0
	ret
	.size	main, .-main
	.section	.rodata
	.align	3
	.set	.LANCHOR0,. + 0
	.type	values.0, @object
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
	.type	vectors, @object
	.size	vectors, 8
vectors:
	.word	537133056
	.word	_start
	.ident	"GCC: (13.2.0-11ubuntu1+12) 13.2.0"
