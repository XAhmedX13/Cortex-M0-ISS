.data
# Homework 3, Yousef A. Abood, 900248250
# Question 4:
# assumptions: the user enters a count N between 1 and 100, followed by
# N integers.

msg_n:   .asciz "Enter the number of integers (1 to 100):\n"
msg_v:   .asciz "Enter integer #"
msg_c:   .asciz ": "
err_n:   .asciz "N must be between 1 and 100.\n"
out_max: .asciz "Maximum: "
out_min: .asciz "Minimum: "
out_sum: .asciz "Sum: "
newline: .asciz "\n"
.align 2
array:   .space 400

.text
.globl main

main:
    la a0, msg_n
    jal ra, read_int
    add s0, zero, a0        # s0 = N
    blez s0, bad_n          # N must be at least 1
    li t0, 100
    bgt s0, t0, bad_n       # N must be at most 100

    la a0, array
    add a1, zero, s0
    jal ra, read_array      # fill the array

    la a0, array
    add a1, zero, s0
    jal ra, find_max_min    # returns a0 = max, a1 = min
    add s1, zero, a0        # s1 = max
    add s2, zero, a1        # s2 = min

    la a0, array
    add a1, zero, s0
    jal ra, sum_array       # returns a0 = sum
    add s3, zero, a0        # s3 = sum

    la a0, out_max
    add a1, zero, s1
    jal ra, print_result
    la a0, out_min
    add a1, zero, s2
    jal ra, print_result
    la a0, out_sum
    add a1, zero, s3
    jal ra, print_result
    j exit

bad_n:
    la a0, err_n
    jal ra, print_str

exit:
    # Exit program
    li a7, 10
    ecall

# Function: find_max_min
# Arguments: a0 = base address of array, a1 = N (at least 1)
# Returns:   a0 = maximum, a1 = minimum

find_max_min:
    lw t0, 0(a0)            # t0 = max = first element
    add t1, zero, t0        # t1 = min = first element
    addi t2, zero, 1        # t2 = i = 1

fm_loop:
    bge t2, a1, fm_done
    addi a0, a0, 4
    lw t3, 0(a0)            # t3 = current element
    ble t3, t0, fm_nomax
    add t0, zero, t3        # new max
fm_nomax:
    bge t3, t1, fm_next
    add t1, zero, t3        # new min
fm_next:
    addi t2, t2, 1
    j fm_loop

fm_done:
    add a0, zero, t0
    add a1, zero, t1
    jr ra

# Function: sum_array
# Arguments: a0 = base address of array, a1 = N
# Returns:   a0 = sum of the elements

sum_array:
    addi t0, zero, 0        # t0 = sum = 0
    addi t1, zero, 0        # t1 = i = 0

sum_loop:
    bge t1, a1, sum_done
    lw t2, 0(a0)
    add t0, t0, t2
    addi a0, a0, 4
    addi t1, t1, 1
    j sum_loop

sum_done:
    add a0, zero, t0
    jr ra

# Function: print_result
# Arguments: a0 = address of label string, a1 = number to print
# Prints the label, the number and a newline

print_result:
    addi sp, sp, -16
    sw ra, 12(sp)
    sw s0, 8(sp)
    add s0, zero, a1
    jal ra, print_str
    add a0, zero, s0
    jal ra, print_int
    la a0, newline
    jal ra, print_str
    lw ra, 12(sp)
    lw s0, 8(sp)
    addi sp, sp, 16
    jr ra

# Function: read_array
# Arguments: a0 = base address of array, a1 = N
# Reads N integers from the user and stores them in the array
read_array:
    addi sp, sp, -32
    sw ra, 28(sp)
    sw s0, 24(sp)
    sw s1, 20(sp)
    sw s2, 16(sp)
    add s0, zero, a0        # s0 = write pointer
    add s1, zero, a1        # s1 = N
    addi s2, zero, 0        # s2 = i = 0
read_loop:
    bge s2, s1, read_done
    la a0, msg_v
    jal ra, print_str
    addi a0, s2, 1
    jal ra, print_int
    la a0, msg_c
    jal ra, print_str
    li a7, 5
    ecall
    sw a0, 0(s0)
    addi s0, s0, 4
    addi s2, s2, 1
    j read_loop
read_done:
    lw ra, 28(sp)
    lw s0, 24(sp)
    lw s1, 20(sp)
    lw s2, 16(sp)
    addi sp, sp, 32
    jr ra

# Function: print_str
# Arguments: a0 = address of a null-terminated string
print_str:
    li a7, 4
    ecall
    jr ra

# Function: print_int
# Arguments: a0 = signed integer to print
print_int:
    li a7, 1
    ecall
    jr ra

# Function: print_uint
# Arguments: a0 = unsigned integer to print
print_uint:
    li a7, 36
    ecall
    jr ra

# Function: read_int
# Arguments: a0 = address of the prompt string
# Returns:   a0 = integer entered by the user
read_int:
    addi sp, sp, -16
    sw ra, 12(sp)
    jal ra, print_str       # print the prompt
    li a7, 5
    ecall                   # a0 = integer read
    lw ra, 12(sp)
    addi sp, sp, 16
    jr ra