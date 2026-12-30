# AgentCore - Harness Tool

[Back](../../README.md)

- [AgentCore - Harness Tool](#agentcore---harness-tool)
  - [Tools](#tools)
    - [`allowedTools` parameter](#allowedtools-parameter)
  - [Lab: Tools - Web Search](#lab-tools---web-search)
    - [Terraform](#terraform)
    - [AgentCore CLI](#agentcore-cli)
---

## Tools

- `Tools` are **declarative**. 
  - list what the agent can call; AgentCore handles **invocation, credentials, and results**. 

- supports six **tool types** and managed **built-in tools**.
  - `Model Context Protocol (MCP) servers`: 
    - Connect to any remote MCP endpoint by URL. 
  - `AgentCore Gateway`: 
    - **Governed connectivity** to APIs and MCP servers **with inbound/outbound auth, access control, and policy enforcement.** 
  - `Connections` (Preview): 
    - Tools from external services, such as GitHub, Atlassian, or Linear, that an administrator configured once with a connector and a shared credential. 
  - `AgentCore Browser`: 
    - Managed **web browsing and automation**.
  - `AgentCore Code Interpreter`: 
    - Sandboxed Python/JavaScript/TypeScript **code execution** for data analysis and computation.
  - `Inline functions`: 
    - **Tool schemas** that execute **on the client side**, not on the harness VM. 

---

### `allowedTools` parameter

- `allowedTools` parameter:
  - specifies which tools the AI model is allowed to see and call
  - when omitted or set to `["*"]`, the harness uses the current recommended **built-in tool set**.
- Each `allowedTools` entry can be 1–64 characters long. 
- A selector for one Gateway tool contains the **gateway name** and the **full tool name**, as in `@<name>/<target-name>___<tool-name>`. 

- example: allow **shell, read, the Code Interpreter, and the inline function** from the AWS CLI/boto3
```json
allowedTools=["shell", "read", "@code_interpreter", "@approve_purchase"]
```

- **tool execution**
  - By default, the harness can **run tools in parallel** when the model **requests them in the same turn**. 
  - If you configure an **inline function** for the invocation, the harness runs all tools one at a time in the requested order.

---

## Lab: Tools - Web Search

- Create an AgentCore Gateway
- Create a Web Search Tool connector behind the Gateway
- Attach gateway to harness as a tool.

### Terraform

```sh
cd terraform/harness_web_search

terraform init
terraform validate
terraform plan
# Plan: 7 to add, 0 to change, 0 to destroy.

terraform apply
```

- Test web search

```sh
agentcore invoke \
  --region "$(terraform output -raw region)" \
  --harness "$(terraform output -raw harness_arn)" \
  --session-id "$(uuidgen)" \
  --prompt "What did AWS announce this week? Give me three items with source links."
```

- Clean up web search

```sh
# remove log group
aws logs delete-log-group \
  --region "$(terraform output -raw region)" \
  --log-group-name "/aws/bedrock-agentcore/runtimes/$(terraform output -raw runtime_id)-DEFAULT"

terraform destroy
```

---

### AgentCore CLI

```sh
cd agentcore-cli

# create project
agentcore create --name HarnessWebSearchProject
cd HarnessWebSearchProject

# add gateway
agentcore add gateway --name wsgw --protocol-type MCP --authorizer-type AWS_IAM

# add web search behind the gateway
agentcore add gateway-connector --gateway wsgw --connector web-search --name web-search

# first deploy: gateway
agentcore deploy --region us-east-1
```

- Get the Gateway ARN

```sh
# get gateway id
GATEWAY_ID="$(aws bedrock-agentcore-control list-gateways \
  --region us-east-1 \
  --query "items[?name=='HarnessWebSearchProject-default-wsgw'].gatewayId | [0]" \
  --output text)"

# get gateway arn
GATEWAY_ARN="$(aws bedrock-agentcore-control get-gateway \
  --region us-east-1 \
  --gateway-identifier "$GATEWAY_ID" \
  --query gatewayArn \
  --output text)"

echo "$GATEWAY_ARN"
```

- Attach the Gateway to a harness as a tool

```sh
agentcore add harness \
  --name Searcher \
  --system-prompt "You are a research assistant. Search the web for current information and cite the source URLs." \
  --tools '[{"type":"agentcore_gateway","name":"web_search","config":{"agentCoreGateway":{"gatewayArn":"'"$GATEWAY_ARN"'","outboundAuth":{"awsIam":{}}}}}]' \
  --allowed-tools "@web_search"

# second deploy: harness
agentcore deploy
```

- Test web search

```sh
agentcore invoke --harness Searcher  \
  --session-id "$(uuidgen)"   \
  --prompt "What did AWS announce this week? Give me three items with source links."
```

- Clean up web search

```sh
agentcore remove all --yes
agentcore deploy --yes
```

---