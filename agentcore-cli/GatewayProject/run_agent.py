# run_agent.py
import os

from strands import Agent
from strands.models import BedrockModel
from strands.tools.mcp import MCPClient

# GATEWAY_BEARER_TOKEN is only needed for a CUSTOM_JWT gateway
token = os.environ.get("GATEWAY_BEARER_TOKEN")
headers = {"Authorization": f"Bearer {token}"} if token else None

model = BedrockModel(
    model_id="global.anthropic.claude-sonnet-5-5",
    region_name=os.environ["REGION"],
)

with MCPClient(url=os.environ["GATEWAY_URL"], headers=headers) as gateway:
    # Discover the tools; the gateway returns them in pages
    tools = []
    next_page = None
    while True:
        page = gateway.list_tools_sync(pagination_token=next_page)
        tools.extend(page)
        next_page = page.pagination_token
        if next_page is None:
            break
    print(f"Available tools: {[tool.tool_name for tool in tools]}")

    agent = Agent(model=model, tools=tools)

    print("Type 'exit' to end.")
    while (question := input("\nYou: ").strip()) != "exit":
        if question:
            agent(question)  # streams the answer to the terminal
