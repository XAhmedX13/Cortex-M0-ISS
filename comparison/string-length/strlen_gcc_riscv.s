	.file	"strlen.c"
	.option nopic
	.attribute arch, "rv32i2p1"
	.attribute unaligned_access, 0
	.attribute stack_align, 16
	.text
	.align	2
	.type	iss_exit, @function
iss_exit:
 #APP
# 16 "comparison/string-length/strlen.c" 1
	svc #0x00
1: b 1b
# 0 "" 2
 #NO_APP
	.size	iss_exit, .-iss_exit
	.align	2
	.globl	my_strlen
	.type	my_strlen, @function
my_strlen:
	lbu	a5,0(a0)
	beq	a5,zero,.L6
	mv	a5,a0
.L5:
	lbu	a4,1(a5)
	addi	a5,a5,1
	bne	a4,zero,.L5
	sub	a0,a5,a0
	ret
.L6:
	li	a0,0
	ret
	.size	my_strlen, .-my_strlen
	.section	.rodata.str1.4,"aMS",@progbits,1
	.align	2
.LC0:
	.string	"It is already 3:00 AM!"
	.section	.text.startup,"ax",@progbits
	.align	2
	.globl	main
	.type	main, @function
main:
	lui	a5,%hi(.LC0)
	addi	a5,a5,%lo(.LC0)
.L9:
	lbu	a4,1(a5)
	addi	a5,a5,1
	bne	a4,zero,.L9
	li	a0,0
	ret
	.size	main, .-main
	.text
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
	bgeu	a3,a4,.L12
	addi	a5,a5,%lo(__bss_start__)
.L13:
	sb	zero,0(a5)
	addi	a5,a5,1
	bne	a5,a4,.L13
.L12:
	call	main
	call	iss_exit
	.size	_start, .-_start
	.section	.vectors,"a"
	.align	2
	.type	vectors, @object
	.size	vectors, 8
vectors:
	.word	537133056
	.word	_start
	.ident	"GCC: (13.2.0-11ubuntu1+12) 13.2.0"
