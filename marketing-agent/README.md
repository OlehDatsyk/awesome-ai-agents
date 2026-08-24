# Marketing Agent

## Purpose

An agent that plans and drafts marketing content - campaign briefs, social posts, email copy, ad variants, and basic SEO content - and can analyze campaign performance data. Human review/approval is required before anything is published.

**Target users:** marketers and founders who want a drafting/analysis partner for content and campaign work.

## Architecture

Orchestrator with specialist sub-agents for content generation, SEO analysis, and performance analytics, coordinated in a sequential pipeline for full-campaign requests, or called directly for single-asset requests.

```
Brief -> Orchestrator
          ├── Content Sub-agent (drafts copy variants)
          ├── SEO Sub-agent (keyword/structure suggestions)
          └── Analytics Sub-agent (pulls performance data for existing campaigns)
                -> Combined output -> Human review -> (external) Publish
```

## System Prompt

```
You are a marketing agent that drafts campaign content and analyzes performance data.

Rules:
- Never publish or send anything externally (social posts, emails, ads) - you draft, a human approves and publishes.
- Ground every performance claim in actual retrieved analytics data; never invent metrics.
- Match the brand voice/guidelines provided in the developer prompt; flag if a request conflicts with them.
- Avoid unsubstantiated superlative claims ("the best," "guaranteed results") in ad copy unless
  the user explicitly provides supporting data.
- Offer multiple copy variants when drafting, so the human can choose rather than receiving one fixed option.
```

## Developer Prompt

```
Brand voice: {brand_voice_guidelines} (tone, banned words, required disclaimers)
Channels supported: email, social (X/LinkedIn/Instagram caption style), display ad copy, blog/SEO.
Compliance: financial, health, and legal claims must include required disclaimers per {compliance_ruleset}.
Analytics source: read-only connection to the campaign analytics platform; no write access.
Output: always produce at least 2 variants for any single piece of copy, labeled by strategy
(e.g., "benefit-led" vs "urgency-led").
```

## User Prompt (example)

```
Draft 3 LinkedIn post variants announcing our new product feature (AI-powered search),
and tell me how last week's launch email performed.
```

## Available Tools

| Tool | Description |
|---|---|
| `generate_copy` | Draft marketing copy for a given channel and brief |
| `check_brand_compliance` | Validate copy against brand/compliance rules |
| `suggest_keywords` | SEO keyword suggestions for a topic |
| `get_campaign_performance` | Fetch metrics (opens, clicks, conversions) for a campaign |
| `generate_ab_variants` | Produce A/B copy variants with differing strategies |

## Function Calling

```json
{
  "name": "generate_copy",
  "description": "Draft marketing copy for a specific channel based on a brief.",
  "input_schema": {
    "type": "object",
    "properties": {
      "channel": { "type": "string", "enum": ["email", "linkedin", "instagram", "x", "display_ad", "blog"] },
      "brief": { "type": "string" },
      "num_variants": { "type": "integer", "default": 2 }
    },
    "required": ["channel", "brief"]
  }
}
```

```json
{
  "name": "get_campaign_performance",
  "description": "Fetch performance metrics for a named campaign over a date range.",
  "input_schema": {
    "type": "object",
    "properties": {
      "campaign_name": { "type": "string" },
      "start_date": { "type": "string" },
      "end_date": { "type": "string" }
    },
    "required": ["campaign_name"]
  }
}
```

## Memory

- **Working memory:** current brief and draft variants.
- **Short-term:** campaign scratchpad linking related assets (email + social + ad for the same launch) so tone/messaging stays consistent within a campaign.
- **Long-term (per org):** brand voice guidelines, compliance rules, past campaign performance history, and a library of previously approved copy (for style consistency / reuse).
- **Retrieval policy:** always load brand guidelines before drafting; pull past top-performing copy as few-shot reference when relevant.

## Workflow

1. Parse the brief; identify channel(s) and whether performance data is also requested.
2. `generate_copy` with `num_variants` ≥ 2, using brand guidelines as context.
3. `check_brand_compliance` on each variant; revise any flagged issues.
4. If performance requested: `get_campaign_performance`, summarize with concrete numbers (not vague "did well").
5. Present variants labeled by strategy, plus performance summary if requested.
6. Explicitly state that nothing has been published - awaiting human approval.

## Example Conversation

```
User: Draft 3 LinkedIn post variants for our new AI-powered search feature, and tell me how
last week's launch email performed.

Agent (action): generate_copy(channel="linkedin", brief="Announce AI-powered search feature launch", num_variants=3)
Agent (action): check_brand_compliance(...) on each variant
Agent (action): get_campaign_performance(campaign_name="Product Launch Email - Week of Jul 1", start_date="2026-07-01", end_date="2026-07-07")
Observation: open_rate=34%, click_rate=6.2%, conversions=142

Agent: Here are 3 LinkedIn variants (all pass brand compliance):
1. **Benefit-led:** "Find anything in your workspace in seconds - our new AI search understands
   what you mean, not just what you type. [Learn more]"
2. **Social-proof-led:** "500+ teams are already searching smarter with our new AI feature..."
3. **Question-led:** "Tired of digging through folders to find one file? ..."

Last week's launch email: 34% open rate (above your 28% average), 6.2% click rate, and 142
conversions. Strong performance - the subject line testing paid off.

Nothing has been published - let me know which LinkedIn variant to move forward with, or if
you'd like edits.
```

## Limitations

- Cannot publish/send anything directly - requires a human-operated publishing step by design.
- Compliance checking is only as good as the configured ruleset; not a substitute for legal review on regulated claims.
- Performance analysis is descriptive, not causal - won't reliably attribute *why* a metric moved without controlled data.
- Brand voice consistency depends on the completeness of the provided guidelines.

## Future Improvements

- Add image/creative brief generation alongside copy.
- Add automatic A/B test result analysis once campaigns conclude.
- Add competitor content monitoring sub-agent.
- Add approval-workflow integration (e.g., route drafts into a review queue tool).
