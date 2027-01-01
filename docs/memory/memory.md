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
  - [Lab: Memory](#lab-memory)
    - [Create project](#create-project)
    - [Create an AgentCore Memory](#create-an-agentcore-memory)
    - [Write events to memory](#write-events-to-memory)
    - [Retrieve records from long-term memory](#retrieve-records-from-long-term-memory)
    - [Clean up](#clean-up)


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

- long-term memory generation:
  - an **asynchronous process** that runs in the **background** and automatically extracts insights
- operations:
  - **Extraction**: **Extracts information** from raw interactions with the agent
  - **Consolidation**: **Consolidates newly** extracted information **with existing** information in the AgentCore Memory.
- Extracted memories are stored as `memory records`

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

## Lab: Memory

### Create project

```sh
cd agentcore-cli

# create project folder
agentcore create --name MemoryQuickstart --template empty --skip-git
cd MemoryQuickstart

# init env
uv init                    
# install dependencies  
uv add bedrock-agentcore

```

### Create an AgentCore Memory

```sh
# create memory and specify strategies
agentcore add memory --name CustomerSupportSemantic --strategies SEMANTIC

# deploy
agentcore deploy

# confirm by getting id
export MEMORY_ID=$(agentcore status --json | jq -r '.resources[].arn | split("/")[-1]')

agentcore memory get --id $MEMORY_ID
```

- Wait until the memory status is `ACTIVE` before writing events.
- The CLI sets these defaults in `agentcore/agentcore.json`:
  - Event retention: `30` days
  - Semantic namespace: `/users/{actorId}/facts`

---

### Write events to memory

- Writing an event does two things:
  - stores the conversation in `short-term memory`
  - triggers the strategy, which extracts insights into `long-term memory`
- Required to create an event: `memory id`, `actor id`, `session id`

```sh
export REGION=us-east-1

# create script
cat > write_events.py <<'EOF'
# write_events.py
import os

from bedrock_agentcore.memory import MemorySessionManager
from bedrock_agentcore.memory.constants import ConversationalMessage, MessageRole

session_manager = MemorySessionManager(
    memory_id=os.environ["MEMORY_ID"],
    region_name=os.environ["REGION"],
)

# Create a session to store memory events
session = session_manager.create_memory_session(
    actor_id="User1",
    session_id="OrderSupportSession1",
)

conversation = [
    ("Hi, how can I help you today?", MessageRole.ASSISTANT),
    ("Hi, I am a new customer. I just made an order, but it hasn't arrived. The Order number is #35476", MessageRole.USER),
    ("I'm sorry to hear that. Let me look up your order.", MessageRole.ASSISTANT),
]

# Each add_turns call creates one event
for text, role in conversation:
    session.add_turns(messages=[ConversationalMessage(text, role)])

# Read short-term memory: the last k turns in the session
for turn in session.get_last_k_turns(k=5):
    print(f"Turn: {turn}")
EOF

# write events; each run adds 3 more events to the session
uv run write_events.py
```

- Confirm with the CLI

```sh
# list actor
agentcore memory actor list --id $MEMORY_ID
# {
#   "actorSummaries": [
#     {
#       "actorId": "User1"
#     }
#   ],
# }

# list session
agentcore memory session list --id $MEMORY_ID --actor-id User1
# {
#   "sessionSummaries": [
#     {
#       "sessionId": "OrderSupportSession1",
#       "actorId": "User1",
#       "createdAt": "2027-01-01T22:41:36.309Z"
#     }
#   ],

# list event
agentcore memory event list \
  --id $MEMORY_ID \
  --actor-id User1 \
  --session-id OrderSupportSession1 \
  --include-payloads

#   "events": [
#     {
#       "memoryId": "MemoryQuickstart_default_CustomerSupportSemantic-LJno1YGpfI",
#       "actorId": "User1",
#       "sessionId": "OrderSupportSession1",
#       "eventId": "0000001798843296376#cea7d3b3",
#       "eventTimestamp": "2027-01-01T22:41:36.376Z",
#       "payload": [
#         {
#           "conversational": {
#             "content": {
#               "text": "I'm sorry to hear that. Let me look up your order."
#             },
#             "role": "ASSISTANT"
#           }
#         }
#       ],
#       "branch": {
#         "name": "main"
#       }
#     },
#     {
#       "memoryId": "MemoryQuickstart_default_CustomerSupportSemantic-LJno1YGpfI",
#       "actorId": "User1",
#       "sessionId": "OrderSupportSession1",
#       "eventId": "0000001798843296250#0b029726",
#       "eventTimestamp": "2027-01-01T22:41:36.250Z",
#       "payload": [
#         {
#           "conversational": {
#             "content": {
#               "text": "Hi, I am a new customer. I just made an order, but it hasn't arrived. The Order number is #35476"
#             },
#             "role": "USER"
#           }
#         }
#       ],
#       "branch": {
#         "name": "main"
#       }
#     },
#     {
#       "memoryId": "MemoryQuickstart_default_CustomerSupportSemantic-LJno1YGpfI",
#       "actorId": "User1",
#       "sessionId": "OrderSupportSession1",
#       "eventId": "0000001798843295979#70111369",
#       "eventTimestamp": "2027-01-01T22:41:35.979Z",
#       "payload": [
#         {
#           "conversational": {
#             "content": {
#               "text": "Hi, how can I help you today?"
#             },
#             "role": "ASSISTANT"
#           }
#         }
#       ],
#       "branch": {
#         "name": "main"
#       }
#     }
#   ],
```

---

### Retrieve records from long-term memory

- Extraction is **asynchronous**. If no record is returned, wait a minute and run the script again.
- Two ways to read records:
  - **List**: returns all records under a namespace
  - **Semantic search**: returns the records most relevant to a query

```sh
# create script
cat > read_records.py <<'EOF'
# read_records.py
import os

from bedrock_agentcore.memory import MemorySessionManager

session_manager = MemorySessionManager(
    memory_id=os.environ["MEMORY_ID"],
    region_name=os.environ["REGION"],
)

session = session_manager.create_memory_session(
    actor_id="User1",
    session_id="OrderSupportSession1",
)

# List records; namespace_path="/" matches every namespace
print("=== List all records ===")
for record in session.list_long_term_memory_records(namespace_path="/"):
    print(f"Memory record: {record}")
    print("-" * 60)

# Semantic search; namespace is an exact match, so only User1's facts are searched
print("=== Semantic search ===")
for record in session.search_long_term_memories(
    query="can you summarize the support issue",
    namespace="/users/User1/facts",
    top_k=3,
):
    print(f"Memory record: {record}")
    print("-" * 60)
EOF

uv run read_records.py

```

- Confirm with the CLI

```sh
agentcore memory record list --id $MEMORY_ID --namespace-path /
# {
#   "memoryRecordSummaries": [
#     {
#       "memoryRecordId": "mem-136b5300-91cc-44f9-9582-22f424b7188a",
#       "content": {
#         "text": "The user is a new customer who recently made an order that has not arrived yet."
#       },
#       "memoryStrategyId": "CustomerSupportSemantic_Semantic-igueIUHdHW",
#       "namespaces": [
#         "/users/User1/facts/"
#       ],
#       "createdAt": "2027-01-01T22:42:38.018Z",
#       "timestamp": "2027-01-01T22:41:36.376Z",
#       "metadata": {
#         "x-amz-agentcore-memory-recordType": {
#           "stringValue": "BASE"
#         },
#         "x-amz-agentcore-memory-strategyType": {
#           "stringValue": "SEMANTIC"
#         },
#         "x-amz-agentcore-memory-createdAt": {
#           "dateTimeValue": "2027-01-01T22:42:38.018Z"
#         },
#         "x-amz-agentcore-memory-updatedAt": {
#           "dateTimeValue": "2027-01-01T22:42:38.018Z"
#         }
#       }
#     },
#     {
#       "memoryRecordId": "mem-f5f9ddd6-2d22-472b-b683-efece0476e1d",
#       "content": {
#         "text": "The user's order number is #35476."
#       },
#       "memoryStrategyId": "CustomerSupportSemantic_Semantic-igueIUHdHW",
#       "namespaces": [
#         "/users/User1/facts/"
#       ],
#       "createdAt": "2027-01-01T22:42:38.018Z",
#       "timestamp": "2027-01-01T22:41:36.376Z",
#       "metadata": {
#         "x-amz-agentcore-memory-recordType": {
#           "stringValue": "BASE"
#         },
#         "x-amz-agentcore-memory-strategyType": {
#           "stringValue": "SEMANTIC"
#         },
#         "x-amz-agentcore-memory-createdAt": {
#           "dateTimeValue": "2027-01-01T22:42:38.018Z"
#         },
#         "x-amz-agentcore-memory-updatedAt": {
#           "dateTimeValue": "2027-01-01T22:42:38.018Z"
#         }
#       }
#     }
#   ],
```

- An agent can load these records instead of the full conversation history, which keeps the LLM context small.

---

### Clean up

- Deletes the memory along with its events and records.

```sh
agentcore remove all --yes
agentcore deploy --yes
```
