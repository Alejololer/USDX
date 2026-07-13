# Rebuild USDX. Usage: .\rebuild.ps1 [-Installer]
# ponytail: machine-specific paths (MSYS2, FPC 3.2.2, NSIS) — adjust if toolchain moves
param([switch]$Installer)

$env:MSYSTEM = 'MSYS'
$env:PWD_WIN = $PSScriptRoot
& C:\msys64\usr\bin\bash.exe -lc 'export PATH="/usr/bin:/mingw64/bin:/c/FPC/3.2.2/bin:/c/FPC/3.2.2/bin/i386-win32:$PATH"; export MAKE=/usr/bin/make FPCCFG=/c/FPC/3.2.2/bin/i386-win32/fpc.cfg FPCDIR=/c/FPC/3.2.2 FPCMAKE=/c/FPC/3.2.2/bin/i386-win32/fpcmake; cd "$(cygpath -u "$PWD_WIN")" && make'
if ($LASTEXITCODE -ne 0) { Write-Error "make failed"; exit $LASTEXITCODE }

if ($Installer) {
    Copy-Item "$PSScriptRoot\game\*.dll" "$PSScriptRoot\installer\dependencies\dll\" -Force
    & 'C:\Program Files (x86)\NSIS\makensis.exe' "$PSScriptRoot\installer\UltraStar Deluxe.nsi"
    if ($LASTEXITCODE -ne 0) { Write-Error "makensis failed"; exit $LASTEXITCODE }
    Get-ChildItem "$PSScriptRoot\installer\dist\UltraStar*.exe"
}
