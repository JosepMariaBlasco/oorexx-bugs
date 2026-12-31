@echo off
rem no "setlocal enabledelayedexpansion" around the arguments: they are what is being tried
set here=%GITHUB_WORKSPACE%
mkdir "%here%\p1" "%here%\p 2"
cd /d "%here%\p1" && 7z x -y ..\build\*portable*.zip > nul
cd /d "%here%\p 2" && 7z x -y ..\build\*portable*.zip > nul
for /d %%d in ("%here%\p1\*") do call :one "%%d"
for /d %%d in ("%here%\p 2\*") do call :one "%%d"
exit /b 0

:one
echo ================ %1
echo -- setup in its own folder
cd /d %1
call setupoorexx.cmd
echo setup: %errorlevel%
dir /b *.cmd
echo -- called from another folder
cd /d C:\
call "%~1\rxenv.cmd" rexx -v
call "%~1\rxenv.cmd" rexx "%here%\ci\portable\args.rex" "a b" "" x=1 4 5 6 7 8 9 10
echo call: rc %errorlevel% (7 expected)
cmd /c ""%~1\rxenv.cmd" rexx "%here%\ci\portable\args.rex" x=1"
echo cmd /c: rc %errorlevel% (7 expected)
powershell -NoProfile -Command "& '%~1\rxenv.cmd' rexx '%here%\ci\portable\args.rex' 'x=1'; Write-Host \"PowerShell: rc $LASTEXITCODE (7 expected)\""
echo -- setenv2rxenv
cmd /c "call "%~1\setenv2rxenv.cmd" > nul & where rexx & rexx -e "say .rexxinfo~executable value('OOREXX_HOME',,'ENVIRONMENT')""
echo -- setup started from another folder
del %1\rxenv.cmd %1\setenv2rxenv.cmd
call "%~1\setupoorexx.cmd"
dir /b %1\*.cmd
exit /b 0
