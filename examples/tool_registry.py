"""Minimal tool registry: declare tools with a schema, dispatch calls to Python functions."""

from dataclasses import dataclass
from typing import Callable, Any


@dataclass
class Tool:
    name: str
    description: str
    input_schema: dict
    handler: Callable[..., Any]


class ToolRegistry:
    def __init__(self):
        self._tools: dict[str, Tool] = {}

    def register(self, name: str, description: str, input_schema: dict):
        """Decorator to register a function as a tool."""
        def wrapper(fn: Callable[..., Any]):
            self._tools[name] = Tool(name, description, input_schema, fn)
            return fn
        return wrapper

    def specs(self) -> list[dict]:
        """Return tool specs in Anthropic API tool-use format."""
        return [
            {
                "name": t.name,
                "description": t.description,
                "input_schema": t.input_schema,
            }
            for t in self._tools.values()
        ]

    def call(self, name: str, arguments: dict) -> Any:
        if name not in self._tools:
            raise ValueError(f"Unknown tool: {name}")
        tool = self._tools[name]
        # In production: validate `arguments` against tool.input_schema (e.g., jsonschema.validate)
        return tool.handler(**arguments)
