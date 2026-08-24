"""End-to-end example: a tiny 'todo assistant' demonstrating the personal-assistant template
using the agent_loop, tool_registry, and memory modules in this folder.

Run: python run_example.py
"""

from anthropic import Anthropic
from tool_registry import ToolRegistry
from memory import WorkingMemory, LongTermMemory
from agent_loop import run_agent_loop

client = Anthropic()
registry = ToolRegistry()
long_term = LongTermMemory(path="todos.json")

SYSTEM_PROMPT = """You are a todo assistant. You help the user manage a simple todo list.
Never delete a todo without the user explicitly confirming which item to delete."""


@registry.register(
    name="create_todo",
    description="Add a new item to the todo list.",
    input_schema={
        "type": "object",
        "properties": {"text": {"type": "string"}},
        "required": ["text"],
    },
)
def create_todo(text: str) -> str:
    todos = long_term.get("todos", [])
    todos.append({"text": text, "done": False})
    long_term.set("todos", todos)
    return f"Added todo: '{text}'"


@registry.register(
    name="list_todos",
    description="List all current todo items.",
    input_schema={"type": "object", "properties": {}, "required": []},
)
def list_todos() -> str:
    todos = long_term.get("todos", [])
    if not todos:
        return "No todos yet."
    return "\n".join(f"- [{'x' if t['done'] else ' '}] {t['text']}" for t in todos)


@registry.register(
    name="delete_todo",
    description="Delete a todo item by its exact text. Requires confirm=true.",
    input_schema={
        "type": "object",
        "properties": {
            "text": {"type": "string"},
            "confirm": {"type": "boolean"},
        },
        "required": ["text", "confirm"],
    },
)
def delete_todo(text: str, confirm: bool) -> str:
    if not confirm:
        return "Deletion requires confirm=true - did not delete."
    todos = long_term.get("todos", [])
    new_todos = [t for t in todos if t["text"] != text]
    long_term.set("todos", new_todos)
    return f"Deleted todo: '{text}'" if len(new_todos) < len(todos) else f"No todo found matching '{text}'"


def main():
    memory = WorkingMemory()
    print("Todo assistant ready. Type 'quit' to exit.\n")

    while True:
        user_input = input("You: ")
        if user_input.strip().lower() == "quit":
            break
        memory.add_user(user_input)
        reply = run_agent_loop(client, SYSTEM_PROMPT, registry, memory)
        print(f"Agent: {reply}\n")


if __name__ == "__main__":
    main()
