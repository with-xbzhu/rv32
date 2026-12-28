.option norvc
.option norelax
.section .text.start   //
.globl _start

_start:
    # 32位的指令处理不了32位数据，先用lui把高位加载进去，低位清零，再用addi把低位加进来
    # 把sp和gp地址放在对应寄存器
    lui  sp, %hi(__stack_top)       # __stack_top在ld文件中有定义
    addi sp, sp, %lo(__stack_top)   

    lui  gp, %hi(__global_pointer$)
    addi gp, gp, %lo(__global_pointer$)

    # 分别把.data的加载地址起始/运行地址起始/运行地址结束放在3个临时寄存器中
    lui  t0, %hi(__data_load)
    addi t0, t0, %lo(__data_load)

    lui  t1, %hi(__data_start)
    addi t1, t1, %lo(__data_start)

    lui  t2, %hi(__data_end)
    addi t2, t2, %lo(__data_end)

copy_data:
    # start >= end则去init bss，否则说明还没data还没有copy完，继续copy data
    bgeu t1, t2, init_bss
    # 把从加载地址取到的word放到运行起始地址
    lw   t3, 0(t0)
    sw   t3, 0(t1)
    # 递增加载地址和运行地址
    addi t0, t0, 4
    addi t1, t1, 4
    j    copy_data

# 分别把.bss的运行地址起始/运行地址结束放在临时寄存器中
init_bss:

    lui  t0, %hi(__bss_start)
    addi t0, t0, %lo(__bss_start)

    lui  t1, %hi(__bss_end)
    addi t1, t1, %lo(__bss_end)

clear_bss:
    # 如果操作完调用主函数，否则继续操作
    bgeu t0, t1, run_main
    # 逐个清零bss（因为bss本来就是无或者零初始化的）
    sw   x0, 0(t0)
    addi t0, t0, 4
    j    clear_bss

run_main:
    call main

halt:
    j    halt