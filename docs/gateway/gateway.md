# AgentCore Gateway

[back](../../README.md)

- [AgentCore Gateway](#agentcore-gateway)
  - [Lab: MCP with Lambda](#lab-mcp-with-lambda)
    - [Create project](#create-project)
    - [Create the Lambda function](#create-the-lambda-function)
    - [Create the gateway](#create-the-gateway)
    - [Test the gateway](#test-the-gateway)
    - [Use the gateway with an agent](#use-the-gateway-with-an-agent)
    - [Optional: JWT authorization](#optional-jwt-authorization)
    - [Clean up](#clean-up)
  - [Key concepts](#key-concepts)
  - [Tool naming](#tool-naming)
  - [Create Gateway](#create-gateway)
  - [Ivoke Gateway](#ivoke-gateway)
  - [Gateway rules](#gateway-rules)

---

## Lab: MCP with Lambda

- Goal: turn a Lambda function into **MCP tools** that an agent can discover and call.

```
Agent (local, Strands)
  -> MCP -> Gateway (TestGateway)
              -> Target (TestLambdaTarget)
                   -> Lambda (gateway-tools): get_weather, get_time
```

---

### Create project

```sh
cd agentcore-cli

# create project folder
agentcore create --name GatewayProject --template empty --skip-git
cd GatewayProject

# init env
uv init
# install dependencies
uv add strands-agents mcp
```

---

### Create the Lambda function

- One function implements both tools and returns fixed test data.
- The gateway passes:
  - the **tool name** in `context.client_context`, as `<target>___<tool>`
  - the **tool arguments** in `event`

```sh
mkdir -pv lambda && cd lambda

# create handler
cat > lambda_function.py <<'EOF'
# lambda_function.py


def lambda_handler(event, context):
    # The gateway sends the tool name as <target>___<tool>
    tool_name = context.client_context.custom["bedrockAgentCoreToolName"]
    tool = tool_name.split("___", 1)[1]

    # event holds the tool's input arguments
    if tool == "get_weather":
        return {"location": event["location"], "weather": "72°F, Sunny"}
    if tool == "get_time":
        return {"timezone": event["timezone"], "time": "2:30 PM"}
    return {"error": f"Unknown tool: {tool}"}
EOF

# create terraform config
cat > main.tf <<'EOF'
# main.tf

terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.8"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# Zip the handler
data "archive_file" "tools" {
  type        = "zip"
  source_file = "${path.module}/lambda_function.py"
  output_path = "${path.module}/build/function.zip"
}

# Execution role: only writes logs
data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "tools" {
  name_prefix        = "gateway-tools-"
  assume_role_policy = data.aws_iam_policy_document.trust.json
}

resource "aws_iam_role_policy_attachment" "logs" {
  role       = aws_iam_role.tools.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_lambda_function" "tools" {
  function_name    = "gateway-tools"
  role             = aws_iam_role.tools.arn
  runtime          = "python3.13"
  handler          = "lambda_function.lambda_handler"
  filename         = data.archive_file.tools.output_path
  source_code_hash = data.archive_file.tools.output_base64sha256
}

output "lambda_arn" {
  value = aws_lambda_function.tools.arn
}
EOF

terraform init
terraform validate
terraform apply

export LAMBDA_ARN=$(terraform output -raw lambda_arn)

# back to project root
cd ..
```

---

### Create the gateway

- The tool schema tells agents what each tool does and which arguments it takes.

```sh
# create tool schema
cat > tools.json <<'EOF'
[
  {
    "name": "get_weather",
    "description": "Get weather for a location",
    "inputSchema": {
      "type": "object",
      "properties": {
        "location": {
          "type": "string",
          "description": "the location e.g. seattle, wa"
        }
      },
      "required": [
        "location"
      ]
    }
  },
  {
    "name": "get_time",
    "description": "Get time for a timezone",
    "inputSchema": {
      "type": "object",
      "properties": {
        "timezone": {
          "type": "string"
        }
      },
      "required": [
        "timezone"
      ]
    }
  }
]
EOF

# add a gateway without inbound auth
agentcore add gateway --name TestGateway --authorizer-type NONE

# add the Lambda function as a target
agentcore add gateway-target \
  --gateway TestGateway \
  --target-configuration "{
    \"name\": \"TestLambdaTarget\",
    \"targetType\": \"lambdaFunctionArn\",
    \"lambdaFunctionArn\": {
      \"lambdaArn\": \"$LAMBDA_ARN\",
      \"toolSchemaFile\": \"tools.json\"
    }
  }"

# deploy
agentcore deploy

agentcore status --json
```

- `--authorizer-type NONE` makes the gateway **public**: anyone with the URL can call the tools. Use it only for test data, and clean up after the lab.

---

### Test the gateway

```sh
# list tools
agentcore invoke --gateway TestGateway \
  --path /mcp \
  --payload '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}'

# call a tool
agentcore invoke --gateway TestGateway \
  --path /mcp \
  --payload '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"TestLambdaTarget___get_weather","arguments":{"location":"Seattle"}}}'
```

- The tool name includes the target name: `TestLambdaTarget___get_weather` (3 underscores).

---

### Use the gateway with an agent

- The agent runs locally, calls a Bedrock model, and reaches the tools through the gateway.

```sh
export REGION=us-east-1

# the gateway ID is the last part of the ARN
export GATEWAY_ID=$(agentcore status --json | jq -r '.resources[] | select(.resourceType == "gateway") | .arn | split("/")[-1]')
export GATEWAY_URL="https://$GATEWAY_ID.gateway.bedrock-agentcore.$REGION.amazonaws.com/mcp"
echo $GATEWAY_URL

# create agent script
cat > run_agent.py <<'EOF'
# run_agent.py
import os

from strands import Agent
from strands.models import BedrockModel
from strands.tools.mcp import MCPClient

# GATEWAY_BEARER_TOKEN is only needed for a CUSTOM_JWT gateway
token = os.environ.get("GATEWAY_BEARER_TOKEN")
headers = {"Authorization": f"Bearer {token}"} if token else None

model = BedrockModel(
    model_id="global.anthropic.claude-sonnet-5-5",
    region_name=os.environ["REGION"],
)

with MCPClient(url=os.environ["GATEWAY_URL"], headers=headers) as gateway:
    # Discover the tools; the gateway returns them in pages
    tools = []
    next_page = None
    while True:
        page = gateway.list_tools_sync(pagination_token=next_page)
        tools.extend(page)
        next_page = page.pagination_token
        if next_page is None:
            break
    print(f"Available tools: {[tool.tool_name for tool in tools]}")

    agent = Agent(model=model, tools=tools)

    print("Type 'exit' to end.")
    while (question := input("\nYou: ").strip()) != "exit":
        if question:
            agent(question)  # streams the answer to the terminal
EOF

uv run run_agent.py
```

- Questions to try:
  - `What's the weather in Seattle?` -> `It's 72°F and sunny in Seattle right now.`
  - `What time is it in New York?` -> `New York's current time is 2:30 PM.`

---

### Optional: JWT authorization

- To require a token, add the gateway with `CUSTOM_JWT` instead of `NONE`. Create the identity provider and app client first, e.g., the Cognito steps in [MCP servers](../runtime/mcp.md).

```sh
agentcore add gateway \
  --name TestGateway \
  --authorizer-type CUSTOM_JWT \
  --authorizer-configuration \
  "{\"customJwtAuthorizer\":{\"discoveryUrl\":\"https://cognito-idp.$REGION.amazonaws.com/$POOL_ID/.well-known/openid-configuration\",\"allowedClients\":[\"$CLIENT_ID\"]}}"
```

- Then add the target and deploy as above, and pass the token in each call:

```sh
# CLI
agentcore invoke --gateway TestGateway \
  --path /mcp \
  --bearer-token "$BEARER_TOKEN" \
  --payload '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}'

# agent
export GATEWAY_BEARER_TOKEN="$BEARER_TOKEN"
uv run run_agent.py
```

- Cognito **access tokens** carry the client ID in `client_id`, not `aud`, so use `allowedClients` rather than `allowedAudience`.

---

### Clean up

```sh
# remove the gateway and its target
agentcore remove all --yes
agentcore deploy --yes

# remove the Lambda function
cd lambda
terraform destroy
```

---

## Key concepts

- `AgentCore Gateway`
  - provides a **single, secure access point** for an agent to **reach tools, other agents, and models**. 
  - A gateway can have **multiple targets** across three categories
    - MCP, 
    - HTTP, 
    - and inference. 

- `Gateway Target`
  - defines the **backend** that a gateway **connects to**. 
  - There are 3 categories of targets. 
    - `MCP targets` define APIs, Lambda functions, MCP servers, or tool definitions that the gateway aggregates into a **unified MCP server**. 
    - `HTTP targets` define **HTTP-based services**, such as AgentCore Runtime agents and other agents, that the gateway proxies requests to directly. 
    - `Inference targets` **route LLM traffic** to one or more model providers through a unified endpoint, selecting the destination based on the requested model.

- `AgentCore Gateway Authorizer`
  - Each gateway must have an **inbound authorization configuration** to control client access. 
  - The gateway supports the following inbound authorization types: 
    - `OAuth (JWT)` for token-based authorization, 
    - `IAM` (AWS Signature Version 4) for AWS identity-based 

- `AgentCore Credential Provider`
  - When Gateway makes calls to your `APIs` or `Lambda function` it must use some **credentials** to access those functionalities. 
  - When you create a `Smithy` or `Lambda` target, Gateway uses the **attached execution role** to make calls to those targets. 
  - When you create an `OpenAPI` or `MCP server` target, you can attach an AgentCore credential provider which stores the API Key or OAuth credentials, configure IAM-based authorization with SigV4 signing, or use no authorization for publicly accessible endpoints.

- `Workload Identity`
  - **represents your gateway** as a distinct, recognizable identity when it accesses tools and other resources. 
  - A gateway can have two types of workload identity:
    - `AgentCore Identity workload identity`:
      - Created automatically for a gateway that doesn’t use IAM Agent and workload identity. 
    - `IAM Agent and workload identity` (Preview):
      - Turn it on by providing a workload identity template when you create the gateway. It replaces the AgentCore Identity workload identity. IAM issues the gateway a **verifiable identifier** in a name space that you own, based on the gateway’s name and ID. 

---

- Target types
  - `MCP target`
    - operate in **aggregation mode**. 
      - The gateway **combines the capabilities of all MCP targets** into a **single unified** virtual `MCP server`. 
      - Clients see one **consolidated** tools/list response that includes tools from all attached MCP targets. 
    - MCP tool types:
      - `MCP` servers, 
      - `Lambda functions`,
      - `API Gateway REST APIs`,
      - `OpenAPI` specifications,
      - `Smithy` models, 
      - built-in **integration provider** templates 
      - built-in **connectors** to tools.

  - `HTTP target`
    - **send traffic directly** to the target without aggregation or protocol translation. 
    - **do not** support capability **synchronization** or **semantic tool search**. 
    - HTTP target types include `Amazon Bedrock AgentCore Runtime` **agents**, other **agents** (including Agent-to-Agent (A2A) services), **external** `MCP` servers, and **any HTTP endpoint** reached through a passthrough target.

  - `Inference target`
    - route `large language model (LLM)` traffic to one or more model providers through a unified endpoint. 
    - The gateway selects the destination provider based on the model field in the request, giving agents a single, consistent interface across providers such as Amazon Bedrock, OpenAI, and Anthropic.


---

## Tool naming

- Tool names are constructed in the following pattern:

```
${target_name}___${tool_name}
```

---

## Create Gateway

- Example: using AgentCore CLI

```sh
# Create a gateway without authorization:
agentcore add gateway \
  --name MyGateway \
  --authorizer-type NONE

# Add an external MCP server target:
agentcore add gateway-target \
  --gateway MyGateway \
  --name MyMCPTarget \
  --endpoint https://your-mcp-server.example.com/mcp

# add a credential
printf '%s' "$API_KEY" | agentcore add credentials api-key \
  --name MyApiKey \
  --api-key -

# add OpenAPI target
agentcore add gateway-target \
  --gateway MyGateway \
  --target-configuration '{
    "name": "MyOpenAPITarget",
    "targetType": "openApiSchema",
    "schemaSource": {
      "inline": {
        "path": "path/to/openapi-spec.json"
      }
    },
    "outboundAuth": {
      "type": "API_KEY",
      "credentialName": "MyApiKey"
    }
  }'

# add connetor target
agentcore add gateway-connector \
  --gateway MyGateway \
  --connector web-search \
  --name MyWebSearchToolTarget

agentcore deploy
```

---

## Ivoke Gateway

```sh
agentcore invoke --gateway MyGateway \
  --path /mcp \
  --method POST \
  --content-type application/json \
  --bearer-token <BEARER_TOKEN> \
  --payload '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}'
```

---

## Gateway rules

- let you **control traffic routing** and **override** target configurations on your gateway without redeploying targets. 

- gateway rule contains components

| Component              | Description                                                                                                                         |
| ---------------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| Priority               | integer from 1 to 1,000,000. Lower numbers indicate higher precedence. Each priority value must be unique within a gateway.         |
| Conditions (optional)  | Criteria that determine whether the rule matches a request. A rule without conditions acts as a catch-all that matches all traffic. |
| Actions (required)     | The action to take when the rule matches. You can override configuration bundles, route to specific targets, or both.               |
| Description (optional) | A text description of the rule’s purpose.                                                                                           |


- example

```sh
aws bedrock-agentcore-control create-gateway-rule \
    --gateway-identifier my-gateway-abc1234567 \
    --priority 100 \
    --description "Pin QA role to bundle version" \
    --conditions '[
        {
            "matchPrincipals": {
                "anyOf": [
                    {
                        "iamPrincipal": {
                            "arn": "arn:aws:iam::123456789012:role/QARole",
                            "operator": "StringEquals"
                        }
                    }
                ]
            }
        }
    ]' \
    --actions '[
        {
            "configurationBundle": {
                "staticOverride": {
                    "bundleArn": "arn:aws:bedrock-agentcore:us-west-2:123456789012:configuration-bundle/myBundle-abc1234567",
                    "bundleVersion": "1234abcd-12ab-34cd-56ef-1234567890ab"
                }
            }
        }
    ]'
```
