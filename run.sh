#!/usr/bin/env bash
# Launch an isolated agent workspace container.
#
# Usage:
#   ./run.sh build                      build the image (tag: $IMAGE, default ghcr.io/vkhurana/agent-workspace:latest)
#   ./run.sh <host-project-dir>         run a container for a project
#   IMAGE=my-image:tag ./run.sh ...     override the image
#
# Session resume works because opencode's data dir (~/.local/share/opencode)
# and the workspace are host-mounted; delete/recreate the container freely.

set -euo pipefail

IMAGE="${IMAGE:-ghcr.io/vkhurana/agent-workspace:latest}"
CTR_HOME=/home/node

if [[ "${1:-}" == "build" ]]; then
    exec docker build -t "$IMAGE" "$(dirname "$0")"
fi

PROJECT_DIR="${1:?usage: run.sh <host-project-dir>}"
PROJECT_DIR="$(realpath "$PROJECT_DIR")"

# ensure host dirs exist, owned by current user (docker creates missing mounts as root)
mkdir -p "$HOME/.copilot" "$HOME/.cache/opencode" "$HOME/.config/git" "$HOME/.config/gh"
CONTAINER_NAME="agent-$(basename "$PROJECT_DIR" | tr -c 'a-zA-Z0-9-' '-')"

exec docker run -it --rm \
    --name "$CONTAINER_NAME" \
    -v "$PROJECT_DIR:/workspace" \
    -v "$HOME/.config/opencode:$CTR_HOME/.config/opencode:ro" \
    -v "$HOME/.local/share/opencode:$CTR_HOME/.local/share/opencode" \
    -v "$HOME/.cache/opencode:$CTR_HOME/.cache/opencode" \
    -v "$HOME/.copilot:$CTR_HOME/.copilot" \
    -v "$HOME/.gitconfig:$CTR_HOME/.gitconfig:ro" \
    -v "$HOME/.config/git:$CTR_HOME/.config/git" \
    -v "$HOME/.config/gh:$CTR_HOME/.config/gh" \
    -v "$HOME/.ssh:$CTR_HOME/.ssh:ro" \
    -e GH_TOKEN="${GH_TOKEN:-}" \
    -e COPILOT_GITHUB_TOKEN="${COPILOT_GITHUB_TOKEN:-}" \
    "$IMAGE" "${@:2}"
