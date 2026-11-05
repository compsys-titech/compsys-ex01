    .section .text.start,"ax",@progbits
    .globl _start
_start:
    li a0, 5
    li a1, 7
    li a2, 10
    call calc
1:  j 1b
