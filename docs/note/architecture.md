# AWS AgentCore - Architecture

[Back](../../README.md)

- [AWS AgentCore - Architecture](#aws-agentcore---architecture)
  - [Architecture](#architecture)
    - [Selection of services](#selection-of-services)
  - [AgentCore Runtime](#agentcore-runtime)
  - [AgentCore Gateway](#agentcore-gateway)
  - [AgentCore Memory](#agentcore-memory)
  - [AgentCore Identity](#agentcore-identity)
  - [AgentCore Tools](#agentcore-tools)
  - [AgentCore Observability](#agentcore-observability)

---

## Architecture

- ref: https://github.com/puria-izady/mastering-amazon-bedrock-agentcore

![architecture_component](./img/architecture_component.png)

![architecture_component02](./img/architecture_component02.png)

---

### Selection of services

![architecture_selection](./img/architecture_selection.png)

---

## AgentCore Runtime

- **Session isolation**:
  - each user gets a dedicated `microVM`
- **Long-running**:
  - supports up to **8 hours**
- **Large payloads**:
  - **25MB** for multimodal data
- **And pay-per-second**:
  - only for what you **actually use**

![runtime_deployment_workflow](./img/runtime_deployment_workflow.png)

---

## AgentCore Gateway

- Transforms APIs into **agent tools** automatically
- Sources:
  - Lambda functions,
  - OpenAPI,
  - Smithy
- You’re not writing integration code manually
- And it’s **MCP compatible**
- Saves weeks of development time

---

## AgentCore Memory

- Memory comes in two flavors:
  - `Short-term` for conversations - **session** specific
  - `Long-term` for persistent data **across sessions**
- User **preferences**, learned **patterns**
- Can even be **shared** across **multiple agents**
- Zero infrastructure management on your part

---

## AgentCore Identity

- Identity handles **authentication**
- `OAuth`, `Cognito`, `Okta`, are i.e. supported
- `Service-to-service auth` for **internal calls**
- Token management and refresh - automated
- Secure **credential storage**
- You’re not building auth infrastructure

---

## AgentCore Tools

- `Code Intepreter`
  - Execute `Python`, `JavaScript`, `TypeScript`
  - Secure `sandbox` - **VM level isolation**
  - Perfect for **data analysis** and **calculations**
- `Browser`
  - **Cloud-based browser** automation
  - Form filling, scraping, web interaction
  - Sub-second latency

---

## AgentCore Observability

- Step-by-step **traces** of agent **execution**
- Performance **metrics** in real-time
- **Error tracking** and debugging **logs**
- `CloudWatch Logs` integration
- `OpenLLMetry/Traceloop` support
- Use this to debug reasoning errors

---
