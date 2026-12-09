---
status: implemented
branch: 005-devcontainer
---

# Plan: a devcontainer for GitHub Codespaces and other cloud sandboxes

## Context

The repo is now on GitHub (`rickysullivan-gallagher/quint-exploration`, private, `main` only). Ricky wants to invite someone who can run the specs in a cloud sandbox, such as a GitHub Codespace, without installing anything locally.

A `.devcontainer/devcontainer.json` covers this. Codespaces reads it natively, and so do the other tools built on the Dev Container spec (DevPod, Coder, the VS Code Dev Containers extension).

Scope is `main`'s toolchain only: `make typecheck`, `make test`, `make check`, `make watch`. `make verify` (Lean, Veil) lives on the unpushed `004-birthday-book-proofs` branch and is out of scope. The container does not include Claude Code (Ricky's choice: toolchain only).

## What `main` needs (from `README.md` "Getting started" and the local machine)

| Tool | Why | Local version | Install in the container |
|---|---|---|---|
| Quint | typecheck, test, run | 0.35.0 | `npm install -g @informalsystems/quint@0.35.0` (npm, engines `node >= 18`) |
| Quint's Rust evaluator | `quint test` and `quint run` | v0.8.0, downloaded to `~/.quint` on first use | Downloaded on first run. The setup script runs `make test` so it is fetched at build time, not on the invitee's first command. |
| lmt | `make tangle` extracts code from the `.md` specs | `github.com/driusan/lmt` v0.0.0-20210421124901-62fe18f2f6a6 (from `go version -m ~/go/bin/lmt`) | `go install github.com/driusan/lmt@v0.0.0-20210421124901-62fe18f2f6a6` (pinned to the local version) |
| make | every target | system | apt |
| fswatch | `make watch` only | 1.21.0 | apt `fswatch` |

No Java is needed (`AGENTS.md`: Apalache isn't used).

## Files

### `.devcontainer/devcontainer.json` (new)

- `image`: `mcr.microsoft.com/devcontainers/base:ubuntu`.
- `features`:
  - `ghcr.io/devcontainers/features/node:1`, Node 24 (matches local v24).
  - `ghcr.io/devcontainers/features/go:1`, Go 1.24 (matches the Go that built the local lmt). Needed only to build lmt.
- `postCreateCommand`: `bash .devcontainer/post-create.sh`.
- `customizations.vscode.extensions`: `informal.quint-vscode` (Quint language support) and `bierner.markdown-mermaid` (the specs have Mermaid diagrams). Both IDs are taken from Ricky's installed extensions.

### `.devcontainer/post-create.sh` (new)

1. `sudo apt-get update && sudo apt-get install -y make fswatch`.
2. Install Quint 0.35.0 and lmt (pinned), as in the table above.
3. Smoke test, which also downloads the Rust evaluator: `make typecheck && make test`.
4. Uses `set -euo pipefail`, so a failed step fails the Codespace's creation visibly instead of leaving a half-set-up container.

### `README.md` (edit)

- In "Getting started", add a short "In a Codespace" subsection first. Code → Codespaces → Create codespace on `main`. Everything is installed. Run `make test`.
- Keep the local install list for people working on their own machine.
- Add `.devcontainer/` to the "Repository layout" table.

## Open items (no source in this repo, so not stated as fact)

- **Who pays for the invitee's Codespace.** Billing for Codespaces on a private repo owned by a personal account is set by GitHub's policy, not by this repo. Check GitHub's Codespaces billing docs before inviting.
- **Codespaces prebuilds** would make start-up faster, but they are a repo setting, not a file. Not part of this change.

## Order of work

1. Commit this plan as is, on `005-devcontainer`.
2. Add `.devcontainer/devcontainer.json` and `.devcontainer/post-create.sh`. Commit.
3. Update `README.md`. Commit.
4. Set this plan's status to `implemented`. Commit.

Nothing is pushed or merged without Ricky's go-ahead.

## Verification

1. **Local build with the Dev Container CLI** (Docker 29.9.3 is installed): `npx @devcontainers/cli up --workspace-folder .`. It must finish with `post-create.sh`'s `make typecheck` and `make test` passing (19 tests: 8 + 9 + 2).
2. **Run the targets inside the container**: `npx @devcontainers/cli exec --workspace-folder . make check SPEC=birthdayBook`, and the same for `birthdayBookDesign` and `birthdayBookGapsFixed`. Each must give the result its spec documents (`birthdayBookGapsFixed` warns that `bookFull` is never reached: that is Gap 2).
3. **Versions inside the container**: `quint --version` prints `0.35.0`, and `command -v lmt fswatch` finds both.
4. **Architecture caveat**: the local build runs on arm64 (Apple Silicon), and Codespaces runs on amd64. Every install above works on both (npm package, `go install` from source, apt), but the local build doesn't prove amd64. The final check is opening a Codespace on the pushed branch, which needs Ricky's go-ahead to push `005-devcontainer`.
5. Remove the local container after the check (`docker rm -f` on the container the CLI created).
