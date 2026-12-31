/* How Windows can give the name of a file as it is on the disk (bug #1683),
   and what each way does with links, junctions, subst and network drives,
   short names, and directories that cannot be listed.  Each way is timed.
   usage: windows time|show PATH... */
#define _WIN32_WINNT 0x0A00
#include <windows.h>
#include <stdio.h>
#include <string.h>

#define SIZE 4096
/* A: what getLongName() does today */
static DWORD today(const char *path, char *out)
{
    DWORD l = GetLongPathNameA(path, out, SIZE);
    if (l == 0) { DWORD e = GetLastError(); strcpy(out, path); return e; }
    WIN32_FIND_DATAA f;
    HANDLE h = FindFirstFileA(out, &f);
    if (h == INVALID_HANDLE_VALUE) return GetLastError();
    char *p = strrchr(out, '\\');
    if (p) strcpy(p + 1, f.cFileName);
    FindClose(h);
    return 0;
}
/* B: GetFinalPathNameByHandle(), following links or not */
static DWORD final(const char *path, char *out, DWORD flags)
{
    HANDLE h = CreateFileA(path, 0, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS | flags, NULL);
    if (h == INVALID_HANDLE_VALUE) return GetLastError();
    DWORD l = GetFinalPathNameByHandleA(h, out, SIZE, FILE_NAME_NORMALIZED | VOLUME_NAME_DOS);
    DWORD e = l ? 0 : GetLastError();
    CloseHandle(h);
    return e;
}
static DWORD finalFollow(const char *path, char *out) { return final(path, out, 0); }
static DWORD finalLink(const char *path, char *out) { return final(path, out, FILE_FLAG_OPEN_REPARSE_POINT); }
/* C: FindFirstFile() for each component, after the root */
static DWORD walk(const char *path, char *out)
{
    const char *p = path;
    if (path[0] && path[1] == ':') p = path + 3;
    else if (path[0] == '\\' && path[1] == '\\')
    {
        p = strchr(path + 2, '\\'); if (p) p = strchr(p + 1, '\\');
        if (!p) { strcpy(out, path); return 0; }
        p++;
    }
    size_t n = p - path;
    memcpy(out, path, n); out[n] = 0;
    while (*p)
    {
        const char *e = strchr(p, '\\');
        size_t l = e ? (size_t)(e - p) : strlen(p);
        memcpy(out + n, p, l); out[n + l] = 0;
        WIN32_FIND_DATAA f;
        HANDLE h = FindFirstFileExA(out, FindExInfoBasic, &f, FindExSearchNameMatch, NULL, 0);
        if (h == INVALID_HANDLE_VALUE)
        {
            DWORD err = GetLastError();
            strcpy(out + n, p);
            return err;
        }
        FindClose(h);
        strcpy(out + n, f.cFileName); n = strlen(out);
        p += l;
        if (*p == '\\') { out[n++] = '\\'; out[n] = 0; p++; }
    }
    return 0;
}
static DWORD attributes(const char *path, char *out) { out[0] = 0; return GetFileAttributesA(path) == INVALID_FILE_ATTRIBUTES ? GetLastError() : 0; }

typedef DWORD (*way)(const char *, char *);
static struct { const char *name; way f; } ways[] = {
    {"today (getLongName)", today}, {"final path", finalFollow}, {"final path, link itself", finalLink}, {"FindFirstFile/component", walk}, {"attributes only", attributes} };

int main(int argc, char **argv)
{
    char out[SIZE + 1];
    int timing = strcmp(argv[1], "time") == 0;
    for (int a = 2; a < argc; a++)
    {
        printf("asked                     %s\n", argv[a]);
        for (int i = 0; i < (timing ? 5 : 4); i++)
        {
            out[0] = 0;
            DWORD rc = ways[i].f(argv[a], out);
            if (!timing) { printf("  %-24s%s", ways[i].name, out); if (rc) printf("   -> error %lu", rc); printf("\n"); continue; }
            LARGE_INTEGER f, s, e; int n = 5000;
            QueryPerformanceFrequency(&f); QueryPerformanceCounter(&s);
            for (int k = 0; k < n; k++) ways[i].f(argv[a], out);
            QueryPerformanceCounter(&e);
            printf("  %-24s%.1f microseconds\n", ways[i].name, (e.QuadPart - s.QuadPart) * 1e6 / f.QuadPart / n);
        }
        fflush(stdout);
    }
    return 0;
}
