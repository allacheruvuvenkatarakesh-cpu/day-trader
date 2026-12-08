# install-day-trader.ps1
# Installs the 11 day-trader skills (plus the day-trader coordinator) for Claude Code on Windows.
# Run in PowerShell from the folder holding the .skill files you downloaded:
#   powershell -ExecutionPolicy Bypass -File .\install-day-trader.ps1
# Installs to %USERPROFILE%\.claude\skills (global). Pass -Project to install
# into .\.claude\skills of the current folder instead.

param([switch]$Project)

$ErrorActionPreference = "Stop"

# 1. Python 3.8+ (the skills use only the standard library)
$py = $null
foreach ($cand in @("py -3", "python", "python3")) {
    try {
        $v = Invoke-Expression "$cand --version" 2>$null
        if ($v -match "Python 3\.(\d+)" -and [int]$Matches[1] -ge 8) { $py = $cand; break }
    } catch {}
}
if (-not $py) {
    Write-Host "Python 3.8+ not found. Install it from https://www.python.org/downloads/ (tick 'Add python.exe to PATH')," -ForegroundColor Red
    Write-Host "then turn off the Microsoft Store aliases: Settings > Apps > Advanced app settings > App execution aliases." -ForegroundColor Red
    exit 1
}
Write-Host "Python OK: $py ($v)"

# 2. Where the skills go
if ($Project) { $dest = Join-Path (Get-Location) ".claude\skills" }
else          { $dest = Join-Path $env:USERPROFILE ".claude\skills" }
New-Item -ItemType Directory -Force -Path $dest | Out-Null

# 3. Unpack every .skill file (each is a zip holding one skill folder)
$files = Get-ChildItem -Path . -Filter "*.skill"
if ($files.Count -eq 0) { Write-Host "No .skill files in $(Get-Location)." -ForegroundColor Red; exit 1 }
foreach ($f in $files) {
    $zip = Join-Path $env:TEMP ($f.BaseName + ".zip")
    Copy-Item $f.FullName $zip -Force
    Expand-Archive -Path $zip -DestinationPath $dest -Force
    Remove-Item $zip
    Write-Host "Installed $($f.BaseName)"
}
if (Test-Path ".\day-trader\SKILL.md") {
    Copy-Item ".\day-trader" -Destination $dest -Recurse -Force
    Write-Host "Installed day-trader (coordinator)"
}

# 4. Verify each skill has a SKILL.md and its scripts compile
$ok = 0; $bad = 0
foreach ($d in Get-ChildItem -Path $dest -Directory | Where-Object { $_.Name -like "trader-*" -or $_.Name -eq "day-trader" }) {
    if (-not (Test-Path (Join-Path $d.FullName "SKILL.md"))) { Write-Host "MISSING SKILL.md: $($d.Name)" -ForegroundColor Red; $bad++; continue }
    foreach ($s in Get-ChildItem -Path $d.FullName -Filter "*.py") {
        Invoke-Expression "$py -m py_compile `"$($s.FullName)`""
        if ($LASTEXITCODE -ne 0) { Write-Host "SYNTAX ERROR: $($s.FullName)" -ForegroundColor Red; $bad++ }
    }
    $ok++
}
Write-Host "$ok skills found in $dest, $bad problems."

# 5. Starter config in the current folder (paper trading on)
$cfg = ".\trader\config.json"
if (-not (Test-Path $cfg)) {
    New-Item -ItemType Directory -Force -Path ".\trader" | Out-Null
    Copy-Item (Join-Path $dest "trader-budget\config.example.json") $cfg
    Write-Host "Wrote $cfg (paper: true). Edit the limits and sec_user_agent before trading."
}
Write-Host "Done. Restart Claude Code, then type /trader-scanner (or /day-trader) to check the skills load."
