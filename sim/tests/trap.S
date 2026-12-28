.option norvc
.option norelax
.section .text.start
.globl _start

# 检查了进入和出异常程序csr自动硬件写入是否正确
# 进入异常程序后续有没有flush
# 返回后有没有正常恢复流水线

_start:
    # 关闭中断使能，不影响ecall产生异常  
    csrw mie, zero
    # 把trap_handler所在的地址放入t0和mtvec
    
    la   t0, trap_handler
    csrw mtvec, t0
    
    # 开启全局中断使能
    csrsi mstatus, 8
    
    # 被调用者保存寄存器s1清零
    addi s1, zero, 0
    
    # 把ecall_site所在的地址放入t0和mtvec
    la   s2, ecall_site

ecall_site:
    # ecall会跳转到mtvec，即trap_handler
    ecall
    
    # s1应该是1
    addi s1, s1, 1
    addi x31, zero, 5
    
    # 由于返回，MPIE=1,MIP=1
    csrr t0, mstatus
    andi t0, t0, 0x88
    addi x31, zero, 6

    addi x31, zero, -1

halt:
    j halt

.align 2        # 4(2^2)字节对齐
trap_handler:
    # 把mcause放到t0, t0应该是0x0000000b
    csrr t0, mcause
    addi x31, zero, 1

    # t1是mepc，mepc由csr硬件记录ecall_site
    # 把他和指令记录的ecall_site(s2)对比，二者应该是相等的,即t2=0
    csrr t1, mepc
    sub  t2, t1, s2
    addi x31, zero, 2

    # mstatus & 0x88,只保留了MPIE和MIE,MPIE=1,MIE=0
    csrr t0, mstatus
    andi t0, t0, 0x88
    addi x31, zero, 3

    # 检查s1是否为0,看后续寄存器写回是否被阻止
    addi x31, zero, 4

    # mepc+4返回
    addi t1, t1, 4
    csrw mepc, t1
    mret