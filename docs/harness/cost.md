# AgentCore Harness - Costs

[Back](../../README.md)

- [AgentCore Harness - Costs](#agentcore-harness---costs)
  - [Costs](#costs)
    - [Estimate Runtime cost](#estimate-runtime-cost)
    - [Measure and attribute usage](#measure-and-attribute-usage)
    - [Control cost with limits](#control-cost-with-limits)
    - [Tags](#tags)

---

## Costs

- There is **no additional charge** for the harness itself. 
  - pay standard rates for the **underlying capabilities** that the harness uses. 

### Estimate Runtime cost

- Runtime billing uses `per-second active consumption`:

```
CPU cost = consumed vCPU-seconds / 3,600 * vCPU-hour rate
Memory cost = sum of peak GB consumed in each second / 3,600 * GB-hour rate
```

### Measure and attribute usage

- **Read metadata events** in the invocation stream for model token usage.
- Use `AgentCore Observability` traces, `CloudWatch` Logs, and `X-Ray` APIs to identify model calls, tool calls, memory operations, and their duration. 
  - `Observability` **explains activity** but is not a billing report.
- Use `AWS Cost Explorer` or the `AWS Cost` and `Usage Report` for billed usage. 
  - Activate your harness **tags** as `cost allocation tags` to filter supported charges.
  - include cost allocation tags in `CreateHarness`.

### Control cost with limits

- Set **hard caps** so a runaway agent **can’t burn** through resources:
  - `maxIterations`: 
    - **reasoning/action cycles** per invocation. 
    - Default 75.
  - `timeoutSeconds`:
    - wall-clock **timeout** for a **single invocation**. 
    - Default 3600.
  - `maxTokens`:
    - token budget per invocation. 
    - Default N/A.
  - `idleRuntimeSessionTimeout`:
    - how long an idle microVM **stays warm**. 
    - Default 900. 
    - Valid range 60–28800, and must be less than or equal to `maxLifetime`.
  - `maxLifetime`:
    - **maximum lifetime** of a microVM session. 
    - Default 28800. 
    - Valid range 60–28800 (8 hours).

- Example:

```sh
# specify timeout
agentcore add harness \
  --name bounded_agent \
  --max-iterations 50 \
  --timeout-seconds 1800 \
  --max-tokens 8192 \
  --truncation '{"strategy":"sliding_window"}' \
  --lifecycle-config '{"idleRuntimeSessionTimeout":600,"maxLifetime":14400}'

agentcore deploy
```

---

### Tags

- Apply tags to your harness for `cost allocation` and **access control**.

```sh
agentcore add harness \
  --name MyHarness \
  --tags '{"team":"platform","environment":"staging"}'

agentcore deploy
```

- AgentCore **copies tags to the resources** that it creates for a harness only **when it creates them**:
  - The `managed Runtime`, its `DEFAULT` Runtime endpoint, and the `managed Memory` get the tags that you specify in `CreateHarness`.
  - A **harness endpoint** that you create with `CreateHarnessEndpoint`, and the **Runtime endpoint** that AgentCore creates for it, get only the tags that you specify in that request, not the harness tags.
  - AgentCore doesn’t copy tag keys that begin with `aws:`, such as the aws:cloudformation:* tags that AWS CloudFormation adds, to the managed Runtime, Runtime endpoints, or Memory.

- Tags that you **later add or remove** on the harness with `TagResource` or `UntagResource` apply to the harness only. 
- `UpdateHarness` and `UpdateHarnessEndpoint` **don’t change tags** on existing managed resources. Separately created resources retain their own tags.
