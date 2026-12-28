.option norvc
.option norelax
.section .text.start
.globl _start

_start:
    # Disable interrupts
    csrw mie, zero
    csrci mstatus, 8

    # Set trap entry
    la   t0, timer_handler
    csrw mtvec, t0

    # 这里是rtl设置的mtimecmp和mtime地址
    li   s2, 0x02004000
    li   s3, 0x0200BFF8

    li   s0, 0
    li   s1, 0
    li   s4, 100

    # Check mtime increment
    lw   t0, 0(s3)
    lw   t1, 0(s3)
    sub  t2, t1, t0
    sltu t2, zero, t2
    addi x31, zero, 1

    # Set mtimecmp = mtime + 100
    # mtimecmp=0000_0000_FFFF_FFFF
    li   t0, -1
    sw   t0, 0(s2)
    sw   zero, 4(s2)

    lw   t0, 0(s3)
    addi t0, t0, 100
    sw   t0, 0(s2)

    # Check mtimecmp
    lw   t1, 0(s2)
    sub  t2, t1, t0
    addi x31, zero, 2

    # Enable timer interrupt
    li   t0, 0x80
    csrw mie, t0
    csrsi mstatus, 8

loop:
    addi s0, s0, 1
    addi s4, s4, -1
    bne  s4, zero, loop

    # Check loop result
    addi x31, zero, 6

    # Check interrupt count
    addi x31, zero, 7

    # Check interrupt cleared
    csrr t0, mip
    andi t0, t0, 0x80
    addi x31, zero, 8

    addi x31, zero, -1

halt:
    j halt

.align 2
timer_handler:
    # Check mcause
    csrr t0, mcause
    addi x31, zero, 3

    # Check mip.MTIP
    csrr t0, mip
    andi t0, t0, 0x80
    addi x31, zero, 4

    # Check mepc within loop
    csrr t1, mepc
    la   t0, loop
    sub  t2, t1, t0
    sltiu t2, t2, 12
    addi x31, zero, 5

    # Clear timer interrupt
    li   t0, -1
    sw   t0, 0(s2)
    sw   t0, 4(s2)

    # Increase interrupt count
    addi s1, s1, 1

    mret