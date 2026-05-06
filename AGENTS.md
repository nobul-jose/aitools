# AGENTS.md

## Cursor Cloud specific instructions

### Overview

This is `aitools` — a CLI-based self-learning provenance-aware knowledge system for managing AI coding tool configurations. It is **not** a traditional web/API app. It consists of:

- **Bash/PowerShell scripts** (`scripts/`) — the core CLI and setup system
- **Python utilities** (`scripts/*.py`) — SQLite DB operations, dashboard generation (stdlib only, no pip packages)
- **Shared templates** (`shared/`) — hooks, skills, MCP configs deployed to user machines
- **Build system** (`scripts/build-deploy.sh`) — generates self-contained `deploy/` scripts from source + shared templates

### Prerequisites

- Bash 4+, Python 3.10+, Git, Perl 5, Node.js 22+ (via nvm)
- Load nvm before running node-dependent commands: `export NVM_DIR="$HOME/.nvm" && [ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"`

### Running lint/checks

```bash
bash scripts/check-pre-commit.sh        # Pre-commit checklist (syntax, formatting, build freshness)
bash scripts/check-pre-push.sh          # Pre-push checklist (secrets, WIP commits, release notes)
bash scripts/check-script-compliance.sh  # Script standards compliance audit
```

Note: `check-pre-commit.sh` step 1 (Git identity) will fail in Cloud Agent VMs — this is expected since it checks for the repo owner's identity.

### Running the build

The build (`bash scripts/build-deploy.sh`) requires `shared/claude-shared.md` which is a personal template file **not tracked in git**. In Cloud Agent VMs without this file, the build will fail at the first check. This is expected — the build is designed to run on developer machines where the file exists.

### Running Python tools

All Python scripts use stdlib only (no pip packages needed):
```bash
python3 scripts/harness-db.py --help     # Harness DB CLI
python3 scripts/generate-dashboard.py    # Dashboard generator
python3 scripts/read-session.py          # Session reader
```

### Key gotchas

- `shared/claude-shared.md` is intentionally not in git — it's a personal config template with `{{PLACEHOLDER}}` tokens interpolated at build time from the user's profile.json.
- The `deploy/` directory contains committed build artifacts. If you modify `scripts/` or `shared/`, the pre-commit check (step 3) expects `deploy/` to be rebuilt.
- PowerShell validation (`pwsh`) is optional on Linux — the build warns but succeeds without it.
- The `aitools` CLI (at `scripts/aitools`) expects `~/.aitools/config.json` for repo path resolution. Without it, it falls back to `$HOME/repos/aitools`.
