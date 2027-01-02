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
