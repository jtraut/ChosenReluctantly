# META3a: copies the HQ fixtures (400 shares, a Rogue and a Wizard loadout) to a scratch folder and launches the game on them. Never touches the real user:// files.
# Usage: powershell -File tools\seed_hq_scratch.ps1 [-Class rogue|wizard] [-Dir screenshots\scratch\hq] [-NoLaunch]
# The files are refreshed on every call, so a half-spent wallet or tree is reset. Launch args are printed first.
param(
    [string]$Class = "rogue",
    [string]$Dir = "screenshots\scratch\hq",
    [switch]$NoLaunch
)
$root = Split-Path -Parent $PSScriptRoot
if (-not [System.IO.Path]::IsPathRooted($Dir)) { $Dir = Join-Path $root $Dir }
New-Item -ItemType Directory -Force -Path $Dir | Out-Null
Copy-Item -Force (Join-Path $root "tests\fixtures\hq\profile_400.json") (Join-Path $Dir "profile.json")
Copy-Item -Force (Join-Path $root "tests\fixtures\hq\loadouts.json") (Join-Path $Dir "loadouts.json")
$gameArgs = @("--class=$Class", "--runs-finished=1", "--profile-path=$(Join-Path $Dir 'profile.json')", "--loadouts-path=$(Join-Path $Dir 'loadouts.json')")
$gameArgs | ForEach-Object { Write-Output $_ }
if ($NoLaunch) { exit 0 }
$godot = $env:GODOT_BIN
if (-not $godot) {
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if ($cmd) { $godot = $cmd.Source }
}
if (-not $godot -or -not (Test-Path $godot)) { Write-Error "Godot 4 executable not found. Set GODOT_BIN."; exit 1 }
Push-Location $root
try { & $godot --path . -- @gameArgs } finally { Pop-Location }
