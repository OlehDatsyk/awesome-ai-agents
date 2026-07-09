"""Minimal ReAct-style agent loop: reason -> act -> observe -> repeat, with a max-step guard."""

from anthropic import Anthropic
from tool_registry import ToolRegistry
from memory import WorkingMemory

MAX_STEPS = 10


def run_agent_loop(
    client: Anthropic,
    system_prompt: str,
    registry: ToolRegistry,
    memory: WorkingMemory,
    model: str = "claude-sonnet-4-6",
) -> str:
    """Run the agent loop until a final text response is produced or MAX_STEPS is hit."""

    for step in range(MAX_STEPS):
        response = client.messages.create(
            model=model,
            max_tokens=1024,
            system=system_prompt,
            messages=memory.messages,
            tools=registry.specs(),
        )

        # Collect any tool_use blocks; if none, we have a final answer.
        tool_uses = [b for b in response.content if b.type == "tool_use"]

        if not tool_uses:
            final_text = "".join(b.text for b in response.content if b.type == "text")
            memory.add_assistant(response.content)
            return final_text

        # Record the assistant's turn (including its tool call requests).
        memory.add_assistant(response.content)

        # Execute each requested tool call and feed the result back as an observation.
        for tool_use in tool_uses:
            try:
                result = registry.call(tool_use.name, tool_use.input)
                observation = str(result)
            except Exception as e:
                # Feed errors back into context rather than crashing the loop.
                observation = f"Error executing {tool_use.name}: {e}"

            memory.add_tool_result(tool_use.id, observation)

    return "Reached max steps without a final answer — returning partial progress."
