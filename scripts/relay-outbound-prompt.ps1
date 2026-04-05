# relay-outbound-prompt.ps1 — [RELAY] prompt when relay.md is dirty or main is ahead of origin
#
# Dot-source then: Invoke-RelayOutboundPrompt -RepoPath $repo
# Used by scripts/aitools.ps1 and hh.ps1
#
# Env: AITOOLS_RELAY_COMMIT_MSG (override default subject), RELAY_COMMIT_VOICE (agent|commander)

function Get-RelayDefaultCommitMsg {
    if ($env:AITOOLS_RELAY_COMMIT_MSG) { return $env:AITOOLS_RELAY_COMMIT_MSG }
    switch ($env:RELAY_COMMIT_VOICE) {
        { $_ -in 'agent', 'assistant', 'a' } { return 'channel: relay — agent/harness update' }
        { $_ -in 'commander', 'cmd', 'c' } { return 'channel: relay — commander update' }
        default { return 'channel: relay — harness sync' }
    }
}

function Invoke-RelayOutboundExecute {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RepoPath,
        [Parameter(Mandatory = $true)]
        [string]$RelayRel,
        [Parameter(Mandatory = $true)]
        [bool]$StartDirty
    )

    if ($StartDirty) {
        git -C $RepoPath add -- $RelayRel
        if ($LASTEXITCODE -ne 0) { return 2 }
        $defMsg = Get-RelayDefaultCommitMsg
        $msg = Read-Host "  Commit message (default: $defMsg)"
        if ([string]::IsNullOrWhiteSpace($msg)) { $msg = $defMsg }
        git -C $RepoPath commit -m $msg
        if ($LASTEXITCODE -ne 0) {
            Write-Host '  commit failed (nothing staged?)'
            return 2
        }
    }

    git -C $RepoPath rev-parse --verify origin/main 2>$null | Out-Null
    $behindNow = 0
    if ($LASTEXITCODE -eq 0) {
        $bOut = git -C $RepoPath rev-list --count 'HEAD..origin/main' 2>$null
        if ($bOut -match '^\d+$') { $behindNow = [int]$bOut }
    }
    if ($behindNow -gt 0) {
        Write-Host "  Push skipped: $behindNow commit(s) behind origin/main — pull (e.g. git pull --rebase origin main), then push."
        return 0
    }

    $unpushed = 0
    git -C $RepoPath rev-parse --verify origin/main 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
        $uOut = git -C $RepoPath rev-list --count 'origin/main..HEAD' 2>$null
        if ($uOut -match '^\d+$') { $unpushed = [int]$uOut }
    }
    if ($unpushed -gt 0) {
        git -C $RepoPath push
        if ($LASTEXITCODE -ne 0) {
            Write-Host '  push failed'
            return 2
        }
        Write-Host '  pushed.'
    } else {
        Write-Host '  nothing to push (already synced with origin).'
    }
    return 0
}

function Invoke-RelayOutboundPrompt {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RepoPath
    )

    if ($env:AITOOLS_SKIP_RELAY_PROMPT -eq '1') { return 0 }

    $relayRel = '.aitools/channel/relay.md'
    $relayFull = Join-Path $RepoPath $relayRel
    if (-not (Test-Path (Join-Path $RepoPath '.git'))) { return 0 }
    if (-not (Test-Path $relayFull)) { return 0 }

    $porcelain = git -C $RepoPath status --porcelain -- $relayRel 2>$null
    $dirty = [bool]$porcelain

    $ahead = 0
    $behind = 0
    $branchName = (git -C $RepoPath branch --show-current 2>$null)
    if (-not $branchName) { $branchName = 'main' }

    git -C $RepoPath rev-parse --verify origin/main 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
        $aOut = git -C $RepoPath rev-list --count 'origin/main..HEAD' 2>$null
        $bOut = git -C $RepoPath rev-list --count 'HEAD..origin/main' 2>$null
        if ($aOut -match '^\d+$') { $ahead = [int]$aOut }
        if ($bOut -match '^\d+$') { $behind = [int]$bOut }
    }

    if (-not $dirty -and $ahead -le 0) { return 0 }

    if ($env:CI -and -not $env:RELAY_PROMPT_FORCE) {
        Write-Host "[RELAY] $relayRel — uncommitted relay and/or unpushed commits (see git status)" -ForegroundColor Yellow
        return 0
    }

    if (-not [Environment]::UserInteractive) {
        Write-Host "[RELAY] $relayRel — run: git -C `"$RepoPath`" status -sb" -ForegroundColor Yellow
        return 0
    }

    Write-Host ""
    Write-Host "[RELAY] Outbound relay / git — other machines need your commits." -ForegroundColor Yellow
    if ($dirty) {
        Write-Host "  ${relayRel}: local changes (not committed)"
    }
    if ($ahead -gt 0) {
        Write-Host "  ${branchName}: $ahead commit(s) ahead of origin/main (not pushed)"
    }
    if ($behind -gt 0) {
        Write-Host "  ${branchName}: also $behind behind origin/main — pull before push if others committed"
    }
    Write-Host ""
    Write-Host "  Suggested commands:"
    Write-Host "    git add $relayRel"
    Write-Host '    git commit -m "<see default when you run [e]>"'
    Write-Host "    git push"
    Write-Host ""
    Write-Host "  [e]xecute (git add / commit / push)  [q]uit (exit 2)  [c]ontinue  [s]how git status"
    $choice = Read-Host "  choice [e/q/c/s] (default e — Enter)"
    $c = if ($null -eq $choice) { '' } else { "$choice".Trim().ToLowerInvariant() }
    if ($c -match '^q') { return 2 }
    if ($c -match '^c') { return 0 }
    if ($c -match '^s') {
        git -C $RepoPath status -sb
        Write-Host ""
        return 0
    }
    if ([string]::IsNullOrWhiteSpace($c) -or $c -match '^e') {
        return Invoke-RelayOutboundExecute -RepoPath $RepoPath -RelayRel $relayRel -StartDirty:$dirty
    }
    return 0
}
