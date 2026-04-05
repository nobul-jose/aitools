#!/usr/bin/env bash
# relay-outbound-prompt.sh — [RELAY] prompt when relay.md is dirty or main is ahead of origin
#
# Sourced by scripts/aitools and hh.sh:
#   source "$repo/scripts/relay-outbound-prompt.sh"
#   relay_outbound_prompt "$repo"
#
# Or run directly:
#   bash scripts/relay-outbound-prompt.sh /path/to/aitools
#
# Env:
#   AITOOLS_SKIP_RELAY_PROMPT=1  — skip (automation / CI)
#   CI                           — non-interactive: one-line hint only
#   RELAY_PROMPT_FORCE=1         — prompt even when CI is set (TTY only)
#   AITOOLS_RELAY_COMMIT_MSG     — default commit subject when [e] runs (overrides voice)
#   RELAY_COMMIT_VOICE           — agent | commander | unset (neutral harness sync)

relay_outbound_default_commit_msg() {
    if [ -n "${AITOOLS_RELAY_COMMIT_MSG:-}" ]; then
        printf '%s' "$AITOOLS_RELAY_COMMIT_MSG"
        return
    fi
    case "${RELAY_COMMIT_VOICE:-}" in
        agent|assistant|a)
            printf '%s' "channel: relay — agent/harness update"
            ;;
        commander|cmd|c)
            printf '%s' "channel: relay — commander update"
            ;;
        *)
            printf '%s' "channel: relay — harness sync"
            ;;
    esac
}

# Run suggested outbound git steps: add relay (if dirty), commit, push (if safe).
# Args: $1=repo $2=relay_rel $3=start_dirty (0/1)
relay_outbound_execute() {
    local repo="$1" relay_rel="$2" start_dirty="$3"

    if [ "$start_dirty" -eq 1 ]; then
        git -C "$repo" add -- "$relay_rel" || return 2
        local def_msg
        def_msg=$(relay_outbound_default_commit_msg)
        printf '  Commit message (default: %s):\n  ' "$def_msg" > /dev/tty
        local commit_msg
        read -r commit_msg < /dev/tty
        commit_msg=$(printf '%s' "$commit_msg" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        if [ -z "$commit_msg" ]; then
            commit_msg="$def_msg"
        fi
        if ! git -C "$repo" commit -m "$commit_msg"; then
            printf '  commit failed (nothing staged?)\n' > /dev/tty
            return 2
        fi
    fi

    local behind_now=0
    if git -C "$repo" rev-parse --verify origin/main >/dev/null 2>&1; then
        behind_now=$(git -C "$repo" rev-list --count HEAD..origin/main 2>/dev/null || echo 0)
    fi
    behind_now=${behind_now:-0}
    if [ "$behind_now" -gt 0 ]; then
        printf '  Push skipped: %s commit(s) behind origin/main — pull (e.g. git pull --rebase origin main), then push.\n' "$behind_now" > /dev/tty
        return 0
    fi

    local unpushed=0
    if git -C "$repo" rev-parse --verify origin/main >/dev/null 2>&1; then
        unpushed=$(git -C "$repo" rev-list --count origin/main..HEAD 2>/dev/null || echo 0)
    fi
    unpushed=${unpushed:-0}
    if [ "$unpushed" -gt 0 ]; then
        if ! git -C "$repo" push; then
            printf '  push failed\n' > /dev/tty
            return 2
        fi
        printf '  pushed.\n' > /dev/tty
    else
        printf '  nothing to push (already synced with origin).\n' > /dev/tty
    fi
    return 0
}

relay_outbound_prompt() {
    local repo="${1:?relay_outbound_prompt: repo path required}"
    local relay_rel=".aitools/channel/relay.md"
    local relay_path="$repo/$relay_rel"

    [ -d "$repo/.git" ] || return 0
    [ -f "$relay_path" ] || return 0

    if [ "${AITOOLS_SKIP_RELAY_PROMPT:-}" = "1" ]; then
        return 0
    fi

    local dirty=0
    if [ -n "$(git -C "$repo" status --porcelain -- "$relay_rel" 2>/dev/null)" ]; then
        dirty=1
    fi

    local ahead=0 behind=0 branch_name
    branch_name=$(git -C "$repo" branch --show-current 2>/dev/null || echo main)
    if git -C "$repo" rev-parse --verify origin/main >/dev/null 2>&1; then
        ahead=$(git -C "$repo" rev-list --count origin/main..HEAD 2>/dev/null || echo 0)
        behind=$(git -C "$repo" rev-list --count HEAD..origin/main 2>/dev/null || echo 0)
    fi
    ahead=${ahead:-0}
    behind=${behind:-0}

    [ "$dirty" -eq 1 ] || [ "${ahead:-0}" -gt 0 ] || return 0

    local tty_ok=false
    if (printf '' > /dev/tty) 2>/dev/null; then
        tty_ok=true
    fi

    if [ -n "${CI:-}" ] && [ -z "${RELAY_PROMPT_FORCE:-}" ]; then
        printf '\033[33m[RELAY]\033[0m %s — uncommitted relay and/or unpushed commits (see git status)\n' "$relay_rel" >&2
        return 0
    fi

    if ! $tty_ok; then
        printf '\033[33m[RELAY]\033[0m %s — uncommitted relay and/or unpushed commits — run: git -C %s status -sb\n' \
            "$relay_rel" "$repo" >&2
        return 0
    fi

    printf '\n\033[33m[RELAY]\033[0m Outbound relay / git — other machines need your commits.\n' > /dev/tty
    if [ "$dirty" -eq 1 ]; then
        printf '  %s: local changes (not committed)\n' "$relay_rel" > /dev/tty
    fi
    if [ "${ahead:-0}" -gt 0 ]; then
        printf '  %s: %s commit(s) ahead of origin/main (not pushed)\n' "$branch_name" "$ahead" > /dev/tty
    fi
    if [ "${behind:-0}" -gt 0 ]; then
        printf '  %s: also %s behind origin/main — pull before push if others committed\n' "$branch_name" "$behind" > /dev/tty
    fi
    printf '\n  Suggested commands:\n' > /dev/tty
    printf '    git add %s\n' "$relay_rel" > /dev/tty
    printf '    git commit -m "<see default below>"\n' > /dev/tty
    printf '    git push\n' > /dev/tty
    printf '\n  [e]xecute (git add / commit / push)  [q]uit (exit 2)  [c]ontinue  [s]how git status\n' > /dev/tty
    printf '  choice [e/q/c/s] (default e — Enter): ' > /dev/tty
    local choice
    read -r choice < /dev/tty
    case "$(printf '%s' "$choice" | tr '[:upper:]' '[:lower:]')" in
        ''|e|e*)
            relay_outbound_execute "$repo" "$relay_rel" "$dirty" || return $?
            ;;
        q|q*)
            return 2
            ;;
        c|c*)
            return 0
            ;;
        s|s*)
            git -C "$repo" status -sb > /dev/tty
            printf '\n' > /dev/tty
            ;;
        *)
            return 0
            ;;
    esac
    return 0
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    relay_outbound_prompt "${1:?usage: $0 /path/to/aitools}"
    exit $?
fi
