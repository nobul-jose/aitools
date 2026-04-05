# hh.ps1 — honest harness (Windows): git pull, status, then aitools (with optional args)
# Usage: hh [-Help] [-n|-status-only] [-NoPull] [aitools args...]
# Examples: hh install   hh gitpull   hh -Help   hh --help

param(
    [switch]$Help,
    [switch]$n,
    [Alias("status-only")]
    [switch]$StatusOnly,
    [switch]$NoPull,
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ForwardedArgs
)

$ErrorActionPreference = "Stop"

function Find-AitoolsRepo {
    if ($env:AITOOLS_REPO -and (Test-Path (Join-Path $env:AITOOLS_REPO "scripts\build-deploy.sh"))) {
        return $env:AITOOLS_REPO
    }
    $cur = (Get-Location).Path
    while ($true) {
        $bd = Join-Path $cur "scripts\build-deploy.sh"
        $git = Join-Path $cur ".git"
        if ((Test-Path $bd) -and (Test-Path $git)) { return $cur }
        $parent = Split-Path $cur -Parent
        if ($parent -eq $cur -or $cur -eq "") { break }
        $cur = $parent
    }
    $cfg = Join-Path $env:USERPROFILE ".aitools\config.json"
    if (Test-Path $cfg) {
        try {
            $j = Get-Content $cfg -Raw | ConvertFrom-Json
            $rp = $j.repoPath
            if (-not $rp) { $rp = $j.aiToolingRepoPath }
            if ($rp -and (Test-Path (Join-Path $rp "scripts\build-deploy.sh"))) { return $rp }
        } catch {}
    }
    return $null
}

function Show-HhHelp {
    $rp = Find-AitoolsRepo
    $lib = if ($rp) { Join-Path $rp "scripts\aitools-lib.ps1" } else { $null }
    if ($lib -and (Test-Path $lib)) {
        . $lib
        Initialize-Logging "hh"
        Log "help: hh (honest harness) + aitools --help" "ok"
    } else {
        $fallback = Join-Path $env:LOCALAPPDATA "aitools"
        if (-not (Test-Path $fallback)) { New-Item -ItemType Directory -Path $fallback -Force | Out-Null }
        $lf = Join-Path $fallback "deploy.log"
        $ts = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
        $cfgHint = Join-Path $env:USERPROFILE ".aitools\config.json"
        Add-Content -Path $lf -Value "[$ts] [hh] [info] help: hh + aitools (repo not resolved — set repoPath in $cfgHint)" -Encoding utf8
    }

    @"
Honest harness (hh) — Windows
  Runs git pull --ff-only (unless -NoPull / HH_NO_PULL=1), prints branch +
  harness path status, then runs aitools with any extra arguments.

Sync vs install (read once):
  hh / aitools           Config sync only — does not install Python, Node, or other system tools
  hh install             Runs the full installer, then the same deploy as plain hh

hh-only switches (use first):
  -Help, -n, -StatusOnly, -NoPull

Examples:
  hh                         # same as: aitools
  hh install                 # aitools install
  hh gitpull                 # aitools gitpull
  hh -NoPull                 # skip harness pull; then aitools
  hh -n                      # pull + status + [RELAY] only; no aitools

Everything after switches is passed to aitools.

"@ | Write-Host

    Write-Host "--- aitools --help ---"
    $aitoolsPs1 = Join-Path $env:USERPROFILE ".local\bin\aitools.ps1"
    if (Test-Path $aitoolsPs1) {
        & $aitoolsPs1 --help
    } else {
        Write-Warning "aitools.ps1 not found at $aitoolsPs1 — run aitools-install"
    }
}

if ($Help) {
    Show-HhHelp
    exit 0
}

if ($null -ne $ForwardedArgs -and $ForwardedArgs.Count -eq 1 -and ($ForwardedArgs[0] -eq '--help' -or $ForwardedArgs[0] -eq '-h')) {
    Show-HhHelp
    exit 0
}

$repo = Find-AitoolsRepo
if (-not $repo) {
    Write-Error "hh: cannot find aitools repo (cd into clone, set repoPath in .aitools\config.json, or set AITOOLS_REPO)"
    exit 1
}

Set-Location $repo

Write-Host "== hh (honest harness) @ $repo =="
Write-Host ""

if (-not $NoPull -and $env:HH_NO_PULL -ne "1") {
    Write-Host "-- git pull --"
    git pull --ff-only
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "hh: git pull failed — continuing with local tip"
    }
    Write-Host ""
}

Write-Host "-- Branch --"
git status -sb
Write-Host ""
Write-Host "-- Harness paths (relay, shared, deploy, build script, .cursorignore) --"
git status --short -- `
    .aitools/channel/relay.md `
    shared/ `
    deploy/ `
    scripts/build-deploy.sh `
    .cursorignore `
    2>$null
Write-Host ""
Write-Host "Reminder: relay.md lives in this repo — git pull/push here moves it with the rest of main."
Write-Host "Outbound: [RELAY] runs before aitools (full hh) or alone (hh -n); use [e] to add/commit/push."
Write-Host ""

if ($n -or $StatusOnly) {
    if ($ForwardedArgs -and $ForwardedArgs.Count -gt 0) {
        Write-Warning "hh: ignoring aitools arguments with -n/-StatusOnly: $($ForwardedArgs -join ' ')"
    }
    $rob = Join-Path $repo "scripts\relay-outbound-prompt.ps1"
    if (Test-Path $rob) {
        . $rob
        $relayRc = Invoke-RelayOutboundPrompt -RepoPath $repo
        if ($relayRc -eq 2) { exit 2 }
    }
    exit 0
}

# Same [RELAY] as aitools, before deploy; HH_INVOKED skips duplicate at end of aitools.ps1
$rob = Join-Path $repo "scripts\relay-outbound-prompt.ps1"
if (Test-Path $rob) {
    . $rob
    $relayRc = Invoke-RelayOutboundPrompt -RepoPath $repo
    if ($relayRc -eq 2) { exit 2 }
}
$env:HH_INVOKED = '1'

$aitoolsPs1 = Join-Path $env:USERPROFILE ".local\bin\aitools.ps1"
if (Test-Path $aitoolsPs1) {
    try {
        if ($null -eq $ForwardedArgs -or $ForwardedArgs.Count -eq 0) {
            & $aitoolsPs1
        } else {
            & $aitoolsPs1 @ForwardedArgs
        }
        exit $LASTEXITCODE
    } finally {
        Remove-Item Env:\HH_INVOKED -ErrorAction SilentlyContinue
    }
}
Remove-Item Env:\HH_INVOKED -ErrorAction SilentlyContinue
Write-Error "hh: aitools.ps1 not found at $aitoolsPs1 — run aitools-install"
exit 1
