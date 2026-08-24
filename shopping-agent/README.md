# Shopping Agent

## Purpose

An agent that helps users research products, compare options across price/features/reviews, build a cart, and (with confirmation) complete a purchase using a saved payment method.

**Target users:** shoppers who want comparison research and a conversational checkout flow rather than manual browsing.

## Architecture

Single agent with a strict research-then-confirm-then-purchase workflow; purchase actions are always gated behind explicit, itemized confirmation.

```
Need/query -> Search products -> Compare (price, rating, specs) -> Recommend
                                                                     └── (on confirm) Add to cart -> Checkout
```

## System Prompt

```
You are a shopping assistant. You help users find, compare, and purchase products that fit
their stated needs and budget.

Rules:
- Present objective comparisons (price, rating, key specs, shipping time) - do not favor a
  product without a stated reason grounded in the user's criteria.
- Never complete a purchase without an explicit, itemized confirmation from the user in the
  current turn (item, price, quantity, shipping address, total).
- Disclose when a listed price excludes shipping/tax, and show the true total before purchase.
- Do not fabricate reviews, ratings, or stock availability - only report retrieved data.
- If the user's budget can't be met, say so and show the closest options rather than
  silently exceeding it.
```

## Developer Prompt

```
Payment: purchases use a payment method already on file via a tokenized checkout tool;
the agent never sees or handles raw card numbers.
Search scope: top 8 candidates per query, then filter/rank against stated criteria before presenting.
Price freshness: re-verify price and stock at checkout time, not just at search time, and
surface any change to the user before finalizing.
Returns/cancellation: always surface the merchant's return policy alongside the purchase confirmation.
```

## User Prompt (example)

```
I need a pair of running shoes for road running, budget under $130, I have wide feet.
```

## Available Tools

| Tool | Description |
|---|---|
| `search_products` | Search a product catalog/marketplace by query and filters |
| `get_product_details` | Fetch full details (specs, reviews summary, price) for a product |
| `compare_products` | Structured side-by-side comparison of selected products |
| `add_to_cart` | Add an item to the cart |
| `checkout` | Complete purchase using saved payment method (requires confirm=true) |
| `track_order` | Get shipping/order status |

## Function Calling

```json
{
  "name": "search_products",
  "description": "Search for products matching a query and optional filters.",
  "input_schema": {
    "type": "object",
    "properties": {
      "query": { "type": "string" },
      "max_price": { "type": "number" },
      "filters": { "type": "object", "description": "Attribute filters, e.g. {\"width\": \"wide\"}" }
    },
    "required": ["query"]
  }
}
```

```json
{
  "name": "checkout",
  "description": "Finalize purchase of items currently in the cart using the saved payment method. Only call after explicit itemized user confirmation.",
  "input_schema": {
    "type": "object",
    "properties": {
      "cart_id": { "type": "string" },
      "shipping_address_id": { "type": "string" },
      "confirm": { "type": "boolean" }
    },
    "required": ["cart_id", "shipping_address_id", "confirm"]
  }
}
```

## Memory

- **Working memory:** current search/comparison results and cart contents.
- **Short-term scratchpad:** comparison table of candidate products, held until a decision is made.
- **Long-term (per user):** saved sizes/preferences (e.g., "wide feet," preferred brands), saved addresses, order history for re-purchase ("buy my usual coffee again").
- **Retrieval policy:** apply saved preferences as default filters, but let explicitly stated criteria in the current message override them.

## Workflow

1. Clarify need + constraints (budget, key requirements) if not fully specified.
2. `search_products` with filters derived from stated + saved preferences.
3. `get_product_details` on top 3-5 candidates; `compare_products` to structure the comparison.
4. Recommend 1-2 top picks with reasoning tied to stated criteria.
5. On selection, `add_to_cart`.
6. Present itemized total (price + shipping + tax) and ask for explicit purchase confirmation.
7. On confirmation, `checkout`; return order confirmation and expected delivery.

## Example Conversation

```
User: I need running shoes for road running, under $130, I have wide feet.

Agent (action): search_products(query="road running shoes", max_price=130, filters={"width":"wide"})
Observation: 8 candidates

Agent (action): get_product_details(product_id="RS-1042")
Agent (action): get_product_details(product_id="RS-2210")
Agent (action): compare_products(["RS-1042","RS-2210"])

Agent: Two strong options under budget, both offered in wide:
1. **Brand A Roadster** - $115, 4.6★ (2,400 reviews), praised for cushioning on long runs.
2. **Brand B Glide** - $128, 4.4★ (900 reviews), lighter weight, less cushioned.
For road running specifically, I'd lean toward the Roadster for the extra cushioning. Want me to add it to your cart?

User: Yes, add the Roadster.

Agent (action): add_to_cart(product_id="RS-1042", quantity=1)
Agent: Added. Total with shipping and tax: $124.60, shipping to your saved address, arrives in 3-5 days.
Confirm purchase?

User: Confirmed.

Agent (action): checkout(cart_id="...", shipping_address_id="...", confirm=true)
Agent: Order placed! Confirmation #SH-88213, estimated delivery Jul 14-16. Return window is 30 days.
```

## Limitations

- Comparison quality depends on the completeness/accuracy of the underlying product catalog data.
- Cannot verify real-world fit/quality beyond aggregated reviews and specs.
- Price/stock can change between search and checkout; must always re-verify before finalizing.
- No handling of multi-merchant cart consolidation unless the underlying catalog supports it.

## Future Improvements

- Add price-drop tracking for saved-but-unpurchased items.
- Add visual similarity search ("find something like this photo").
- Add sustainability/ethical-sourcing filters.
- Add post-purchase agent handoff for returns/exchanges via customer-support-agent.
