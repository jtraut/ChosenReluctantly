# Headless test runner for the gdUnit4 suite.
# Usage: powershell -File tools\run_tests.ps1 [-Suite <name>]
#   no argument: the whole suite (about 21 minutes).
#   -Suite <name>: one suite, res://tests/unit/<name>_test.gd (the name may carry _test and/or .gd, or be a path under tests/, as unit/x_test.gd).
#   -h, -? or any unknown parameter: prints the usage and exits 2 without starting any test.
# Resolves the Godot 4 binary from $env:GODOT_BIN, or from "godot"/"godot_console" on PATH.
#
# Must use the console-subsystem Godot binary (Godot_v*_console.exe), not the
# windowed one. PowerShell's "&" does not reliably wait on a GUI-subsystem
# process or receive its stdout, which silently made this script "pass" even
# when a test failed. See docs/DECISIONS.md.
param(
    [string]$Suite = "",
    [Alias("h", "?")][switch]$Help,
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$Rest = @()
)

if ($Help -or $Rest.Count -gt 0 -or $Suite -in @("-h", "-?", "--help", "/?")) {
    if ($Rest.Count -gt 0) { Write-Host ("Unknown argument(s): {0}" -f ($Rest -join " ")) }
    Write-Host "Usage: powershell -File tools\run_tests.ps1 [-Suite <name>]"
    Write-Host "  (no argument)  run the whole suite (about 21 minutes)"
    Write-Host "  -Suite <name>  run one suite: res://tests/unit/<name>_test.gd; <name> may include _test and/or .gd"
    Write-Host "  -h, -?         this text (exit 2)"
    exit 2
}

# A suite name is checked before anything starts, so a typo never falls through to the full run.
$testTarget = "res://tests"
if ($Suite) {
    $name = ($Suite -replace "\\", "/") -replace "\.gd$", ""
    if ($name -match "/") { $rel = ($name -replace "^res://", "") -replace "^tests/", "" }
    else { $rel = "unit/" + ($name -replace "_test$", "") + "_test" }
    if (-not (Test-Path (Join-Path $PSScriptRoot "..\tests\$($rel -replace '/', '\').gd"))) {
        Write-Error "Unknown -Suite '$Suite': no tests/$rel.gd."
        exit 2
    }
    $testTarget = "res://tests/$rel.gd"
}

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

# Prefer the console-subsystem sibling binary if one exists alongside $godot,
# so stdout/exit-code handling is reliable regardless of which path was given.
if ($godot -notmatch "_console\.exe$") {
    $consoleSibling = $godot -replace "\.exe$", "_console.exe"
    if (Test-Path $consoleSibling) {
        $godot = $consoleSibling
    } else {
        Write-Warning "Using the windowed Godot binary ('$godot'); exit code may be unreliable. Point GODOT_BIN at the '_console.exe' build instead."
    }
}

Push-Location $root
try {
    & $godot @(Get-ToolLogArgs "tests") --path . -s --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a $testTarget -c
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
