# AgentCore - Harness

[Back](../../README.md)

- [AgentCore - Harness](#agentcore---harness)
  - [AgentCore harness](#agentcore-harness)
  - [Quickstart](#quickstart)
    - [AgentCore CLI](#agentcore-cli)
    - [Terraform](#terraform)
  - [Models and instructions](#models-and-instructions)
  - [Lifecycle hooks](#lifecycle-hooks)
    - [Configure hooks](#configure-hooks)
  - [Export to code](#export-to-code)
  - [harness vs. Runtime](#harness-vs-runtime)

---

## AgentCore harness

- `harness`
  - an **orchestration layer** that calls the model, picks tools, passes results back, manages context, and handles failures.
  - Running it in production **takes real infrastructure underneath**: compute, a sandbox, secure tool connections, filesystem, memory, identity, and observability. 

- AgentCore turns harness into configuration. 
  - You **declare** what your agent does (model, tools, skills, instructions); 
  - AgentCore **handles the environment, compute, memory, identity, networking, and observability** that turn the config into a running agent.

---

## Quickstart

### AgentCore CLI

```sh
cd agentcore-cli

# create project
agentcore create --name MyHarnessProject
cd MyHarnessProject

# add harness
agentcore add harness --name MyAssistant 
# added harness 'MyAssistant' to 'MyHarnessProject'

# Deploy and invoke:
agentcore deploy
```

- Invoke

```sh
agentcore invoke --harness MyAssistant  \
  --session-id "$(uuidgen)"             \
  --prompt 'Hello, what can you do?'

# {
#   "sessionId": "d6e0f29d-e6c3-4cf4-9b32-e944c6bd2ac9",
#   "stopReason": "end_turn",
#   "usage": {
#     "inputTokens": 4,
#     "outputTokens": 248,
#     "totalTokens": 3076,
#     "cacheReadInputTokens": 0,
#     "cacheWriteInputTokens": 2824
#   },
#   "latencyMs": 2568,
#   "transcript": [
#     {
#       "kind": "user",
#       "text": "Hello, what can you do?"
#     },
#     {
#       "kind": "text",
#       "text": "I can help with tasks like these:\n\n**Work with code and files**\n- Run shell commands, scripts, and tests.\n- Read, write, and edit files.\n- Debug code, refactor it, or explain how it works.\n\n**Research**\n- Fetch web pages and turn them into readable text.\n- Summarize documentation, articles, or other online material.\n\n**Larger tasks**\n- Break multi-step projects into a task list and work through them.\n- Hand self-contained subtasks to a subagent, so long intermediate work stays out of our main conversation.\n\n**General help**\n- Answer questions, draft or edit text, and brainstorm.\n- Analyze data, such as CSVs, logs, or PDFs and other documents.\n\nTell me what you're working on, and I'll start from there.",
#       "streaming": false
#     }
#   ]
# }
```

- in Console

![harness_console](./img/harness_console.png)

- can supply an end-user ID:

```sh
agentcore invoke              \
  --harness MyAssistant       \
  --user-id user-123          \
  --session-id "$(uuidgen)"   \
  --prompt "Hello, what can you do?"

# {
#   "sessionId": "7384f47c-2702-493e-921a-8e8e30b3a9bd",
#   "stopReason": "end_turn",
#   "usage": {
#     "inputTokens": 4,
#     "outputTokens": 334,
#     "totalTokens": 3162,
#     "cacheReadInputTokens": 2824,
#     "cacheWriteInputTokens": 0
#   },
#   "latencyMs": 3323,
#   "transcript": [
#     {
#       "kind": "user",
#       "text": "Hello, what can you do?"
#     },
#     {
#       "kind": "text",
#       "text": "Hi! I can help with a range of tasks, using the tools I have here.\n\n**Code and system work**\n- Run shell commands: install packages, run scripts, inspect the system, process data, run builds and tests.\n- Read, write, and edit files, including source code, configs, and documents.\n- Look at images (png, jpg, gif, webp) and binary documents (PDF, Word, Excel).\n\n**Research**\n- Fetch web pages and turn them into readable text, for looking up docs, articles, or other online references.\n\n**Larger tasks**\n- Hand self-contained subtasks to a subagent, which works in its own context and sends back a summary.\n- Keep a task list for multi-step work so progress is easy to follow.\n\n**General help**\n- Answer questions, explain concepts, brainstorm, and draft or edit text.\n- Write, debug, review, and refactor code.\n- Analyze data and files.\n\nIf you have something in mind, tell me what it is. For example, you could ask me to debug a script, summarize a web page, or look through a project directory.",
#       "streaming": false
#     }
#   ]
# }
```

- Test a Harness with the Agent Inspector

```sh
agentcore dev --mode browser
# To use the deployed configuration without deploying again:
agentcore dev --mode browser --skip-deploy
```

![harness_dev_browswer](./img/harness_dev_browswer.png)

- clean up

```sh
agentcore remove all --yes
agentcore deploy --yes
```

---

### Terraform

- Deploy a similar harness with Terraform instead of `agentcore deploy`.
- Unlike a Runtime, a harness has **no agent code to write or package**: the configuration is the agent.
- Prerequisites: Terraform 1.5 or later, AWS CLI v2 with credentials configured, the AgentCore CLI (to invoke) and model access.

- Code: [terraform/harness](../../terraform/harness/)

```txt
harness/
├── 01_variables.tf         # region, harness name, model
├── 02_locals.tf            # terraform local variables
├── 03_providers.tf         # terraform providers
├── 04_data.tf              # terraform data source
├── 05_outputs.tf           # terraform output
├── iam.tf                  # execution role
└── main.tf                 # AgentCore harness
```

- `main.tf`: declares the model, system prompt, memory and limits.

```hcl
resource "aws_bedrockagentcore_harness" "agent" {
  harness_name       = var.name
  execution_role_arn = aws_iam_role.harness.arn

  model {
    bedrock_model_config {
      model_id = var.model_id
    }
  }

  system_prompt {
    text = "You are a helpful research assistant. Use tools when appropriate."
  }

  # Managed memory: AgentCore creates it with the harness
  memory {
    managed_memory_configuration {
      strategies            = ["SEMANTIC", "SUMMARIZATION"]
      event_expiry_duration = 30 # days
    }
  }

  # Limits for each invocation
  max_iterations  = 20
  max_tokens      = 8192
  timeout_seconds = 600

  depends_on = [aws_iam_role_policy.harness]
}
```

- Deploy

```sh
cd terraform/harness

terraform init
terraform validate
terraform plan
# Plan: 3 to add, 0 to change, 0 to destroy.

terraform apply
```

- Invoke
  - The AWS CLI has no `invoke-harness` command, so use the AgentCore CLI with the harness ARN. 
  - It does not need an AgentCore project.

```sh
SESSION_ID="$(uuidgen)"

agentcore invoke \
  --region "$(terraform output -raw region)" \
  --harness "$(terraform output -raw harness_arn)" \
  --session-id "$SESSION_ID" \
  --prompt 'Research three tropical vacation options under USD $3,000, within five hours of New York City.'
```

- Reuse the session ID to continue the conversation:

```sh
agentcore invoke \
  --region "$(terraform output -raw region)" \
  --harness "$(terraform output -raw harness_arn)" \
  --session-id "$SESSION_ID" \
  --prompt "Summarize my research."
```

- View logs

```sh
aws logs tail "/aws/bedrock-agentcore/runtimes/$(terraform output -raw runtime_id)-DEFAULT" \
  --region "$(terraform output -raw region)" \
  --since 30m
```

- Clean up
  - AgentCore creates the log group, not Terraform, so delete it first, while the outputs still exist.
  - Deleting the harness also deletes its managed memory.

```sh
# remove log group
aws logs delete-log-group \
  --region "$(terraform output -raw region)" \
  --log-group-name "/aws/bedrock-agentcore/runtimes/$(terraform output -raw runtime_id)-DEFAULT"

terraform destroy
```

---

## Models and instructions

- config-based model:
  - reusable configuration **on the harness**, overrides **at invocation time**.
    - can test multiple model, prompt, and tool combinations without redeploying.

---


## Lifecycle hooks

- `Lifecycle hooks`
  - **send an event** to an `AWS Lambda function`, `Amazon SNS topic`, or `Amazon EventBridge` event bus at a defined point in the harness agent loop. 
  - Use hooks to **validate** an invocation or tool call, **record** activity in another system, or start an **asynchronous workflow**.
- configured with `CreateHarness` or `UpdateHarness`. 
  - not available as an `InvokeHarness` **override**. 
- supports up to 20 hooks, and each hook name must be unique within the harness.

---

- Lifecycle event
  - `before_invocation`
  - `before_tool_call`
  - `after_tool_call`
  - `after_invocation`

- support the following target types:
  - AWS Lambda
  - Amazon SNS
  - Amazon EventBridge

---

### Configure hooks

- hooks.json

```json
[
  {
    "beforeInvocation": {
      "name": "validate_request",
      "target": {
        "lambda": {
          "arn": "arn:aws:lambda:us-west-2:123456789012:function:validate-harness-request",
          "timeoutSeconds": 5,
          "failureMode": "deny"
        }
      }
    }
  },
  {
    "afterToolCall": {
      "name": "record_tool_result",
      "target": {
        "sns": {
          "arn": "arn:aws:sns:us-west-2:123456789012:harness-tool-events"
        }
      }
    }
  },
  {
    "afterInvocation": {
      "name": "record_invocation",
      "target": {
        "eventBridge": {
          "arn": "arn:aws:events:us-west-2:123456789012:event-bus/harness-events"
        }
      }
    }
  }
]
```

- apply hook

```sh
aws bedrock-agentcore-control update-harness \
  --harness-id "MyHarness-UuFdkQoXSL" \
  --hooks file://hooks.json
```

---

## Export to code

- support export harness to code, to generate editable Python agent code from your managed Harness configuration. 
  - The code uses the `Strands` framework and can run on `AgentCore Runtime`.

- Examples:

```sh
# Export a deployed harness into the current project
agentcore export harness --arn arn:aws:bedrock-agentcore:us-east-1:123456789012:harness/MyHarness-AbCdEf1234

# Export a harness declared in the current project
agentcore export harness --name MyHarness

# Export with a custom agent name
agentcore export harness \
  --name MyHarness \
  --target-agent-name MyProductionAgent
```

---

## harness vs. Runtime

- `Harness`: configuration, no code.
- `Runtime`: you write code, usually with the AgentCore SDK plus your framework.

- `AgentCore Runtime`:
  - a **serverless hosting environment**. 
  - You **bring agent code** - written in any framework or no framework - wrap it with the AgentCore SDK’s `BedrockAgentCoreApp` entrypoint, package it into a container, push it to Amazon ECR, and deploy. 
  - The **orchestration loop** is yours. 
    - To use any other AgentCore primitive (Memory, Gateway, Browser, Code Interpreter, outbound Identity), you **call it from your code**, typically through the `AgentCore SDK`. 
  - `Runtime` provides the **infrastructure** - isolation, scaling, sessions, auth gating, and observability plumbing - while the **agent logic is code you write**.

---

- `AgentCore harness`:
  - a **managed** agent harness - the **orchestration loop** itself is provided, powered **by Strands Agents**. 
  - You **declare** what the agent is (model, system prompt, tools, memory, limits) **as configuration**, and AgentCore runs the loop. 
  - Most **features** are a **single config** field: switching a model or adding a tool is a **config change**, not a redeploy. 
  - The harness is a managed abstraction that runs inside `Runtime - CloudTrail` records harness operations under `AWS::BedrockAgentCore::Runtime`.