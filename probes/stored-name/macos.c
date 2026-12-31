/* How macOS can give the name of a file as it is on the disk (bug #2374), and
   what each way does with symbolic links, hard links, mount points,
   directories that cannot be read, and Unicode forms.  Each way is timed.
   usage: macos DIRECTORY    an empty directory to work in, as its real path */
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/attr.h>
#include <sys/param.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

/* the name of the last component of path, not following a link */
static int entryName(const char *path, char *out, size_t size)
{
    struct attrlist al;
    struct { uint32_t length; attrreference_t name; char space[NAME_MAX * 3 + 1]; } __attribute__((aligned(4), packed)) b;
    memset(&al, 0, sizeof al);
    al.bitmapcount = ATTR_BIT_MAP_COUNT;
    al.commonattr = ATTR_CMN_NAME;
    if (getattrlist(path, &al, &b, sizeof b, FSOPT_NOFOLLOW) != 0) return errno;
    snprintf(out, size, "%s", (char *)&b.name + b.name.attr_dataoffset);
    return 0;
}

/* A: getattrlist() for each component */
static int walk(const char *path, char *out)
{
    char prefix[PATH_MAX], name[NAME_MAX * 3 + 1];
    size_t n = 0;
    out[0] = 0;
    const char *p = path;
    while (*p == '/')
    {
        const char *e = strchr(p + 1, '/');
        size_t l = e ? (size_t)(e - p) : strlen(p);
        memcpy(prefix + n, p, l); n += l; prefix[n] = 0;
        int rc = entryName(prefix, name, sizeof name);
        if (rc) { strcat(out, p); return rc; }
        strcat(out, "/"); strcat(out, name);
        p += l;
    }
    return 0;
}

/* B: open the file and ask for its path */
static int getPath(const char *path, char *out)
{
    int fd = open(path, O_EVTONLY | O_CLOEXEC);
    if (fd < 0) return errno;
    int rc = fcntl(fd, F_GETPATH, out) == 0 ? 0 : errno;
    close(fd);
    return rc;
}

/* C: realpath() */
static int real(const char *path, char *out) { return realpath(path, out) ? 0 : errno; }

/* D: stat() alone, for the times */
static int justStat(const char *path, char *out) { struct stat s; out[0] = 0; return stat(path, &s) ? errno : 0; }

typedef int (*way)(const char *, char *);
static struct { const char *name; way f; } ways[] = { {"getattrlist/component", walk}, {"F_GETPATH", getPath}, {"realpath", real}, {"stat only", justStat} };

static void show(const char *title, const char *path)
{
    char out[PATH_MAX * 3];
    printf("%s\n    asked                 %s\n", title, path);
    for (int i = 0; i < 3; i++)
    {
        out[0] = 0;
        int rc = ways[i].f(path, out);
        printf("    %-21s %s%s%s\n", ways[i].name, out, rc ? "   -> " : "", rc ? strerror(rc) : "");
    }
}

static void timing(const char *title, const char *path)
{
    char out[PATH_MAX * 3];
    printf("%s, microseconds a call:\n", title);
    for (int i = 0; i < 4; i++)
    {
        struct timespec a, b;
        int n = 20000;
        clock_gettime(CLOCK_MONOTONIC, &a);
        for (int k = 0; k < n; k++) ways[i].f(path, out);
        clock_gettime(CLOCK_MONOTONIC, &b);
        printf("    %-21s %.2f\n", ways[i].name, ((b.tv_sec - a.tv_sec) * 1e9 + (b.tv_nsec - a.tv_nsec)) / 1e3 / n);
    }
}

static void make(const char *name) { FILE *f = fopen(name, "w"); if (f) fclose(f); else perror(name); }

int main(int argc, char **argv)
{
    char p[PATH_MAX];
    const char *d = argv[1];
    /* macos show PATH...: only these */
    if (strcmp(d, "show") == 0) { for (int i = 2; i < argc; i++) show("path", argv[i]); return 0; }
    if (chdir(d)) { perror(d); return 1; }
    printf("case sensitive: %ld\n", pathconf(".", _PC_CASE_SENSITIVE));
#define P(s) (snprintf(p, sizeof p, "%s/%s", d, s), p)
    mkdir("LongDirectoryName", 0755); mkdir("LongDirectoryName/Inner", 0755); make("LongDirectoryName/Inner/File.Rex");
    show("a file, in lower case", P("longdirectoryname/inner/file.rex"));
    show("a directory", P("longdirectoryname/INNER"));
    show("a trailing slash", P("longdirectoryname/INNER/"));
    show("a file that does not exist", P("longdirectoryname/inner/None.rex"));
    symlink("LongDirectoryName", "LinkToDir"); symlink("LongDirectoryName/Inner/File.Rex", "LinkToFile.rex"); symlink("nowhere", "Dangling");
    show("through a link to a directory", P("linktodir/inner/file.rex"));
    show("a link to a file", P("LINKTOFILE.REX"));
    show("a link to nothing", P("DANGLING"));
    mkdir("a", 0755); mkdir("b", 0755);
    make("a/One.rex"); link("a/One.rex", "a/Two.rex"); link("a/One.rex", "b/Three.rex");
    show("hard link 1", P("a/ONE.rex")); show("hard link 2", P("a/TWO.rex")); show("hard link 3", P("b/THREE.rex"));
    show("hard link 1 again", P("a/one.rex"));
    { struct stat s; stat(P("a/TWO.rex"), &s); int fd = open(P("b/three.rex"), O_RDONLY); show("hard link 1, with 3 open", P("a/ONE.rex")); close(fd); }
    mkdir("NoRead", 0755); make("NoRead/File.rex"); chmod("NoRead", 0111);
    show("in a directory that can be searched but not read", P("noread/file.rex"));
    chmod("NoRead", 0755);
    make("NoOpen.rex"); chmod("NoOpen.rex", 0);
    show("a file that cannot be read", P("noopen.rex"));
    /* e with acute: composed on the disk, decomposed and upper case in the question */
    make("caf\xc3\xa9.rex");
    show("decomposed for composed", P("cafe\xcc\x81.rex"));
    show("upper case, not ASCII", P("CAF\xc3\x89.REX"));
    show("the root", "/"); show("/tmp (a link)", "/TMP"); show("/var/tmp", "/var/TMP"); show("a firm link", "/users/SHARED"); show("the system volume", "/BIN/ls");
    if (argc > 2) show("a mount point", argv[2]);
    /* a change of case made after the name was in the cache */
    make("Case.rex"); { struct stat s; stat("Case.rex", &s); } rename("Case.rex", "CASE.rex");
    show("renamed from Case.rex to CASE.rex", P("case.rex"));
    timing("3 levels below the directory", P("LongDirectoryName/Inner/File.Rex"));
    timing("the same, in lower case", P("longdirectoryname/inner/file.rex"));
    timing("does not exist", P("LongDirectoryName/Inner/None.rex"));
    { char deep[PATH_MAX]; strcpy(deep, "Deep"); mkdir(deep, 0755);
      for (int i = 0; i < 15; i++) { strcat(deep, "/Level"); mkdir(deep, 0755); } strcat(deep, "/File.rex"); make(deep); timing("16 levels below the directory", P(deep)); }
    return 0;
}
