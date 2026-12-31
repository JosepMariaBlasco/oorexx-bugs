/* Does connect() on the loopback always return once the connection is established?
   One thread connects, the other one accepts, many times. A watchdog looks for a connect()
   that has not returned after 20 seconds, although the other side has accepted. No ooRexx here.
   cc -O2 -pthread connect-loopback.c -o cl && ./cl <times> <poll: 1 = select() with 0 before accept(), 0 = plain accept()> */
#include <sys/types.h>
#include <sys/socket.h>
#include <sys/select.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <errno.h>

static volatile int connecting = -1, accepted = -1;
static volatile long count;
static struct sockaddr_in addr;

static void *connector(void *arg)
{
    int s = socket(AF_INET, SOCK_STREAM, 0);
    connecting = s;
    int rc = connect(s, (struct sockaddr *)&addr, sizeof addr);
    connecting = -1;
    if (rc != 0) { printf("connect: %s at %ld\n", strerror(errno), count); fflush(stdout); exit(2); }
    send(s, "x", 1, 0);
    char c; recv(s, &c, 1, 0);
    struct linger l = { 1, 0 }; setsockopt(s, SOL_SOCKET, SO_LINGER, &l, sizeof l);  /* no TIME_WAIT */
    close(s);
    return NULL;
}

static void *watchdog(void *arg)
{
    long last = -1; int still = 0;
    for (;;) {
        sleep(1);
        if (count != last) { last = count; still = 0; continue; }
        if (++still < 20) continue;
        printf("STUCK at %ld: thread in connect(): %s, accepted by the other side: %s\n", count, connecting >= 0 ? "yes" : "no", accepted >= 0 ? "yes" : "no");
        if (connecting >= 0) {
            struct sockaddr_in p; socklen_t n = sizeof p; int s = connecting;
            int rc = getpeername(s, (struct sockaddr *)&p, &n);
            printf("getpeername() of the connecting socket: %s\n", rc == 0 ? "connected" : strerror(errno));
        }
        fflush(stdout);
        system("netstat -an -f inet -p tcp | grep '127.0.0.1.*ESTABLISHED'");
        exit(1);
    }
}

int main(int argc, char **argv)
{
    long times = atol(argv[1]); int poll = atoi(argv[2]);
    pthread_t w, t; pthread_create(&w, NULL, watchdog, NULL);
    for (count = 0; count < times; count++) {
        int l = socket(AF_INET, SOCK_STREAM, 0); socklen_t n = sizeof addr;
        memset(&addr, 0, sizeof addr); addr.sin_family = AF_INET; addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
        if (bind(l, (struct sockaddr *)&addr, sizeof addr) || listen(l, 1) || getsockname(l, (struct sockaddr *)&addr, &n)) { perror("listen"); exit(2); }
        pthread_create(&t, NULL, connector, NULL);
        if (poll) for (;;) { fd_set r; FD_ZERO(&r); FD_SET(l, &r); struct timeval z = { 0, 0 }; if (select(l + 1, &r, NULL, NULL, &z) > 0) break; }
        int a = accept(l, NULL, NULL);
        if (a < 0) { perror("accept"); exit(2); }
        accepted = a;
        char c; recv(a, &c, 1, 0); send(a, "y", 1, 0);
        pthread_join(t, NULL);
        accepted = -1; close(a); close(l);
    }
    printf("OK: %ld connections\n", times);
    return 0;
}
