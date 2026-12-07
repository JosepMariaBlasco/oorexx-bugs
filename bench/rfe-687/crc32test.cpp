// Test library for RFE #687: SysCrc32(string [, crc]) and SysCrc32File(name [, chunk])
#include "oorexxapi.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <zlib.h>
extern "C" {
#include "crc32core.h"
}

static bool parseCrc(const char *s, uint32_t *out)
{
    if (s == NULL) { *out = 0; return true; }
    if (strlen(s) != 8) return false;
    char *end; unsigned long v = strtoul(s, &end, 16);
    if (*end) return false;
    *out = (uint32_t)v; return true;
}
static RexxStringObject hex(RexxCallContext *c, uint32_t v)
{
    char buf[9]; snprintf(buf, sizeof buf, "%08X", v); return c->String(buf);
}

// the String~crc32([crc]) primitive
RexxRoutine2(RexxObjectPtr, SysCrc32, RexxStringObject, data, OPTIONAL_CSTRING, crc)
{
    crc_init();
    uint32_t c;
    if (!parseCrc(crc, &c)) { context->InvalidRoutine(); return NULLOBJECT; }
    return hex(context, crc_update(c, (const unsigned char *)context->StringData(data), context->StringLength(data)));
}
// the same with zlib's crc32 (the optimized reference)
RexxRoutine2(RexxObjectPtr, SysCrc32Z, RexxStringObject, data, OPTIONAL_CSTRING, crc)
{
    uint32_t c;
    if (!parseCrc(crc, &c)) { context->InvalidRoutine(); return NULLOBJECT; }
    return hex(context, (uint32_t)crc32(c, (const Bytef *)context->StringData(data), (uInt)context->StringLength(data)));
}

static RexxObjectPtr fileCrc(RexxCallContext *context, CSTRING name, size_t chunk, bool z)
{
    crc_init();
    if (chunk == 0) chunk = 1048576;
    FILE *f = fopen(name, "rb");
    if (f == NULL) return context->Nil();
    unsigned char *buf = (unsigned char *)malloc(chunk);
    uint32_t c = 0; size_t n;
    while ((n = fread(buf, 1, chunk, f)) > 0)
        c = z ? (uint32_t)crc32(c, buf, (uInt)n) : crc_update(c, buf, n);
    free(buf); fclose(f);
    return hex(context, c);
}
// the whole file in C, one call (as Michael's RexxG* library)
RexxRoutine2(RexxObjectPtr, SysCrc32File, CSTRING, name, OPTIONAL_size_t, chunk)
{ return fileCrc(context, name, chunk, false); }
RexxRoutine2(RexxObjectPtr, SysCrc32FileZ, CSTRING, name, OPTIONAL_size_t, chunk)
{ return fileCrc(context, name, chunk, true); }

RexxRoutineEntry crc_routines[] = {
    REXX_TYPED_ROUTINE(SysCrc32, SysCrc32),
    REXX_TYPED_ROUTINE(SysCrc32Z, SysCrc32Z),
    REXX_TYPED_ROUTINE(SysCrc32File, SysCrc32File),
    REXX_TYPED_ROUTINE(SysCrc32FileZ, SysCrc32FileZ),
    REXX_LAST_ROUTINE()
};
RexxPackageEntry crc32test_package_entry = {
    STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0, "crc32test", "0.1",
    NULL, NULL, crc_routines, NULL
};
OOREXX_GET_PACKAGE(crc32test);
