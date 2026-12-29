from bedrock_agentcore.runtime import BedrockAgentCoreApp
from strands import Agent, tool
from strands.models.bedrock import BedrockModel

app = BedrockAgentCoreApp()


@tool
def add_numbers(a: int, b: int) -> int:
    """Return the sum of two numbers"""
    return a + b


@app.entrypoint
def invoke(payload):
    agent = Agent(
        model=BedrockModel(
            model_id="global.anthropic.claude-sonnet-5-5",
            max_tokens=1024,
        ),
        system_prompt="You are a helpful assistant. Use tools when appropriate.",
        tools=[add_numbers],
        callback_handler=None,
    )
    result = agent(payload["prompt"])
    return {"result": str(result)}


if __name__ == "__main__":
    app.run()