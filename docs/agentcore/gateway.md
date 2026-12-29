# AgentCore - Gateway

[back](../../README.md)

- [AgentCore - Gateway](#agentcore---gateway)
  - [MCP Protocol](#mcp-protocol)
  - [Gateway](#gateway)
  - [Target: Lambda functions](#target-lambda-functions)
  - [Target: OpenAPI and REST APIs](#target-openapi-and-rest-apis)
    - [OpenAPI Authentication](#openapi-authentication)
  - [Target: Smithy Models](#target-smithy-models)
  - [Inbound authentication](#inbound-authentication)
  - [Outbound Authentication](#outbound-authentication)
  - [Credential providers](#credential-providers)
  - [Integrations](#integrations)
  - [Semantic search for tools](#semantic-search-for-tools)
  - [Create a Gateway](#create-a-gateway)
  - [Tool naming convention](#tool-naming-convention)
  - [Multiple targets](#multiple-targets)
  - [Gateway permissions](#gateway-permissions)
  - [Updating Gateways](#updating-gateways)
  - [best practices](#best-practices)
  - [Gateway + Runtime integration](#gateway--runtime-integration)

---

## MCP Protocol

USB-C for AI Applications

- MCP Client:
  - Write integration as a MCP Server
  - Works with ANY AI - Claude, GPT, etc.

- MCP Server
  - Supports now enterprise grade security with OAuth 2.0
  - Access to local or remote MCP Servers

![gateway_mcp](./img/gateway_mcp.png)

---

## Gateway

- `Gateway`:
  - an Unified tool connection layer
  - Single MCP endpoint that connects agents to tools
    - Lambda functions
    - REST APIs via OpenAPI specs
    - AWS Services via Smithy models
    - 3P SaaS via 1-click: Slack,
    - Salesforce, Jira, Asana, Zendesk

![gateway_diagram](./img/gateway_diagram.png)

![gateway_identity](./img/gateway_identity.png)

---

## Target: Lambda functions

Lambda targets

- Custom data retrieval (query your databases)
- Business process automation
- Internal API wrapping
- Proprietary logic not available in public APIs
- Example: Customer lookup, order processing, inventory check

![gateway_lambda_diagram](./img/gateway_lambda_diagram.png)

---

- Lambda Target Schema
  - Tool **name**
  - **Description** (LLM reads this!)
  - **Input parameters** with types
  - Required fields
  - Gateway auto-translates MCP ↔ **Lambda event format**

```json
{
  "name": "get_time",
  "description": "Get time for a timezone",
  "inputSchema": {
    "type": "object",
    "properties": {
      "timezone": {
        "type": "string"
      }
    }
  },
  "required": ["timezone"],
  "outputSchema": {
    "type": "object",
    "description": "string",
    "properties": {
      "result": {
        "type": "string"
      }
    }
  },
  "required": ["result"]
}
```

---

## Target: OpenAPI and REST APIs

- OpenAPI Targets: Connect Any REST API
  - Provide OpenAPI spec (Swagger)
  - Gateway automatically creates MCP tools from endpoints
  - 3Ps APIs for example weather, maps, payment
  - Your own REST services

![gateway_openapi](./img/gateway_openapi.png)

---

### OpenAPI Authentication

- Gateway supports:
  - **API Keys** (header or query parameter)
  - OAuth 2.0 (client credentials + authorization code)
  - `IAM` credentials (for AWS services)
  - Credentials stored in Credential Provider (never in code!)

---

## Target: Smithy Models

- `Smithy models`
  - used to describe services and data structures.
  - define APIs, data structures, and services in a protocol- and language-agnostic way, primarily used by Smithy and AWS to generate type-safe SDKs, servers, documentation, and tooling.

- Built-in models for hundreds of AWS services
  - DynamoDB (default if no model specified)
  - S3, Lambda, EC2, RDS, SQS, SNS...
  - Gateway translates MCP → AWS
  - sSDK calls automatically

---

- example - DynamoDB
  - Expose your DynamoDB table as a tool
  - Upload `smithy model` to `S3` and attach to `Gateway`
  - Add APIs
    - e.g., GetItem, PutItem, UpdateItem, DeleteItem
  - Query, Scan tables
  - All through natural language!
  - Gateway **handles IAM permissions** via execution role

---

## Inbound authentication

- `inbound authentication`
  - verifies **who is calling the agent or gateway**
  - checks incomisng requests **before they reach your agent or tool targets**.

- OAuth 2.0
  ![gateway_inbound_authen](./img/gateway_inbound_authen.png)

- IAM
  ![gateway_inbound_iam](./img/gateway_inbound_iam.png)

---

## Outbound Authentication

- `Outbound Authentication`
  - **gets credentials** for the agent or gateway tools **to call external** APIs and AWS services.

- How Gateway Calls YOUR Tools
- `GATEWAY_IAM_ROLE`
  - Lambda, Smithy targets
  - Gateway uses execution role permissions
- `API_KEY` (REST APIs with keys)
  - Stored in Credential Provider
- `OAUTH`
  - REST APIs with OAuth
  - Tokens stored + auto-refreshed

![gateway_outbound_authen](./img/gateway_outbound_authen.png)

---

## Credential providers

- Secure vault for auth credentials
- Store once, use everywhere:
  - API keys (X-API-Key, custom headers)
  - OAuth tokens (auto-refresh on expiration)
  - Multiple providers per gateway
- Never hardcode credentials in code!

---

## Integrations

- includes ready-to-use tools
  - Slack (send messages, read channels)
  - Salesforce (CRM operations)
  - Jira (issue management)
  - Asana (task management)
  - Zendesk (support tickets)
  - Just provide OAuth credentials → instant agent integration

---

## Semantic search for tools

- `Semantic search`
  - let AI agents **find relevant tools** from large catalogs **using natural language** queries instead of loading every tool schema into the prompt upfront.

- 2 steps processing when turn on
  - lookup relevant tools
  - call the target tool

![gateway_sementic_search](./img/gateway_sementic_search.png)

---

## Create a Gateway

![gateway_creation](./img/gateway_creation.png)

---

## Tool naming convention

- Pattern: `${target_name}__${tool_name}`

- Format
  - `https://{gatewayId}.gateway.{region}.amazonaws.com/mcp`

---

## Multiple targets

- One Gateway, Many Tools. All accessible through one Endpoint.

![gateway_multi_target](./img/gateway_multi_target.png)

---

## Gateway permissions

- For Lambda targets
  - `lambda:InvokeFunction permission`
- For credential provider
  - `bedrock-agentcore:GetResourceApiKey`,
  - `bedrock-agentcore:GetResourceAccessToken`,
  - `secretsmanager:GetSecretValue`
- For Smithy targets
  - Service-specific permissions (`dynamodb:*`, `s3:*`, etc.)

---

## Updating Gateways

- can update
  - Gateway name and description
  - Add/remove targets
  - Update target configurations
  - Change authentication settings

- cannot change
  - Gateway ID (immutable)
  - Region (recreate gateway instead)
  - Semantic search setting (set at creation)

---

## best practices

- Checklist
  - Use `semantic search` if >50 tools
  - Descriptive target names (what it does, not tech stack)
  - Write clear tool descriptions (LLM reads them!)
  - Use credential providers (never hardcode)
  - Enable CloudWatch logging

- Security
  - Always use `OAuth` for `inbound auth` (no anonymous access)
  - `Least privilege IAM` for execution role
  - **Rotate** OAuth client secrets regularly
  - Use `VPC endpoints` for Lambda targets (private network)
  - Enable `encryption at rest (KMS)`
  - Audit access **logs** regularly
  - Use **credential providers** (not env vars)

---

## Gateway + Runtime integration

- Create gateway with tools
- Build agent that uses gateway
- Deploy agent to Runtime
- Runtime automatically handles inbound auth
- Result: Production-ready agentic API in minutes
