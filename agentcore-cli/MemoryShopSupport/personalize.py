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
