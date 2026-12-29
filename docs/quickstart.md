# AgentCore Quickstart

[Back](../README.md)

- [AgentCore Quickstart](#agentcore-quickstart)
  - [Prerequisites](#prerequisites)
  - [Step 1: Install the AgentCore CLI](#step-1-install-the-agentcore-cli)
  - [Step 2: Create project](#step-2-create-project)
    - [Build types](#build-types)
    - [Project structure](#project-structure)
  - [Step 3: Test locally](#step-3-test-locally)
  - [Step 4: Deploy your agent](#step-4-deploy-your-agent)
  - [Step 5: Invoke your deployed agent](#step-5-invoke-your-deployed-agent)
    - [Development interation](#development-interation)
    - [Add capabilities to project](#add-capabilities-to-project)
    - [View logs and traces](#view-logs-and-traces)
  - [Clean up](#clean-up)

---

## Prerequisites

- Node.js 20.12 or later.
- npm.
- Python 3.10 or later.
- uv.
- Model access.
- Container engine (for local container development only). 

---

## Step 1: Install the AgentCore CLI

```sh
npm install -g @aws/agentcore

# confirm
agentcore --version

```

---

## Step 2: Create project

- creates a s that uses the `Strands Agents SDK` and `Amazon Bedrock`. 
  - **Creates** the agent `Runtime` and its application code.
  - Adds an `AgentCore Memory` resource.
  - Installs the `CDK` and `Python dependencies` with `npm install` and `uv sync`.
  - Initializes a Git repository.


```sh
agentcore create    \
    --name MyProject    \
    --template agent-python-strands

# ✓ creating project tree
# ✓ installing CDK dependencies with npm
# ✓ syncing Python dependencies with uv
# ✓ initializing git repository
# created project 'MyProject' in ./MyProject
# next steps:
#   cd MyProject
#   agentcore dev
```

---

### Build types

- `agent-python-strands` template:
  - creates a `CodeZip Runtime`. 
  - packages your code **in a zip file** and **does not require Docker**.
- `agent-python-strands-container` templates:
  - create the same Strands agent **as a container image** 
    - uploads the container source and uses `AWS CodeBuild` to **build the image** and push it to `Amazon ECR` during deployment. 
    - need a running container engine only when testing this container locally with `agentcore dev`.
- `agent-python-strands-box-container` template:
  - run the agent **in Strands Box**

---

### Project structure

- The create command generates the following code-based project:

```txt
MyProject/
├── .gitignore
├── agentcore/
│   ├── .env.local
│   ├── agentcore.json                  
│   ├── aws-targets.json
│   └── cdk/
└── app/
    └── agent/
        ├── .gitignore
        ├── README.md
        ├── main.py
        ├── memory/
        │   ├── __init__.py
        │   └── session.py
        ├── model/
        │   ├── __init__.py
        │   └── load.py
        ├── parse.py
        └── pyproject.toml
```

- Key files:
- `agentcore/agentcore.json`:
  - The **project specification**. 
  - defines the runtimes, harnesses, memory stores, gateways, credentials, and other resources. 
  - The `agentcore add` and `agentcore remove` commands manage this file.
- `agentcore/aws-targets.json`
  - The AWS accounts and Regions for deployment.
- `agentcore/.env.local`
  - Local secrets
    - e.g., 
      - API keys for Runtime model providers
      - project-managed Harness credentials.
- `agentcore/cdk/`:
  - The CDK application that builds and deploys the project resources. 
- `app/agent/main.py`:
  - The Runtime **entrypoint** and Strands agent implementation.
- `app/agent/model/load.py`
  - The **model** that the agent uses.
- `app/agent/memory/session.py`:
  - The AgentCore Memory session manager and retrieval settings.

---

## Step 3: Test locally

- `agentcore dev`: run the Runtime locally with hot reload
  - `--mode`: opens the agent inspector in the browser so you can chat with the agent and inspect local traces.
  - Without `--mode` browser: defaults to **headless mode** and **streams** the Runtime output to your **terminal**.

```sh
cd MyProject
agentcore dev --mode browser
```

![agentcore_dev_browser](./img/agentcore_dev_browser.png)

---

## Step 4: Deploy your agent

- Build the deployable artifacts and validate the project before deploying:

```sh
agentcore build
```

- Deploy the project:
  - 1. Packages your code into a **zip artifact**
  - 2. Uses `AWS CDK` under the hood to synthesize and provision resources
  - 3. Creates an `AgentCore Runtime` endpoint for your agent
  - 4. Configures `CloudWatch` logging and observability

```sh
agentcore deploy
```

- Check status:

```sh
agentcore status
# ▾agent agent
#      ├─ runtime  agent deployed
#      └─ memory   agentMemory deployed
```

- In console

![agentcore_console](./img/agentcore_console.png)

---

## Step 5: Invoke your deployed agent

```sh
agentcore invoke --runtime agent    \
    --payload '{"prompt":"Hello, what can you do?"}'

# data: {"event": {"messageStart": {"role": "assistant"}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "Hello!"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " Here's what I can do:"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "\n\n- **Add"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " numbers."}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "** I have a tool that"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " retur"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "ns the sum of two integers"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": ".\n- **Answer quest"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "ions."}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "** I can explain conc"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "epts, summ"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "arize top"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "ics, and help you"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " think through problems.\n- **"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "Write and"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " edit."}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "** I can dra"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "ft emails, st"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "ories, and"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " summaries, and I"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " can improve text"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " you've"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " already written.\n- **Help"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " with code."}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "** I can write"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": ","}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " expl"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "ain, and debug code in"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " many programming languages.\n-"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " **Brainstorm and"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " plan.** I can help with"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " ideas, out"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "lines, and dec"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "isions.\n\nIf"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " you'"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "d like to"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " try something"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": ", give me two"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " num"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "bers to"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " add or"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": " ask me an"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "ything else"}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockDelta": {"delta": {"text": "."}, "contentBlockIndex": 0}}}
# data: {"event": {"contentBlockStop": {"contentBlockIndex": 0}}}
# data: {"event": {"messageStop": {"stopReason": "end_turn"}}}
# data: {"event": {"metadata": {"usage": {"inputTokens": 434, "outputTokens": 192, "totalTokens": 626}, "metrics": {"latencyMs": 1889}}}}
# status=200 content-type=text/event-stream; charset=utf-8 runtime-session-id=963dfd66-3857-4c95-80bd-de15ab819de8 mcp-session-id=- mcp-protocol-version=- trace-id=- trace-parent=- trace-state=- baggage=- complete=true bytes=4812
```

---

### Development interation

1. edit `app/agent/main.py`,
2. test with `agentcore dev --mode browser`, 
3. deploy with `agentcore deploy`, 
4. invoke with `agentcore invoke --runtime agent`.

---

### Add capabilities to project

- Common capabilities:
  - `AgentCore Memory`: short-term and long-term memory, **retrieval strategies**
  - `AgentCore Gateway`: governed **connectivity to APIs and MCP servers**
  - `AgentCore Browser`: managed web browsing for agents
  - `AgentCore Code Interpreter`: sandboxed code execution
  - `AgentCore Identity`: OAuth, API key credential providers, workload identity
  - `AgentCore Observability`: traces, logs, and metrics in CloudWatch
  - `AgentCore Evaluations`: automated assessment of how well your agents and tools perform tasks
  - `AgentCore Optimization`: continuous agent improvement with Insights, recommendations, and A/B tests
  - `AgentCore VPC`: run agents inside your VPC
  - `AgentCore payments`: agent payments for paid resources over x402 and MPP, and agentic e-commerce payments through Amazon Pay, Stripe, and PayPal

---

- `agentcore add` manages resources in `agentcore.json`. 
  - Run it **without arguments** for the **interactive menu**, or target a resource directly. 
  - Each resource **opens a wizard** when you run it without options.

- For example, `agentcore add runtime` prompts for a name, language, and protocol, and then displays the configuration for review. 
  - It registers a Runtime for code that you write yourself. 
  - The command creates `app/<name>/README.md` and `app/<name>/AGENTS.md` with the selected protocol contract, but it does not generate application code or dependencies and does not overwrite files already in the directory.

- Example

```sh
agentcore add memory    # Store conversation context
agentcore add runtime   # Add another Runtime
agentcore add gateway   # Connect APIs and tools through Gateway
```

- Example: To add a Runtime **without the wizard**, pass its language and protocol:

```sh
agentcore add runtime   \
    --name worker       \
    --language python   \
    --protocol HTTP
```

---

### View logs and traces

```sh
# Stream Runtime logs
agentcore logs runtime

# Search a past window
agentcore logs runtime --since 30m --level error
agentcore logs runtime --since 1h --query "timeout"

# List recent Runtime traces
agentcore traces runtime list --since 30m
# TRACE ID                          TIMESTAMP             SESSION ID
# 6b332588786e4e66544db1f84107e12f  2026-12-29 03:14:21Z  44694361-b133-4620-9716-0a53a8b91d25

# Download a specific trace
agentcore traces runtime get <trace-id>
```

---

## Clean up

- `remove all`:
  -  removes every resource **from the project specification**.
- `deploy`:
  - detects the empty state and tears down the project’s deployed stack. 

```sh
agentcore remove all --yes
agentcore deploy --yes
```