/* gen FILE BYTES: pseudo-random data (xorshift64), fast, any platform */
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
int main(int argc, char **argv)
{
    static uint64_t buf[1 << 17];             /* 1 MB */
    unsigned long long left = strtoull(argv[2], NULL, 10);
    uint64_t x = 0x9E3779B97F4A7C15ull ^ (uint64_t)left;
    FILE *f = fopen(argv[1], "wb"); if (!f) return 1;
    while (left > 0)
    {
        for (size_t i = 0; i < sizeof buf / 8; i++) { x ^= x << 13; x ^= x >> 7; x ^= x << 17; buf[i] = x; }
        size_t n = left < sizeof buf ? (size_t)left : sizeof buf;
        if (fwrite(buf, 1, n, f) != n) return 2;
        left -= n;
    }
    return fclose(f) ? 3 : 0;
}
