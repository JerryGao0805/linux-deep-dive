/*
 * 实验 2：同一件事的两种写法——库函数 vs 系统调用
 *
 * 编译：gcc -o hello hello.c
 * 观察：strace ./hello
 *       ltrace ./hello
 */
#include <stdio.h>
#include <unistd.h>
#include <string.h>

int main(void) {
    /* 1. C 标准库函数：printf 先写进 glibc 的用户态缓冲区，稍后才真正交给内核 */
    printf("hello from printf\n");

    /* 2. 直接调用 write 系统调用的封装：立即陷入内核，fd 1 = 标准输出 */
    const char *msg = "hello from write()\n";
    write(1, msg, strlen(msg));

    /* 思考：运行 ./hello 和 ./hello > out.txt 后 cat out.txt，两行的顺序一样吗？为什么？ */
    return 0;
}
