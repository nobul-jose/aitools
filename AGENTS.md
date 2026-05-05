## Cursor Cloud specific instructions

### Overview

aitools is a cross-platform CLI tooling management and knowledge system (Bash + PowerShell + Python stdlib). There are **no external package dependencies** — no `package.json`, `requirements.txt`, or `pyproject.toml`. All Python scripts use the standard library only.

### System requirements

- **Python 3.10+** — required for all `.py` scripts (`harness-db.py`, `generate-dashboard.py`, `read-session.py`, `sync-relay-to-cursor-agents.py`)
- **Bash 5.0+** — required for all `.sh` scripts
- **Perl 5.10+** — used by `build-deploy.sh` and check scripts for text processing
- **SQLite** — embedded via Python `sqlite3` stdlib module

### Lint / check commands

| Check | Command |
|-------|---------|
| Script standards compliance | `bash scripts/check-script-compliance.sh` |
| Pre-commit checklist | `bash scripts/check-pre-commit.sh [--fix]` |
| Pre-push checklist | `bash scripts/check-pre-push.sh` |
| Post-push checklist | `bash scripts/check-post-push.sh` |
| Bash syntax (all scripts) | `for f in scripts/*.sh; do bash -n "$f"; done` |
| Python syntax (all scripts) | `for f in scripts/*.py; do python3 -m py_compile "$f"; done` |

### Build

`bash scripts/build-deploy.sh` generates self-contained deploy scripts in `deploy/` from `scripts/` + `shared/`. **Note:** This requires `shared/claude-shared.md` which was not included in the initial cherry-pick into this repo — the build will fail until that file is created.

### Core functionality (harness DB)

```bash
python3 scripts/harness-db.py init
python3 scripts/harness-db.py session start --id <id> [--schwerpunkt <text>]
python3 scripts/harness-db.py log --session <id> --type sitrep --message "text"
python3 scripts/harness-db.py mission start --session <id> --mission <name> --type <type>
python3 scripts/harness-db.py mission end --session <id> --mission <name> --status complete
python3 scripts/harness-db.py session end --id <id>
python3 scripts/harness-db.py status
```

### Gotchas

- The pre-commit check (step 1) expects git identity `Jose <jose@nobul.tech>` — this will fail in cloud agent environments with different git config. This is expected.
- `check-script-compliance.sh` step 11 (SilentlyContinue result check) has 2 pre-existing failures. Not introduced by cloud setup.
- PowerShell validation (`pwsh`) is not available in the cloud agent environment — PS1 syntax checks are skipped. This is fine for Linux-only work.
- `.aitools/` directory (sessions, harness.db) is a runtime artifact — it is gitignored and should not be committed.
- The `scripts/aitools` entry point is the main CLI. Run `bash scripts/aitools --help` for available commands.
