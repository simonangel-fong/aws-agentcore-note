# AgentCore Runtime - MCP

[back](../../README.md)

- [AgentCore Runtime - MCP](#agentcore-runtime---mcp)
  - [MCP features overview](#mcp-features-overview)
  - [MCP Server](#mcp-server)
  - [Lab: Deploy MCP with AgentCore Runtime](#lab-deploy-mcp-with-agentcore-runtime)
    - [Clean up](#clean-up)

---

## MCP features overview

- **Resources**
  - Resources **expose data and content** from your server to MCP clients. 
  - Use resources to share configuration, reference data, or any contextual information that clients or AI models can read. Resources are identified by URIs (for example, travel://destinations ).

- **Prompts**
  - Prompts are **reusable templates** that generate structured messages for AI models. 
  - Use prompts to **standardize common interactions**, such as generating packing lists or learning local phrases for a destination.

- **Tools**
  - Tools are **functions** that AI models can **invoke to perform actions or retrieve information**. 
  - Tools can range from simple data lookups to complex multi-step workflows that combine other MCP features.

- **Elicitation**
  - Elicitation enables server-initiated requests for user input during tool execution. 
  - Use elicitation when your tool needs to collect information interactively, such as gathering travel preferences through a multi-turn conversation.

- **Sampling**
  - Sampling allows servers to request LLM-generated content from the client. 
  - Use sampling when your tool needs AI-powered text generation, such as personalized travel recommendations based on user preferences.

- **Progress notifications**
  - Progress notifications keep clients informed about long-running operations. 
  - Use progress reporting to provide real-time feedback during tasks like searching for flights or processing bookings.

---

## MCP Server

- `AgentCore Runtime` allow to deploy and run `Model Context Protocol (MCP)` servers.

- default path: `0.0.0.0:8000/mcp`

---

## Lab: Deploy MCP with AgentCore Runtime

- Create Cognito user pool

```sh
export REGION=us-east-1
export COGNITO_USERNAME=mcp-user

read -s -p "Enter new password: " COGNITO_PASSWORD && echo ""

# Create User Pool and capture Pool ID
export POOL_ID=$(aws cognito-idp create-user-pool \
  --pool-name "MCPUserPool" \
  --policies '{"PasswordPolicy":{"MinimumLength":8}}' \
  --region $REGION | jq -r '.UserPool.Id')

# Create App Client and capture Client ID
export CLIENT_ID=$(aws cognito-idp create-user-pool-client \
  --user-pool-id $POOL_ID \
  --client-name "MCPClient" \
  --no-generate-secret \
  --explicit-auth-flows "ALLOW_USER_PASSWORD_AUTH" "ALLOW_REFRESH_TOKEN_AUTH" \
  --region $REGION | jq -r '.UserPoolClient.ClientId')

# Create User
aws cognito-idp admin-create-user \
  --user-pool-id $POOL_ID \
  --username "$COGNITO_USERNAME" \
  --region $REGION \
  --message-action SUPPRESS > /dev/null

aws cognito-idp admin-set-user-password \
  --user-pool-id $POOL_ID   \
  --username "$COGNITO_USERNAME"  \
  --password "$COGNITO_PASSWORD"  \
  --region $REGION  \
  --permanent > /dev/null

# generate token
export BEARER_TOKEN=$(aws cognito-idp initiate-auth \
  --client-id "$CLIENT_ID" \
  --auth-flow USER_PASSWORD_AUTH \
  --auth-parameters "USERNAME=$COGNITO_USERNAME,PASSWORD=$COGNITO_PASSWORD" \
  --region $REGION | jq -r '.AuthenticationResult.AccessToken')

```

- Create AgentCore project

```sh
cd agentcore-cli

# create mcp project
agentcore create --name MCPServerProject  \
  --template empty  \
  --skip-git
```

- create runtim

```sh
cd MCPServerProject

# add runtime
agentcore add runtime \
  --name MCPServer    \
  --language python   \
  --protocol MCP      \
  --authorizer-type CUSTOM_JWT  \
  --authorizer-configuration    \
  "{\"customJwtAuthorizer\":{\"discoveryUrl\":\"https://cognito-idp.$REGION.amazonaws.com/$POOL_ID/.well-known/openid-configuration\",\"allowedClients\":[\"$CLIENT_ID\"]}}" \
  --request-header-allowlist Authorization
```

- create mcp server script

```sh
mkdir -pv script && cd script

# only create pyproject.toml
uv init
# install dependencies
uv add "mcp>=2.3,<3"

# create mcp server script
cat > mcp_server.py <<EOF
# mcp_server.py

from mcp.server import MCPServer
from starlette.requests import Request
from starlette.responses import JSONResponse

mcp = MCPServer()

@mcp.tool()
def add_numbers(a: int, b: int) -> int:
    """Add two numbers together"""
    return a + b

@mcp.tool()
def multiply_numbers(a: int, b: int) -> int:
    """Multiply two numbers together"""
    return a * b

@mcp.tool()
def greet_user(name: str) -> str:
    """Greet a user by name"""
    return f"Hello, {name}! Nice to meet you."

# Recommended: health check endpoint for AgentCore Runtime
@mcp.custom_route("/ping", methods=["GET"])
async def ping(request: Request) -> JSONResponse:
    return JSONResponse({"status": "Healthy"})

if __name__ == "__main__":
    mcp.run(transport="streamable-http", host="0.0.0.0", port=8000, stateless_http=True)
EOF

# create mcp client
cat > mcp_client.py <<EOF
# mcp_client.py

import asyncio

from mcp import Client

async def main():
    async with Client("http://localhost:8000/mcp") as client:
        tool_result = await client.list_tools()
        print(tool_result)

asyncio.run(main())
EOF

# terminal A: run mcp server
uv run mcp_server.py

# terminal B: run mcp client
uv run mcp_client.py
```

- deploy

```sh
# copy script
cp mcp_server.py ../app/MCPServer/main.py
cd ../app/MCPServer

# only create pyproject.toml
uv init --bare
# install dependencies
uv add "aws-opentelemetry-distro~=0.21.0" "mcp>=2.3,<3"

# back to root
cd ../..

agentcore build
agentcore deploy

agentcore status --json
```

- Invoke

```sh
export AGENT_ARN="$(agentcore status --json | jq -r .resources[].arn)"

cd script

# Create remote client
cat > mcp_client_remote.py << EOF
import asyncio
import os
import sys
import uuid

import httpx2
from mcp import Client
from mcp.client.streamable_http import streamable_http_client

async def main():
    agent_arn = os.getenv('AGENT_ARN')
    bearer_token = os.getenv('BEARER_TOKEN')
    region = os.getenv('REGION')
    if not agent_arn or not bearer_token or not region:
        print("Error: AGENT_ARN, BEARER_TOKEN, or REGION environment variable is not set")
        sys.exit(1)

    encoded_arn = agent_arn.replace(':', '%3A').replace('/', '%2F')
    mcp_url = f"https://bedrock-agentcore.{region}.amazonaws.com/runtimes/{encoded_arn}/invocations?qualifier=DEFAULT"
    print(f"Invoking: {mcp_url}\n")

    # Use one session ID for each client session to keep every request on the same microVM.
    session_id = str(uuid.uuid4())
    http_client = httpx2.AsyncClient(
        headers={
            "Authorization": f"Bearer {bearer_token}",
            "X-Amzn-Bedrock-AgentCore-Runtime-Session-Id": session_id,
        },
        timeout=httpx2.Timeout(30, read=300),
    )
    async with http_client:
        async with Client(streamable_http_client(mcp_url, http_client=http_client, terminate_on_close=False)) as client:
            tool_result = await client.list_tools()
            print(tool_result)

asyncio.run(main())
EOF

# run remote client
uv run mcp_client_remote.py
# meta={'io.modelcontextprotocol/serverInfo': {'name': 'mcp-server', 'version': ''}} ttl_ms=0 cache_scope='private' next_cursor=None tools=[Tool(name='add_numbers', title=None, description='Add two numbers together', input_schema={'type': 'object', 'properties': {'a': {'type': 'integer'}, 'b': {'type': 'integer'}}, 'required': ['a', 'b']}, execution=None, output_schema={'properties': {'result': {'type': 'integer'}}, 'required': ['result'], 'type': 'object'}, icons=None, annotations=None, meta=None), Tool(name='multiply_numbers', title=None, description='Multiply two numbers together', input_schema={'type': 'object', 'properties': {'a': {'type': 'integer'}, 'b': {'type': 'integer'}}, 'required': ['a', 'b']}, execution=None, output_schema={'properties': {'result': {'type': 'integer'}}, 'required': ['result'], 'type': 'object'}, icons=None, annotations=None, meta=None), Tool(name='greet_user', title=None, description='Greet a user by name', input_schema={'type': 'object', 'properties': {'name': {'type': 'string'}}, 'required': ['name']}, execution=None, output_schema={'properties': {'result': {'type': 'string'}}, 'required': ['result'], 'type': 'object'}, icons=None, annotations=None, meta=None)] result_type='complete'
```

### Clean up

```sh
agentcore remove all --yes
agentcore deploy --yes
```