# AgentCore Harness - Memory

[Back](../../README.md)

- [AgentCore Harness - Memory](#agentcore-harness---memory)
  - [Memory](#memory)
    - [Managed memory](#managed-memory)
    - [Existing memory](#existing-memory)
    - [Disable memory](#disable-memory)
    - [Per-user memory scoping with actor ID](#per-user-memory-scoping-with-actor-id)
    - [Long-term memory retrieval](#long-term-memory-retrieval)
    - [Context truncation](#context-truncation)

---

## Memory

- `Short-term memory`:
  - captures raw **events within a session**. 
  - gives the agent continuity across turns.

- `Long-term memory`:
  - extracts **durable knowledge** via configurable strategies (semantic, summarization, user preference, episodic, or custom) and makes them **retrievable via semantic search** in later sessions.

- Memory events are scoped by `actorId` + `sessionId`
  - each **actor** has **isolated memory**. 
  - **Long-term retrieval** uses `actorId` as a template variable in namespace paths 
    - e.g. `/summary/{actorId}/{sessionId}/`, mapping to the configured memory strategies.

- Memory modes:
  - **managed**: when omit the memory configuration
  - **disabled**: without memory
  - **existing**: use existing memory  

---

### Managed memory

- default memory
- fully managed by the harness
  - Strategy configuration is controlled through UpdateHarness
  - cannot be deleted directly through the Memory APIs
- use Built-in strategies
  - `SEMANTIC`: **Extracts factual knowledge** from conversations, retrievable via semantic search.
  - `SUMMARIZATION`: **Creates running summaries** of conversations, scoped by actor and session.
  - `USER_PREFERENCE`: **Captures user preferences** and settings expressed during conversations.
  - `EPISODIC`: **Records significant events** and experiences as discrete episodes.

- example

```sh
# project
agentcore create --name MyHarnessProject --template empty
cd MyHarnessProject

agentcore add harness \
  --name myagent \
  --memory '{"mode":"managed","strategies":["SEMANTIC","SUMMARIZATION"],"eventExpiryDuration":30}'

agentcore deploy
```

---

### Existing memory

- attach an existing AgentCore Memory instance

- Example

```sh
# empty project
agentcore create --name MyHarnessProject --template empty
cd MyHarnessProject

agentcore add harness \
  --name myagent \
  --memory '{"mode":"existing","arn":"arn:aws:bedrock-agentcore:us-west-2:123456789012:memory/MyMemory-abc1234567"}'

agentcore deploy

# add harness
agentcore add memory --name MyMemory
agentcore add harness \
  --name myagent \
  --memory '{"mode":"existing","name":"MyMemory"}'

agentcore deploy
```

---

### Disable memory

```sh
# harness
agentcore add harness   \
  --name no_memory      \
  --memory '{"mode":"disabled"}'
```

---

### Per-user memory scoping with actor ID

- Memory events are scoped by `actorId` + `sessionId`
  - each **actor** has **isolated memory**. 
  - Pass `actorId` **at invoke time** to scope memory to a specific user. 
- Each `actor` gets **isolated** `short-term` and `long-term memory`

- example

```sh
response = client.invoke_harness(
    harnessArn=HARNESS_ARN,
    runtimeSessionId=SESSION_ID,
    actorId="user-123",
    messages=[{"role": "user", "content": [{"text": "What do you remember about my preferences?"}]}],
)
```

---

### Long-term memory retrieval

- retrieval works **automatically**
  - When a harness has active `memory strategies` (**managed** or **BYO**)
- On each invocation, the agent **queries** relevant `long-term memories` and **injects** them into the conversation context before reasoning.

---

### Context truncation

- When conversation history **grows beyond the model’s context window**, the harness applies a `truncation strategy`. 
  - Configure truncation on the harness with `CreateHarness` or `UpdateHarness`.

- `truncation strategy`
  - `summarization strategy`:
    - default
    - compresses older messages into a summary
  - `sliding_window strategy`:
    - keeps the **most recent N** messages. 
    - simple and predictable.
  - `none strategy`:
    - **doesn’t truncate** the conversation history
    - manage context size yourself.

- Example

```sh
aws bedrock-agentcore-control update-harness \
  --harness-id "MyHarness-UuFdkQoXSL" \
  --truncation '{"strategy": "sliding_window", "config": {"slidingWindow": {"messagesCount": 30}}}'
```

---
