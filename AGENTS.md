## Cursor Cloud specific instructions

### What this codebase is

aitools is a self-learning, provenance-aware knowledge system — shell scripts (bash/PS1), Python scripts (stdlib only), JSON registries, and markdown documentation. There is no package manager dependency file (no `package.json`, `requirements.txt`, etc.) because all Python scripts use only the standard library.

### Required system prerequisites

- **Bash 5.0+**, **Python 3.10+** (with `sqlite3` stdlib module), **Perl 5.10+**, **Node.js 18+**, **Git**
- Node.js is needed by `aitools-lib.sh` for JSON operations (`normalize_json`, deploy state tracking, config merging)

### Lint / check commands

- Pre-commit checks: `bash scripts/check-pre-commit.sh`
- Script compliance: `bash scripts/check-script-compliance.sh`
- Prereq detection: `bash scripts/check-prereq-detection.sh`
- All bash syntax: `for f in scripts/*.sh shared/hooks/*.sh; do bash -n "$f"; done`
- All Python syntax: `for f in scripts/*.py; do python3 -m py_compile "$f"; done`

### Build

- `bash scripts/build-deploy.sh` — generates self-contained deploy scripts in `deploy/`. Requires `shared/claude-shared.md` (user-specific, not committed) and a valid `~/.aitools/config.json` with `userRepoPath`. Will fail in CI/cloud without these personal files — this is by design.

### Key Python scripts

- `python3 scripts/harness-db.py init` — initializes SQLite harness database at `.aitools/harness.db`
- `python3 scripts/harness-db.py status` — shows DB status
- `python3 scripts/generate-dashboard.py --estimate <path> --output <path>` — generates HTML dashboard from a running estimate JSON

### Non-obvious gotchas

- The pre-commit check step 1 (Git identity) expects `Jose <jose@nobul.tech>`. Cloud agents will always fail this check — it's expected and not a bug.
- The script compliance check step 11 (`SilentlyContinue`) reports 2 known issues in PS1 files — this is a pre-existing condition in the repo.
- `build-deploy.sh` is the only build step. It's bash-only by design (no PS1 variant needed). It cannot run without `shared/claude-shared.md` which is a personal file not in the repo.
- All `.sh` scripts must have the executable bit set in git (`100755`). The pre-commit check enforces this.
- Every `.sh` script must have a paired `.ps1` script (cross-platform pairing requirement).
