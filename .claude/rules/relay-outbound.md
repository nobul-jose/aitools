---
paths:
  - .aitools/channel/relay.md
  - scripts/relay-outbound-prompt.sh
  - scripts/relay-outbound-prompt.ps1
  - scripts/aitools
  - scripts/aitools.ps1
  - scripts/hh.sh
  - scripts/hh.ps1
---

## Relay outbound (git) — not managed deploy

**`.aitools/channel/relay.md`** lives **inside this repo**. It is **not** a managed
user file like `~/.claude/CLAUDE.md` (those use `[REVIEW]` / `deploy_managed_file`
during deploy — see `@.claude/rules/managed-file-deployment.md`).

**Inbound (pull):** `aitools` / `hh` runs `git pull` on the aitools clone
(`relay.md` is inside that repo — one pull updates it with `main`), then
deploy and relay → `AGENTS.md` when Python is available.

**Order:** **`hh`** runs the **`[RELAY]`** prompt **before** `aitools` when
outbound is needed; **`aitools`** alone runs **`[RELAY]`** **after** deploy.
Set **`HH_INVOKED=1`** internally by **`hh`** so the child **`aitools`** does
not prompt twice.

**Outbound (commit + push):** Only the commander (or a shell with credentials)
can publish. After **`aitools`** or **`hh -n`**, the harness may show a
**`[RELAY]`** prompt when:

- `relay.md` has **uncommitted** changes, or
- the current branch is **ahead of `origin/main`** (unpushed commits).

Script sources: `scripts/relay-outbound-prompt.sh` (bash / Git Bash),
`scripts/relay-outbound-prompt.ps1` (PowerShell). Menu order: **[e]** execute
first (**Enter** defaults to **e**), **[q]** quit (exit 2), **[c]** continue,
**[s]** show `git status -sb`. **[e]** runs `git add` / `git commit` / `git push`
for relay when dirty (push skipped if behind `origin/main`).

**Commit message default** (when **[e]** runs and you press Enter at the prompt):
- **`AITOOLS_RELAY_COMMIT_MSG`** — if set, used as the full default subject (agents
  or automation can export this before `hh` / `aitools`).
- Else **`RELAY_COMMIT_VOICE`**: **`agent`** (or `assistant`, `a`) →
  `channel: relay — agent/harness update`; **`commander`** (or `cmd`, `c`) →
  `channel: relay — commander update`; unset → `channel: relay — harness sync`.

**Skip automation:** `AITOOLS_SKIP_RELAY_PROMPT=1`. **CI / non-interactive:**
short hint only (or set `RELAY_PROMPT_FORCE=1` to force the full prompt when a
TTY exists).

**Agent behavior:** If you edited `relay.md`, propose **`git add` / `git commit` /
`git push`** with a **`channel:`** subject (see relay.md). Do not claim push
succeeded without evidence. Do not put tokens or secrets in relay or commit
messages.
