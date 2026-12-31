# AgentCore Runtime - Deploy

[back](../../README.md)

- [AgentCore Runtime - Deploy](#agentcore-runtime---deploy)
  - [Deploy Runtime - S3 Source](#deploy-runtime---s3-source)
    - [AgentCore CLI](#agentcore-cli)
    - [Terraform](#terraform)
  - [Deploy Runtime - ECR Container Source](#deploy-runtime---ecr-container-source)
    - [AWS CLI](#aws-cli)


---

## Deploy Runtime - S3 Source 

### AgentCore CLI

- `--template agent-python-strands`: 
  - uses the Strands Agents SDK and Amazon Bedrock
  - The template creates a **Python CodeZip Runtime named agent**, adds an `AgentCore Memory` resource, and installs the **project dependencies**.

```sh
cd agentcore-cli

# create project
agentcore create    \
  --name RuntimeProject  \
  --template agent-python-strands \
  --skip-git

# start the Runtime locally and open the Agent Inspector
cd RuntimeProject
agentcore dev --mode browser

# build agent
agentcore build

# deploy agent
agentcore deploy

# Check the deployed resources
agentcore status

# Invoke the deployed Runtime
agentcore invoke --runtime agent \
  --payload '{"prompt":"Hello, what can you do?"}'

# clean up
agentcore remove all --yes
agentcore deploy --yes
```

---

### Terraform

- Build
  - `build.sh`: build agent and install dependencies

```sh
cd terraform/runtime_s3

./build.sh
```

- Deploy infrastructure

```sh
terraform init
terraform validate
terraform plan
# Plan: 9 to add, 0 to change, 0 to destroy.

terraform apply
```

- Invoke

```sh
# generate session id
SESSION_ID="$(uuidgen)"

# test tools
agentcore invoke \
  --region "$(terraform output -raw region)" \
  --runtime "$(terraform output -raw runtime_arn)" \
  --session-id "$SESSION_ID" \
  --payload '{"prompt":"My name is Alex. What is 17 + 25?","actorId":"alex"}'

# test memory
agentcore invoke \
  --region "$(terraform output -raw region)" \
  --runtime "$(terraform output -raw runtime_arn)" \
  --session-id "$SESSION_ID" \
  --payload '{"prompt":"What is my name?","actorId":"alex"}'

# test observerbility
aws logs tail "/aws/bedrock-agentcore/runtimes/$(terraform output -raw runtime_id)-DEFAULT" \
  --region "$(terraform output -raw region)" \
  --since 30m
```

- Clean up

```sh
# remove log group
aws logs delete-log-group \
  --region "$(terraform output -raw region)" \
  --log-group-name "/aws/bedrock-agentcore/runtimes/$(terraform output -raw runtime_id)-DEFAULT"

terraform destroy
```

---

## Deploy Runtime - ECR Container Source

- custom agent is built using FastAPI and Docker.

### AWS CLI

- Project structure

```txt
my-custom-agent/
├── agent.py                 # FastAPI application
├── Dockerfile               # Container configuration
├── pyproject.toml           # Created by uv init
└── uv.lock                  # Created automatically by uv
```

- Agent contract
  - **Invocation endpoint**: 
    - `POST /invocations`
  - **Ping endpoint**: 
    - `GET /ping` for health checks
  - **Docker container**: 
    - Containerized deployment package matching your agent runtime’s CPU architecture (ARM64 by default, or x86_64 on platform version V2)

- Create agent project

```sh
# Create project directory
mkdir my-custom-agent && cd my-custom-agent

# Initialize the project with Python 3.11
uv init --python 3.11

# Add the required dependencies (uv automatically creates a .venv)
uv add fastapi 'uvicorn[standard]' pydantic httpx strands-agents
```
