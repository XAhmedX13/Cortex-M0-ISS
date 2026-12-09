	.file	"bubble_sort.c"
	.option nopic
	.attribute arch, "rv32i2p1"
	.attribute unaligned_access, 0
	.attribute stack_align, 16
	.text
	.align	2
	.globl	main
main:
	la	a0,bubble_sort_input
	li	a1,10
	call	bubbleSort
	li	a7,10
	ecall
	.align	2
	.globl	bubbleSort
	.type	bubbleSort, @function
bubbleSort:
	li	a5,1
	ble	a1,a5,.L1
	slli	a2,a1,2
	add	a2,a0,a2
	addi	a6,a0,4
	li	a0,1
.L3:
	mv	a5,a6
	ble	a1,a0,.L15
.L5:
	lw	a4,-4(a5)
	lw	a3,0(a5)
	ble	a4,a3,.L4
	sw	a3,-4(a5)
	sw	a4,0(a5)
.L4:
	addi	a5,a5,4
	bne	a5,a2,.L5
	addi	a1,a1,-1
	addi	a2,a2,-4
	bne	a1,a0,.L3
.L1:
	ret
.L15:
	addi	a1,a1,-1
	addi	a2,a2,-4
	j	.L3
	.size	bubbleSort, .-bubbleSort
	.data
	.align	2
bubble_sort_input:
	.word	1, 20, 0, 3, 6, 5, 9, 10, 2, 2
	.ident	"GCC: (13.2.0-11ubuntu1+12) 13.2.0"
