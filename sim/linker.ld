OUTPUT_ARCH(riscv)  /* 指定生成 RISC-V 架构的 ELF 文件 */
ENTRY(_start)       /* ELF 文件的入口地址为 _start 符号对应的地址 */

 /* 定义memory名称、权限、起始地址、大小 */
MEMORY
{
    ROM (rx) : ORIGIN = 0x00000000, LENGTH = 4K
    RAM (rwx) : ORIGIN = 0x80000000, LENGTH = 64K
}

/* . 表示当前运行地址，即链接器的位置计数器 */
/* *(.text.*) 中，第一个 * 表示所有输入文件，第二个 * 表示段名通配符 */
/* 将匹配到的输入段填充到当前输出段，当前地址随段大小和对齐要求增加 */
/* 输出段名称可以自定义，输入段也可以按需要组合，通常遵循标准命名约定 */
/* 例如，.text 放机器指令，.rodata 放只读数据，.data 放非零初始化的可写数据，.bss 放零初始化的可写数据 */

/* 编译器和汇编器决定输入段内部的内容和相对地址 */
/* 链接器根据输入段的相对地址和 ld 文件给出的指引，计算最终的实际地址 */

/* VMA：段中的内容在程序运行时所在的地址 */
/* LMA：段中的内容在程序加载时所在的地址 */
/* > MEM0           ：默认情况下，内容直接放在 MEM0，后续访问也使用 MEM0 */
/* > MEM0 AT > MEM1 ：内容最初放在 MEM1，初始化程序需要将其复制到 MEM0 */
/* 以上只是告知链接器的声明而非操作。链接器负责分配地址，实际复制操作由初始化程序（main 之前的准备程序）完成 */

/* 初始化完成后，程序通过 MEM0 访问该段的内容，即 main 中访问该段内容的指令使用 MEM0 内的地址 */
/* 初始化程序要和 ld 文件配合，linker 只负责告诉程序去哪里访问数据，不负责保证那个地址里面的数据是正确的 */

/* 不仅段内的输入段有先后顺序，SECTIONS 中的段之间也有先后顺序，这个顺序会影响地址分配 */
/* 先定义.data后定义.text就无法保证输入段的.text.start放在地址0处 */

SECTIONS
{
    .text :
    {
        KEEP(*(.text.start))    /* .text.start是指初始化指令，在startup.S里已经声明了其代码属于.text.start,KEEP防止被垃圾回收优化删除 */
        *(.text .text.*)        /* 普通代码段 */
        *(.rodata .rodata.*)    /* 只读数据段 */
        *(.srodata .srodata.*)  /* 较小只读数据段 */
        . = ALIGN(4);           /* 在填充了以上段后，将当前位置对齐到 4 字节边界 */
    } > ROM                     /* 将这个名为.text的输出段分配到 ROM 区域 */

    .data :
    {
        . = ALIGN(4);                       /* 开始前先对齐 */         
        __data_start = .;                   /* 创建一个名为 __data_start 的符号，记录.data开始的运行地址 */
        *(.data .data.* .sdata .sdata.*)    /* 普通/较小可写数据段 */
        . = ALIGN(4);                       /* 因为填充了段，再对齐一下 */
        __data_end = .;                     /* 记录 .data 的结束边界的运行地址 */
    } > RAM AT > ROM                        /* 该输出段的运行地址位于 RAM, 加载地址位于 ROM */

    __data_load = LOADADDR(.data);          /* 获取 .data 的 LMA，即复制操作的源地址 */

    .bss (NOLOAD) :                         /* 只分配存储空间，不要求提前放入任何内容 */
    {
        . = ALIGN(4);
        __bss_start = .;
        *(.bss .bss.* .sbss .sbss.*)        /* 普通/较小零初始化数据段 */
        *(COMMON)                           /* 没有指定初始值、也没有使用 static 的全局变量，他们在输入段里被标记成COMMON */
        . = ALIGN(4);
        __bss_end = .;
    } > RAM

    __global_pointer$ = __data_start + 0x800;   /* gp 设置在 data_start + 2048，充分利用 lw/sw 的正负偏移，直接访问 4KB 地址范围 */
    __stack_top = ORIGIN(RAM) + LENGTH(RAM);    /* 计算栈顶 */
}