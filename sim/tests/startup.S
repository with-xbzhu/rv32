.option norvc
.option norelax
.section .text
.globl _start

_start:
    # SRAM0: 0x80000000 ~ 0x8000FFFF
    # 栈顶设为 0x80010000
    lui  sp, 0x80010

    call main

halt:
    jal  x0, halt