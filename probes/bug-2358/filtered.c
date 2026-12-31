/* Runs a command as UAC does when it is not elevated: the same user, with the
   administrators group for deny only, no privileges, and medium integrity.
   The machines of GitHub have UAC off, and with it there is no such token to
   be had from the system. Returns the return code of the command. */
#define _WIN32_WINNT 0x0601
#include <windows.h>
#include <stdio.h>
#include <string.h>

static int fail(const char *what)
{
    fprintf(stderr, "filtered: %s failed, error %lu\n", what, GetLastError());
    return 250;
}

int main(void)
{
    HANDLE token, limited;
    if (!OpenProcessToken(GetCurrentProcess(), TOKEN_ALL_ACCESS, &token)) return fail("OpenProcessToken");
    if (!CreateRestrictedToken(token, LUA_TOKEN, 0, NULL, 0, NULL, 0, NULL, &limited)) return fail("CreateRestrictedToken");

    BYTE medium[SECURITY_MAX_SID_SIZE], sys[SECURITY_MAX_SID_SIZE];
    DWORD size = sizeof(medium);
    if (!CreateWellKnownSid(WinMediumLabelSid, NULL, medium, &size)) return fail("CreateWellKnownSid");
    size = sizeof(sys);
    if (!CreateWellKnownSid(WinLocalSystemSid, NULL, sys, &size)) return fail("CreateWellKnownSid");
    TOKEN_MANDATORY_LABEL label;
    label.Label.Sid = medium;
    label.Label.Attributes = SE_GROUP_INTEGRITY;
    if (!SetTokenInformation(limited, TokenIntegrityLevel, &label, sizeof(label) + GetLengthSid(medium))) return fail("TokenIntegrityLevel");

    /* what the process creates belongs to the user, as with UAC */
    BYTE user[sizeof(TOKEN_USER) + SECURITY_MAX_SID_SIZE];
    if (!GetTokenInformation(token, TokenUser, user, sizeof(user), &size)) return fail("TokenUser");
    PSID sid = ((TOKEN_USER *)user)->User.Sid;
    TOKEN_OWNER owner;
    owner.Owner = sid;
    if (!SetTokenInformation(limited, TokenOwner, &owner, sizeof(owner))) return fail("TokenOwner");
    BYTE space[512];
    TOKEN_DEFAULT_DACL dacl;
    dacl.DefaultDacl = (PACL)space;
    if (!InitializeAcl(dacl.DefaultDacl, sizeof(space), ACL_REVISION)
        || !AddAccessAllowedAce(dacl.DefaultDacl, ACL_REVISION, GENERIC_ALL, sid)
        || !AddAccessAllowedAce(dacl.DefaultDacl, ACL_REVISION, GENERIC_ALL, sys)
        || !SetTokenInformation(limited, TokenDefaultDacl, &dacl, sizeof(dacl))) return fail("TokenDefaultDacl");

    /* the command is all that follows our own name */
    char *p = GetCommandLineA();
    if (*p == '"') { p = strchr(p + 1, '"'); p = p ? p + 1 : ""; }
    else while (*p && *p != ' ') p++;
    while (*p == ' ') p++;

    STARTUPINFOA si = { sizeof(si) };
    PROCESS_INFORMATION pi;
    if (!CreateProcessAsUserA(limited, NULL, p, NULL, NULL, TRUE, 0, NULL, NULL, &si, &pi)) return fail("CreateProcessAsUser");
    WaitForSingleObject(pi.hProcess, INFINITE);
    DWORD rc = 251;
    GetExitCodeProcess(pi.hProcess, &rc);
    return (int)rc;
}
