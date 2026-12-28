.option norvc
.option norelax
.section .text.start
.globl _start

.macro context_regs op
    .irp reg,1,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30
        \op x\reg, 4*\reg(sp)
    .endr
.endm

_start:
    li sp, 0x80010000

    csrw mie, zero
    csrci mstatus, 8

    la t0, trap_handler
    csrw mtvec, t0

    # 初始化任务 B 的栈
    li t0, 0x80008000
    addi t0, t0, -128
    csrw mscratch, t0

    li t1, 32

init_stack:
    sw zero, 0(t0)
    addi t0, t0, 4
    addi t1, t1, -1
    bne t1, zero, init_stack

    csrr t0, mscratch
    la t1, task_b
    sw t1, 0(t0)

# Task A
task_a:
    addi sp, sp, -16

    li s0, 0x11
    li t0, 0xaa
    sw t0, 0(sp)

    li x31, 1

    ecall

    li x31, 3
    li x31, 4

    lw t0, 0(sp)
    li x31, 5

    ecall

halt_a:
    j halt_a

# Task B
task_b:
    addi sp, sp, -16

    li s0, 0x22
    li t0, 0xbb
    sw t0, 0(sp)

    li x31, 2

    ecall

    li x31, 6
    li x31, 7

    lw t0, 0(sp)
    li x31, 8

    li x31, -1

halt_b:
    j halt_b

# Context switch
.align 2
trap_handler:
    addi sp, sp, -128
    context_regs sw

    csrr t0, mepc
    addi t0, t0, 4
    sw t0, 0(sp)

    csrrw sp, mscratch, sp

    lw t0, 0(sp)
    csrw mepc, t0

    context_regs lw
    addi sp, sp, 128

    mret