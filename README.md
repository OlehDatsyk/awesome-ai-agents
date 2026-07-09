# Awesome AI Agents

A collection of production-ready AI Agent templates covering the most common real-world use cases: personal assistance, coding, research, travel, finance, shopping, marketing, customer support, education, email, calendar, file management, GitHub automation, retrieval-augmented generation (RAG), and voice.

Each agent template is self-contained and documents its **purpose, architecture, prompts, tools, function-calling schema, memory strategy, workflow, example conversation, limitations, and future improvements** — enough to take it from spec to implementation.

```
awesome-ai-agents/
├── README.md                     <- you are here
├── personal-assistant/
├── coding-agent/
├── research-agent/
├── travel-agent/
├── finance-agent/
├── shopping-agent/
├── marketing-agent/
├── customer-support-agent/
├── education-agent/
├── email-agent/
├── calendar-agent/
├── file-agent/
├── github-agent/
├── rag-agent/
├── voice-agent/
└── examples/
```

---

## Table of Contents

1. [What Are AI Agents?](#1-what-are-ai-agents)
2. [Single Agent Systems](#2-single-agent-systems)
3. [Multi-Agent Systems](#3-multi-agent-systems)
4. [Planning](#4-planning)
5. [Reasoning](#5-reasoning)
6. [Memory](#6-memory)
7. [Tool Use](#7-tool-use)
8. [Agent Loops](#8-agent-loops)
9. [ReAct](#9-react-reason--act)
10. [MCP (Model Context Protocol)](#10-mcp-model-context-protocol)
11. [Best Practices](#11-best-practices)
12. [Production Architecture](#12-production-architecture)
13. [How to Use This Repository](#13-how-to-use-this-repository)

---

## 1. What Are AI Agents?

An **AI Agent** is a system built around a large language model (LLM) that can **perceive** context, **decide** on an action, **act** using external tools or APIs, and **observe** the results — repeating this cycle autonomously until a goal is achieved or a stopping condition is met.

The key difference between a plain LLM call and an agent:

| Plain LLM Call | AI Agent |
|---|---|
| One prompt → one response | Goal → multiple steps, decisions, tool calls |
| No memory of environment state | Maintains and updates state/context |
| Cannot take real-world actions | Can call APIs, run code, browse, write files |
| Deterministic single turn | Dynamic, iterative, self-correcting loop |

An agent typically consists of five building blocks:

1. **Model** — the LLM that reasons and decides.
2. **Instructions** — system/developer prompts that define role, rules, and boundaries.
3. **Tools** — functions, APIs, or environments the agent can invoke.
4. **Memory** — short-term (context window) and long-term (persisted) state.
5. **Orchestration/Loop** — the control flow that ties perception, reasoning, and action together, including stopping conditions and error handling.

Agents range from simple **single-tool assistants** (e.g., a weather bot) to **complex multi-agent systems** that plan, delegate, critique, and execute long-horizon tasks (e.g., an autonomous research pipeline).

---

## 2. Single Agent Systems

A **single-agent system** uses one LLM instance, with one system prompt and one set of tools, to handle an entire task end-to-end.

**When to use a single agent:**
- The task is well-scoped (e.g., "answer questions about this codebase").
- The tool set is small-to-medium (typically under ~15-20 tools).
- Low latency and low cost matter more than specialization.
- The reasoning required doesn't naturally decompose into independent sub-roles.

**Architecture:**

```
User Input → [System Prompt + Tools + Memory] → LLM → Tool Call? 
                                                    ├── Yes → Execute Tool → Observe → Loop
                                                    └── No  → Final Response
```

**Strengths:** simple to build, debug, and deploy; predictable latency; easier to keep context coherent.

**Weaknesses:** context window bloats as tool count and conversation length grow; a single prompt trying to do everything ("god prompt") becomes hard to maintain; no natural separation of concerns.

Most templates in this repo (`email-agent`, `calendar-agent`, `file-agent`, `github-agent`) are single-agent by default, with notes on when to split them into multi-agent systems.

---

## 3. Multi-Agent Systems

A **multi-agent system** decomposes a task across multiple specialized agents that communicate with each other, typically coordinated by an **orchestrator** (or "supervisor") agent.

**Common topologies:**

- **Orchestrator–Worker (Hub-and-Spoke):** A central agent plans and routes subtasks to specialist agents (e.g., `research-agent` spawning a "search worker" and a "summarizer worker").
- **Sequential Pipeline:** Agents run in a fixed order, each consuming the previous agent's output (e.g., outline → draft → edit → fact-check).
- **Hierarchical:** Orchestrators manage sub-orchestrators, which manage workers — used for very large tasks (e.g., `marketing-agent` campaigns with content, SEO, and ads sub-teams).
- **Peer-to-Peer / Debate:** Agents critique or negotiate with each other before converging on an answer (e.g., a "generator" and a "critic" agent).

**When to use multi-agent:**
- The task naturally splits into independent subtasks that can run in parallel.
- Different subtasks need different tools, prompts, or context that would otherwise bloat a single agent's window.
- You need specialization (e.g., a coding agent's "planner" vs "executor" vs "reviewer" roles).

**Trade-offs:** higher latency and cost (more LLM calls), coordination overhead, harder to debug (failures can cascade across agents), and risk of agents talking past each other without a clear shared state/contract.

**Design rule of thumb:** start with a single agent. Split into multiple agents only when a single system prompt becomes incoherent, or when parallelism/specialization gives a measurable win.

---

## 4. Planning

Planning is how an agent breaks a high-level goal into a sequence of executable steps **before or during** execution.

**Common planning strategies:**

- **Plan-and-Execute:** The agent first produces a full plan (a list of steps), then executes each step, optionally re-planning if a step fails or new information emerges.
- **Dynamic/Interleaved Planning (ReAct-style):** The agent plans one step at a time, observing results before deciding the next step — more adaptive, less prone to committing to a bad early plan.
- **Task Decomposition:** Breaking a goal into subgoals, often represented as a tree or DAG (e.g., `research-agent` decomposing "write a market report" into "gather sources," "extract data," "synthesize," "cite").
- **Hierarchical Task Networks (HTN):** Predefined templates of how certain task types decompose, used to constrain the planner for reliability in production.

**Trade-off:** upfront plans are easier to inspect and approve (good for human-in-the-loop) but brittle to changing conditions. Interleaved planning adapts better but can loop or drift without guardrails (e.g., max iteration limits).

---

## 5. Reasoning

Reasoning is the process by which the LLM determines *what to do next* — analyzing the goal, current state, and available information to select an action or produce an answer.

**Common reasoning patterns used in agents:**

- **Chain-of-Thought (CoT):** The model reasons step-by-step in natural language before producing a final answer or action, improving accuracy on multi-step problems.
- **Self-Consistency:** Sampling multiple reasoning paths and taking a majority/best answer, trading latency for reliability.
- **Reflection / Self-Critique:** The agent reviews its own output (or a sub-agent's output) against the goal and revises it — used heavily in `coding-agent` (review/test-fix loops) and `marketing-agent` (content critique).
- **Tree-of-Thought:** Exploring multiple candidate reasoning branches and pruning weaker ones, useful for tasks with many viable approaches (e.g., trip planning in `travel-agent`).

In production, raw chain-of-thought is often kept internal (not shown to the user) both for UX cleanliness and to avoid leaking rationale that could be exploited via prompt injection.

---

## 6. Memory

Memory lets an agent retain information beyond a single LLM call.

| Type | Scope | Example |
|---|---|---|
| **Working memory** | Current context window / conversation turn | Chat history, current tool outputs |
| **Short-term memory** | Session-level | Conversation summary, scratchpad of intermediate results |
| **Long-term memory** | Persisted across sessions | User preferences, past purchases, learned facts |
| **Episodic memory** | Specific past interactions | "Last time you booked a flight, you preferred aisle seats" |
| **Semantic memory** | Facts and knowledge, often vectorized | RAG knowledge base, document embeddings |
| **Procedural memory** | Learned skills / workflows | Reusable tool-call sequences, cached plans |

**Implementation patterns:**
- **Context window** as the simplest memory — fine for short tasks, but expensive and limited for long ones.
- **Summarization/compaction** — periodically condensing older turns into a summary to save tokens.
- **Vector stores** (e.g., embeddings + similarity search) for semantic recall — the backbone of `rag-agent`.
- **Structured key-value or relational stores** for durable facts (user profile, preferences, entities) — used by `personal-assistant` and `shopping-agent`.
- **Scratchpads** — a working file or state object the agent writes intermediate results to, preventing re-derivation and reducing hallucination in long tasks.

**Best practice:** separate memory *storage* from memory *retrieval policy*. Storing everything is cheap; retrieving the *right* things at the right time is the hard part — bad retrieval causes context pollution and degraded reasoning.

---

## 7. Tool Use

Tools extend an LLM's capabilities beyond text generation — letting it search the web, call APIs, execute code, query databases, or control other software.

**Anatomy of a tool definition** (function-calling schema):

```json
{
  "name": "search_flights",
  "description": "Search for available flights between two airports on a given date.",
  "input_schema": {
    "type": "object",
    "properties": {
      "origin": { "type": "string", "description": "IATA airport code" },
      "destination": { "type": "string", "description": "IATA airport code" },
      "date": { "type": "string", "description": "YYYY-MM-DD" },
      "passengers": { "type": "integer", "default": 1 }
    },
    "required": ["origin", "destination", "date"]
  }
}
```

**Design principles for good tools:**
- **Narrow and composable** — one tool does one thing well, rather than one mega-tool with many modes.
- **Clear, unambiguous descriptions** — the model chooses tools based on the description; vague descriptions cause misuse.
- **Typed, validated inputs** — reject malformed calls early rather than letting bad data propagate.
- **Idempotent where possible** — read-only tools are safe to retry; write/side-effecting tools should require explicit confirmation (see each agent's Limitations section).
- **Bounded output size** — tool results should be summarized/truncated before re-entering context, or they blow up the token budget.

---

## 8. Agent Loops

The **agent loop** (also called the control loop or run loop) is the orchestration logic that drives the perceive → reason → act → observe cycle until completion.

**Generic loop:**

```
state = initialize(user_goal, memory, tools)

while not done and steps < max_steps:
    thought, action = model.reason(state)
    if action is "final_answer":
        return action.content
    result = execute_tool(action)
    state = update(state, thought, action, result)
    done = check_stopping_condition(state)

return fallback_response(state)
```

**Key production concerns:**
- **Stopping conditions:** max iterations, max cost/time budget, explicit "done" signal from the model, or a human interrupt.
- **Error handling:** tool failures should be fed back into context as observations (not crash the loop), with retry/backoff for transient errors.
- **Loop detection:** guard against the agent repeating the same failing action indefinitely.
- **Human-in-the-loop checkpoints:** pause the loop before irreversible or sensitive actions (payments, sending emails, deleting files) and require explicit approval.
- **Observability:** log every thought/action/observation for debugging and evals.

---

## 9. ReAct (Reason + Act)

**ReAct** is a prompting/loop pattern (Yao et al., 2022) that interleaves reasoning traces with actions, so the model explicitly "thinks" before "acting," and incorporates the *result* of each action into its next thought.

**Pattern:**

```
Thought: I need to find the user's flight options before suggesting hotels.
Action: search_flights(origin="LHR", destination="JFK", date="2026-08-01")
Observation: [3 flights returned, cheapest $412]
Thought: Now I have flight info, I should check hotel availability for the same dates.
Action: search_hotels(city="New York", checkin="2026-08-01", checkout="2026-08-05")
Observation: [5 hotels returned]
Thought: I have enough information to make a recommendation.
Final Answer: ...
```

**Why it works:** explicit reasoning reduces impulsive/incorrect tool calls, makes the agent's decisions inspectable (useful for debugging and trust), and grounds each action in the latest observation rather than a stale plan.

**Where ReAct is used in this repo:** `research-agent`, `coding-agent`, and `travel-agent` explicitly follow a Thought → Action → Observation loop in their Workflow sections.

---

## 10. MCP (Model Context Protocol)

**MCP** is an open protocol (introduced by Anthropic) that standardizes how AI applications connect to external data sources and tools — acting like a "USB-C port for AI," so a single tool/data connector can be reused across any MCP-compatible client without bespoke integration code.

**Core concepts:**
- **MCP Server** — exposes tools, resources (data), and prompts over a standard interface (e.g., a GitHub MCP server exposing `create_issue`, `list_prs`, `read_file`).
- **MCP Client** — the AI application (e.g., an agent runtime) that discovers and calls what a server exposes.
- **Resources** — read-only data the model can pull into context (files, DB rows, API responses).
- **Tools** — actions the model can invoke (the function-calling layer).
- **Prompts** — reusable prompt templates a server can expose to clients.

**Why it matters for agents:**
- Decouples **tool implementation** from **agent logic** — swap or add MCP servers without rewriting the agent.
- Enables **interoperability** — the same GitHub MCP server can power `github-agent` here, an IDE plugin, or a CLI tool.
- Encourages **least-privilege** integrations — servers can scope exactly what data/actions they expose.

**Where MCP fits in these templates:** `github-agent`, `file-agent`, and `calendar-agent` are designed to be implementable either as direct API integrations or as MCP clients connecting to existing MCP servers (e.g., official GitHub, filesystem, or Google Calendar MCP servers) — see each template's Tools section.

---

## 11. Best Practices

1. **Start single-agent, split only when justified.** Multi-agent adds latency, cost, and debugging surface area.
2. **Write tight, testable system prompts.** Separate *role/identity* (system), *task-specific rules* (developer), and *user intent* (user) — see each template's prompt sections.
3. **Least-privilege tools.** Scope API keys and tool permissions to the minimum needed; never give an agent broader access than its task requires.
4. **Confirm before irreversible actions.** Sending emails, spending money, deleting data, or pushing code should require explicit user confirmation or a dry-run mode.
5. **Bound the loop.** Always set max iterations, max tokens, and max cost per run.
6. **Validate tool inputs/outputs.** Don't trust the model's arguments blindly; validate against schemas server-side.
7. **Summarize aggressively.** Don't let raw tool output (huge JSON, full web pages) flood the context window — pre-process and truncate.
8. **Log everything.** Full thought/action/observation traces are essential for debugging, evals, and incident response.
9. **Treat all external content as untrusted input.** Web pages, emails, and file contents can contain prompt injection — never let observed content grant new permissions.
10. **Evaluate continuously.** Build a regression test set of representative tasks and run it on every prompt/tool change.
11. **Design for graceful degradation.** If a tool is unavailable, the agent should say so, not hallucinate a result.
12. **Version your prompts and tools.** Treat them like code — reviewed, versioned, tested.

---

## 12. Production Architecture

A production-grade agent system typically looks like this:

```
┌─────────────────────────────────────────────────────────────────┐
│                          Client Layer                            │
│         (Web / Mobile / Voice / Slack / CLI interface)           │
└───────────────────────────┬───────────────────────────────────────┘
                             │
┌───────────────────────────▼───────────────────────────────────────┐
│                        API Gateway / Auth                         │
│         (rate limiting, authN/Z, request validation)              │
└───────────────────────────┬───────────────────────────────────────┘
                             │
┌───────────────────────────▼───────────────────────────────────────┐
│                     Orchestration Layer                            │
│   - Agent Loop / Router (single vs multi-agent dispatch)          │
│   - Planning module                                                │
│   - Guardrails (input/output filtering, policy checks)            │
└─────┬──────────────┬──────────────┬──────────────┬────────────────┘
      │              │              │              │
┌─────▼─────┐  ┌─────▼─────┐  ┌─────▼─────┐  ┌─────▼─────┐
│  LLM API  │  │  Tool /   │  │  Memory   │  │   MCP     │
│ (model    │  │  Function │  │  Store    │  │  Servers  │
│  calls)   │  │  Registry │  │ (vector + │  │ (external │
│           │  │           │  │  KV/SQL)  │  │  tools)   │
└───────────┘  └─────┬─────┘  └───────────┘  └─────┬─────┘
                      │                             │
              ┌───────▼──────────────────────────────▼───────┐
              │        External Systems / APIs / DBs          │
              │  (email, calendar, GitHub, payment, search)    │
              └────────────────────────────────────────────────┘

                Cross-cutting: Observability (tracing, logging,
                cost/latency metrics), Evals (regression suite,
                human review queue), Human-in-the-loop approvals
```

**Key architectural components:**

- **Orchestration layer:** owns the agent loop, decides single- vs multi-agent routing, applies guardrails before/after model calls.
- **Tool/Function registry:** central catalog of available tools with schemas, permissions, and rate limits — enables dynamic tool loading per agent/task.
- **Memory store:** typically a hybrid of a vector database (semantic recall) and a relational/KV store (structured facts, session state).
- **MCP servers:** externalized, reusable tool/data connectors, scoped per integration.
- **Guardrails:** input sanitization (prompt injection defense), output filtering (PII, policy compliance), and action approval gates for sensitive operations.
- **Observability:** structured tracing of every thought/action/observation, cost and latency dashboards, and alerting on anomalous tool usage.
- **Evals:** an offline regression suite plus online human review sampling to catch regressions before and after deployment.
- **Human-in-the-loop:** explicit approval checkpoints for irreversible or high-stakes actions (payments, deletions, external communications).

---

## 13. How to Use This Repository

Each subdirectory is a standalone agent template with its own `README.md` containing:

- **Purpose** — what the agent does and who it's for.
- **Architecture** — single vs multi-agent, diagram of components.
- **System / Developer / User Prompts** — ready-to-use prompt templates.
- **Available Tools** — tool catalog with descriptions.
- **Function Calling** — JSON schema definitions for each tool.
- **Memory** — what's stored, where, and how it's retrieved.
- **Workflow** — step-by-step agent loop for a representative task.
- **Example Conversation** — a realistic transcript.
- **Limitations** — known failure modes and unsupported cases.
- **Future Improvements** — a roadmap for hardening the template.

To adapt a template: copy its folder, swap in real API credentials/tool implementations, tune the system prompt to your brand/voice, and run it through your own eval suite before shipping.

The `examples/` directory contains a minimal end-to-end reference implementation showing how to wire an agent loop, tool registry, and memory store together in code.

---

## License

MIT — use, modify, and ship these templates freely.
