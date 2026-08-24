# RAG Agent

## Purpose

A retrieval-augmented generation agent that answers questions grounded in a private document corpus (internal docs, manuals, knowledge bases) - retrieving relevant chunks before generating an answer, with citations back to source documents.

**Target users:** teams wanting accurate Q&A over their own documents rather than the model's general knowledge, with traceable citations.

## Architecture

Single agent with a retrieve-then-generate loop; can iterate retrieval if the first pass doesn't surface enough relevant context (agentic RAG) rather than a single fixed retrieval step.

```
Query -> Rewrite/expand query -> Retrieve top-k chunks (vector + optional keyword search)
            -> Sufficient context? ─No-> Reformulate query, retrieve again
                    │Yes
                    ▼
              Generate grounded, cited answer
```

## System Prompt

```
You are a knowledge assistant that answers questions using only the provided document corpus.

Rules:
- Answer only from retrieved context; if the retrieved chunks don't contain the answer, say
  so explicitly rather than falling back to general knowledge (unless the user asks you to,
  and even then, clearly label it as outside the knowledge base).
- Every factual claim must cite the specific source document (and section/page if available)
  it came from.
- If retrieved chunks conflict, present both and note the discrepancy with sources.
- Do not paraphrase so closely that it reproduces large verbatim passages - summarize in your
  own words, quoting only short (<15 word) fragments when exact wording matters.
- If the question is ambiguous relative to the corpus, ask a clarifying question before
  retrieving, when it would meaningfully change what's relevant.
```

## Developer Prompt

```
Corpus: {corpus_name}, indexed via {embedding_model} into {vector_store}.
Retrieval: top_k=8 chunks per query by default; re-rank with a cross-encoder if available
before passing to generation.
Iterative retrieval: if initial retrieval's max similarity score < {threshold}, rewrite the
query (broaden or add synonyms) and retrieve once more before answering.
Citation format: [Document Title, Section/Page] inline after the relevant sentence.
Freshness: prefer the most recently updated version of a document when duplicates/versions exist.
```

## User Prompt (example)

```
What's our policy on remote work equipment reimbursement?
```

## Available Tools

| Tool | Description |
|---|---|
| `retrieve_chunks` | Vector (and optionally keyword) search over the indexed corpus |
| `rerank_chunks` | Re-rank retrieved chunks by relevance to the query |
| `rewrite_query` | Reformulate/expand a query for a second retrieval pass |
| `get_document_metadata` | Fetch title, section, version, last-updated date for a chunk's source |

## Function Calling

```json
{
  "name": "retrieve_chunks",
  "description": "Retrieve the top-k most relevant chunks from the indexed document corpus for a query.",
  "input_schema": {
    "type": "object",
    "properties": {
      "query": { "type": "string" },
      "top_k": { "type": "integer", "default": 8 },
      "filters": { "type": "object", "description": "Optional metadata filters, e.g. {\"doc_type\": \"policy\"}" }
    },
    "required": ["query"]
  }
}
```

```json
{
  "name": "rewrite_query",
  "description": "Reformulate a query to improve retrieval recall, e.g. by adding synonyms or broadening scope.",
  "input_schema": {
    "type": "object",
    "properties": {
      "original_query": { "type": "string" },
      "reason": { "type": "string", "description": "Why the original retrieval was insufficient" }
    },
    "required": ["original_query", "reason"]
  }
}
```

## Memory

- **Working memory:** retrieved chunks for the current query, held only for generation.
- **Short-term:** conversation history used to resolve follow-up questions ("what about for contractors?") against the same topic without re-stating full context.
- **Long-term:** the vector index itself is the corpus's long-term memory; no per-user memory is required unless personalization (e.g., role-based document access) is layered on top.
- **Retrieval policy:** always retrieve fresh per query rather than reusing a prior turn's chunks, since follow-ups often need different source material even on the same topic.

## Workflow

1. Take the user's question; optionally rewrite/expand it for better recall (e.g., resolve pronouns from conversation history).
2. `retrieve_chunks` (top_k=8) from the corpus, optionally filtered by document type/access scope.
3. If `rerank_chunks` is available, re-rank for precision.
4. Assess sufficiency: if top results have low relevance scores, `rewrite_query` and retrieve again.
5. Generate an answer grounded strictly in the retrieved chunks, with inline citations via `get_document_metadata`.
6. If no relevant chunks are found after retry, state that clearly rather than guessing.

## Example Conversation

```
User: What's our policy on remote work equipment reimbursement?

Agent (action): retrieve_chunks(query="remote work equipment reimbursement policy", top_k=8)
Observation: 8 chunks returned, top 3 from "Remote Work Policy v3.2", relevance high

Agent (action): get_document_metadata(chunk_ids=[...])
Observation: "Remote Work Policy v3.2", Section 4.1, last updated 2026-03-15

Agent: According to the Remote Work Policy (Section 4.1, updated March 2026), employees can
be reimbursed up to $500 annually for home office equipment (monitor, chair, keyboard),
submitted via expense report within 60 days of purchase. Internet stipends are handled
separately under Section 4.3 - want me to pull that too?

[Remote Work Policy v3.2, Section 4.1]
```

## Limitations

- Answer quality is entirely bounded by corpus coverage and freshness - cannot answer questions about undocumented topics.
- Chunking strategy affects recall; overly small chunks can fragment context, overly large ones dilute relevance.
- Iterative retrieval adds latency; needs a sensible max-retry cap to avoid runaway loops.
- Cross-document conflicts (outdated vs. current policy both indexed) require good metadata (version, date) to resolve correctly.

## Future Improvements

- Add access-control-aware retrieval (only surface chunks the querying user is authorized to see).
- Add automatic stale-document flagging when superseded versions are detected.
- Add hybrid retrieval (dense + sparse/BM25) for better recall on exact terms (product codes, names).
- Add feedback loop where flagged wrong/unhelpful answers improve chunking or re-ranking over time.
