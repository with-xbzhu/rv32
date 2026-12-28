.option norvc
.option norelax
.section .text.start
.globl _start

# Save or restore registers
.macro context_regs op
    \op x1,    4(sp)
    \op x3,   12(sp)
    \op x4,   16(sp)
    \op x5,   20(sp)
    \op x6,   24(sp)
    \op x7,   28(sp)
    \op x8,   32(sp)
    \op x9,   36(sp)
    \op x10,  40(sp)
    \op x11,  44(sp)
    \op x12,  48(sp)
    \op x13,  52(sp)
    \op x14,  56(sp)
    \op x15,  60(sp)
    \op x16,  64(sp)
    \op x17,  68(sp)
    \op x18,  72(sp)
    \op x19,  76(sp)
    \op x20,  80(sp)
    \op x21,  84(sp)
    \op x22,  88(sp)
    \op x23,  92(sp)
    \op x24,  96(sp)
    \op x25, 100(sp)
    \op x26, 104(sp)
    \op x27, 108(sp)
    \op x28, 112(sp)
    \op x29, 116(sp)
    \op x30, 120(sp)
.endm

_start:
    # Initialize stack
    lui  sp, %hi(__stack_top)
    addi sp, sp, %lo(__stack_top)

    # Initialize CSR
    csrw mie, zero
    csrci mstatus, 8
    csrw mscratch, zero

    la   t0, timer_handler
    csrw mtvec, t0

    # Set mtimecmp = mtime + 200
    li   t0, 0x02004000
    li   t1, -1
    sw   t1, 0(t0)
    sw   zero, 4(t0)

    li   t1, 0x0200BFF8
    lw   t2, 0(t1)
    addi t2, t2, 200
    sw   t2, 0(t0)

    li   t0, 0x80
    csrw mie, t0

    # Initialize register values
    .irp reg,1,3,4,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30
        addi x\reg, zero, \reg
    .endr

    addi t0, zero, 0
    csrsi mstatus, 8

wait_irq:
    csrr t0, mscratch
    beq  t0, zero, wait_irq

    # Check restored registers
    .irp reg,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30
        addi x31, zero, \reg
    .endr

    addi x31, zero, -1

halt:
    j halt

.align 2
timer_handler:
    # Save context
    addi sp, sp, -128
    context_regs sw

    # Check interrupt cause
    csrr t0, mcause
    addi x31, zero, 32

    # Overwrite registers
    .irp reg,1,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30
        addi x\reg, zero, -1
    .endr

    # Clear timer interrupt
    li   t0, 0x02004000
    li   t1, -1
    sw   t1, 0(t0)
    sw   t1, 4(t0)

    # Notify main program
    csrwi mscratch, 1

    # Restore context
    context_regs lw
    addi sp, sp, 128

    # Check restored t0 before return
    addi x31, zero, 33

    mret