# AWS AgentCore - Environment Setup

[Back](../../README.md)

- [AWS AgentCore - Environment Setup](#aws-agentcore---environment-setup)
  - [Environment Setup](#environment-setup)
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

## Install AgentCore CLI

```sh
npm install -g @aws/agentcore@1.0.3

# confirm
agentcore --version
# 1.0.3
```

---

## `uv`

### Install `uv`

- ref: https://docs.astral.sh/uv/getting-started/installation/#__tabbed_1_2

```sh
# ps
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"

# confirm
uv --version
# uv 0.11.26
```

---

### Install Dependencies

- ref: https://github.com/puria-izady/mastering-amazon-bedrock-agentcore/blob/main/setup.sh

```sh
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
