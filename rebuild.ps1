# Rebuild USDX. Usage: .\rebuild.ps1 [-Installer]
# ponytail: machine-specific paths (MSYS2, FPC 3.2.2, NSIS) — adjust if toolchain moves
param([switch]$Installer)

# no double quotes inside the bash command: PowerShell 5.1 mangles embedded
# quotes when passing arguments to native executables
$env:MSYSTEM = 'MSYS'
& C:\msys64\usr\bin\bash.exe -lc 'export PATH=/usr/bin:/mingw64/bin:/c/FPC/3.2.2/bin:/c/FPC/3.2.2/bin/i386-win32:$PATH MAKE=/usr/bin/make FPCCFG=/c/FPC/3.2.2/bin/i386-win32/fpc.cfg FPCDIR=/c/FPC/3.2.2 FPCMAKE=/c/FPC/3.2.2/bin/i386-win32/fpcmake; cd /c/Users/acarl/Documents/USDX && make'
if ($LASTEXITCODE -ne 0) { Write-Error "make failed"; exit $LASTEXITCODE }

if ($Installer) {
    Copy-Item "$PSScriptRoot\game\*.dll" "$PSScriptRoot\installer\dependencies\dll\" -Force
    & 'C:\Program Files (x86)\NSIS\makensis.exe' "$PSScriptRoot\installer\UltraStar Deluxe.nsi"
    if ($LASTEXITCODE -ne 0) { Write-Error "makensis failed"; exit $LASTEXITCODE }
    Get-ChildItem "$PSScriptRoot\installer\dist\UltraStar*.exe"
}
