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
