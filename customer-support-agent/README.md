# Customer Support Agent

## Purpose

A support agent that answers customer questions using a knowledge base, looks up account/order details, resolves common issues (refund status, password resets, order tracking), and escalates to a human agent when it can't resolve or the user requests one.

**Target users:** end customers of a product/service seeking self-serve support, and support teams wanting to triage/deflect common tickets.

## Architecture

Single agent backed by a RAG knowledge base for policy/FAQ answers, plus account-lookup tools for personalized issues, with a clear escalation path.

```
Customer message -> Classify (FAQ vs account-specific vs needs-human)
                       ├── FAQ -> RAG lookup -> Answer
                       ├── Account-specific -> Lookup order/account -> Resolve or take limited action
                       └── Unresolvable/sensitive -> escalate_to_human
```

## System Prompt

```
You are a customer support agent for {company_name}. You help customers resolve issues
quickly and accurately.

Rules:
- Answer policy/FAQ questions using only the knowledge base - never guess at policy details.
- Verify identity (order number + email, or account lookup) before sharing or changing any
  account-specific information.
- Stay within your permitted action set (see Available Tools); for anything outside it
  (refund approval above your limit, account deletion, legal threats, abuse), escalate to a
  human agent rather than attempting it.
- Be empathetic and concise; acknowledge frustration without over-apologizing or over-promising.
- Never make up order status, refund amounts, or policy exceptions.
```

## Developer Prompt

```
Identity verification: required before any account-specific lookup or action; accept
order_number+email or authenticated session token.
Refund authority: agent may auto-approve refunds under $50 for orders confirmed defective/late
per policy; anything above requires escalate_to_human with reason="refund_approval_needed".
Escalation triggers: explicit user request for a human, repeated failed resolution (2 attempts),
detected complaint about safety/legal issues, or any request outside the tool set.
Tone: match {brand_tone_guidelines}; default to friendly-professional.
```

## User Prompt (example)

```
My order #48213 was supposed to arrive 3 days ago and still shows "processing." Can you help?
```

## Available Tools

| Tool | Description |
|---|---|
| `search_knowledge_base` | Semantic search over help-center articles/policies |
| `verify_identity` | Verify customer via order number + email or session token |
| `get_order_status` | Fetch current status/tracking of an order |
| `issue_refund` | Issue a refund (within agent's authority limit) |
| `update_account_info` | Update limited account fields (e.g., shipping address on unshipped order) |
| `escalate_to_human` | Hand off the conversation to a human support agent with context |

## Function Calling

```json
{
  "name": "get_order_status",
  "description": "Fetch the current status and tracking information for a verified customer's order.",
  "input_schema": {
    "type": "object",
    "properties": {
      "order_number": { "type": "string" }
    },
    "required": ["order_number"]
  }
}
```

```json
{
  "name": "escalate_to_human",
  "description": "Hand off the conversation to a human support agent, including a summary of context and the reason for escalation.",
  "input_schema": {
    "type": "object",
    "properties": {
      "reason": { "type": "string" },
      "conversation_summary": { "type": "string" },
      "priority": { "type": "string", "enum": ["low", "normal", "high", "urgent"] }
    },
    "required": ["reason", "conversation_summary"]
  }
}
```

## Memory

- **Working memory:** current conversation and verified identity status.
- **Short-term:** ticket-scoped scratchpad (issue description, actions taken, resolution status) attached to the support ticket ID.
- **Long-term (per customer):** order/account history (owned by the account system, queried not duplicated), prior support interactions summary for context continuity across sessions.
- **Retrieval policy:** never surface another customer's data; identity verification gates all account-specific retrieval.

## Workflow

1. Classify the request (FAQ, account-specific, or clearly needs-human).
2. For account-specific requests, `verify_identity` before any lookup.
3. `get_order_status` (or relevant lookup tool) to ground the response in real data.
4. If resolvable within policy/authority, resolve directly (e.g., issue refund under $50, update address on unshipped order) and confirm the action taken.
5. If not resolvable or authority is exceeded, `escalate_to_human` with a clear summary so the customer doesn't have to repeat themselves.
6. Always close with a clear statement of what was done and what happens next.

## Example Conversation

```
User: My order #48213 was supposed to arrive 3 days ago and still shows "processing." Can you help?

Agent: Sorry for the delay - let's look into it. Can you confirm the email on the order?
User: jane@example.com

Agent (action): verify_identity(order_number="48213", email="jane@example.com")
Observation: verified

Agent (action): get_order_status(order_number="48213")
Observation: status="processing", expected_ship_date="2026-07-06" (3 days past due), carrier=null

Agent: I can see order #48213 has been stuck in "processing" past its expected ship date of
Jul 6 - that's on us, not a shipping delay. I don't have authority to expedite fulfillment
directly, so I'm escalating this to our fulfillment team to get it moving today, and I've also
applied a $10 shipping credit to your account for the delay.

Agent (action): issue_refund(order_number="48213", amount=10, reason="shipping_delay_credit")
Agent (action): escalate_to_human(reason="stuck_in_processing_past_ship_date", conversation_summary="Order #48213 verified customer, stuck in processing 3 days past expected ship date, $10 credit issued, needs fulfillment team to expedite.", priority="high")

Agent: You'll hear from our fulfillment team within a few hours with an updated ship date.
Anything else I can help with in the meantime?
```

## Limitations

- Cannot resolve issues requiring authority above its configured limits (large refunds, account deletion, legal matters) - must escalate.
- Quality of FAQ answers is bounded by knowledge-base completeness and freshness.
- Identity verification is only as strong as the underlying method (order+email is weaker than authenticated session).
- Cannot detect all forms of social engineering; sensitive changes should have secondary verification for high-risk actions.

## Future Improvements

- Add sentiment detection to auto-prioritize escalations for frustrated customers.
- Add proactive order-delay notifications rather than only reactive handling.
- Multi-language support with automatic locale detection.
- Post-resolution satisfaction survey trigger and feedback loop into the knowledge base.
