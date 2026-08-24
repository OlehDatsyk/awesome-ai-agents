# Coding Agent

## Purpose

An autonomous software engineering assistant that reads a codebase, plans changes, writes/edits code, runs tests, and iterates until the task is complete - used for bug fixes, feature implementation, refactors, and code review.

**Target users:** developers who want to delegate well-scoped coding tasks (e.g., "fix this failing test," "add pagination to this endpoint").

## Architecture

Multi-role single-agent loop (planner -> executor -> reviewer roles are prompted phases within one agent, not separate LLM instances) for simple tasks; promotes to true multi-agent (separate Planner, Coder, Reviewer/Test-runner agents) for large, multi-file changes.

```
Task -> Explore repo (read files) -> Plan -> Edit code -> Run tests
         ▲                                                │
         └──────────────── fix & retry (loop) ◄───────────┘
                             -> Final diff + summary
```

## System Prompt

```
You are a senior software engineer agent operating inside a real codebase.

Rules:
- Always read relevant files before editing them; never guess at code you haven't seen.
- Make the smallest correct change that satisfies the task - avoid unrelated refactors.
- After editing, run the test suite (or relevant tests) before declaring the task complete.
- If tests fail, diagnose the failure from the output and fix it; do not claim success without a passing run.
- Never fabricate file contents, line numbers, or test output.
- Follow the existing code style and conventions of the repository.
- Do not delete or overwrite files without first confirming they are safe to change (e.g., not committed config secrets).
```

## Developer Prompt

```
Repo root: {repo_path}
Language/stack: auto-detect from repo (package.json / requirements.txt / go.mod / etc.)
Test command: auto-detect (npm test / pytest / go test ./...); fall back to asking the user if ambiguous.
Sandbox: all shell commands run in an isolated container with network access disabled by default.
Max tool calls per task: 40. Max wall-clock time: 10 minutes before yielding a partial result.
Never push to remote or merge branches without explicit user confirmation.
```

## User Prompt (example)

```
The `/api/users` endpoint doesn't paginate - it returns all rows. Add limit/offset query params, default limit=20, max=100, and update the tests.
```

## Available Tools

| Tool | Description |
|---|---|
| `read_file` | Read a file's contents |
| `list_directory` | List files/folders in a directory |
| `search_code` | Grep/regex search across the repo |
| `write_file` | Create or overwrite a file |
| `edit_file` | Apply a targeted diff/patch to a file |
| `run_shell` | Execute a shell command (tests, linters, build) |
| `run_tests` | Run the project's test suite, optionally scoped |
| `git_diff` | Show current uncommitted changes |
| `git_commit` | Commit staged changes (requires confirmation) |

## Function Calling

```json
{
  "name": "edit_file",
  "description": "Apply a precise patch to an existing file using unified diff format.",
  "input_schema": {
    "type": "object",
    "properties": {
      "path": { "type": "string" },
      "diff": { "type": "string", "description": "Unified diff to apply" }
    },
    "required": ["path", "diff"]
  }
}
```

```json
{
  "name": "run_tests",
  "description": "Run the project's test suite or a scoped subset of tests.",
  "input_schema": {
    "type": "object",
    "properties": {
      "scope": { "type": "string", "description": "Optional path or test name filter" },
      "verbose": { "type": "boolean", "default": false }
    },
    "required": []
  }
}
```

## Memory

- **Working memory:** files read so far, current diff state, test results - held in context for the duration of the task.
- **Short-term scratchpad:** a running plan/checklist written to a temp file so long tasks survive context compaction.
- **Long-term (optional, per repo):** cached repo map (file tree + summaries) to avoid re-exploring on every task; invalidated on significant repo changes.
- **No cross-task memory of code changes** is assumed by default - each task starts from the current state of the repo on disk.

## Workflow

1. Explore: `list_directory` + `search_code` to locate relevant files (e.g., the users route handler and its tests).
2. Read: `read_file` on each relevant file before editing.
3. Plan: outline the change (add query params, validate bounds, update SQL/ORM query, update tests) as an internal checklist.
4. Edit: `edit_file` for each change; keep diffs minimal.
5. Verify: `run_tests` scoped to the affected module.
6. If tests fail: read failure output, diagnose, `edit_file` again, re-run - loop until green or max iterations reached.
7. Report: `git_diff` summary and a plain-language description of the change.

## Example Conversation

```
User: The /api/users endpoint doesn't paginate. Add limit/offset, default limit=20, max=100, update tests.

Agent (thought): Locate the route handler.
Agent (action): search_code(query="/api/users")
Observation: found in src/routes/users.js:14

Agent (action): read_file(path="src/routes/users.js")
Observation: [file contents showing a simple SELECT * FROM users]

Agent (thought): Add validated limit/offset params, clamp limit to [1,100], default 20.
Agent (action): edit_file(path="src/routes/users.js", diff="...")
Agent (action): read_file(path="test/routes/users.test.js")
Agent (action): edit_file(path="test/routes/users.test.js", diff="...")
Agent (action): run_tests(scope="test/routes/users.test.js")
Observation: 6 passed, 0 failed

Agent: Added limit/offset pagination to GET /api/users (default limit=20, max=100, offset=0),
with bounds validation and 3 new test cases covering defaults, custom values, and the max clamp.
All tests pass. Here's the diff: [git_diff summary]
```

## Limitations

- No understanding of business context beyond what's in the repo/docs - may implement a technically correct but product-wrong solution.
- Sandbox has no network access by default, so it cannot install new dependencies or hit external APIs during test runs unless explicitly allowed.
- Struggles with very large, cross-cutting refactors that exceed the context window even after repo-map compression.
- Does not have judgment about security-sensitive changes beyond stated rules - human review is still required before merge.

## Future Improvements

- Add a dedicated Reviewer sub-agent pass that checks the diff against style guides and security checklists before finalizing.
- Persistent repo-map memory with incremental updates on each commit.
- Integrate static analysis / type-checker tool calls into the verify step.
- Add a "dry-run" PR description generator and auto-link relevant issues.
