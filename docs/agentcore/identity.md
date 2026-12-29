# AgentCore - Identity

[back](../../README.md)

- [AgentCore - Identity](#agentcore---identity)
  - [Identity](#identity)
    - [Core Components](#core-components)
    - [Agent Identity](#agent-identity)

---

## Identity

- `AgentCore Identity`
  - an AWS **identity and credential management service** built for AI agents and automated workloads.
  - gives agents a verifiable **workload identity**, handles **inbound and outbound authentication**, and **brokers access** to AWS and third-party APIs on behalf of users without exposing raw secrets in your agent code.

![identity_diagram](./img/identity_diagram.png)

---

### Core Components

- `Workload Identity`
  - Unique `ARN` **per agent**
  - Metadata (name, OAuth URLs, timestamps)
  - Hierarchical organization

- `Token vault`
  - **Encrypted** credential storage
  - `KMS` encryption (customer or service-managed)
  - Scoped access controls

- `Credential providers`
  - Manage and retrieve downstream credentials
    - API key management
  - OAuth 2.0 endpoints preconfigured
  - Built-in + custom providers
    - GitHub, Google, or API keys

---

### Agent Identity

```txt
arn:aws:bedrock-agentcore:aws_region:account_id:workload-identity/organizational_directory/tenant-1/agent_name
```
