# AgentCore Harness - Endpoints

[Back](../../README.md)

- [AgentCore Harness - Endpoints](#agentcore-harness---endpoints)
  - [Endpoints](#endpoints)
    - [Versioning](#versioning)
    - [Endpoints reference versions](#endpoints-reference-versions)

---

## Endpoints

- `AgentCore endpoint`
  - a **named access point** that **directs requests** to a **particular version** of your agent.
- `DEFAULT` is one endpoint, **automatically created** by AWS. 
- You can also create endpoints such as PROD or TEST.

| Endpoint                      | Version behavior                                                         |
| ----------------------------- | ------------------------------------------------------------------------ |
| `DEFAULT`                     | **Automatically moves to the latest version** when you update the agent. |
| Custom endpoint, such as PROD | Stays on the version you **selected until you explicitly update** it.    |


- Create a named endpoint:

```sh
agentcore harness endpoint create \
  --id MyHarness-UuFdkQoXSL \
  --name production-endpoint \
  --target-version 2
```

- Listing harness versions and endpoints

```sh
agentcore harness version list --id MyHarness-UuFdkQoXSL
agentcore harness endpoint list --id MyHarness-UuFdkQoXSL

# Retrieve a version's configuration
agentcore harness version get --id MyHarness-UuFdkQoXSL --version 2

# Retrieve an endpoint's configuration
agentcore harness endpoint get \
  --id MyHarness-UuFdkQoXSL \
  --qualifier production-endpoint
```

- remove

```sh
agentcore harness endpoint delete \
  --id MyHarness-UuFdkQoXSL \
  --qualifier production-endpoint
```

---

### Versioning

- `AgentCore` implements **automatic versioning** for `AgentCore harnesses` and lets you manage different configurations **using endpoints**. 
  - works the **same way** as `AgentCore Runtime` versioning

- **automatically** versioned:
  - When you **create** a harness, AgentCore automatically creates **version 1 (V1)**
  - **Each update** to the harness **creates a new version** with a complete, self-contained configuration
- Versions are **immutable** once created
- Each version **contains all the configuration** needed for execution: model, system prompt, tools, memory, limits, and environment

### Endpoints reference versions

- `Endpoints` provide a way to reference specific versions of your harness:
  - The `DEFAULT endpoint` automatically **points to the latest version** of your harness
  - When you **update** a harness, the `DEFAULT endpoint` is **automatically updated** to point to the new version
  - `Endpoints` can point to **specific versions**, allowing you to maintain different environments (e.g., development, staging, production)
  - `Endpoints` must be **explicitly updated** to point to new versions

- Example Updating an endpoint to a new version

```sh
agentcore harness endpoint update \
  --id MyHarness-UuFdkQoXSL \
  --qualifier production-endpoint \
  --target-version 2
```