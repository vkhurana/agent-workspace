# agent-workspace

A disposable Docker container pre-loaded with [opencode](https://opencode.ai), git, and the GitHub Copilot CLI, for running coding agents in an isolated workspace. Configs and credentials are mounted from the host; the project lives in a mounted volume, so the container can be deleted and everything (auth, sessions, work) resumed later.

## Tools included

- opencode (`opencode-ai` npm package)
- GitHub Copilot CLI (`@github/copilot` npm package)
- git, `gh` (GitHub CLI), plus `openssh-client`, `ripgrep`, `jq`, `curl`, `zip`/`unzip`

## Mounts

| Host path | Container path | Mode | Purpose |
|---|---|---|---|
| `$PROJECT_DIR` | `/workspace` | rw | Your project. Lives on the host, so it survives container deletion |
| `~/.config/opencode` | `/home/node/.config/opencode` | ro | opencode config (`opencode.json`, skills, etc.) |
| `~/.local/share/opencode` | `/home/node/.local/share/opencode` | rw | opencode sessions, `auth.json`, snapshots. **This is what makes `opencode --continue` / `--session` work across container recreations** |
| `~/.cache/opencode` | `/home/node/.cache/opencode` | rw | opencode cache |
| `~/.copilot` | `/home/node/.copilot` | rw | Copilot CLI credentials (written on first login) |
| `~/.gitconfig` | `/home/node/.gitconfig` | ro | git identity/config |
| `~/.config/git` | `/home/node/.config/git` | rw | git credentials / credential store |
| `~/.config/gh` | `/home/node/.config/gh` | rw | gh CLI credentials (written on `gh auth login`) |
| `~/.ssh` | `/home/node/.ssh` | ro | SSH keys for `git push` over SSH |

## Build

```bash
docker compose build
# or: ./run.sh build
```

A GitHub Action (`.github/workflows/build.yml`) builds on every push/PR and publishes to `ghcr.io/vkhurana/agent-workspace` (`latest` + `sha-<commit>` tags) on main. Both `run.sh` and compose use that image by default, so you can skip building locally (private repo: run `gh auth docker` once so Docker can pull):

```bash
docker pull ghcr.io/vkhurana/agent-workspace:latest
./run.sh $HOME/projects/my-app
```

Set `IMAGE=...` to point at a locally built or differently tagged image.

## Run a temporary container

`docker compose run --rm` gives you a throwaway container: it tears itself out on exit, but all state (project, sessions, creds) stays on the host mounts.

```bash
# interactive shell in the container
PROJECT_DIR=$HOME/projects/my-app docker compose run --rm agent bash

# drop straight into opencode for a project
PROJECT_DIR=$HOME/projects/my-app docker compose run --rm agent opencode

# resume your last opencode session (data dir is host-mounted)
PROJECT_DIR=$HOME/projects/my-app docker compose run --rm agent opencode --continue

# run a one-off command
PROJECT_DIR=$HOME/projects/my-app docker compose run --rm agent git status
```

Give each project a distinct container name prefix if you run several side by side:

```bash
PROJECT_DIR=$HOME/projects/my-app PROJECT_NAME=my-app docker compose run --rm agent
```

Or skip compose entirely with the helper script:

```bash
./run.sh $HOME/projects/my-app
```

## First-time auth

Credentials are never baked into the image; they persist in the host mounts.

```bash
PROJECT_DIR=/tmp docker compose run --rm agent copilot login   # browser/device flow, saved to ~/.copilot
PROJECT_DIR=/tmp docker compose run --rm agent gh auth login   # saved to ~/.config/gh
```

Alternative (no login flow): pass a token via env instead —

```bash
GH_TOKEN=ghp_xxx PROJECT_DIR=$HOME/projects/my-app docker compose run --rm agent
```

`GH_TOKEN` works for both Copilot CLI and `gh`/git over HTTPS; `COPILOT_GITHUB_TOKEN` is Copilot-specific.

## Typical workflow

```bash
# 1. start an agent on a project
PROJECT_DIR=$HOME/projects/my-app docker compose run --rm agent opencode

# 2. let the agent work, commit, push (git creds/ssh keys come from the host)

# 3. exit -> container is gone (--rm). Nothing to clean up.

# 4. next day, resume where you left off
PROJECT_DIR=$HOME/projects/my-app docker compose run --rm agent opencode --continue
```

## Notes

- The container runs as the non-root `node` user (uid 1000 by default). On macOS (or any host where your uid isn't 1000), run as your own uid so the rw host mounts stay writable:

  ```bash
  UID_GID=$(id -u):$(id -g) PROJECT_DIR=$HOME/projects/my-app docker compose run --rm agent opencode
  ```

- Published images are multi-arch (`linux/amd64` + `linux/arm64`), so Apple Silicon pulls the native arm64 build.
- If `~/.config/git` or `~/.copilot` don't exist on the host, create them first (`mkdir -p ~/.config/git ~/.copilot`) so Docker doesn't create them root-owned.
- The `VOLUME` entries in the Dockerfile are declarative only; the actual mounts are defined in `docker-compose.yaml` / `run.sh`.
