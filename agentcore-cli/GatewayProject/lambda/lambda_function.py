# lambda_function.py


def lambda_handler(event, context):
    # The gateway sends the tool name as <target>___<tool>
    tool_name = context.client_context.custom["bedrockAgentCoreToolName"]
    tool = tool_name.split("___", 1)[1]

    # event holds the tool's input arguments
    if tool == "get_weather":
        return {"location": event["location"], "weather": "72°F, Sunny"}
    if tool == "get_time":
        return {"timezone": event["timezone"], "time": "2:30 PM"}
    return {"error": f"Unknown tool: {tool}"}
