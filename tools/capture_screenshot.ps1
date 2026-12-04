# Windowed screenshot capture of the real game (needs a renderer; headless cannot capture).
# Usage: powershell -File tools\capture_screenshot.ps1 [-Preset reward_screen] [-After "3.0,5.0"] [-Out screenshots\shot.png] [-Scenario hp_bars] [-Resolution 1920x1080] [-TrueSize 2560x1440] [-Extra "--run-seed=7"] [-ReplaceExtra] [-PrintArgs] [-Class wizard] [-Actions "0.5:dodge"] [-AtBossAttack volley|ground_pound]
# A normal launch is a run (RunMain): use -Scenario "" to capture it. With a scenario you get the endless arena.
# With -Preset, -Extra ADDS to the preset's own extras (TL6); where both give the same --flag=, the explicit -Extra value wins. -ReplaceExtra drops the preset's extras (the old behaviour).
# Resolves Godot like tools\run_tests.ps1 (GODOT_BIN, else godot_console/godot on PATH, preferring *_console.exe).
param(
    [string]$Preset = "",    # a named capture from tools\capture_presets.json (reward_screen, removal_screen, boss_smash, bd1_*, ...); explicit parameters below override it
    [string]$After = "3.0",
    [string]$Out = "screenshots\shot.png",
    [string]$Scenario = "hp_bars",
    [string]$Resolution = "1280x720",
    [string]$TrueSize = "",  # e.g. "2560x1440": render in an oversized SubViewport (not clamped to the monitor)
    [string]$Class = "",     # rogue|wizard: with a scenario, play it as that class (its own deck, HP, dodge charges); passed as --class=
    [string]$Actions = "",   # scripted taps "<seconds>:<input action>[,...]", e.g. "0.5:dodge,0.9:dodge" (passed as --press=)
    [string]$AtBossAttack = "", # e.g. "volley": -After times count from the moment a boss starts winding up that attack
    [switch]$PrintArgs,      # print the resolved game arguments, one per line, and exit 0 without launching (checks a preset or an -Extra merge)
    [switch]$ReplaceExtra,   # with -Preset: -Extra replaces the preset's extras instead of merging into them
    [string[]]$Extra = @()   # more user args, e.g. "--run-room=10","--run-clear-after=2" (Milestone 3a run launch args)
)

. "$PSScriptRoot/sim_log.ps1"
. "$PSScriptRoot/boss_attack.ps1"
. "$PSScriptRoot/job_guard.ps1"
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
    else { Write-Warning "Using the windowed Godot binary; exit code may be unreliable. Point GODOT_BIN at the '_console.exe' build." }
}

if ($Preset) {
    $presetFile = Join-Path $PSScriptRoot "capture_presets.json"
    $presets = Get-Content -Raw $presetFile | ConvertFrom-Json
    $entry = $presets.PSObject.Properties[$Preset]
    if (-not $entry) {
        Write-Error ("Unknown -Preset '{0}'. Known presets: {1}" -f $Preset, (($presets.PSObject.Properties.Name) -join ", "))
        exit 2
    }
    $entry = $entry.Value
    if (-not $PSBoundParameters.ContainsKey("After") -and $entry.after) { $After = [string]$entry.after }
    if (-not $PSBoundParameters.ContainsKey("Scenario")) { $Scenario = [string]$entry.scenario }
    if (-not $PSBoundParameters.ContainsKey("Class") -and $entry.class) { $Class = [string]$entry.class }
    if (-not $PSBoundParameters.ContainsKey("AtBossAttack") -and $entry.at_boss_attack) { $AtBossAttack = [string]$entry.at_boss_attack }
    if (-not $PSBoundParameters.ContainsKey("Actions") -and $entry.actions) { $Actions = [string]$entry.actions }
    if ($entry.extra -and -not ($PSBoundParameters.ContainsKey("Extra") -and $ReplaceExtra)) {
        # TL6: merge. Both lists are split at "," before a "--" (as below); an explicit "--flag=" replaces the preset's same flag, which keeps its place.
        $presetArgs = @($entry.extra | ForEach-Object { $_ -split ",(?=--)" } | Where-Object { $_ })
        $explicitArgs = @($Extra | ForEach-Object { $_ -split ",(?=--)" } | Where-Object { $_ })
        $flagOf = { param([string]$a) if ($a -match '^(--[^=]+)') { $Matches[1] } else { $a } }
        $explicitFlags = @($explicitArgs | ForEach-Object { & $flagOf $_ })
        $kept = @($presetArgs | Where-Object { (& $flagOf $_) -notin $explicitFlags })
        $Extra = @($kept) + @($explicitArgs)
    }
    if (-not $PSBoundParameters.ContainsKey("Out")) { $Out = "screenshots\$Preset.png" }
    # META3a: a preset may seed a scratch profile and/or loadouts file from a fixture ("seed_profile", "seed_loadouts": repo-relative paths). Fresh copies go to
    # screenshots\scratch\<preset>\ (git-ignored, never the real user:// files) and are named with --profile-path= / --loadouts-path= unless -Extra already names them.
    if ($entry.seed_profile -or $entry.seed_loadouts) {
        $scratchDir = Join-Path $root "screenshots\scratch\$Preset"
        New-Item -ItemType Directory -Force -Path $scratchDir | Out-Null
        $given = @($Extra | ForEach-Object { $_ -split ",(?=--)" })
        foreach ($seed in @(@("seed_profile", "profile.json", "--profile-path="), @("seed_loadouts", "loadouts.json", "--loadouts-path="))) {
            $source = $entry.($seed[0])
            if (-not $source -or ($given | Where-Object { $_ -like ($seed[2] + "*") })) { continue }
            $target = Join-Path $scratchDir $seed[1]
            Copy-Item -Force (Join-Path $root ([string]$source)) $target
            $Extra = @($Extra) + @($seed[2] + $target)
        }
    }
}
# TL3b: -AtBossAttack takes an attack id from data/bosses.json (smash, slam, volley, ...) or the attack's label as a name (ground_pound for "Ground pound",
# which is the slam). A bad name exits 2 and lists the valid ones, instead of the game refusing the launch after the window opens.
if ($AtBossAttack) {
    $resolved = Resolve-BossAttack -Name $AtBossAttack -BossesFile (Join-Path $root "data/bosses.json")
    if (-not $resolved.Id) {
        Write-Error ("Unknown -AtBossAttack '{0}'. Valid: {1}" -f $AtBossAttack, ($resolved.Valid -join ", "))
        exit 2
    }
    $AtBossAttack = $resolved.Id
    # TL4: with no scenario and no --run-room / --run-node there is no boss to wait for, and the game would sit for ScreenshotCapture's 90 s ANCHOR_TIMEOUT before exiting 1.
    $hasBossRoom = $false
    foreach ($arg in @($Extra | ForEach-Object { $_ -split ",(?=--)" })) { if ($arg -match '^--run-(room|node)=') { $hasBossRoom = $true } }
    $scenarioHasBoss = $false
    if ($Scenario) {
        $scenarioEntry = (Get-Content -Raw (Join-Path $root "data/scenarios.json") | ConvertFrom-Json).PSObject.Properties[$Scenario]
        if ($scenarioEntry) { $scenarioHasBoss = @($scenarioEntry.Value.PSObject.Properties.Name | Where-Object { $_ -like "boss*" }).Count -gt 0 }
    }
    if (-not $scenarioHasBoss -and -not $hasBossRoom) {
        Write-Error "-AtBossAttack needs a boss: give a boss -Scenario (one with boss_attacks, boss_phase or boss_indices in data/scenarios.json) or -Extra '--run-room=<boss room>' (as the boss_smash preset does); otherwise no boss ever starts and the capture would wait 90 s."
        exit 2
    }
}
if (-not [System.IO.Path]::IsPathRooted($Out)) { $Out = Join-Path $root $Out }
$userArgs = @("--screenshot-after=$After", "--screenshot-out=$Out")
if ($Scenario) { $userArgs += "--scenario=$Scenario" }
if ($Class) { $userArgs += "--class=$Class" }
if ($Actions) { $userArgs += "--press=$Actions" }
if ($AtBossAttack) { $userArgs += "--at-boss-attack=$AtBossAttack" }
# "-File" passes "a","b" as one comma string, so split it, but only before a "--": a "--press=0.5:dodge,1:slot_1" list keeps its commas (TL5: a plain "," split cut it to its first step).
$userArgs += ($Extra | ForEach-Object { $_ -split ",(?=--)" } | Where-Object { $_ })
if ($TrueSize -and -not $Scenario) { $userArgs += "--run" }  # VpCapture hosts RunMain only with --run

if ($PrintArgs) { $userArgs | ForEach-Object { Write-Output $_ }; exit 0 }

# TL4: join a kill-on-close job so a hard-killed wrapper takes the Godot child with it (tools/job_guard.ps1).
$null = Add-KillOnCloseJob
Push-Location $root
try {
    if ($TrueSize) {
        # tools/VpCapture.tscn hosts Main in a SubViewport of exactly this size; same scenario/capture args.
        & $godot @(Get-ToolLogArgs "capture") --path . res://tools/VpCapture.tscn -- "--size=$TrueSize" @userArgs
    } else {
        & $godot @(Get-ToolLogArgs "capture") --path . --resolution $Resolution -- @userArgs
    }
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
