# AgentCore Harness - Monitoring

[Back](../../README.md)

- [AgentCore Harness - Monitoring](#agentcore-harness---monitoring)
  - [Monitoring](#monitoring)
    - [Observability](#observability)
    - [CloudTrail](#cloudtrail)

---

## Monitoring

### Observability 

- Every harness **invocation** automatically generates **traces, logs, and metrics** through `AgentCore Observability` in `CloudWatch`. 
  - Model calls, tool invocations, memory operations, and shell commands each appear with timing and payload details. 
  - Traces, logs, and metrics **flow** to `CloudWatch` **through** the harness **execution role**. 
- Enable `CloudWatch Transaction Search` to view traces.

---

### CloudTrail

- Harness operations are **logged** to `AWS CloudTrail` as `management events` (control plane) and `data events` (data plane). 
- All harness **CloudTrail events** use `resources.type = AWS::BedrockAgentCore::Runtime`. The event names are:
  - `CreateHarness`, `UpdateHarness`, `DeleteHarness`, `GetHarness`, `ListHarnesses` (management events)
  - `InvokeAgentRuntime`, `InvokeAgentRuntimeCommand`, `InvokeAgentRuntimeCommandShell` (data events)

---

