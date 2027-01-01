# AgentCore Runtime - Deploy

[back](../../README.md)

- [AgentCore Runtime - Deploy](#agentcore-runtime---deploy)
  - [Deploy Runtime - S3 Source](#deploy-runtime---s3-source)
    - [AgentCore CLI](#agentcore-cli)
    - [Terraform](#terraform)
  - [Deploy Runtime - ECR Container Source](#deploy-runtime---ecr-container-source)
    - [Create Agent Project](#create-agent-project)
    - [Create Dockerfile](#create-dockerfile)
    - [Create ECR repository and deploy](#create-ecr-repository-and-deploy)
    - [Deploy with terraform](#deploy-with-terraform)
  - [Deploy Runtime - Instance type](#deploy-runtime---instance-type)
  - [Deploy Runtime with bidirectional streaming using WebSocket](#deploy-runtime-with-bidirectional-streaming-using-websocket)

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

### Create Agent Project

- Project structure

```txt
runtime_ecr/agent/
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
mkdir -pv terraform/runtime_ecr/agent && cd terraform/runtime_ecr/agent
```

- venv

```sh
# Initialize the project with Python 3.11
uv init --python 3.11
# Initialized project `agent`

# Add the required dependencies (uv automatically creates a .venv)
uv add fastapi 'uvicorn[standard]' pydantic httpx strands-agents
```

- Test locally

```sh
# Run the application
uv run uvicorn agent:app --host 0.0.0.0 --port 8080

# Test the /ping endpoint (in another terminal):
curl http://localhost:8080/ping

# Test the /invocations endpoint:
curl -X POST http://localhost:8080/invocations \
  -H "Content-Type: application/json" \
  -d '{
    "input": {"prompt": "What is artificial intelligence?"}
  }'

```

---

### Create Dockerfile

```sh
# set up buildx different architectures
docker buildx create --use

# Build the image locally
docker buildx build --platform linux/arm64 -t my-agent:arm64 --load .

# setup venv var
export AWS_ACCESS_KEY_ID=""
export AWS_SECRET_ACCESS_KEY=""
export AWS_SESSION_TOKEN=""
export AWS_REGION=""

# Test locally with credentials
docker run --platform linux/arm64 -p 8080:8080 \
  -e AWS_ACCESS_KEY_ID="$AWS_ACCESS_KEY_ID" \
  -e AWS_SECRET_ACCESS_KEY="$AWS_SECRET_ACCESS_KEY" \
  -e AWS_SESSION_TOKEN="$AWS_SESSION_TOKEN" \
  -e AWS_REGION="$AWS_REGION" \
  my-agent:arm64

# test local
curl -X POST http://localhost:8080/invocations \
  -H "Content-Type: application/json" \
  -d '{
    "input": {"prompt": "What is artificial intelligence?"}
  }'
```

### Create ECR repository and deploy

```sh
export AWS_REGION="us-east-1"
export ECR_REPO="agentcore-runtime-ecr"
export AWS_ACCOUT_ID=$(aws sts get-caller-identity --query Account --output text)
export ECR_HOST="$AWS_ACCOUT_ID.dkr.ecr.$AWS_REGION.amazonaws.com"

# Create an ECR repository
aws ecr create-repository --repository-name "$ECR_REPO" --region $AWS_REGION

# Log in to ECR
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $ECR_HOST
# Login Succeeded

# saves a builder in home folder
docker buildx create --use

# Build and push to ECR:
docker buildx build --platform linux/arm64 --provenance=false \
  -t $ECR_HOST/$ECR_REPO:latest --load .

docker push $ECR_HOST/$ECR_REPO:latest

# Verify the image was pushed:
aws ecr describe-images --repository-name $ECR_REPO --region $AWS_REGION
```

---

### Deploy with terraform

- Deploy

```sh
cd terraform/runtime_ecr

terraform init
terraform validate
terraform plan
# Plan: 3 to add, 0 to change, 0 to destroy.

terraform apply
```

- To deploy a code change, build and push the image again, then run `terraform apply`.

- Invoke
  - This agent expects the prompt inside `input`.

```sh
# generate session id
SESSION_ID="$(uuidgen)"

agentcore invoke \
  --region "$(terraform output -raw region)" \
  --runtime "$(terraform output -raw runtime_arn)" \
  --session-id "$SESSION_ID" \
  --payload '{"input":{"prompt":"Explain machine learning in simple terms"}}'
```

- Stop the session before the idle timeout to save cost

```sh
aws bedrock-agentcore stop-runtime-session \
  --region "$(terraform output -raw region)" \
  --agent-runtime-arn "$(terraform output -raw runtime_arn)" \
  --runtime-session-id "$SESSION_ID" \
  --qualifier DEFAULT
```

- Clean up
  - The ECR repository was created with the AWS CLI, so `terraform destroy` does not delete it.

```sh
# remove log group
aws logs delete-log-group \
  --region "$(terraform output -raw region)" \
  --log-group-name "/aws/bedrock-agentcore/runtimes/$(terraform output -raw runtime_id)-DEFAULT"

terraform destroy

# remove the ECR repository and all its images
aws ecr delete-repository \
  --repository-name agentcore-runtime-ecr \
  --region us-east-1 \
  --force
```

---

## Deploy Runtime - Instance type

- Build and deploy

```sh
cd terraform/runtime_instance

# build agent and install dependencies
./build.sh

terraform init
terraform validate
terraform plan
# Plan: 13 to add, 0 to change, 0 to destroy.

terraform apply
```

- Invoke
  - The first call of a session **launches an EC2 instance**, so it is slower. Billing starts here.
  - Keep the session ID: it is needed for clean up, and AWS cannot list the session IDs.

```sh
# generate session id
SESSION_ID="$(uuidgen)"
echo "$SESSION_ID"

# first call: launches the instance
agentcore invoke \
  --region "$(terraform output -raw region)" \
  --runtime "$(terraform output -raw runtime_arn)" \
  --session-id "$SESSION_ID" \
  --payload '{"prompt":"My name is Alex. What is 17 + 25?"}'

# second call: same session, same instance
agentcore invoke \
  --region "$(terraform output -raw region)" \
  --runtime "$(terraform output -raw runtime_arn)" \
  --session-id "$SESSION_ID" \
  --payload '{"prompt":"What is my name?"}'
```

- View the instance
  - AgentCore instances are hidden by default, so add `--include-managed-resources`.

```sh
aws ec2 describe-instances \
  --region "$(terraform output -raw region)" \
  --include-managed-resources \
  --filters "Name=tag-key,Values=bedrock-agentcore:capacity-provider-id" \
  --query 'Reservations[].Instances[].[InstanceId,InstanceType,State.Name]' \
  --output table

# -------------------------------------------------
# |               DescribeInstances               |
# +----------------------+-------------+----------+
# |  i-020d840b62f82c0c8 |  m7g.large  |  running |
# +----------------------+-------------+----------+

```

- Clean up
  - Stopping the Runtime session does not terminate the instance. **Delete the session** to remove it.
  - If the session ID is lost, `terraform destroy` also works: deleting the capacity provider deletes its sessions.

```sh
# delete the session and its EC2 instance
aws bedrock-agentcore delete-capacity-provider-session \
  --region "$(terraform output -raw region)" \
  --capacity-provider-id "$(terraform output -raw capacity_provider_id)" \
  --session-id "$SESSION_ID"

terraform destroy
```

---

## Deploy Runtime with bidirectional streaming using WebSocket

```sh
cd agentcore-cli

# Create a code-based Python project from the minimal Runtime template
agentcore create  \
  --name RuntimeWebSocketProject  \
  --template agent-python-minimal

cd RuntimeWebSocketProject
```

- replace `<project>/app/agent/main.py` with following codes

```py
from bedrock_agentcore.runtime import BedrockAgentCoreApp

app = BedrockAgentCoreApp()

@app.websocket
async def websocket_handler(websocket, context):
    """Simple echo WebSocket handler."""
    await websocket.accept()

    try:
        data = await websocket.receive_json()
        # Echo back
        await websocket.send_json({"echo": data})
    except Exception as e:
        print(f"Error: {e}")
    finally:
        await websocket.close()

if __name__ == "__main__":
    app.run(log_level="info")
```

- Test streaming agent locally

```sh
agentcore dev
```

- Test WebSocket connection
  - create a local WebSocket client named `app/agent/websocket_agent_client.py`

```py
import asyncio
import websockets
import json

async def local_websocket():
    uri = "ws://localhost:8080/ws"

    try:
        async with websockets.connect(uri) as websocket:
            # Send a message
            await websocket.send(json.dumps({"inputText": "Hello WebSocket!"}))

            # Receive the echo response
            response = await websocket.recv()
            print(f"Received: {response}")
    except Exception as e:
        print(f"Connection failed: {e}")

if __name__ == "__main__":
    asyncio.run(local_websocket())
```

- Open another terminal window, and run the client from the WebSocketProject directory:

```sh
cd RuntimeWebSocketProject/app/agent
uv run python websocket_agent_client.py
# Received: {"echo":{"inputText":"Hello WebSocket!"}}
```

- Deploy 

```sh
# Build and deploy to AWS
agentcore deploy
```

- Invoke your deployed bidirectional streaming agent

```sh
# get ARN
export AGENT_ARN=$(agentcore status --json | jq .resources[].arn)
```

- Skip

- Clean up

```sh
# clean up
agentcore remove all --yes
agentcore deploy --yes
```