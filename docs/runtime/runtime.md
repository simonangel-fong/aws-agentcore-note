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
  - [Lab: AgentCore Runtime](#lab-agentcore-runtime)
    - [AgentCore CLI](#agentcore-cli)
    - [Terraform](#terraform)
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


## Lab: AgentCore Runtime

### AgentCore CLI

- `--template agent-python-strands`: 
  - uses the Strands Agents SDK and Amazon Bedrock
  - The template creates a **Python CodeZip Runtime named agent**, adds an `AgentCore Memory` resource, and installs the **project dependencies**.

```sh
cd agentcore-cli

# create project
agentcore create    \
  --name RuntimeProject  \
  --template agent-python-strands \
  --skip-git

# start the Runtime locally and open the Agent Inspector
cd RuntimeProject
agentcore dev --mode browser

# build agent
agentcore build

# deploy agent
agentcore deploy

# Check the deployed resources
agentcore status

# Invoke the deployed Runtime
agentcore invoke --runtime agent \
  --payload '{"prompt":"Hello, what can you do?"}'

# clean up
agentcore remove all --yes
agentcore deploy --yes
```

---

### Terraform

- Deploy the same agent with Terraform instead of `agentcore deploy`.
- Prerequisites: Terraform 1.5 or later, AWS CLI v2 with credentials configured, uv, the AgentCore CLI (to invoke) and model access.

- Code: [terraform/runtime](../../terraform/runtime/)

```txt
runtime/
├── 01_variables.tf         # region, name prefix
├── 02_locals.tf            # terraform local variables
├── 03_providers.tf         # terraform providers
├── 04_data.tf              # terraform data source
├── 05_outputs.tf           # terraform output
├── build.sh                # packages the agent in build/
├── iam.tf                  # execution role
└── main.tf                 # S3 bucket for the code, AgentCore Memory and Runtime
```

- What `agentcore deploy` creates, and its Terraform equivalent:

| AgentCore CLI                    | Terraform                                                                      |
| -------------------------------- | ------------------------------------------------------------------------------ |
| `agentcore build`                | `build.sh` + `archive_file`                                                    |
| Code zip in the CDK asset bucket | `aws_s3_bucket` + `aws_s3_object`                                              |
| Execution role                   | `aws_iam_role` + `aws_iam_role_policy`                                         |
| AgentCore Memory                 | `aws_bedrockagentcore_memory` + one `aws_bedrockagentcore_memory_strategy` each |
| Runtime                          | `aws_bedrockagentcore_agent_runtime`                                           |

- `main.tf`: the Runtime

```hcl
resource "aws_bedrockagentcore_agent_runtime" "agent" {
  agent_runtime_name = "${var.name}_agent"
  role_arn           = aws_iam_role.agent.arn

  agent_runtime_artifact {
    code_configuration {
      runtime     = "PYTHON_3_14"
      entry_point = ["opentelemetry-instrument", "main.py"] # start with tracing

      code {
        s3 {
          bucket     = aws_s3_object.agent.bucket
          prefix     = aws_s3_object.agent.key
          version_id = aws_s3_object.agent.version_id # new zip = new Runtime version
        }
      }
    }
  }

  # Read by memory/session.py
  environment_variables = {
    MEMORY_AGENTMEMORY_ID = aws_bedrockagentcore_memory.agent.id
  }

  network_configuration {
    network_mode = "PUBLIC"
  }

  protocol_configuration {
    server_protocol = "HTTP"
  }

  depends_on = [
    aws_iam_role_policy.agent,
    aws_bedrockagentcore_memory_strategy.episodic,
  ]
}
```

- Build
  - `build.sh` reuses the agent code of the CLI lab: `agentcore-cli/RuntimeProject/app/agent`.
  - Runtime runs on **ARM64 Linux**, so the script downloads ARM64 dependencies.

```sh
cd terraform/runtime

./build.sh
```

- Deploy

```sh
terraform init
terraform validate
terraform plan
# Plan: 9 to add, 0 to change, 0 to destroy.

terraform apply
```

- To deploy a code change, run `./build.sh` and `terraform apply` again. This creates a new Runtime version, and the `DEFAULT` endpoint moves to it.

- Invoke
  - With the Runtime ARN, the command does not need an AgentCore project.

```sh
SESSION_ID="$(uuidgen)"

agentcore invoke \
  --region "$(terraform output -raw region)" \
  --runtime "$(terraform output -raw runtime_arn)" \
  --session-id "$SESSION_ID" \
  --payload '{"prompt":"My name is Alex. What is 17 + 25?","actorId":"alex"}'
```

- Reuse the session ID to continue the conversation:

```sh
agentcore invoke \
  --region "$(terraform output -raw region)" \
  --runtime "$(terraform output -raw runtime_arn)" \
  --session-id "$SESSION_ID" \
  --payload '{"prompt":"What is my name?","actorId":"alex"}'
```

- View logs

```sh
aws logs tail "/aws/bedrock-agentcore/runtimes/$(terraform output -raw runtime_id)-DEFAULT" \
  --region "$(terraform output -raw region)" \
  --since 30m
```

- Clean up
  - AgentCore creates the log group, not Terraform, so delete it first, while the outputs still exist.
  - `terraform destroy` also deletes the memory and everything stored in it.

```sh
# remove log group
aws logs delete-log-group \
  --region "$(terraform output -raw region)" \
  --log-group-name "/aws/bedrock-agentcore/runtimes/$(terraform output -raw runtime_id)-DEFAULT"

terraform destroy
```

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
