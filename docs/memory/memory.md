# AgentCore Memory

[back](../../README.md)

- [AgentCore Memory](#agentcore-memory)
  - [AgentCore Memory](#agentcore-memory-1)
    - [Memory types](#memory-types)
    - [Terminology](#terminology)
  - [Memory strategies](#memory-strategies)
    - [Built-in strategies](#built-in-strategies)
      - [Semantic memory strategy](#semantic-memory-strategy)
      - [User preference memory strategy](#user-preference-memory-strategy)
      - [Summary strategy](#summary-strategy)
      - [Episodic memory strategy](#episodic-memory-strategy)
  - [long-term memory vs Retrieval-Augmented Generation](#long-term-memory-vs-retrieval-augmented-generation)

---

## AgentCore Memory

- `AgentCore Memory`:
  - a fully **managed service** that gives your AI agents the **ability to remember past interactions**, enabling them to provide more intelligent, context-aware, and personalized conversations. 
  - used to handle both `short-term context` and `long-term knowledge retention` **without the need** to build or manage complex infrastructure.
    - **Without** memory capabilities, AI agents treat each interaction **as a new instance with no knowledge of previous conversations**. 

---

### Memory types

- `Short-term memory`
  - captures **turn-by-turn interactions** within a **single session**. 
  - maintain **immediate context** without requiring users to repeat information.
    - e.g., When a user asks, "What’s the weather like in Seattle?" and follows up with "What about tomorrow?", the agent relies on recent conversation history to understand that "tomorrow" refers to the weather in Seattle.

---

- `Long-term memory`
  - automatically extracts and stores **key insights** from conversations across **multiple sessions**, including user preferences, important facts, and session summaries — for persistent knowledge retention across multiple sessions.
    - e.g., If a customer mentions they prefer window seats during flight booking, the agent stores this preference in long-term memory. In future interactions, the agent can proactively offer window seats, creating a personalized experience.

- **enabled** by adding one or more memory **strategies** to a memory resource.

- long-term memory generation:
  - an **asynchronous process** that runs in the **background** and automatically extracts insights
- operations:
  - **Extraction**: **Extracts information** from raw interactions with the agent
  - **Consolidation**: **Consolidates newly** extracted information **with existing** information in the AgentCore Memory.
- Extracted memories are stored as `memory records`

- By default, `long-term memory` records **do not expire**. 
  - can optionally set a `time-to-live (TTL)` so that records are **automatically deleted** after a retention period that you choose.

---

### Terminology

- `AgentCore Memory`
  - The primary, **top-level** container for your agent’s memory resource. 
  - Each AgentCore Memory holds **all the events** and **extracted insights** for agents or applications.

- `Memory strategy`
  - **configurable rules** that determine **how to process** information from `short-term memory` into `long-term memory`.
  - determine **what type of information** is kept, turning raw conversations into structured and useful knowledge.

- `Namespace`
  - a **structured path** used to **logically group and organize** `long-term memories`. 
  - sBy defining a `namespace` in your memory strategy, you maintain that all extracted memories are organized **under predictable paths**, which aids in retrieval, filtering, and access control.

- `Memory record`
  - **structured unit** of information within the memory resource. 
  - Each record is associated with a **unique identifier** and is **stored within** a specified `namespace`, allowing for organized retrieval and management.

- `Session`
  - Represents a single, continuous **interaction between a user and the agent**, such as a customer support conversation. 
  - A **unique** `sessionId` is used to group all events within that conversation.

- `Actor`
  - Represents the **entity** interacting with the agent. 
  - This can be a **human user**, another **agent**, or a **system** (software or hardware component) that initiates interactions with the agent. 
  - A unique `actorId` maintains that memory records are correctly associated with the individual or system.

- `Event`
  - the **fundamental unit** of `short-term memory`. 
  - a discrete **interaction or activity within a `session`**, associated with a specific actor. 
  - Events are stored using the `CreateEvent` **operation** and are organized by `actorId` and `sessionId` . 
  - Each event is **immutable and timestamped**, capturing real-time data such as user messages, system actions, or tool invocations.

- `Event metadata`
  - refers to the **supplementary information** that provides context **about an event** in an AgentCore Memory. 
  - While not always explicitly required, metadata can enhance the organization and retrieval of events.

---

AgentCore Memory:

```
Short-term memory:
  ====
  Session(SessionId)
    ====
    invocation: Actor(actorId) -> Event(unit of short-term memory+metadata)
    ====
    ====
    invocation ...
    ====
  ====

Memory strategy: Short term -> long term

Long-term memory:
  ====
  Namespace
    ====
    Memory record(id)
    Memory record(id) ...
    ====
  ====

```

---

## Memory strategies

### Built-in strategies

- Each built-in strategy consists of **steps** to handle memory creation
  - **Extraction**: **Identifies useful insights** from short-term memory to place into long-term memory as `memory records`.
  - **Consolidation**: Determines **whether to write** useful information to a new record or an existing record.
  - **Reflection**: Insights are **generated** across episodes.

- Semantic memory strategy
- User preference memory strategy
- Summary strategy
- Episodic memory strategy

---

#### Semantic memory strategy

- The `semantic memory strategy`
  - designed to identify and extract key pieces of **factual information and contextual knowledge** from conversational data. 
  - used to build a **persistent knowledge base** about the entities, events, and key details discussed during an interaction.
- Steps in the strategy
  - Extraction 
  - Consolidation 
- Strategy output
  - returns facts as **JSON objects**, each representing a **standalone personal fact about the user**.
- Default namespace
  - `/strategy/{memoryStrategyId}/actors/{actorId}/`

---

#### User preference memory strategy

- designed to automatically identify and extract **user preferences, choices, and styles** from conversational data. 
- used to learn from interactions and builds a persistent, dynamic **profile of each user** over time.
- Steps in the strategy
  - Extraction 
  - Consolidation 
- Strategy output
  - returns **JSON objects** with context, preference, and categories, making it easier to **capture user choices and decision patterns**.
- Default namespace
  - `/strategy/{memoryStrategyId}/actors/{actorId}/`

---

#### Summary strategy

- responsible for **generating condensed, real-time summaries** of conversations within a single session. 
- captures key topics, main tasks, and decisions, providing a **high-level overview** of the dialogue.
- Steps in the strategy
  - Extraction 
- Strategy output
  - returns **XML-formatted output**, where each `<topic>` tag represents **a distinct area** of the user’s memory. 
- The summary strategy produces two types of output for each session: 
  - `summary chunks` and a `full session summary`. 
- Default namespace
  - `/strategy/{memoryStrategyId}/actor/{actorId}/session/{sessionId}/`

---

#### Episodic memory strategy

- `Episodic memory`
  - captures **meaningful slices** of user and system interactions so applications can recall context in a way that feels focused and relevant. 
  - identifies **important moments**, summarizes them into compact records, and organizes them so the system can retrieve what matters without noise. 
- `Reflections` build on episodic records by analyzing past episodes to **surface insights, patterns, and higher level conclusions**.
  - help the system understand **why certain events matter** and how they should **influence** future behavior.  
- Steps in the strategy
  - Extraction 
  - Consolidation 
  - Reflection
- Strategy output
  - returns **XML-formatted output** for both `episodes` and `reflections`. 
    - Each `episode` is broken down into a **situation, intent, assessment, justification, and episode-level** `reflection`. 
- Common Episodes namespaces:
  - `/strategy/{memoryStrategyId}/`: Store episodes at the **strategy level**.
  - `/strategy/{memoryStrategyId}/actor/{actorId}/`: Store all episodes at the **actor level**.
  - `/strategy/{memoryStrategyId}/actor/{actorId}/session/{sessionId}/`:  Store all episodes at the **session level**. 
- Common Reflections namespaces:
  - must match the same namespace pattern as episodes, but reflections can be less nested. 

---

## long-term memory vs Retrieval-Augmented Generation

- complementary roles: 
  - `long-term memory` handles **personal context** and **session continuity**, 
  - `RAG` provides **current factual knowledge** and **domain expertise**. 

- By using long-memory and RAG together, your agent can deliver **both personalized experiences** through remembered context and **reliable information** through real-time knowledge retrieval. 

---
