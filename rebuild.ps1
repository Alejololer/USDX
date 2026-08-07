# Rebuild USDX (full bootstrap + build) and update the installed game.
#
# Usage:
#   .\rebuild.ps1                # build game exe + copy it over the install
#   .\rebuild.ps1 -Installer     # also build the NSIS installer
#   .\rebuild.ps1 -NoInstallCopy # build only, do not touch the install
#
# Requires (install these once, defaults are fine):
#   - MSYS2   at C:\msys64        (https://www.msys2.org)
#       pacman -S --needed autoconf-wrapper automake-wrapper git make pkgconf mingw-w64-x86_64-gcc mingw-w64-x86_64-tools
#   - FPC 3.2.2 at C:\FPC\3.2.2   (fpc-3.2.2.win32.and.win64.exe, TYPE=full)
#   - Python (already installed)
#   - NSIS at C:\Program Files (x86)\NSIS   (only for -Installer)

param(
    [switch]$Installer,
    [switch]$NoInstallCopy
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$msysBash = 'C:\msys64\usr\bin\bash.exe'
$fpcDir   = 'C:\FPC\3.2.2'
$installDir = 'C:\Program Files (x86)\UltraStar Deluxe'

# --- sanity checks -----------------------------------------------------------
if (-not (Test-Path $msysBash)) {
    Write-Error "MSYS2 bash not found at $msysBash. Install MSYS2 from https://www.msys2.org (default location)."
    exit 1
}
if (-not (Test-Path $fpcDir)) {
    Write-Error "FPC not found at $fpcDir. Install fpc-3.2.2.win32.and.win64.exe to that path (TYPE=full)."
    exit 1
}
$python = (Get-Command python -ErrorAction SilentlyContinue)
if (-not $python) { $python = (Get-Command py -ErrorAction SilentlyContinue) }
if (-not $python) { Write-Error "Python not found on PATH."; exit 1 }

# --- fetch prebuilt DLLs + config-win.inc (same as CI) -----------------------
if (-not (Test-Path "$root\src\config-win.inc")) {
    Write-Host "==> Downloading prebuilt DLLs and config-win.inc ..." -ForegroundColor Cyan
    Push-Location $root
    & $python.Source dldlls.py
    if ($LASTEXITCODE -ne 0) { Pop-Location; Write-Error "dldlls.py failed"; exit 1 }

    $tmp = Join-Path $root '_dll_extract'
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
    Expand-Archive -Path "$root\usdx-dlls-x86_64.zip" -DestinationPath $tmp -Force
    Copy-Item "$tmp\config-win.inc" "$root\src\config-win.inc" -Force
    Copy-Item "$tmp\*.dll" "$root\game\" -Force
    Remove-Item $tmp -Recurse -Force
    Pop-Location
} else {
    Write-Host "==> config-win.inc already present, skipping DLL download." -ForegroundColor DarkGray
}

# --- build (autogen + configure only if needed, then make) -------------------
Write-Host "==> Building (autogen / configure / make) ..." -ForegroundColor Cyan
$env:MSYSTEM = 'MSYS'
# no double quotes inside the bash command: PowerShell mangles embedded quotes
$msysRoot = '/' + ($root -replace '\\', '/' -replace '^([A-Za-z]):', '$1')  # C:\a\b -> /C/a/b
$bashCmd = "export PATH=/usr/bin:/mingw64/bin:/c/FPC/3.2.2/bin:/c/FPC/3.2.2/bin/i386-win32:`$PATH MAKE=/usr/bin/make FPCCFG=/c/FPC/3.2.2/bin/i386-win32/fpc.cfg FPCDIR=/c/FPC/3.2.2 FPCMAKE=/c/FPC/3.2.2/bin/i386-win32/fpcmake; cd $msysRoot && { test -f config.log || ./autogen.sh; } && { test -f Makefile || ./configure; } && make"
& $msysBash -lc $bashCmd
if ($LASTEXITCODE -ne 0) { Write-Error "build failed"; exit $LASTEXITCODE }

$builtExe = Join-Path $root 'game\ultrastardx.exe'
if (-not (Test-Path $builtExe)) { Write-Error "build finished but $builtExe not found"; exit 1 }
Write-Host "==> Built $builtExe" -ForegroundColor Green

# --- copy the new exe over the installed game --------------------------------
if (-not $NoInstallCopy) {
    Write-Host "==> Copying new exe over the installed game ..." -ForegroundColor Cyan
    try {
        Copy-Item $builtExe (Join-Path $installDir 'ultrastardx.exe') -Force
        Write-Host "==> Updated $installDir\ultrastardx.exe" -ForegroundColor Green
    } catch {
        Write-Warning "Could not copy into Program Files (needs admin). Run this instead from an elevated PowerShell:"
        Write-Warning "  Copy-Item `"$builtExe`" `"$installDir\ultrastardx.exe`" -Force"
    }
}

# --- optional: build the NSIS installer --------------------------------------
if ($Installer) {
    $nsis = 'C:\Program Files (x86)\NSIS\makensis.exe'
    if (-not (Test-Path $nsis)) { Write-Error "NSIS not found at $nsis"; exit 1 }
    Copy-Item "$root\game\*.dll" "$root\installer\dependencies\dll\" -Force
    & $nsis "$root\installer\UltraStar Deluxe.nsi"
    if ($LASTEXITCODE -ne 0) { Write-Error "makensis failed"; exit $LASTEXITCODE }
    Get-ChildItem "$root\installer\dist\UltraStar*.exe"
}

Write-Host "==> Done. Open the game; the song scan should now find the full library." -ForegroundColor Green
