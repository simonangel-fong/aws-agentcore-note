# AWS AgentCore - Environment Setup

[Back](../README.md)

- [AWS AgentCore - Environment Setup](#aws-agentcore---environment-setup)
  - [Environment Setup](#environment-setup)
  - [Install Node.js and npm](#install-nodejs-and-npm)
  - [Install AgentCore CLI](#install-agentcore-cli)
  - [`uv`](#uv)
    - [Install `uv`](#install-uv)
    - [Install Dependencies](#install-dependencies)

---

## Environment Setup

- Prerequisites
  - Node.js
  - uv
  - AWS CLI
  - Git

- AgentCore CLI

---

## Install Node.js and npm

```sh
# Download and install fnm:
curl -o- https://fnm.vercel.app/install | bash

# In lieu of restarting the shell
export PATH="$HOME/.local/share/fnm:$PATH"
eval "$(fnm env)"

# Download and install Node.js:
fnm install --use 26

# Verify the Node.js version:
node -v
# v26.15.1

# Verify npm version:
npm -v
# 12.2.3
```

---

## Install AgentCore CLI

```sh
npm install -g @aws/agentcore

# confirm
agentcore --version
# 1.8.0
```

---

## `uv`

### Install `uv`

- ref: https://docs.astral.sh/uv/getting-started/installation/#__tabbed_1_2

```sh
curl -LsSf https://astral.sh/uv/install.sh | sh

# confirm
uv --version
# uv 0.14.0 (x86_64-unknown-linux-gnu)
```

---

### Install Dependencies

- ref: https://github.com/puria-izady/mastering-amazon-bedrock-agentcore/blob/main/setup.sh

```sh
cd <project_dir>

# Initialize uv project
uv init --python 3.14
uv venv

# Install boto3
uv add boto3 
# Install bedrock packages
uv add bedrock-agentcore bedrock-agentcore-starter-toolkit strands-agents-tools

# Install jupyter packages
uv add python-dotenv jupyter ipykernel requests
uv add strands-agents pandas numpy matplotlib seaborn beautifulsoup4 selenium fastapi
uv add google-api-python-client google-auth-httplib2 google-auth-oauthlib
uv add watchtower structlog
```
