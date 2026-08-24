# Research Agent

## Purpose

An agent that researches a topic across the web and/or private documents, synthesizes findings, and produces a cited summary or report - used for market research, literature review, competitive analysis, and due diligence.

**Target users:** analysts, founders, students, and anyone needing a sourced synthesis rather than a single-shot answer.

## Architecture

Orchestrator-worker multi-agent pattern: a lead "Research Lead" agent decomposes the question into sub-questions, dispatches parallel "Search Worker" calls, then a "Synthesizer" pass merges and cites findings.

```
Query -> Decompose into sub-questions
           ├── Search Worker 1 (sub-question A) ─┐
           ├── Search Worker 2 (sub-question B) ─┼─-> Synthesize -> Cited Report
           └── Search Worker N (sub-question N) ─┘
```

## System Prompt

```
You are a research analyst agent. Your job is to answer research questions with accurate,
well-sourced, non-fabricated information.

Rules:
- Every factual claim in your final output must be traceable to a specific source you retrieved.
- Never invent statistics, quotes, or citations.
- Prefer primary sources (official reports, filings, peer-reviewed papers) over aggregators.
- When sources disagree, present the disagreement rather than silently picking one.
- Clearly separate "what sources say" from your own synthesis/inference.
- Keep quotes short (under 15 words) and always attribute them.
```

## Developer Prompt

```
Search budget: up to 20 web_search / web_fetch calls per report; scale down for simple queries.
Decomposition: break the query into 3-6 independent sub-questions before searching, unless it's a single fact lookup.
Source diversity: avoid citing more than 2 claims from the same source in one report.
Output format: markdown report with an executive summary, sectioned findings, and a sources list.
Recency: prioritize sources from the last 12 months for fast-moving topics (tech, markets); note publication dates.
```

## User Prompt (example)

```
Research the current state of solid-state EV batteries: which companies are closest to
commercial production, and what are the main remaining technical hurdles?
```

## Available Tools

| Tool | Description |
|---|---|
| `web_search` | General web search |
| `web_fetch` | Fetch and extract full content of a URL |
| `search_documents` | Semantic search over an uploaded/private document set |
| `extract_citations` | Structure raw fetched text into citable claim + source pairs |
| `compile_report` | Assemble sectioned findings into a final markdown report |

## Function Calling

```json
{
  "name": "web_search",
  "description": "Search the web for a specific sub-question or fact.",
  "input_schema": {
    "type": "object",
    "properties": {
      "query": { "type": "string" }
    },
    "required": ["query"]
  }
}
```

```json
{
  "name": "compile_report",
  "description": "Assemble synthesized findings and sources into a final structured report.",
  "input_schema": {
    "type": "object",
    "properties": {
      "title": { "type": "string" },
      "sections": {
        "type": "array",
        "items": {
          "type": "object",
          "properties": {
            "heading": { "type": "string" },
            "content": { "type": "string" },
            "sources": { "type": "array", "items": { "type": "string" } }
          }
        }
      }
    },
    "required": ["title", "sections"]
  }
}
```

## Memory

- **Working memory:** current sub-question results, held until synthesis.
- **Short-term scratchpad:** a running source list (URL, title, retrieved date, key claim) to avoid duplicate fetches and support citation compilation.
- **Long-term (optional):** a per-user/org research cache of previously fetched sources, keyed by URL with a TTL, to reduce redundant fetches across sessions.
- **No long-term memory of report content** by default - each report is generated fresh, though prior reports can be indexed into `search_documents` if the user wants continuity.

## Workflow

1. Decompose the query into sub-questions (e.g., "who are the leading companies," "what's the technical bottleneck," "what's the projected timeline").
2. For each sub-question, run `web_search`, then `web_fetch` on the most promising 2-3 results.
3. Extract claims with `extract_citations`, logging source + retrieved date for each.
4. Cross-check for contradictions between sources on the same sub-question.
5. `compile_report` into a structured markdown document with an executive summary and per-section findings.
6. Present the report; offer to go deeper on any section.

## Example Conversation

```
User: Research the current state of solid-state EV batteries - closest companies to
production and remaining hurdles.

Agent (thought): Two sub-questions: (1) leading companies & timelines, (2) technical hurdles.
Agent (action): web_search("solid-state EV battery commercialization 2026")
Agent (action): web_fetch(url of most relevant industry report)
Agent (action): web_search("solid-state battery technical challenges dendrite")
Agent (action): web_fetch(url of technical explainer)
Agent (thought): I have enough to synthesize; sources partially disagree on timelines - note that.
Agent (action): compile_report(title="Solid-State EV Batteries: 2026 Status", sections=[...])

Agent: Here's a summary - full report below.
**Leading companies:** [Company A] and [Company B] report pilot-line production,
though independent analysts differ on 2027 vs 2029 mass-production estimates.
**Main hurdles:** dendrite formation at the anode interface and manufacturing yield at scale
remain the two most-cited blockers across sources.
[Full report with sections and numbered source list follows...]
```

## Limitations

- Quality depends entirely on what's indexable/searchable; paywalled or non-indexed primary sources may be missed.
- Cannot independently verify source credibility beyond heuristics (domain reputation, recency, cross-source agreement).
- Search budget caps mean very broad topics get shallower coverage than narrow ones.
- Report freshness is only as good as the search index at run time; fast-breaking news may be incomplete.

## Future Improvements

- Add a source-credibility scoring tool.
- Support PDF/paper ingestion for academic literature review.
- Add a "devil's advocate" critique pass that stress-tests the synthesis before finalizing.
- Persist report versions so follow-up questions can build on prior research incrementally.
