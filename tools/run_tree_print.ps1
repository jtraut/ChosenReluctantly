# Prints a passive tree as a readable list (META2b): id, kind, cost, links, choice group, rule text.
# Usage: powershell -File tools\run_tree_print.ps1 [-Tree rogue] [-Dir res://data/trees]
# Exit code 1 when the tree is missing or invalid. Reads data only. Resolves the Godot 4 binary the same way tools/run_tests.ps1 does.

param(
    [string]$Tree = "rogue",
    [string]$Dir = ""
)

. "$PSScriptRoot/sim_log.ps1"
$root = Split-Path -Parent $PSScriptRoot
$godot = $env:GODOT_BIN
if (-not $godot) {
    $cmd = Get-Command godot_console -ErrorAction SilentlyContinue
    if (-not $cmd) { $cmd = Get-Command godot -ErrorAction SilentlyContinue }
    if ($cmd) { $godot = $cmd.Source }
}
if (-not $godot -or -not (Test-Path $godot)) {
    Write-Error "Godot 4 executable not found. Set GODOT_BIN to its full path, or add 'godot'/'godot_console' to PATH."
    exit 1
}
if ($godot -notmatch "_console\.exe$") {
    $consoleSibling = $godot -replace "\.exe$", "_console.exe"
    if (Test-Path $consoleSibling) { $godot = $consoleSibling }
}

Push-Location $root
try {
    $extra = @("--tree=$Tree")
    if ($Dir) { $extra += "--dir=$Dir" }
    & $godot --headless @(Get-ToolLogArgs "tree_print") --path . -s res://tools/tree_print.gd -- @extra
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
