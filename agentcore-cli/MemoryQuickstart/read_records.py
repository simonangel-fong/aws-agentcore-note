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
