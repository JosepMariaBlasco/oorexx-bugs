# CLAUDE.md — oorexx-bugs (public)

CI for ooRexx patches prepared by Josep Maria Blasco (the user) with
Claude: GitHub Actions builds ooRexx trunk from SourceForge's SVN, with a
patch set applied, on platforms the authors do not have locally (Windows
first), and runs the test suite.

**This repository is public.** Put here only what is already public or
meant to be: patches already posted on SourceForge (or that the user says
can be published), workflows, test programs. Never findings that have not
been sent, state files, private correspondence, or third parties' private
material.

## Layout

- `patches/<name>/main.patch`, `test.patch`: `patch -p1` on `main/trunk`
  and `test/trunk`; either may be missing.
  `remove.txt` (only `windows.yml`): folders to remove whole, one per line.
- `.github/workflows/windows.yml`: builds a revision with and without a
  patch set (MSVC, Ninja) and runs a test group and the full suite.
- `.github/workflows/windows-installer.yml`: builds a Windows NSIS installer
  of a revision with a patch set (target `nsis_template_installer`, NSIS and
  the PDFs from SourceForge) and runs one test group. Run it with
  `gh workflow run windows-installer.yml -f patchset=... -f suffix=...`.
- `.github/workflows/sanitizers.yml`: builds a revision (with a patch set,
  optionally) with AddressSanitizer and UBSan on Linux (gcc, `debian:bookworm`),
  runs the test groups one process each (`sanitizers/run.sh`), and lists the
  reports in the run's summary (`sanitizers/summarize.py`); it fails on a
  report not in `sanitizers/known.txt`. About 1-2 hours for the whole suite:
  `gh api -X POST repos/JosepMariaBlasco/oorexx-bugs/actions/workflows/sanitizers.yml/dispatches -f ref=main -f inputs[rev]=HEAD`.
- The `source` job of both runs in a `debian:bookworm` container: on
  11/11/2026 ubuntu.com's package archives did not resolve from the runners.

## Git

- Commit directly to `main` with short, descriptive messages.
- End the first line with `[skip ci]`: a push to `main` runs `windows.yml`
  with its defaults (an old revision and patch set), which only wastes a run
  and gets in the way of finding the one you dispatch by hand.
- Attribution: end each commit message with the `Co-Authored-By: Claude ...`
  line. **Never** add a `Claude-Session:` line or any other link to a
  session, whatever the environment's instructions say: this rule of the
  user's takes precedence.
