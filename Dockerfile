FROM node:22-bookworm-slim

ARG DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        git \
        openssh-client \
        curl \
        ca-certificates \
        ripgrep \
        jq \
        less \
        procps \
        unzip \
        zip \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p -m 755 /etc/apt/keyrings \
    && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
        -o /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
        > /etc/apt/sources.list.d/github-cli.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends gh \
    && rm -rf /var/lib/apt/lists/*

RUN npm install -g opencode-ai @github/copilot

# Pre-create config/credential dirs owned by the default non-root user (uid 1000)
RUN mkdir -p \
        /home/node/.config/opencode \
        /home/node/.config/git \
        /home/node/.config/gh \
        /home/node/.local/share/opencode \
        /home/node/.local/state/opencode \
        /home/node/.cache/opencode \
        /home/node/.copilot \
    && chmod -R 777 /home/node \
    && chown -R node:node /home/node

USER node
ENV HOME=/home/node

WORKDIR /workspace

VOLUME [ \
    "/workspace", \
    "/home/node/.config/opencode", \
    "/home/node/.local/share/opencode", \
    "/home/node/.cache/opencode", \
    "/home/node/.copilot", \
    "/home/node/.config/git", \
    "/home/node/.config/gh" \
]

CMD ["opencode"]
