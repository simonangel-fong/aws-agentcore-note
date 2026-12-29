# AgentCore - Memory

[back](../../README.md)

- [AgentCore - Memory](#agentcore---memory)
  - [Memory](#memory)
  - [Short-Term Memory](#short-term-memory)
    - [Actor \& Sessions](#actor--sessions)
  - [Long-Term Memory](#long-term-memory)
    - [Memory strategies](#memory-strategies)
  - [Namespace organization](#namespace-organization)

---

## Memory

- `AgentCore Memory`
  - a **fully managed service** that gives your AI agents the **ability to remember past interactions**, enabling them to provide more intelligent, context-aware, and personalized conversations.
  - provides a simple and powerful way to handle both `short-term` context and `long-term` knowledge retention without the need to build or manage complex infrastructure.

![memory_diagram](./img/memory_diagram.png)

---

- **Good fit**
  - **Multi-turn** conversations
  - **Personalization** needed
  - **Cross-session context** required
  - User **preferences** matter
  - Knowledge **accumulation**

- Skip in case of ...
  - **Single-turn** queries
  - **Stateless** operations
  - No personalization needed
  - **Ephemeral** agents
  - **Cost** sensitivity (high volume)

---

## Short-Term Memory

- `Short-Term Memory`
  - stores **raw interactions** that help the agent maintain context **within a single session**.
  - captures the **entire conversation history as a series of events**.

- features:
  - **Raw** conversation history
  - **Within-session** context
  - Events & interactions
  - **Temporary** (7-365 days TTL)

- e.g.,
  - Raw user messages
  - Agent responses
  - Tool invocations
  - System events
  - Structured data

- API calls
  - `CreateEvent`: Save interactions
  - `ListEvents`: Retrieve conversation
  - `GetEvent`: Get specific interaction
  - `ListSessions`: Find past sconversations

- `Session ID`
  - the main parameter to store and retrieve message history

- Workflow

  ![memory_short_workflow](./img/memory_short_workflow.png)

---

### Actor & Sessions

- `Actor`
  - represents an `entity`, such as an **end user**, another **AI agent**, or an **agent/user combination**, that interacts with the memory system.
  - identified by an actor ID (`actorId`) so the system knows **who a memory belongs to** and keeps data **isolated** across different users or agents.

- Actor = **End User** or **Agent**
  - **Identifies** memory **owner**
  - **Separates** user data
  - Security **boundary**
  - Enables **personalization**

- Actor ID in APIs
  - `CreateEvent(actor_id="user123")`
  - `RetrieveMemoryRecords(namespace="/actor/{actorId}")`

![memory_short_actor](./img/memory_short_actor.png)

---

- `Sessions`
  - a **distinct conversation context or interaction thread** belonging to a **specific user or entity** (`actorId`).
  - groups individual interaction events, like messages, turns, or tool actions, **under a unique `sessionId`** so the agent can follow the flow of a single conversation or task.

![memory_short_session](./img/memory_short_session.png)

---

## Long-Term Memory

- `Long-term memory`
  - store **structured information extracted** from raw agent interactions, which is retained **across multiple sessions**.
  - preserves **only the key insights** such as summaries of the conversations, facts and knowledge, or user preferences.

- features:
  - **Extracted** insights
  - **Cross-session** knowledge
  - User preferences, facts, summaries
  - **Persistent** memory records

- What it extracts
  - User **Preferences**
  - Semantic **Facts** (knowledge)
  - Conversation **Summaries**
  - Key **Insights**
  - **Episodic** information

- Automatic extraction
  - Runs **asynchronously in the background**
  - Automatically triggered
  - Takes short-term memories and processes them
  - Select proactively strategy

![memory_long](./img/memory_long.png)

---

### Memory strategies

- `Semantic`
  - Creates a **semantic mapping** of a session
  - Use case:
    - A customer support agent remembers that order #ABC-123 is related to a specific support ticket, so the user doesn't have to provide the order number again when following up

- `Summary`
  - Creates a summary for a session (~1 Conversation)
  - Use case:
    - After a 30-minute troubleshooting session, the agent can access a summary like, "User reported issue with software v2.1, attempted a restart, and was provided a link to the knowledge base sarticle."

- `User preference`
  - Creates **user preferences** from multiple sessions
  - Use case:
    - An e-commerce agent remembers a user's favorite brands and preferred size, letting it offer tailored product recommendations in future sessions.

- `Episodic`
  - Creates episodes from **completed interactions** and **generates reflections** across multiple episodes to extract patterns
  - Use case:
    - A code deployment agent remembers that when a Docker build fails with memory errors, switching to a multi-stage build with layer caching has resolved the issue 5 times previously. It automatically applies this pattern to new deployments, avoiding repeated trial-and-error.
  - `Episodes` = Structured records of **completed interactions** (situation → intent → action → outcome)
  - `Reflections` = Higher-level **insights** generated across multiple episodes
  - Learning over time = Agents don't just remember facts, they learn which strategies work
  - `Semantic retrieval` = Can **search for similar past experiences** to inform current decisions

---

- Custom strategy
  - components: Extraction prompt + Consolidation prompt + LLM
  - `Extraction prompt`:
    - Analyzes conversations
    - Identifies what to extract
    - Your domain rules
    - Appends to system prompt
  - `Consolidation prompt`:
    - Merges new + existing memories
    - Deduplication logic
    - Update vs Add vs Skip
    - Maintains consistency

---

## Namespace organization

- Namespace structure
  - `/strategy/{strategyId}/actor/{actorId}/session/{sessionId}`
- Granularity Levels
  - Per session (most granular)
  - Per actor (across sessions)
  - Per strategy (all actors)
  - Global (everything)

---
