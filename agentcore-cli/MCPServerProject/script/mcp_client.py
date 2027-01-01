# mcp_client.py

import asyncio

from mcp import Client

async def main():
    async with Client("http://localhost:8000/mcp") as client:
        tool_result = await client.list_tools()
        print(tool_result)

asyncio.run(main())
