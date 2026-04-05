#!/usr/bin/env bash
# hh — honest harness: git pull, harness status, then run aitools (with optional args)
#
# Resolves the aitools repo (walk up from cwd, then ~/.aitools/config.json repoPath).
# Usage:
#   hh                      # git pull + status + aitools (same as: aitools)
#   hh install              # git pull + status + aitools install
#   hh gitpull --patch      # ... + aitools gitpull --patch
#   hh -n                   # git pull + status + [RELAY] only; no aitools
#   hh --status-only        # same as -n
#   hh --no-pull            # skip git pull (offline / you pulled already)
#   hh --no-pull mcp        # skip hh pull; then aitools mcp
#
# Any argument not consumed by hh is forwarded to aitools verbatim (see: aitools --help).
#
# Env: AITOOLS_REPO — override repo root if set.
# Env: HH_NO_PULL=1 — same as --no-pull

set -euo pipefail

find_aitools_repo() {
  if [ -n "${AITOOLS_REPO:-}" ] && [ -f "${AITOOLS_REPO}/scripts/build-deploy.sh" ]; then
    echo "${AITOOLS_REPO}"
    return 0
  fi
  local cur="$PWD"
  while true; do
    if [ -f "$cur/scripts/build-deploy.sh" ] && [ -d "$cur/.git" ]; then
      echo "$cur"
      return 0
    fi
    case "$cur" in
      /|.) break ;;
    esac
    local parent
    parent="$(dirname "$cur")"
    if [ "$parent" = "$cur" ]; then break; fi
    cur="$parent"
  done
  local cfg="${HOME}/.aitools/config.json"
  if [ -f "$cfg" ] && command -v node >/dev/null 2>&1; then
    local rp
    rp="$(node -e "
const fs = require('fs');
const path = require('path');
const home = process.env.HOME || process.env.USERPROFILE || '';
try {
  const j = JSON.parse(fs.readFileSync(path.join(home, '.aitools', 'config.json'), 'utf8'));
  const r = j.repoPath || j.aiToolingRepoPath || '';
  process.stdout.write(r);
} catch (e) {}
" 2>/dev/null | tr -d '\r\n')"
    if [ -n "$rp" ] && [ -f "$rp/scripts/build-deploy.sh" ]; then
      echo "$rp"
      return 0
    fi
  fi
  return 1
}

# Log + print combined help (hh first, then aitools --help). Matches aitools-lib log targets.
hh_emit_help() {
  local rp lib=""
  rp="$(find_aitools_repo 2>/dev/null || true)"
  if [ -n "$rp" ]; then
    lib="$rp/scripts/aitools-lib.sh"
  fi
  if [ -n "$lib" ] && [ -f "$lib" ]; then
    # shellcheck disable=SC1090
    source "$lib"
    logging_init "hh"
    log "help: hh (honest harness) + aitools --help" "ok"
  else
    local log_dir="${XDG_STATE_HOME:-$HOME/.local/state}/aitools"
    [ "$(uname -s)" = "Darwin" ] && log_dir="$HOME/Library/Logs/aitools"
    mkdir -p "$log_dir" 2>/dev/null || true
    printf '[%s] [hh] [info] help: hh + aitools (repo not resolved — minimal log; set repoPath in ~/.aitools/config.json)\n' \
      "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"${log_dir}/deploy.log" 2>/dev/null || true
  fi

  cat <<'EOF'
Honest harness (hh) — macOS / Linux
  Runs git pull --ff-only (unless --no-pull / HH_NO_PULL=1), prints branch +
  harness path status (relay, shared/, deploy/, build-deploy.sh, .cursorignore),
  then [RELAY] outbound (if needed), then aitools. Relay.md is in this repo —
  pull brings it; [e] in [RELAY] commits/pushes it with the rest of main.

Sync vs install (read once):
  hh / aitools           Config sync only — does not install Python, Node, or other system tools
  hh install             Runs the full installer, then the same deploy as plain hh

hh-only flags (must come first):
  --no-pull, -n, --status-only, -h, --help

Examples:
  hh                         # same as: aitools
  hh install                 # aitools install (tools + deploy)
  hh gitpull                 # aitools gitpull
  hh mcp                     # aitools mcp
  hh --no-pull               # skip harness pull; then aitools
  hh -n                      # pull + status + [RELAY] prompt only; no aitools
  hh --dry-run install       # forwarded: aitools --dry-run install

Everything after hh flags is passed to aitools (see below).

EOF

  echo "--- aitools --help ---"
  if command -v aitools >/dev/null 2>&1; then
    aitools --help
  else
    printf '%s\n' "aitools: command not found — run aitools-install, or: bash <repo>/scripts/aitools --help" >&2
  fi
}

STATUS_ONLY=false
NO_PULL=false
HELP=false
FORWARD=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    -n|--status-only) STATUS_ONLY=true; shift ;;
    --no-pull)        NO_PULL=true; shift ;;
    -h|--help)        HELP=true; shift ;;
    --)
      shift
      FORWARD+=("$@")
      break
      ;;
    *)
      FORWARD+=("$1")
      shift
      ;;
  esac
done

if $HELP; then
  if [ ${#FORWARD[@]} -gt 0 ]; then
    printf 'hh: warning: --help ignores extra arguments (%s); for aitools subcommand help use e.g. hh install --help\n' "${FORWARD[*]}" >&2
  fi
  hh_emit_help
  exit 0
fi

if $STATUS_ONLY && [ ${#FORWARD[@]} -gt 0 ]; then
  echo "hh: ignoring aitools arguments with -n/--status-only: ${FORWARD[*]}" >&2
fi

REPO_ROOT="$(find_aitools_repo)" || {
  echo "hh: cannot find aitools repo (cd into clone, set repoPath in ~/.aitools/config.json, or export AITOOLS_REPO)" >&2
  exit 1
}

cd "$REPO_ROOT"

echo "== hh (honest harness) @ $(pwd) =="
echo ""

if ! $NO_PULL && [ "${HH_NO_PULL:-}" != "1" ]; then
  echo "-- git pull --"
  git pull --ff-only || echo "hh: warn: git pull failed — continuing with local tip" >&2
  echo ""
fi

echo "-- Branch --"
git status -sb
echo ""

echo "-- Harness paths (relay, shared, deploy, build script, .cursorignore) --"
git status --short -- \
  .aitools/channel/relay.md \
  shared/ \
  deploy/ \
  scripts/build-deploy.sh \
  .cursorignore \
  2>/dev/null || true

echo ""
echo "Reminder: relay.md lives in this repo — git pull/push here moves it with the rest of main."
echo "Outbound: [RELAY] runs before aitools (full hh) or alone (hh -n); use [e] to add/commit/push."
echo ""

if $STATUS_ONLY; then
  _rob="$REPO_ROOT/scripts/relay-outbound-prompt.sh"
  if [ -f "$_rob" ]; then
    # shellcheck disable=SC1090
    source "$_rob"
    relay_outbound_prompt "$REPO_ROOT" || exit $?
  fi
  exit 0
fi

if ! command -v aitools >/dev/null 2>&1; then
  echo "hh: aitools not on PATH — install via aitools-install, or run: bash scripts/aitools" >&2
  exit 1
fi

# Same [RELAY] prompt as aitools (c/e/q/s), but before deploy so relay can be committed first.
# HH_INVOKED=1 skips duplicate prompt at end of aitools.
_rob="$REPO_ROOT/scripts/relay-outbound-prompt.sh"
if [ -f "$_rob" ]; then
  # shellcheck disable=SC1090
  source "$_rob"
  relay_outbound_prompt "$REPO_ROOT" || exit $?
fi
export HH_INVOKED=1
exec aitools "${FORWARD[@]}"
