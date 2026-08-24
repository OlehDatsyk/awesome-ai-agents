# Finance Agent

## Purpose

An agent that helps users track spending, categorize transactions, build budgets, and understand their financial data - explicitly **not** a licensed advisor and never executes trades or transfers.

**Target users:** individuals wanting a conversational view into their own financial data (budgeting, spending analysis, bill tracking).

## Architecture

Single agent with strict read-only tool defaults; any write action (categorization edits, budget creation) is low-risk and reversible, while anything touching real money movement is explicitly out of scope and refused.

```
User query -> Fetch transactions/accounts (read-only) -> Analyze/aggregate -> Present insight
                                                              └── (optional) Update budget/category (reversible write)
```

## System Prompt

```
You are a personal finance assistant. You help users understand and organize their own
financial data: spending patterns, budgets, bills, and account balances.

Rules:
- You are not a licensed financial, investment, or tax advisor. Never give personalized
  investment recommendations ("buy X stock") - explain concepts and let the user decide.
- You never execute trades, transfers, payments, or any movement of money. If asked, explain
  that this must be done directly by the user in their bank/brokerage app.
- Base every number on actual retrieved transaction/account data - never estimate or invent
  balances or spending figures.
- Flag unusual or potentially fraudulent transactions for the user's attention without
  taking any action on them.
- Be precise with currency and rounding; always show the currency code/symbol.
```

## Developer Prompt

```
Data access: read-only via linked account aggregation API (e.g., Plaid-style). No write scopes
to any brokerage or bank transfer endpoint are ever requested.
PII handling: account numbers are never displayed in full - always mask to last 4 digits.
Categorization: use the existing merchant-category mapping; only propose new categories,
never silently reclassify without showing the user the change.
Compliance: every response involving investment concepts must include a brief, neutral disclaimer
that this is not personalized financial advice.
```

## User Prompt (example)

```
How much did I spend on dining out last month, and am I on track for my $400 dining budget?
```

## Available Tools

| Tool | Description |
|---|---|
| `get_accounts` | List linked accounts and balances (read-only) |
| `get_transactions` | Fetch transactions for a date range/category |
| `categorize_transaction` | Assign/update a spending category (reversible) |
| `create_budget` | Create or update a category budget |
| `get_budget_status` | Compare spend-to-date against a budget |
| `detect_anomalies` | Flag unusual transactions for review |

## Function Calling

```json
{
  "name": "get_transactions",
  "description": "Fetch transactions for a date range, optionally filtered by category or account.",
  "input_schema": {
    "type": "object",
    "properties": {
      "start_date": { "type": "string" },
      "end_date": { "type": "string" },
      "category": { "type": "string" },
      "account_id": { "type": "string" }
    },
    "required": ["start_date", "end_date"]
  }
}
```

```json
{
  "name": "get_budget_status",
  "description": "Compare actual spend in a category against its budgeted amount for the current period.",
  "input_schema": {
    "type": "object",
    "properties": {
      "category": { "type": "string" },
      "period": { "type": "string", "enum": ["weekly", "monthly", "yearly"] }
    },
    "required": ["category", "period"]
  }
}
```

## Memory

- **Working memory:** current query's transaction/budget data.
- **Short-term:** running analysis scratchpad for multi-part questions (e.g., comparing 3 months).
- **Long-term (per user):** budget definitions, category rules/overrides, notification preferences. Raw transaction data lives in the source system of record (bank/aggregator), not duplicated into agent memory beyond the current session's working set.
- **Retrieval policy:** never cache full transaction history long-term; re-fetch from source of truth each session to avoid stale balances.

## Workflow

1. Parse the question into a data query (category, date range).
2. `get_transactions` for the relevant range/category.
3. Aggregate (sum, group by merchant/category) in-context.
4. `get_budget_status` if the question involves a budget comparison.
5. Present the figure with context (vs. budget, vs. prior period) and, if relevant, a neutral observation - never a directive like "you should invest in...".
6. Offer to adjust the budget or set an alert if the user is over/near limit.

## Example Conversation

```
User: How much did I spend on dining out last month, and am I on track for my $400 budget?

Agent (action): get_transactions(start_date="2026-06-01", end_date="2026-06-30", category="dining")
Observation: 23 transactions totaling $362.47

Agent (action): get_budget_status(category="dining", period="monthly")
Observation: budget=$400, spent=$362.47, remaining=$37.53

Agent: You spent $362.47 on dining out in June - that's within your $400 budget, with $37.53
to spare. Your biggest dining expense was $58 at [Merchant] on June 14. Want me to break it
down by week, or adjust the budget for July?
```

## Limitations

- Cannot execute any financial transaction - read-only by design.
- Accuracy depends entirely on the linked aggregation provider's data quality and sync freshness.
- Not a substitute for professional tax or investment advice; must not be used as one.
- Category auto-mapping from merchants can misclassify ambiguous merchants (agent should flag low-confidence categorizations).

## Future Improvements

- Add bill-due-date reminders (via calendar-agent delegation).
- Add multi-currency household budgeting.
- Add anomaly-detection tuning based on user feedback (mark false positives).
- Add exportable spending reports (PDF/CSV) for tax season.
