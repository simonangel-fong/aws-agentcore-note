# AgentCore - Service Contract

[back](../../README.md)

- [AgentCore - Service Contract](#agentcore---service-contract)
  - [Service Contract](#service-contract)
  - [HTTP protocol contract](#http-protocol-contract)
    - [Container requirements](#container-requirements)
    - [Path](#path)
  - [MCP protocol contract](#mcp-protocol-contract)
    - [Path](#path-1)
  - [A2A protocol contract](#a2a-protocol-contract)
    - [Path](#path-2)
  - [AG-UI protocol contract](#ag-ui-protocol-contract)
    - [Path](#path-3)

---

## Service Contract

- `service contract`
  - defines the **standardized communication protocol** that your **agent application** must implement to integrate with the Amazon Bedrock agent **hosting infrastructure**. 
  - ensures **seamless communication** between your **custom agent code** and AWS's **managed hosting environment**.

---

## HTTP protocol contract

- Used to create **direct REST API endpoints** for **traditional request/response patterns** and `WebSocket` endpoints for **real-time bidirectional streaming** connections.

### Container requirements

- must meet these specifications:
  - **Host**: `0.0.0.0`
  - **Serving port**: `8080` by default, or the serving port in `protocolConfiguration.port`
  - **Platform**: 
    - Container must **match the CPU architecture of your agent runtime**
    - `ARM64` by default, or `x86_64` on platform version V2

### Path

- `/invocations - POST`
  - the **primary agent interaction endpoint** with `JSON` input and `JSON/SSE` output.
  - Receives incoming requests from users or applications and processes them through your agent’s business logic

---

- `/ws`
  - primary **WebSocket connection** endpoint for **real-time bidirectional** communication.
  - Accepts WebSocket upgrade requests and maintains persistent connections for streaming agent interactions

- Connection lifecycle
  - Connection Establishment
    - 1. **HTTP Handshake**: Client sends WebSocket upgrade request
    - 2. **Upgrade Response**: Agent accepts and returns 101 Switching Protocols
    - 3. **WebSocket Active**: Bidirectional communication begins
    - 4. **Session Binding**: Associate connection with session identifier
  - Message Exchange
    - 1. Continuous Loop : Implement message listening loop
    - 2. Message Processing : Handle incoming messages asynchronously
    - 3. Response Generation : Send appropriate responses
    - 4. Error Handling : Manage exceptions and connection issues
---

- `/ping - GET`
  - Verifies that your agent is **operational** and **ready** to handle requests

---

## MCP protocol contract

- Server requirements
  - same as HTTP

### Path

- `/mcp - POST`
  - **Receives** `MCP RPC` messages and **processes** them through your agent’s tool capabilities, complete pass-through of `InvokeAgentRuntime` API payload with standard `MCP RPC` messages
- `/ping - GET` (Recommended)
  - Reports whether your MCP server is healthy

---

## A2A protocol contract

- `Agent2Agent (A2A) protocol`:
  - an open standard that lets AI agents built on different frameworks, vendors, or platforms discover each other, negotiate work, and coordinate tasks across networks

- Container requirements
  - Host: 0.0.0.0
  - Serving port: `9000` by default, or the serving port in `protocolConfiguration.port`
  - Platform: Container must match the CPU architecture of your agent runtime

---

### Path

- `/ - POST`
  - Receives JSON-RPC 2.0 messages and processes them through your agent’s capabilities
- `/.well-known/agent-card.json - GET`
  - Provides `Agent Card` metadata for agent discovery and capability advertisement
- `/ping - GET`
  - Verifies that your A2A server is operational and ready to handle requests

---

## AG-UI protocol contract

- `Agent–User Interaction (AG-UI) protocol`
  - an open, event-based standard that connects AI **agent backends** to **user-facing apps**

- Container requirements
  - same as http

### Path

- `/invocations - POST`
  - Receives user requests and streams responses as Server-Sent Events (SSE)
- `/ws` WebSocket
  - Provides bidirectional real-time communication between clients and agents
- `/ping - GET`
  - Verifies that your AG-UI agent is operational and ready to handle requests