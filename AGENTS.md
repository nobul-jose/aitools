## Cursor Cloud specific instructions

### Overview

aitools is a CLI-based knowledge system (bash + Python + Node.js + Perl). No package manager dependencies — all Python uses stdlib only. No `npm install`, `pip install`, or similar steps needed.

### Required runtimes

- Bash 4.0+
- Python 3.10+ (stdlib only — no pip packages)
- Node.js 18+ (used inline via `node -e` for JSON processing)
- Git
- Perl 5.10+

Node.js is **not** pre-installed in the Cursor Cloud VM. The update script installs it from NodeSource.

### Key commands

| Task | Command |
|------|---------|
| Lint / compliance | `bash scripts/check-script-compliance.sh` |
| Prereq detection check | `bash scripts/check-prereq-detection.sh` |
| Build deploy scripts | `bash scripts/build-deploy.sh` |
| Init harness DB | `python3 scripts/harness-db.py init` |
| Harness status | `python3 scripts/harness-db.py status` |
| CLI help | `bash scripts/aitools --help` |

### Gotchas

- `build-deploy.sh` requires `shared/claude-shared.md` which is not committed to the repo. This file is generated or managed locally. The build will fail on a fresh clone — this is expected and not a bug.
- The harness DB subcommand `ol add` (operational learning) requires an active session context — it returns exit code 1 if no session is active.
- `mission end --status` accepts `complete`, `failed`, or `killed` — not `completed`.
- `.aitools/` directory (sessions, harness.db) is runtime-only and gitignored. Run `python3 scripts/harness-db.py init` to create it.
- All `.sh` scripts have OS guards that reject Windows shells (MINGW/MSYS/CYGWIN). Use `.ps1` counterparts on Windows.
