# AgentCore - Runtime

[back](../../README.md)

- [AgentCore - Runtime](#agentcore---runtime)
  - [Runtime](#runtime)
  - [Features](#features)
  - [Deployment Steps](#deployment-steps)
  - [Entrypoint pattern](#entrypoint-pattern)
  - [Lambda vs. AgentCore Runtime](#lambda-vs-agentcore-runtime)
  - [Payload](#payload)
    - [Context object](#context-object)
      - [Custom headers](#custom-headers)
    - [Response streaming](#response-streaming)
  - [Deployment pattern](#deployment-pattern)
    - [Default Specification](#default-specification)
  - [Session management](#session-management)
  - [Testing locally](#testing-locally)
  - [Production checklist](#production-checklist)

---

## Runtime

- `AgentCore Runtime`
  - a **managed compute environment** for deploying, running, and scaling AI agents and tools in production.
  - runs **each session** in a **hardware-isolated** `Firecracker microVM` (or EC2 instances for multi-day/GPU workloads) and supports any agent framework, foundation model, or protocol.

---

## Features

- **Framework-Agnostic**
  - Use **ANY** open-source framework
  - **Switch** frameworks anytime
  - **Deploy** ALL the same way

---

## Deployment Steps

1. Import `BedrockAgentCoreApp`
   ```py
   from bedrock_agentcore.runtime import BedrockAgentCoreApp
   app = BedrockAgentCoreApp()
   ```
2. Create your agent (any framework)
3. Define `@app.entrypoint`
   ```py
    @app.entrypoint
    async def invoke(payload, context):
   ```
4. Deploy with `agentcore CLI`
   ```sh
   agentcore deploy
   ```

---

## Entrypoint pattern

- Same signature for ALL frameworks
- using decorator `@app.entrypoint`
- parameter
  - `Payload`: dict, user input (100MB max)
  - `Context`: RequestContext, session metadata with header, session id
- Return:
  - dict serialized to JSON

---

## Lambda vs. AgentCore Runtime

- `Lambda`: 15 min max, 6MB payload
- `Runtime`: 8 hour max, 100MB payload

---

- `MicroVM` Isolation - Each session separate
- Fast Cold Starts - Sub-second initialization
- 8-Hour Runtime - Long-running agents supported
- 100MB Payloads - Multi-modal content
- Session Isolation - CPU, memory, filesystem separated

---

## Payload

- Max size: 100MB
- buuilt-in payload format
  - prompt

```json
{
  "prompt": "User's question or instruction",
  "context": {}, // Optional
  "parameters": {} // Optional
}
```

---

- Multi-modal support
  - Text (prompts, documents, PDFs)
  - Images (PNG, JPEG, WebP)
  - Audio files
  - Video content
  - Large datasets

---

### Context object

- Context:
  - User ID
  - Session ID
  - Custom metadata

- Use cases
  - Access Authorization headers (`OAuth`)
  - Track sessions for analytics
  - Tag resources with session_id
  - Pass custom metadata

---

#### Custom headers

- Custom headers -> Pass Metadata to Agent -> AgentCore Runtime

- 1. Configure Allowed Headers:

```sh
agentcore configure --request-header-allowlist "X-Amzn-Bedrock-AgentCore-Runtime-Custom-H1"
```

- 2. Access in Agent

```py
@app.entrypoint
def handler(payload, context):
  headers = context.request_headers
  custom_value = headers.get ("X-Amzn-Bedrock-AgentCore-Runtime-Custom-H1")
```

---

### Response streaming

- Synchronous:
  - Block until done
  - All tokens coming at once

```py
@app.entrypoint
def handler(payload, context):
  result = agent (payload.get("prompt"))
  return {"result": result}
```

- Asynchronous:
  - Stream as generated
  - Show token by token

```py
@app.entrypoint
async def handler (payload) :
  stream = agent.stream_async(payload.get ("prompt"))
  async for event in stream:
    yield event
```

- Async task
  - Key: `Ping handler` **keeps session alive**
  - Handle **Long-Running Tasks**
  - **8 Hours** of Execution Time
  - Problem: Agent needs >15 min to process
  - Solution: Mark status as "HEALTHY_BUSY"

```py
@app.async_task
async def background_work() :
  await asyncio.sleep(600) # 10 minutes
  return "done"

@app.entrypoint
async def handler(payload) :
  asyncio.create_task(background_work())
  return {"status": "started"}
```

---

## Deployment pattern

- 1. Run configure
  - orchestrate docker creation in AWS

```sh
agentcore configure --entrypoint agent.py --name my-agent --execution-role <role-arn>
```

---

- 2. Container in ECR
  - Builds, containerizes, deploys agent

```sh
agentcore launch
```

---

- 3. AgentCore Runtime

```sh
agentcore invoke '{"prompt": "Hello!"}'
```

---

### Default Specification

- Port: `8080`
- `/invocations` POST endpoint
- `/ping` GET endpoint (health check)
- ARM64 architecture (linux/arm64)
- Image in AWS ECR

---

## Session management

- Isolated microVM
- Dedicated CPU, memory, filesystem
- Unique session_id
- 15-min idle timeout → 8-hour max
- Accessible in context of Runtime payload

---

## Testing locally

- 1. Run locally

```sh
agentcore run --local
```

- 2. Test with curl

```sh
curl -X POST http://localhost:8080/invocations
  -H 'Content-Type: application/json' \
  -d '{"prompt": "Hello!"}'
```

---

## Production checklist

- **Error** handling implemented
- **Logging** configured
- **Session** management tested
- **Load testing** completed
- **IAM roles** configured correctly
- Monitoring **alerts** set up
- Cost **budgets** established
- **VPC** configuration (if needed)
- **Backup/rollback** plan
