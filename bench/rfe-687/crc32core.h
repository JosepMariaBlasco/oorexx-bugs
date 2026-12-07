/* CRC-32/ISO-HDLC (zlib, ZIP, PNG): byte-at-a-time table, as in the spec */
#include <stdint.h>
#include <stddef.h>
static uint32_t crc_table[256];
static int crc_table_ready = 0;
static void crc_init(void)
{
    if (crc_table_ready) return;
    for (uint32_t n = 0; n < 256; n++)
    {
        uint32_t c = n;
        for (int k = 0; k < 8; k++) c = (c & 1) ? 0xEDB88320u ^ (c >> 1) : c >> 1;
        crc_table[n] = c;
    }
    crc_table_ready = 1;
}
/* crc: the CRC so far (0 at the start), as zlib's crc32() */
static uint32_t crc_update(uint32_t crc, const unsigned char *p, size_t len)
{
    uint32_t c = crc ^ 0xFFFFFFFFu;
    while (len--) c = crc_table[(c ^ *p++) & 0xFF] ^ (c >> 8);
    return c ^ 0xFFFFFFFFu;
}
