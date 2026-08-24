# Examples

A minimal, dependency-light reference implementation showing how the concepts in the root `README.md` - agent loop, tool registry, and memory - fit together in actual code. This is intentionally simple: a starting skeleton to adapt, not a framework.

## Files

- `agent_loop.py` - the core ReAct-style loop (reason -> act -> observe -> repeat) with a max-step guard and simple stopping condition.
- `tool_registry.py` - a small registry pattern for defining and dispatching tools with JSON-schema-style validation.
- `memory.py` - a minimal working-memory (conversation buffer) + long-term memory (simple key-value store) implementation.
- `run_example.py` - wires the three together into a tiny "todo assistant" that demonstrates the personal-assistant template end-to-end.

## Running

```bash
pip install anthropic
export ANTHROPIC_API_KEY=your_key_here
python run_example.py
```

## What this demonstrates

1. **Tool definition and dispatch** - how to declare a tool schema and route a model's tool call to the right Python function.
2. **The agent loop** - how thought/action/observation steps are structured, including a max-iteration safety limit.
3. **Memory separation** - working memory (the message list passed to the model) vs. long-term memory (persisted state that survives across runs).
4. **Confirmation gating** - how a "sensitive" tool (delete_todo) requires an explicit confirm flag, mirroring the Limitations/safety patterns used across every agent template in this repo.

This skeleton intentionally does not include production concerns like auth, rate limiting, distributed tracing, or a real database - see the root `README.md` §12 "Production Architecture" for what to add before shipping.
