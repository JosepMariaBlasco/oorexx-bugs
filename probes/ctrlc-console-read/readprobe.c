/* What a console read ended by Ctrl+C looks like to the C library and to the
   Win32 API, and when the console's control handler runs compared with the
   end of the read. usage: readprobe crt|win|crt-cooked report-file
   crt: _read() on stdin in binary mode, as ooRexx's SysFile::read();
   crt-cooked: _read() in the default text mode; win: ReadFile() directly. */
#include <windows.h>
#include <io.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <errno.h>

static volatile LONG fired = 0;
static LARGE_INTEGER tFired, freq;

static BOOL WINAPI handler(DWORD type)
{
    if (type == CTRL_C_EVENT)
    {
        QueryPerformanceCounter(&tFired);
        InterlockedExchange(&fired, 1);
        return TRUE;
    }
    return FALSE;
}

static double ms(LARGE_INTEGER a, LARGE_INTEGER b)
{
    return (double)(b.QuadPart - a.QuadPart) * 1000.0 / (double)freq.QuadPart;
}

int main(int argc, char **argv)
{
    const char *mode = argv[1];
    FILE *rep = fopen(argv[2], "w");
    char buf[4096];
    long long n;
    DWORD le, mode0 = 0;
    int en, eofr = -2, eofe = 0;
    LARGE_INTEGER t0, t1;

    QueryPerformanceFrequency(&freq);
    SetConsoleCtrlHandler(handler, TRUE);
    GetConsoleMode(GetStdHandle(STD_INPUT_HANDLE), &mode0);
    if (strcmp(mode, "crt") == 0) _setmode(0, _O_BINARY);
    printf("go\n"); fflush(stdout);

    QueryPerformanceCounter(&t0);
    SetLastError(0); errno = 0;
    if (strcmp(mode, "win") == 0)
    {
        DWORD got = 0;
        BOOL ok = ReadFile(GetStdHandle(STD_INPUT_HANDLE), buf, sizeof buf, &got, NULL);
        le = GetLastError(); en = 0;
        n = ok ? (long long)got : -1;
    }
    else
    {
        n = _read(0, buf, sizeof buf);
        le = GetLastError(); en = errno;
        errno = 0; eofr = _eof(0); eofe = errno;
    }
    QueryPerformanceCounter(&t1);
    LONG atReturn = fired;
    LARGE_INTEGER tf = tFired;
    Sleep(500);
    LONG later = fired;
    if (!atReturn && later) tf = tFired;

    fprintf(rep, "mode=%s conmode=%lx read=%lld lasterror=%lu errno=%d eof=%d eof_errno=%d "
                 "handler_at_return=%ld handler_500ms=%ld handler_minus_return_ms=%.2f read_ms=%.0f",
            mode, mode0, n, le, en, eofr, eofe, atReturn, later,
            later ? ms(t1, tf) : 0.0, ms(t0, t1));
    if (n > 0) { fprintf(rep, " data="); for (long long i = 0; i < n && i < 8; i++) fprintf(rep, "%02x", (unsigned char)buf[i]); }
    fprintf(rep, "\n");
    fclose(rep);
    return 0;
}
