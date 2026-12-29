/* clang.exe / lld-link.exe -> "zig.exe clang ..." / "zig.exe lld-link ...".
   zig 0.17 embeds clang 22.1.8 and LLD 22.1.8; Blood wants files with these names. */
#include <windows.h>
#include <wchar.h>
#include <stdlib.h>

#ifndef TOOL
#error define TOOL as L"clang" or L"lld-link"
#endif

int main(void) {
    const wchar_t *zig = _wgetenv(L"SPIKE_ZIG");
    if (!zig) zig = ZIG_EXE;
    const wchar_t *p = GetCommandLineW();
    if (*p == L'"') { p++; while (*p && *p != L'"') p++; if (*p) p++; }
    else { while (*p && *p != L' ' && *p != L'\t') p++; }
    size_t n = wcslen(zig) + wcslen(TOOL) + wcslen(p) + 8;
    wchar_t *cmd = (wchar_t *)malloc(n * sizeof(wchar_t));
    _snwprintf(cmd, n, L"\"%ls\" %ls%ls", zig, TOOL, p);
    HANDLE job = CreateJobObjectW(NULL, NULL);
    JOBOBJECT_EXTENDED_LIMIT_INFORMATION lim = {0};
    lim.BasicLimitInformation.LimitFlags = JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE;
    SetInformationJobObject(job, JobObjectExtendedLimitInformation, &lim, sizeof lim);
    STARTUPINFOW si = {0}; si.cb = sizeof si;
    si.dwFlags = STARTF_USESTDHANDLES;
    si.hStdInput = GetStdHandle(STD_INPUT_HANDLE);
    si.hStdOutput = GetStdHandle(STD_OUTPUT_HANDLE);
    si.hStdError = GetStdHandle(STD_ERROR_HANDLE);
    PROCESS_INFORMATION pi = {0};
    if (!CreateProcessW(zig, cmd, NULL, NULL, TRUE, CREATE_SUSPENDED, NULL, NULL, &si, &pi)) return 127;
    AssignProcessToJobObject(job, pi.hProcess);
    ResumeThread(pi.hThread);
    WaitForSingleObject(pi.hProcess, INFINITE);
    DWORD code = 1; GetExitCodeProcess(pi.hProcess, &code);
    return (int)code;
}
