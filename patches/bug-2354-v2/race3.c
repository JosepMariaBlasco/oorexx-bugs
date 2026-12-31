/* Bug #2354. race3 METHOD MISS SECONDS UID: a program (rexx, from PATH) changes the permissions of a link again and
   again, while the link goes from a name that cannot be opened (MISS: dangling, socket) to file A (0755) and to file
   B (0600), both of the program's user.  Does B ever get the mode of A? */
#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/un.h>
#include <sys/wait.h>
static double now(void) { struct timeval t; gettimeofday(&t, NULL); return t.tv_sec + t.tv_usec / 1e6; }
static void put(const char *n, const char *s, int mode, int uid)
{
    FILE *f = fopen(n, "w"); fputs(s, f); fclose(f);
    if (geteuid() == 0 && chown(n, uid, uid)) perror("chown");
    chmod(n, mode);
}
int main(int c, char **v)
{
    char dir[] = "/tmp/r3XXXXXX", prog[300]; const char *to[3];
    int uid = atoi(v[4]), st; double secs = atof(v[3]), t0, hit = -1; struct stat b; pid_t sw, rx;
    if (!mkdtemp(dir) || chdir(dir)) return 2;
    chmod(dir, 0777);
    put("A", "A", 0755, uid); put("B", "B", 0600, uid);
    int s = socket(AF_UNIX, SOCK_STREAM, 0); struct sockaddr_un a; memset(&a, 0, sizeof a);
    a.sun_family = AF_UNIX; strcpy(a.sun_path, "sock"); if (bind(s, (struct sockaddr *)&a, sizeof a)) perror("bind");
    to[0] = strcmp(v[2], "socket") == 0 ? "sock" : "nowhere"; to[1] = "A"; to[2] = "B";
    if (symlink("B", "l")) return 2;
    snprintf(prog, sizeof prog, "f = .File~new('%s/l')\ndo forever\n f~%s\nend\n", dir, v[1]); put("p.rex", prog, 0644, uid);
    if ((sw = fork()) == 0)
        for (unsigned i = 0;; i++)
        {
            if (symlink(to[i % 3], "next") == 0) rename("next", "l");
            for (volatile int k = rand() % 4000; k > 0; k--);
        }
    if ((rx = fork()) == 0)
    {
        setenv("XDG_RUNTIME_DIR", dir, 1); setenv("TMPDIR", dir, 1); setenv("HOME", dir, 1);
        if (geteuid() == 0 && uid != 0 && (setgid(uid) || setuid(uid))) _exit(3);
        execlp("rexx", "rexx", "p.rex", (char *)NULL); _exit(4);
    }
    for (t0 = now(); now() - t0 < secs; usleep(3000))
        if (stat("B", &b) == 0 && (b.st_mode & 077)) { hit = now() - t0; break; }
    int died = waitpid(rx, &st, WNOHANG) == rx;
    stat("B", &b); kill(sw, SIGKILL); if (!died) { kill(rx, SIGKILL); waitpid(rx, &st, 0); } waitpid(sw, &st, 0);
    printf("race3 %s uid %d through %s: B 0600 is now 0%o, ", v[1], uid, v[2], (unsigned)(b.st_mode & 07777));
    if (hit >= 0) printf("after %.2f s", hit); else printf("no hit in %g s", secs);
    puts(died ? " (THE PROGRAM DIED)" : "");
    return 0;
}
