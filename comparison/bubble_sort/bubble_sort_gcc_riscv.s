	.file	"bubble_sort.c"
	.option nopic
	.attribute arch, "rv32i2p1"
	.attribute unaligned_access, 0
	.attribute stack_align, 16
	.text
	.align	2
	.type	iss_exit, @function
iss_exit:
 #APP
# 16 "comparison/bubble_sort/bubble_sort.c" 1
	svc #0x00
1: b 1b
# 0 "" 2
 #NO_APP
	.size	iss_exit, .-iss_exit
	.align	2
	.globl	bubbleSort
	.type	bubbleSort, @function
bubbleSort:
	li	a5,1
	ble	a1,a5,.L3
	slli	a2,a1,2
	add	a2,a0,a2
	addi	a6,a0,4
	li	a0,1
.L5:
	mv	a5,a6
	ble	a1,a0,.L16
.L7:
	lw	a4,-4(a5)
	lw	a3,0(a5)
	ble	a4,a3,.L6
	sw	a3,-4(a5)
	sw	a4,0(a5)
.L6:
	addi	a5,a5,4
	bne	a5,a2,.L7
	addi	a1,a1,-1
	addi	a2,a2,-4
	bne	a1,a0,.L5
.L3:
	ret
.L16:
	addi	a1,a1,-1
	addi	a2,a2,-4
	j	.L5
	.size	bubbleSort, .-bubbleSort
	.section	.text.startup,"ax",@progbits
	.align	2
	.globl	main
	.type	main, @function
main:
	lui	a5,%hi(.LANCHOR0)
	addi	a5,a5,%lo(.LANCHOR0)
	lw	t5,0(a5)
	lw	t4,4(a5)
	lw	t3,8(a5)
	lw	t1,12(a5)
	lw	a7,16(a5)
	lw	a6,20(a5)
	lw	a2,24(a5)
	lw	a3,28(a5)
	lw	a4,32(a5)
	lw	a5,36(a5)
	addi	sp,sp,-64
	addi	a0,sp,8
	li	a1,10
	sw	ra,60(sp)
	sw	t5,8(sp)
	sw	t4,12(sp)
	sw	t3,16(sp)
	sw	t1,20(sp)
	sw	a7,24(sp)
	sw	a6,28(sp)
	sw	a2,32(sp)
	sw	a3,36(sp)
	sw	a4,40(sp)
	sw	a5,44(sp)
	call	bubbleSort
	lw	ra,60(sp)
	li	a0,0
	addi	sp,sp,64
	jr	ra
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
	bgeu	a3,a4,.L20
	addi	a5,a5,%lo(__bss_start__)
.L21:
	sb	zero,0(a5)
	addi	a5,a5,1
	bne	a5,a4,.L21
.L20:
	call	main
	call	iss_exit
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
	.type	vectors, @object
	.size	vectors, 8
vectors:
	.word	537133056
	.word	_start
	.ident	"GCC: (13.2.0-11ubuntu1+12) 13.2.0"
