# AgentCore Harness - Security

[Back](../../README.md)

- [AgentCore Harness - Security](#agentcore-harness---security)
  - [Security](#security)
    - [Shared responsibility model](#shared-responsibility-model)
    - [Trust boundary and input validation](#trust-boundary-and-input-validation)
  - [Network configuration](#network-configuration)
  - [Inbound OAuth](#inbound-oauth)
  - [Gateway policies](#gateway-policies)

---

## Security

- security primitives
  - Isolated execution
  - IAM execution role
  - IAM permissions model
  - Inbound OAuth
  - VPC
  - Policies on Gateway

---

### Shared responsibility model

- **security boundary**: `IAM` or `JWT authentication` combined with `microVM` isolation.

- **AWS responsibilities:**
  - Secure infrastructure and microVM isolation at the **hardware level**
  - OS kernel **patching**
  - Language runtime **patching** for direct code deployments
  - Managed **harness runtime code**, including validation of the request structure InvokeHarness accepts
  - **Network** infrastructure security
  - Service **availability and resilience**

- **Your responsibilities:**
  - Agent **code security** and **dependency** management
  - **IAM** access controls and resource policies
  - Security of **commands executed** in runtime sessions
  - **Session-to-user** mapping enforcement
  - **Input validation and prompt injection** prevention - including validating all InvokeHarness input (see Trust boundary and input validation)
  - Model **configuration validation** - such as additionalParams, apiBase, and modelId fields (see Model configuration parameters)
  - **Skill and instruction sources** - ensuring that S3 buckets, Git repositories, and URLs used for skills contain trusted content
  - Container **image** updates (for container deployments) - rebuild with the latest secure base image regularly
  - **Network** configuration (security groups, VPC endpoints, route tables)

---

### Trust boundary and input validation

- **Any principal** that passes the IAM or JWT authentication and authorization gate has access to the **full** `microVM` session, including the tools and capabilities configured on the harness. 
  - The harness **validates the structure of the request it accepts**, but it does not inspect the meaning of prompts, screen content, or enforce behavioral constraints on the agent.

- **untrustful use request** must be validated and sanitized in application layer before passing them to `InvokeHarness`.

- **Tools run** only as a result of **model reasoning**. 
  - a caller cannot name a tool and have it dispatched **directly**.

---

## Network configuration

- By default, harness sessions run on the **public network**. 
  - To access private resources (databases, internal APIs, private subnets), deploy the harness in your VPC.

- example:

```sh
agentcore add harness \
  --name internal_agent \
  --network-mode VPC \
  --network-config '{"subnets":["subnet-0abc1234def56789a"],"securityGroups":["sg-0abc1234def56789a"]}'

agentcore deploy
```

---

## Inbound OAuth

- Require callers to **present a valid JWT** issued by a configured identity provider **before they can invoke the harness**. 
- `AgentCore Identity` threads the end-user identity through the agent, so downstream tools can call APIs with scoped user credentials instead of a shared service account.

- example

```sh
agentcore add harness \
  --name MyJwtHarness \
  --authorizer-type CUSTOM_JWT \
  --authorizer-configuration \
  '{"customJwtAuthorizer":{"discoveryUrl":"https://cognito-idp.us-west-2.amazonaws.com/<POOL_ID>/.well-known/openid-configuration","allowedClients":["<CLIENT_ID>"]}}'

agentcore deploy
```

---

## Gateway policies

- When tools are served through `AgentCore Gateway`, policies written in Dogwood or Cedar **gate every call**: 
  - which agentic actions a caller **can invoke**, under which **conditions**, with which **arguments**.
