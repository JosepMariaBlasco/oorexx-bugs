# The cases for windows.c. Needs an administrator (links, net use, subst).
$ErrorActionPreference = 'Continue'
$w = "$PWD\windows.exe"
$d = 'C:\StoredNameProbe'
New-Item -ItemType Directory "$d\RequiresCase.Directory\Inner Directory Long" -Force | Out-Null
Set-Content "$d\RequiresCase.Directory\Inner Directory Long\Library File.cls" 'x'
Set-Content "$d\RequiresCase.Directory\Lib.cls" 'x'
New-Item -ItemType Directory "$d\Part1234" -Force | Out-Null; Set-Content "$d\Part1234\Lib.cls" 'x'
cmd /c mklink /D "$d\LinkToDirectory" "$d\RequiresCase.Directory"
cmd /c mklink "$d\LinkToFile.cls" "$d\RequiresCase.Directory\Lib.cls"
cmd /c mklink /J "$d\JunctionToDirectory" "$d\RequiresCase.Directory"
cmd /c mklink "$d\DanglingLink.cls" "$d\nowhere"
subst S: "$d\RequiresCase.Directory"
net share ProbeShare="$d" /grant:everyone,full
net use N: \\localhost\ProbeShare
function show($title, $path) { Write-Output "== $title"; & $w show $path }
show 'long directory, lower case' "$d\requirescase.directory\lib.cls".Replace('C:\S','c:\s').ToLower()
show 'two long directories' "$d\requirescase.directory\inner directory long\library file.cls".ToLower()
show 'short directory' 'c:\storednameprobe\part1234\lib.cls'
show 'a directory' "$d\requirescase.directory\INNER directory long"
show 'does not exist' "$d\requirescase.directory\None.cls"
show 'does not exist, nor its directory' "$d\requirescase.directory\NoDir\None.cls"
show 'link to a directory' "$d\linktodirectory\lib.cls"
show 'link to a file' "$d\linktofile.cls"
show 'link to nothing' "$d\danglinglink.cls"
show 'junction' "$d\junctiontodirectory\lib.cls"
show 'subst drive' 's:\inner directory long\library file.cls'
show 'mapped drive' 'n:\requirescase.directory\lib.cls'
show 'UNC' '\\LOCALHOST\probeshare\requirescase.directory\lib.cls'
show 'the prefix \\?\' "\\?\$d\requirescase.directory\lib.cls"
show 'a root' 'c:\'
show 'pagefile, always in use' 'c:\PAGEFILE.SYS'
Write-Output '== 8.3 names'; fsutil 8dot3name query C:; cmd /c dir /x "$d"
show 'short name' 'C:\progra~1\COMMON~1'
Write-Output '== a directory that cannot be listed (deny RD to everyone)'
icacls "$d\RequiresCase.Directory" /deny 'Everyone:(RD)'
& $w show "$d\requirescase.directory\lib.cls" "$d\requirescase.directory\inner directory long\library file.cls"
icacls "$d\RequiresCase.Directory" /remove:d Everyone
Write-Output '== a per-directory case-sensitive directory'
New-Item -ItemType Directory "$d\CaseSensitive" | Out-Null
fsutil file setCaseSensitiveInfo "$d\CaseSensitive" enable
Set-Content "$d\CaseSensitive\Lib.cls" 'x'; Set-Content "$d\CaseSensitive\lib.cls" 'x'; cmd /c dir /b "$d\CaseSensitive"
& $w show "$d\CaseSensitive\Lib.cls" "$d\CaseSensitive\lib.cls"
Write-Output '== times'
$deep = $d; 1..14 | ForEach-Object { $deep += '\LongLevelName' }; New-Item -ItemType Directory $deep -Force | Out-Null; Set-Content "$deep\File.cls" 'x'
& $w time "$d\RequiresCase.Directory\Lib.cls" "$d\requirescase.directory\lib.cls" "$deep\File.cls" "$d\RequiresCase.Directory\None.cls" 'N:\RequiresCase.Directory\Lib.cls'
exit 0
