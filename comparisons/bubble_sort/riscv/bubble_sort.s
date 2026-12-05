.text
.global bubbleSort

bubbleSort:

    addi t0, x0, 0  #i= 0 
    addi t5, a1, -1  #t5 = n-1 


outer_loop:
    bge t0, t5, done      #if i>= n-1, jump to done 
    addi t1, x0, 0  #j= 0 
    sub t6, t5, t0       #t6 = n-i-1 
inner_loop:
    bge t1, t6, end_inner      #if j>= t6, jump to end inner 
    slli t2, t1, 2   #t2=j*4
    add t2, t2, a0  #t2 = address
    lw t3, 0(t2)   #t3 = arr of j
    lw t4, 4(t2)    #t4= arr of j+1    

    bge t4, t3, no_swap      # if t4 >= t3

    sw t4, 0(t2)       # arr[j] = arr[j+1]
    sw t3, 4(t2)       # arr[j+1] = old arr[j]



no_swap:
    addi t1, t1, 1   #j++
    j inner_loop

end_inner: 
    addi t0, t0, 1 #i++
    j outer_loop


done:
    ret