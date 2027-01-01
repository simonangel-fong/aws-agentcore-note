# AgentCore Runtime - MCP

[back](../../README.md)

- [AgentCore Runtime - MCP](#agentcore-runtime---mcp)
  - [MCP Server](#mcp-server)
  - [Lab: Deploy MCP](#lab-deploy-mcp)

---

## MCP Server

- `AgentCore Runtime` allow to deploy and run `Model Context Protocol (MCP)` servers.

- default path: `0.0.0.0:8000/mcp`

---

## Lab: Deploy MCP

- Create project

```sh
export REGION=us-east-1 # Set your desired Region

# create mcp project
agentcore create --name MCPServerProject --template empty
```