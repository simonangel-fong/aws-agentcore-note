# AgentCore Quickstart

[Back](../../README.md)

- [AgentCore Quickstart](#agentcore-quickstart)
  - [AgentCore CLI Method](#agentcore-cli-method)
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
  - [Terraform Method](#terraform-method)
    - [Terraform prerequisites](#terraform-prerequisites)
    - [Terraform step 1: Create project](#terraform-step-1-create-project)
    - [Terraform step 2: Write the agent](#terraform-step-2-write-the-agent)
    - [Terraform step 3: Test locally](#terraform-step-3-test-locally)
    - [Terraform step 4: Build the package](#terraform-step-4-build-the-package)
    - [Terraform step 5: Write the configuration \& Deploy the agent](#terraform-step-5-write-the-configuration--deploy-the-agent)
    - [Terraform step 6: Invoke the agent](#terraform-step-6-invoke-the-agent)
    - [Terraform clean up](#terraform-clean-up)

---

## AgentCore CLI Method

### Prerequisites

- Node.js 20.12 or later.
- npm.
- Python 3.10 or later.
- uv.
- Model access.
- Container engine (for local container development only). 

---

### Step 1: Install the AgentCore CLI

```sh
npm install -g @aws/agentcore

# confirm
agentcore --version

```

---

### Step 2: Create project

- creates a s that uses the `Strands Agents SDK` and `Amazon Bedrock`. 
  - **Creates** the agent `Runtime` and its application code.
  - Adds an `AgentCore Memory` resource.
  - Installs the `CDK` and `Python dependencies` with `npm install` and `uv sync`.
  - Initializes a Git repository.


```sh
cd agentcore-cli

# create project
agentcore create          \
    --name Quickstart     \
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

#### Build types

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

#### Project structure

- The create command generates the following code-based project:

```txt
Quickstart/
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

### Step 3: Test locally

- `agentcore dev`: run the Runtime locally with hot reload
  - `--mode`: opens the agent inspector in the browser so you can chat with the agent and inspect local traces.
  - Without `--mode` browser: defaults to **headless mode** and **streams** the Runtime output to your **terminal**.

```sh
cd Quickstart
agentcore dev --mode browser
```

![agentcore_dev_browser](./img/agentcore_dev_browser.png)

---

### Step 4: Deploy your agent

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

### Step 5: Invoke your deployed agent

```sh
agentcore invoke --runtime agent    \
    --payload '{"prompt":"Hello, what can you do?"}'

```

---

#### Development interation

1. edit `app/agent/main.py`,
2. test with `agentcore dev --mode browser`, 
3. deploy with `agentcore deploy`, 
4. invoke with `agentcore invoke --runtime agent`.

---

#### Add capabilities to project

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

#### View logs and traces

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

### Clean up

- `remove all`:
  -  removes every resource **from the project specification**.
- `deploy`:
  - detects the empty state and tears down the project’s deployed stack. 

```sh
agentcore remove all --yes
agentcore deploy --yes
```

---

## Terraform Method

- Deploy a similar agent with Terraform instead of the AgentCore CLI:

| Task                         | AgentCore CLI                 | Terraform                         |
| ---------------------------- | ----------------------------- | --------------------------------- |
| Install agent dependencies   | `agentcore build`             | `uv pip install`                  |
| Preview changes              | -                             | `terraform plan`                  |
| Create role, upload, Runtime | `agentcore deploy` (uses CDK) | `terraform apply`                 |
| Invoke                       | `agentcore invoke`            | `aws bedrock-agentcore` (AWS CLI) |
| Clean up                     | `agentcore remove` + `deploy` | `terraform destroy`               |

- This example has no `AgentCore Memory`, so the agent does not remember earlier prompts.

---

### Terraform prerequisites

- Terraform 1.5 or later.
- AWS CLI v2, with credentials configured.
- uv.
- Permission to manage S3 buckets, IAM roles (including `iam:PassRole`) and AgentCore runtimes.
- Model access.

---

### Terraform step 1: Create project

```sh
mkdir -p tf-quickstart/agent && cd tf-quickstart
```

- Files to create in the next steps:

```txt
tf-quickstart/
├── agent/
│   ├── main.py             # the agent
│   └── requirements.txt    # the agent's dependencies
├── 01_variables.tf         # terraform input variables
├── 02_locals.tf            # terraform local variables
├── 03_providers.tf         # terraform providers
├── 04_data.tf              # terraform data source
├── 05_outputs.tf           # terraform output
├── iam.tf                  # IAM role
└── main.tf                 # S3 bucket for codes and AgentCore Runtime
```

- `build/` and `agent.zip` are generated later. Do not commit them.

---

### Terraform step 2: Write the agent

- `BedrockAgentCoreApp` serves the two endpoints that Runtime needs on port `8080`: `/ping` and `/invocations`.
- `@app.entrypoint` marks the function that handles `/invocations`.

- `agent/main.py`

```python
from bedrock_agentcore.runtime import BedrockAgentCoreApp
from strands import Agent, tool
from strands.models.bedrock import BedrockModel

app = BedrockAgentCoreApp()


@tool
def add_numbers(a: int, b: int) -> int:
    """Return the sum of two numbers"""
    return a + b


@app.entrypoint
def invoke(payload):
    agent = Agent(
        model=BedrockModel(
            model_id="global.anthropic.claude-sonnet-5-5",
            max_tokens=1024,
        ),
        system_prompt="You are a helpful assistant. Use tools when appropriate.",
        tools=[add_numbers],
        callback_handler=None,
    )
    result = agent(payload["prompt"])
    return {"result": str(result)}


if __name__ == "__main__":
    app.run()
```

- `agent/requirements.txt`

```txt
bedrock-agentcore
strands-agents
```

---

### Terraform step 3: Test locally

```sh
uv run --python 3.13 --with-requirements agent/requirements.txt agent/main.py
```

- In another terminal:

```sh
curl localhost:8080/invocations \
    -H 'Content-Type: application/json' \
    -d '{"prompt": "What is 17 + 25?"}'
echo
# {"result": "17 + 25 = 42.\n"}
```

---

### Terraform step 4: Build the package

- Terraform zips the `build/` folder
- Runtime runs on **ARM64 Linux** that needs to download the dependencies.

```sh
rm -rf build

# install dependencie in build/
uv pip install -r agent/requirements.txt  \
    --target build  \
    --python-platform aarch64-manylinux2014 \
    --python-version 3.13 \
    --only-binary=:all:

cp agent/main.py build/
```

---

### Terraform step 5: Write the configuration & Deploy the agent

```sh
terraform init
terraform validate
terraform plan

terraform apply
```

- To deploy a code change, repeat step 4 and run `terraform apply` again.

---

### Terraform step 6: Invoke the agent

```sh
aws bedrock-agentcore invoke-agent-runtime \
    --region "$(terraform output -raw region)" \
    --agent-runtime-arn "$(terraform output -raw runtime_arn)" \
    --content-type application/json \
    --cli-binary-format raw-in-base64-out \
    --payload '{"prompt": "What is 17 + 25?"}' \
    response.json

# {
#     "runtimeSessionId": "5aa1e83d-af2c-44ce-97a7-6354bfa15112",
#     "contentType": "application/json",
#     "statusCode": 200
# }

cat response.json
# {"result": "17 + 25 = 42.\n"}
```

- View logs:

```sh
aws logs tail "/aws/bedrock-agentcore/runtimes/$(terraform output -raw runtime_id)-DEFAULT" \
    --region "$(terraform output -raw region)"  \
    --since 30m

# 2026-12-29T19:47:26.518000+00:00 runtime-logs-5aa1e83d-af2c-44ce-97a7-6354bfa15112 {"timestamp": "2026-12-29T19:47:26.518Z", "level": "INFO", "message": "Invocation completed successfully (5.393s)", "logger": "bedrock_agentcore.app", "requestId": "6c220713-198c-4814-b6fd-faeb352440df", "sessionId": "5aa1e83d-af2c-44ce-97a7-6354bfa15112"}

```

---

### Terraform clean up

- AgentCore creates the log group, not Terraform, so delete it separately. Do that first, while the outputs still exist.

```sh
# remove log group
aws logs delete-log-group \
    --region "$(terraform output -raw region)"  \
    --log-group-name "/aws/bedrock-agentcore/runtimes/$(terraform output -raw runtime_id)-DEFAULT"

terraform destroy
```
