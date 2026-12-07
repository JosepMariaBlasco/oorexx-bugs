/* crc32 FILE: the external utility, as the ones Michael called */
#include <stdio.h>
#include "crc32core.h"
int main(int argc, char **argv)
{
    static unsigned char buf[1 << 20];
    crc_init();
    FILE *f = fopen(argv[1], "rb"); if (!f) return 1;
    uint32_t c = 0; size_t n;
    while ((n = fread(buf, 1, sizeof buf, f)) > 0) c = crc_update(c, buf, n);
    printf("%08X\n", c); return 0;
}
