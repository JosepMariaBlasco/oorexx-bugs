/* pipeopen NAME: can this process open the pipe, to read and to write?
   0 yes; otherwise, the error of CreateFile (5, access denied; 2, no pipe) */
#include <windows.h>
#include <stdio.h>

int main(int argc, char **argv)
{
    char name[512];
    snprintf(name, sizeof(name), "\\\\.\\pipe\\%s", argc > 1 ? argv[1] : "");
    for (int i = 0; ; i++)
    {
        HANDLE h = CreateFileA(name, GENERIC_READ | GENERIC_WRITE, 0, NULL, OPEN_EXISTING, 0, NULL);
        DWORD rc = h == INVALID_HANDLE_VALUE ? GetLastError() : 0;
        if (rc == ERROR_PIPE_BUSY && i < 20) { WaitNamedPipeA(name, 1000); continue; }
        printf("%s: %s, error %lu\n", name, rc == 0 ? "OPENED" : "not opened", rc);
        return (int)rc;
    }
}
