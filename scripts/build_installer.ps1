# Builds Windows installer from an already-exported Godot game.
# Prerequisites:
#   1. Godot 4.7 — export to build\MyNewGame.exe (Project → Export)
#   2. Inno Setup 6 — https://jrsoftware.org/isinfo.php

$ErrorActionPreference = "Stop"
$Root = Split-Path $PSScriptRoot -Parent
$BuildDir = Join-Path $Root "build"
$ExePath = Join-Path $BuildDir "MyNewGame.exe"
$IssPath = Join-Path $BuildDir "installer.iss"

$IsccCandidates = @(
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe"
)

if (-not (Test-Path $ExePath)) {
    Write-Host "ERROR: Game exe not found at: $ExePath" -ForegroundColor Red
    Write-Host ""
    Write-Host "Export the game first in Godot 4.7:"
    Write-Host "  Project -> Export -> Windows Desktop -> Export Project"
    Write-Host "  Output path: build\MyNewGame.exe"
    exit 1
}

# Optional: convert SVG icon to ICO for the installer (requires Godot export or manual icon.ico)
$IconIco = Join-Path $BuildDir "icon.ico"
$IconSvg = Join-Path $Root "icon.svg"
if (-not (Test-Path $IconIco) -and (Test-Path $IconSvg)) {
    Write-Host "NOTE: build\icon.ico not found — installer will use default icon."
    Write-Host "      Add a 256x256 .ico to build\icon.ico for a custom setup icon."
}

$Iscc = $IsccCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $Iscc) {
    Write-Host "ERROR: Inno Setup 6 not found." -ForegroundColor Red
    Write-Host "Download: https://jrsoftware.org/isinfo.php"
    exit 1
}

Write-Host "Compiling installer with: $Iscc"
& $Iscc $IssPath

$Setup = Get-ChildItem $BuildDir -Filter "MyNewGame_Setup_*.exe" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($Setup) {
    Write-Host ""
    Write-Host "Done! Installer:" -ForegroundColor Green
    Write-Host "  $($Setup.FullName)"
} else {
    Write-Host "Installer compilation finished. Check build\ for output."
}
