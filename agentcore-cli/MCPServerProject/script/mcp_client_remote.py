import asyncio
import os
import sys
import uuid

import httpx2
from mcp import Client
from mcp.client.streamable_http import streamable_http_client

async def main():
    agent_arn = os.getenv('AGENT_ARN')
    bearer_token = os.getenv('BEARER_TOKEN')
    region = os.getenv('REGION')
    if not agent_arn or not bearer_token or not region:
        print("Error: AGENT_ARN, BEARER_TOKEN, or REGION environment variable is not set")
        sys.exit(1)

    encoded_arn = agent_arn.replace(':', '%3A').replace('/', '%2F')
    mcp_url = f"https://bedrock-agentcore.{region}.amazonaws.com/runtimes/{encoded_arn}/invocations?qualifier=DEFAULT"
    print(f"Invoking: {mcp_url}\n")

    # Use one session ID for each client session to keep every request on the same microVM.
    session_id = str(uuid.uuid4())
    http_client = httpx2.AsyncClient(
        headers={
            "Authorization": f"Bearer {bearer_token}",
            "X-Amzn-Bedrock-AgentCore-Runtime-Session-Id": session_id,
        },
        timeout=httpx2.Timeout(30, read=300),
    )
    async with http_client:
        async with Client(streamable_http_client(mcp_url, http_client=http_client, terminate_on_close=False)) as client:
            tool_result = await client.list_tools()
            print(tool_result)

asyncio.run(main())
