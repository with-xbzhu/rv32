#define UART_TXDATA  (*(volatile unsigned int *)0x10000000u)
#define UART_STATUS  (*(volatile unsigned int *)0x10000004u)

// 有初始值的全局变量放在.data字段，无初始值的全局变量放在.bss字段

// 程序启动时，data_var必须具有指定的初始值；程序运行期间，data_var可以被修改
// 因此，data_var的运行位置必须是可读写的SRAM，而初始值需要提前保存在ROM中
volatile unsigned int data_var = 0x12345678u;
// bss_var初始值已经明确为零，所以不需要在ROM中额外存储这个值，只需要在启动时往SRAM中写入零
volatile unsigned int bss_var;

static void uart_putc(char c)
{
    while (UART_STATUS & 1u) {
    }

    UART_TXDATA = (unsigned int)(unsigned char)c;
}

static void uart_puts(const char *s)
{
    while (*s != '\0') {
        uart_putc(*s++);
    }
}

int main(void)
{
    // 测试.data字段是否被初始化
    if (data_var != 0x12345678u) {
        uart_puts("DATA FAIL\r\n");
        while (1) {
        }
    }

    // 测试.bss字段是否被初始化 
    if (bss_var != 0u) {
        uart_puts("BSS FAIL\r\n");
        while (1) {
        }
    }

    uart_puts("C boot OK\r\n");

    while (1) {
    }

    return 0;
}