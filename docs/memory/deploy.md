# AgentCore Memory - Deploy

[back](../../README.md)

- [AgentCore Memory - Deploy](#agentcore-memory---deploy)
  - [Lab: Memory](#lab-memory)
    - [Create project](#create-project)
    - [Create an AgentCore Memory](#create-an-agentcore-memory)
    - [Write events to memory](#write-events-to-memory)
    - [Retrieve records from long-term memory](#retrieve-records-from-long-term-memory)
    - [Clean up](#clean-up)
  - [Lab: Memory - A customer support AI agent](#lab-memory---a-customer-support-ai-agent)
    - [Create the ShopSupport project](#create-the-shopsupport-project)
    - [Create a memory with two strategies](#create-a-memory-with-two-strategies)
    - [Capture the conversation](#capture-the-conversation)
    - [Use long-term memories for personalized assistance](#use-long-term-memories-for-personalized-assistance)
    - [Clean up the ShopSupport project](#clean-up-the-shopsupport-project)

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

---

## Lab: Memory - A customer support AI agent

- Scenario: Sarah contacts a shopping website's support agent about a delayed order.

| Step | What happens                                        | Memory type  |
| ---- | --------------------------------------------------- | ------------ |
| 1    | Start a session for Sarah (`actorId`, `sessionId`)  | -            |
| 2    | Save the conversation as an event                   | `Short-term` |
| 3    | Load the current conversation for context           | `Short-term` |
| 4    | Extract a summary and preferences in the background | `Long-term`  |
| 5    | Search the records to personalize the next answer   | `Long-term`  |

- The scripts play the agent's role with a fixed conversation; no LLM is called.

---

### Create the ShopSupport project

```sh
cd agentcore-cli

# create project folder
agentcore create --name MemoryShopSupport --template empty --skip-git
cd MemoryShopSupport

# init env
uv init
# install dependencies
uv add bedrock-agentcore
```

---

### Create a memory with two strategies

```sh
# create memory with summary and user preference strategies
agentcore add memory --name AgentMemory --strategies SUMMARIZATION,USER_PREFERENCE

# deploy
agentcore deploy

export REGION=us-east-1
export MEMORY_ID=$(agentcore status --json | jq -r '.resources[].arn | split("/")[-1]')

# confirm the status is ACTIVE
agentcore memory get --id $MEMORY_ID
  #   "strategies": [
  #     {
  #       "strategyId": "AgentMemory_Summarization-D3Ua5BEYpO",
  #       "name": "AgentMemory_Summarization",
  #       "type": "SUMMARIZATION",
  #       "namespaces": [
  #         "/summaries/{actorId}/{sessionId}"
  #       ],
  #       "namespaceTemplates": [
  #         "/summaries/{actorId}/{sessionId}"
  #       ],
  #       "createdAt": "2027-01-01T23:39:07.389Z",
  #       "updatedAt": "2027-01-01T23:39:07.787Z",
  #       "status": "ACTIVE"
  #     },
  #     {
  #       "strategyId": "AgentMemory_Userpreference-BRIQOMDT0o",
  #       "name": "AgentMemory_Userpreference",
  #       "type": "USER_PREFERENCE",
  #       "namespaces": [
  #         "/users/{actorId}/preferences"
  #       ],
  #       "namespaceTemplates": [
  #         "/users/{actorId}/preferences"
  #       ],
  #       "createdAt": "2027-01-01T23:39:07.389Z",
  #       "updatedAt": "2027-01-01T23:39:07.787Z",
  #       "status": "ACTIVE"
  #     }
  #   ]
```

- The deployed name is `<project>_<target>_<name>`, with a maximum of `48` characters. A longer project name can make `agentcore add memory` fail.

| Strategy          | Default namespace                  | Scope                  |
| ----------------- | ---------------------------------- | ---------------------- |
| `SUMMARIZATION`   | `/summaries/{actorId}/{sessionId}` | One session of a user  |
| `USER_PREFERENCE` | `/users/{actorId}/preferences`     | All sessions of a user |

---

### Capture the conversation

```sh
# create script
cat > capture_conversation.py <<'EOF'
# capture_conversation.py
import os

from bedrock_agentcore.memory import MemorySessionManager
from bedrock_agentcore.memory.constants import ConversationalMessage, MessageRole

session_manager = MemorySessionManager(
    memory_id=os.environ["MEMORY_ID"],
    region_name=os.environ["REGION"],
)

# Start the session: one actor ID per customer, one session ID per conversation
session = session_manager.create_memory_session(
    actor_id="user-sarah-123",
    session_id="customer-support-session-1",
)

# Capture the conversation: one event that holds all 4 messages
session.add_turns(
    messages=[
        ConversationalMessage("Hi, my order #ABC-456 is delayed.", MessageRole.USER),
        ConversationalMessage(
            "I'm sorry to hear that, Sarah. Let me check the status for you.",
            MessageRole.ASSISTANT,
        ),
        ConversationalMessage(
            "By the way, for future orders, please always use FedEx. I've had issues with other carriers.",
            MessageRole.USER,
        ),
        ConversationalMessage(
            "Thank you for that information. I have made a note to use FedEx for your future shipments.",
            MessageRole.ASSISTANT,
        ),
    ]
)

# Load the current conversation from short-term memory
print("=== Conversation history ===")
for event in session.list_events():
    for item in event["payload"]:
        message = item["conversational"]
        print(f"{message['role']}: {message['content']['text']}")
EOF

# each run adds 1 more event to the session
uv run capture_conversation.py
# === Conversation history ===
# USER: Hi, my order #ABC-456 is delayed.
# ASSISTANT: I'm sorry to hear that, Sarah. Let me check the status for you.
# USER: By the way, for future orders, please always use FedEx. I've had issues with other carriers.
# ASSISTANT: Thank you for that information. I have made a note to use FedEx for your future shipments.
```

- Confirm with the CLI

```sh
agentcore memory event list \
  --id $MEMORY_ID \
  --actor-id user-sarah-123 \
  --session-id customer-support-session-1 \
  --include-payloads
```

---

### Use long-term memories for personalized assistance

- Extraction is **asynchronous**. Wait about a minute after capturing the conversation.
- The two searches use different scopes:
  - `namespace`: **exact match**, used to read only Sarah's preferences
  - `namespace_path`: matches **everything under a path**, used to read Sarah's summaries across all sessions
- End both with `/`. Without it, a path such as `/summaries/user-1` can also match `user-12`, another user.

```sh
# create script
cat > personalize.py <<'EOF'
# personalize.py
import os

from bedrock_agentcore.memory import MemorySessionManager

ACTOR_ID = "user-sarah-123"

session_manager = MemorySessionManager(
    memory_id=os.environ["MEMORY_ID"],
    region_name=os.environ["REGION"],
)

# Sarah comes back later: same actor, new session
session = session_manager.create_memory_session(
    actor_id=ACTOR_ID,
    session_id="customer-support-session-2",
)


def show(title, records):
    print(f"=== {title} ===")
    if not records:
        print("No records yet. Wait a minute and run again.")
    for record in records:
        print(f"- {record['content']['text']}")


# Example 1: Sarah's shipping preference
show(
    "User preferences",
    session.search_long_term_memories(
        query="Does the user have a preferred shipping carrier?",
        namespace=f"/users/{ACTOR_ID}/preferences/",
    ),
)

# Example 2: issues Sarah reported in any session
show(
    "Reported issues",
    session.search_long_term_memories(
        query="What problem did the user report with their order?",
        namespace_path=f"/summaries/{ACTOR_ID}/",
    ),
)
EOF

uv run personalize.py
# === User preferences ===
# - {"context":"Arranging shipping for future orders","preference":"Always use FedEx as the carrier for future orders, due to past issues with other carriers","categories":["shipping","carriers","orders"]}
# === Reported issues ===
# - ## Order Delay Inquiry

# - Customer Sarah reported that order #ABC-456 is delayed (timestamp 1798847427072).
# - The assistant apologized and said it would check the order status. No status result is provided in this content.

# ## Shipping Carrier Preference

# - Sarah requested that all future orders use FedEx, citing past issues with other carriers.
# - The assistant confirmed it had noted FedEx as the carrier for her future shipments.
# -         <topic name="Order Delay Inquiry">
# - Customer Sarah reported that order #ABC-456 is delayed (timestamp 1798847427072).
# - Assistant apologized and said it would check the order status; no status result is given in this block.
# </topic>
# <topic name="Shipping Carrier Preference">
# - Sarah requested that all future orders use FedEx, citing past issues with other carriers.
# - Assistant confirmed it had noted FedEx as the carrier for her future shipments.
# </topic>
```

- Expected result:
  - `User preferences`: a JSON record saying that Sarah prefers FedEx
  - `Reported issues`: an XML summary that mentions the delayed order `#ABC-456`

- Confirm with the CLI

```sh
agentcore memory record list --id $MEMORY_ID --namespace-path /
```

- The script uses a **new session** but still finds the records, because they are organized by `actorId`. Sarah does not need to repeat herself.

---

### Clean up the ShopSupport project

```sh
agentcore remove all --yes
agentcore deploy --yes
```
