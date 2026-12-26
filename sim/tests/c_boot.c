#define UART_TXDATA  (*(volatile unsigned int *)0x10000000u)
#define UART_STATUS  (*(volatile unsigned int *)0x10000004u)

static void uart_putc(char c)
{
    while (UART_STATUS & 1u) {
        /* 等待 UART 空闲 */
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
    uart_puts("C boot OK\r\n");

    while (1) {
    }

    return 0;
}