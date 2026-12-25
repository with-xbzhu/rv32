    .option norvc
    .option norelax
    .section .text
    .globl _start
_start:
    addi x1, x0, 10
    addi x2, x0, 20
    add  x3, x1, x2
    addi x31, x0, 1      # check x3
    sub  x4, x3, x1
    addi x31, x0, 2      # check x4
    addi x5, x0, 0
    beq  x4, x2, taken
    addi x5, x0, 99      # wrong path
taken:
    addi x5, x5, 1
    addi x31, x0, 3      # check x5
    lui  x6, 0x80000     # SRAM0
    sw   x3, 0(x6)
    lw   x7, 0(x6)
    addi x8, x7, 1       # load-use
    addi x31, x0, 4      # check x8
    addi x31, x0, 5      # check x7
    csrrw x9, mscratch, x8
    csrrs x10, mscratch, x0
    addi x31, x0, 6      # check x9 (old value)
    addi x31, x0, 7      # check x10 (new value)
    addi x31, x0, -1     # all checkpoints completed
halt:
    jal x0, halt
