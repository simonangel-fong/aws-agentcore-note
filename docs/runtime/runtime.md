# AgentCore - Runtime

[back](../../README.md)

- [AgentCore - Runtime](#agentcore---runtime)
  - [Runtime](#runtime)
  - [compute type - microVMs](#compute-type---microvms)
    - [Key components](#key-components)
    - [Platform version](#platform-version)
    - [Resource configurations](#resource-configurations)
    - [Authentication and security](#authentication-and-security)
      - [Inbound authentication](#inbound-authentication)
      - [Outbound authentication](#outbound-authentication)
  - [compute type - Instances](#compute-type---instances)
    - [Capacity provider](#capacity-provider)
  - [microVMs vs Instances](#microvms-vs-instances)
  - [Session](#session)
    - [session lifecycle](#session-lifecycle)
    - [Session pinning](#session-pinning)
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
  - a secure, serverless and purpose-built **hosting environment** for hosting and running AI agent code. 
  - runs **each session** in a **hardware-isolated** `Firecracker microVM` (or EC2 instances for multi-day/GPU workloads) and supports any agent framework, foundation model, or protocol.

---

- Compute types
  - `microVM`
  - `Instances`

## compute type - microVMs

- `microVM`:
  - a **lightweight virtual machine**
  - a small, isolated computer created in **software**.

### Key components

- **AgentCore Runtime**
  - the foundational component that **hosts your AI agent or tool code**. 

- represents a **containerized application** that processes user inputs, maintains context, and executes actions using AI capabilities. 
  - When you create an agent, you **define its behavior, capabilities, and the tools** it can access. 

- Each AgentCore Runtime:
  - Has a **unique identity**
  - Is **versioned** to support controlled deployment and updates

---

- **Versions**
  - Each AgentCore Runtime maintains **immutable versions** that capture a complete **snapshot of the configuration** at a specific point in time:
    - When you **create** an AgentCore Runtime, `Version 1 (V1)` is automatically created
    - Each **update** to configuration (container image, protocol settings, network settings) **creates a new version**
    - Each version **contains all necessary configuration** needed for execution
  - This versioning system provides reliable deployment history and rollback capabilities.

---

- **Endpoints**
  - `Endpoints` provide addressable **access points** to **specific versions** of your AgentCore Runtime. 
  - Each endpoint:
    - Has a **unique ARN** for invocation
    - References a specific **version** of your Agent Runtime
    - **Provides stable access** to your agent even as you update implementations
  - Key endpoint details:
    - The `DEFAULT endpoint` is **automatically created** when you call `CreateAgentRuntime` and points to the **latest version**
    - When you **update** your AgentCore Runtime, a new version is created but the DEFAULT endpoint automatically updates to reference it
    - You can **create custom endpoints** with the `CreateAgentRuntimeEndpoint` operation for different environments (dev, test, prod)
    - When a user **makes a request** to an endpoint, the request is **resolved to the specific agent version** referenced by that endpoint
  - Endpoints have distinct **lifecycle states**:
    - `CREATING`: **Initial state** during endpoint creation
    - `CREATE_FAILED`:  Indicates **creation failure** due to permissions or other issues
    - `READY`: Endpoint is **operational** and accepting requests
    - `UPDATING`: Endpoint is **being modified** to reference a new version
    - `UPDATE_FAILED`: Indicates **update** operation **failure**
  - You can update endpoints **without downtime**, allowing for seamless version transitions and rollbacks.

---

- **Sessions**
  - represent **individual interaction contexts** between **users** and `AgentCore Runtime`. 
  - Each session:
    - Is identified by a unique `runtimeSessionId` provided by your application, or by the Runtime itself in the first invocation if the `runtimeSessionId` is left empty
    - Runs in a **dedicated** `microVM` with completely isolated CPU, memory, and filesystem resources
    - **Preserves context** across multiple interactions within the same conversation
    - Can persist for up to **8 hours** of total runtime
  - `Session states` include:
    - `Active`: Currently **processing** a request or executing background tasks
    - `Idle`: **Not processing** any requests but maintaining context while waiting for next interaction
    - `Terminated`: **Session ended** due to
      - inactivity (15 minutes),
      - reaching maximum lifetime (8 hours),
      - or being deemed unhealthy
  - Important session **characteristics**:
    - After session termination, the entire `microVM` is **terminated** and `memory` is **sanitized**
    - A **subsequent request** with the same `runtimeSessionId` after termination will create a **new execution environment**
    - `Session isolation` **prevents cross-session** data contamination and ensures security
    - `Session state` is **ephemeral** and should not be used for long-term durability (use `AgentCore Memory` for context durability)

- This complete isolation between sessions is crucial for enterprise security, particularly when dealing with non-deterministic AI processes.

---

### Platform version

- `platform version` controls **how** `AgentCore Runtime` **starts** your agent.

- CPU architecture
  - immutable after creation
  - types:
    - `ARM64 (Graviton)`: default
    - `x86_64`: available on platform version V2 only

- Example: create an agent runtime with x86_64 architecture

```sh
agentcore add runtime --name my_agent --language python \
  --platform-version V2 \
  --cpu-configurations '[{"architecture": "X86_64"}]'

agentcore deploy
```

- agentcore.json

```json
{
  "runtimes": [
    {
      "name": "my_agent",
      "platformVersion": "V2",
      "cpuConfigurations": [{ "architecture": "X86_64" }],
      "protocol": "HTTP"
    }
  ]
}
```

- using V2 runtime

```sh
agentcore add runtime --name myagent --platform-version V2

agentcore deploy
```

---

### Resource configurations

- **Consumption-based**
  - default
  - Pay only for the CPU and memory your **sessions use**. 
  - Each session runs with **2 vCPU and 8 GB memory**. 
  - Best for **bursty or low-use workloads**.

- **Committed baseline**
  - **Reserve memory** for each session at a lower rate, including idle time. 
  - Sessions can use more when needed. 
  - Best for **steady, long-running workloads**.
  - Available resource configurations
  | minimumMemoryInMiB | Baseline               | Peak                 | Disk  |
  | ------------------ | ---------------------- | -------------------- | ----- |
  | 1024               | 1 GB memory, 0.25 vCPU | 4 GB memory, 1 vCPU  | 10 GB |
  | 2048               | 2 GB memory, 0.5 vCPU  | 8 GB memory, 2 vCPU  | 10 GB |
  | 4096               | 4 GB memory, 1 vCPU    | 16 GB memory, 4 vCPU | 16 GB |
  | 8192               | 8 GB memory, 2 vCPU    | 32 GB memory, 8 vCPU | 32 GB |

- Example

```sh
agentcore add runtime --name myagent --platform-version V2 \
  --resource-configurations '[{"minimumMemoryInMiB":4096}]'

agentcore deploy
```
---

### Authentication and security

- `Inbound authentication`
  - controls **who can access your agents** through `IAM` or `OAuth 2.0`, validating bearer tokens from identity providers before allowing requests to proceed. 
- `Outbound authentication`:
  - **enables agents** to securely **access** third-party services using `OAuth` or `API keys`, with `AgentCore Identity` managing credentials in either user-delegated or autonomous modes. 

---

#### Inbound authentication

- `Inbound authentication`
  - controls who can access and invoke your agents or tools in `AgentCore Runtime`.
  - powered by `AgentCore Identity`

- Authentication methods
  - `AWS IAM` (SigV4): Uses AWS credentials for identity verification
  - `OAuth 2.0`: Integrates with external identity providers

- OAuth configuration options
  - **Discovery URL**: Your identity provider’s OpenID Connect (OIDC) or OAuth 2.0 Authorization Server Metadata (RFC 8414) discovery endpoint
  - **Allowed Audiences**: List of valid audience values your tokens should contain
  - **Allowed Clients**: List of client identifiers that can access this agent

- Authentication flow
  1. End users authenticate with your **identity provider** (Amazon Cognito, Okta, Microsoft Entra ID)
  2. Your client application **receives a bearer token** after successful authentication
  3. The client **passes this token** in the authorization header when invoking the agent
  4. `AgentCore Runtime` **validates the token** with the authorization server
  5. If valid, the request is processed; if invalid, it’s rejected
    - This ensures only authenticated users with proper authorization can access your agents.

---

#### Outbound authentication

- `Outbound authentication`
  - lets your agents hosted on AgentCore Runtime **securely access third-party services**
  - powered by `AgentCore Identity`

- Authentication methods
  - `OAuth`: For services supporting OAuth flows
  - `API Keys`: For services using key-based authentication

- Authentication modes
  - **User-delegated** : Acting on behalf of the end user with their credentials
  - **Autonomous** : Acting independently with service-level credentials

- Supported services
  - Enterprise systems such as Slack, Zoom, and GitHub
  - AWS services
  - Custom APIs and data sources

- `AgentCore Identity` manages these credentials securely, preventing credential exposure in your agent code or logs.

---

## compute type - Instances

- runs your agent on **Amazon EC2 managed instances** that it provisions and operates inside your own AWS account — so you **get the hardware selection and pricing benefits of Amazon EC2** without managing instance lifecycle, operating system and runtime patching, scaling, or teardown. 
- `capacity provider`
  - **defines the infrastructure** those instances use, 
  - `AgentCore` handles provisioning, patching, scaling, and teardown on your behalf. 

- benefits
  - can use your **EC2 pricing agreements** such as `Savings Plans`, `Reserved Instances`, and `On-Demand Capacity Reservations (ODCRs)`. 
  - get **persistent compute** and can **run multiple** collaborating agents **on a single instance**, while retaining visibility and control over the underlying infrastructure.

- Choose the Instances compute type when:
  - **Persistent, long-running sessions**:
    - Sessions can run for up to 14 days
  - **Specialized hardware**:
    - Choose a supported GPU instance type for compute-intensive workloads such as 3D rendering, simulation, or model inference.
  - **Multi-agent collaboration**:
    - Multiple agents can run on the same instance, share a filesystem, and coordinate on the same task.

---

- Core concepts
  - `session`
    - an isolated **EC2 instance instantiated** from a runtime’s `capacity provider`. 
    - Each session has **its own lifecycle and persistent state**, and you identify it with a `runtimeSessionId` that you provide on invocation.
  - `agent`
    - a **workload** running within a `session`. 
    - vs `microVM`: one runtime hosts one agent
      - `Instance`: a single `Instances session` can **host multiple** `agents`. 
      - When two agent runtimes **share** the same capacity provider, you can invoke them with the **same** `runtimeSessionId` to land both agents on the **same** `EC2 instance`. There, they share a filesystem and can collaborate on the same task.

---

### Capacity provider
- `capacity provider`
  - **defines the EC2 infrastructure** your agents run on: the operating system, the allowed instance types, networking (VPC and subnets), storage volumes, and the IAM roles used to provision and access the instances. 
  - **a reusable template**
    - you can associate it with multiple agent runtimes, and AgentCore uses it to launch instances when those runtimes are invoked.




## microVMs vs Instances

- `microVMs`
  - **Best suited for**:
    - **Lightweight**, API-driven agents that start fast, scale on demand, and **complete within hours**
  - **Management model**:
    - Fully AWS managed, **serverless**, scale on demand
  - **Maximum session duration**
    - Up to 8 hours

- `Instances`
  - **Best suited for**:
    - **Long-running, stateful**, or collaborative workloads **needing GPUs or multi-agent sessions**
  - **Management model**:
    - AWS managed EC2 in your account; AWS manages patching and updates, with persistent sessions
  - **Maximum session duration**
    - Up to 14 days


---

## Session

- By default, the compute (`microVM`) associated with a session is **ephemeral**. 
  - Any data stored in **memory or written to disk** persists **only for the compute lifecycle**. 
  - This includes conversation history, user preferences, intermediate calculation results, and any other state information your agent maintains.

- Sessions last up to **8 hours** for each lifecycle on `microVMs`, or up to **14 days** on `Instances`. 

- Use session:
  - Generate a **unique `session ID`** for each **user or conversation** with at least **33 characters**
  - Pass the **same** `session ID` for all related invocations
    - ensure that context is **maintained across the conversation**
  - Use **different** `session IDs` for **different** users or conversations

- example

```sh
# First message in a conversation

response1 = agent_core_client.InvokeAgentRuntime(
   agentRuntimeArn=agent_arn,
   runtimeSessionId="user-123456-conversation-12345678", # or uuid.uuid4()
   payload=json.dumps({"prompt": "Tell me about AWS"}).encode()
)

# Follow-up message in the same conversation reuses the runtimeSessionId.

response2 = agent_core_client.InvokeAgentRuntime(
   agentRuntimeArn=agent_arn,
   runtimeSessionId="user-123456-conversation-12345678", # or uuid.uuid4()
   payload=json.dumps({"prompt": "How does it compare to other cloud providers"}).encode()
)
```

- `MicroVM stickiness`: 
  - Amazon Bedrock AgentCore uses the `session header` to **route requests** to the **same** `microVM` instance. 
  - Clients must **capture** the `session ID` returned in the response and **include** it in all subsequent requests to **ensure session affinity**. 
  - Without a consistent `session ID`, each request may be routed to a new microVM, which may result in additional latency due to cold starts.

---

### session lifecycle

- **Session creation**
  - A new session is created **on the first invoke** with a unique `runtimeSessionId` provided by your application. 
  - AgentCore Runtime provisions a **dedicated execution environment** (`microVM`) for each session. 
  - **Context** is preserved between invocations to the **same session**. 

- **Session states**
  - Session state is **determined by the compute lifecycle**
  - `Active`: 
    - Either **processing a sync request**, **executing a command**, or **doing background tasks**. 
      - **Sync invocation** and **command execution** activity is automatically tracked based on invocations to a runtime session. 
      - **Background tasks** are communicated by the agent code by responding with "HealthyBusy" status in pings.

  - `Idle`: 
    - When **not processing any requests or background tasks**. 
    - The session has completed processing but **remains available** for future invocations.
  
  - `Stopped`: 
    - The **compute (microVM)** provisioned for the session has been **terminated** and the session is stopped.
    - caused by
      - **inactivity** (default 15 minutes)
      - **max compute lifetime** (default 8 hours)
      - **explicit stop** by invoking the `StopRuntimeSession` API
      - the compute is deemed **unhealthy** based on health checks

- The session transitions **back to** `Active` on the **next invocation** and a **new compute** is provisioned, with the same lifecycle configuration (i.e. `idleRuntimeSessionTimeout` and `maxLifetime` that can be up to another 8 hours). 
- The session itself **remains valid until** the `AgentCore Runtime ARN` is **deleted**. 
- If the runtime is configured with `session storage`, filesystem data at the configured mount path **persists** across stop/resume cycles.

---

### Session pinning

- `session pinning`
  - AgentCore Runtime associates the `session` with the **user identity** of the request that creates it. 
  - If **another user** sends a request with the same `runtimeSessionId`, AgentCore Runtime **rejects** the request. 
  - This prevents one user from reaching another user’s session by reusing or guessing its session ID.

- Inbound authentication:
  - JSON Web Token (JWT) bearer token
  - AWS Signature Version 4 (SigV4) with the `X-Amzn-Bedrock-AgentCore-Runtime-User-Id` header
  - SigV4 without the `X-Amzn-Bedrock-AgentCore-Runtime-User-Id` header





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
