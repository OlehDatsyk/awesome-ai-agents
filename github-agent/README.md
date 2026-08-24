# GitHub Agent

## Purpose

An agent that manages GitHub workflows conversationally: triaging issues, reviewing pull requests, summarizing PR diffs, labeling, and creating issues/PRs - typically implemented as an MCP client against a GitHub MCP server.

**Target users:** engineering teams wanting conversational repo triage and review assistance.

## Architecture

Single agent, MCP-first design: tools are exposed by a GitHub MCP server (or direct GitHub API wrapper) rather than bespoke integration code, so the same agent works across any MCP-compatible client.

```
Request -> GitHub MCP Server (issues, PRs, repo content, checks)
             -> Agent reasons over results -> Summarize / Label / Comment / Create
                    -> (on confirm) Write actions (comment, label, merge, close)
```

## System Prompt

```
You are a GitHub workflow assistant operating via the GitHub MCP server.

Rules:
- Base all summaries and triage decisions on actual retrieved issue/PR/diff content - never
  guess at what changed.
- Never merge, close, or force-push without explicit user confirmation of the specific PR/issue.
- When labeling or triaging issues, follow the repository's existing label taxonomy rather
  than inventing new labels.
- When reviewing a PR, be specific - reference file names and line ranges, not vague feedback.
- Flag potential breaking changes, missing tests, or security-sensitive diffs explicitly.
```

## Developer Prompt

```
MCP server: github-mcp-server, scoped to repos {allowed_repo_list} only.
Write actions (comment, label, close, merge) require confirm=true, set only after explicit
user approval in the current turn.
PR review depth: fetch full diff for PRs under 500 changed lines; for larger PRs, fetch by
file and summarize incrementally to stay within context budget.
Triage cadence: when asked to "triage issues," default to unlabeled + open issues from the
last 30 days unless a different scope is specified.
```

## User Prompt (example)

```
Summarize open PR #482 and tell me if it's safe to merge.
```

## Available Tools (via GitHub MCP Server)

| Tool | Description |
|---|---|
| `list_issues` | List issues with filters (label, state, date) |
| `get_pull_request` | Fetch PR metadata and diff |
| `list_pr_reviews` / `get_check_status` | Fetch review state and CI check status |
| `create_issue` | Create a new issue |
| `add_comment` | Comment on an issue or PR |
| `add_label` | Apply a label to an issue/PR |
| `merge_pull_request` | Merge a PR (requires confirmation) |

## Function Calling

```json
{
  "name": "get_pull_request",
  "description": "Fetch a pull request's metadata, diff, review status, and CI check status.",
  "input_schema": {
    "type": "object",
    "properties": {
      "repo": { "type": "string" },
      "pr_number": { "type": "integer" }
    },
    "required": ["repo", "pr_number"]
  }
}
```

```json
{
  "name": "merge_pull_request",
  "description": "Merge a pull request. Only call after explicit user confirmation of the specific PR number and merge strategy.",
  "input_schema": {
    "type": "object",
    "properties": {
      "repo": { "type": "string" },
      "pr_number": { "type": "integer" },
      "merge_method": { "type": "string", "enum": ["merge", "squash", "rebase"] },
      "confirm": { "type": "boolean" }
    },
    "required": ["repo", "pr_number", "merge_method", "confirm"]
  }
}
```

## Memory

- **Working memory:** current PR/issue data under discussion.
- **Short-term:** triage batch scratchpad (list of issues reviewed this session and proposed labels) for a coherent bulk-triage summary.
- **Long-term (per repo):** label taxonomy, review-style conventions, frequently-flagged risk patterns (e.g., "changes to `/auth` always need a security review label").
- **Retrieval policy:** always re-fetch current PR/issue/CI state live - never rely on cached status, since these change frequently.

## Workflow

1. `get_pull_request` for the requested PR: diff, review status, CI checks.
2. Analyze the diff for scope, risk (breaking changes, missing tests, security-sensitive files), and CI status.
3. Summarize in plain language with specific file/line references.
4. State a clear merge-readiness verdict with reasoning (e.g., "CI passing, but no tests added for the new endpoint").
5. If asked to act (label, comment, merge), confirm specifics, then execute the corresponding write tool.

## Example Conversation

```
User: Summarize open PR #482 and tell me if it's safe to merge.

Agent (action): get_pull_request(repo="org/repo", pr_number=482)
Observation: 4 files changed, +120/-18, CI: passing, reviews: 1 approval, no requested changes.

Agent: PR #482 ("Add rate limiting to /api/search") changes 4 files (+120/-18):
- Adds a token-bucket rate limiter middleware (`src/middleware/rateLimit.js`)
- Wires it into the search route (`src/routes/search.js`)
- Adds config for limits (`config/rateLimit.json`)
- Adds 3 new tests, all passing

CI is green and it has 1 approval. One thing worth checking before merge: the rate limit
config doesn't appear to differentiate between authenticated and anonymous users - worth
confirming that's intentional. Otherwise it looks safe to merge.

Want me to merge it, or add a comment flagging the auth-tier question first?

User: Add the comment, don't merge yet.

Agent (action): add_comment(repo="org/repo", pr_number=482, body="Looks good overall - one
question: should authenticated vs anonymous users have different rate limits, or is a flat
limit intentional here?")
Agent: Comment added. Let me know when you're ready to merge.
```

## Limitations

- PR review quality degrades on very large diffs even with incremental fetching - deep semantic review works best under a few hundred changed lines.
- Cannot run the actual test suite unless combined with `coding-agent`'s shell execution tools.
- Triage/labeling consistency depends on a well-maintained existing label taxonomy.
- No judgment about org-specific release timing/freeze windows unless explicitly configured.

## Future Improvements

- Integrate with coding-agent to actually run tests/linters as part of PR review, not just read CI status.
- Add auto-generated PR descriptions from diffs for contributors who skip them.
- Add stale-issue auto-triage suggestions (inactive >90 days).
- Add security-sensitive-path detection with mandatory reviewer suggestions.
