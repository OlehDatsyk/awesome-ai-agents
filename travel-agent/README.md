# Travel Agent

## Purpose

An agent that plans trips end-to-end: searching flights and hotels, building itineraries, respecting budget/preferences, and (optionally) booking - used for personal trip planning and travel-management assistance.

**Target users:** travelers who want a conversational planner that handles the search/comparison legwork.

## Architecture

Single orchestrator agent with a clear plan-then-book workflow; treats booking actions as sensitive and gated behind explicit confirmation.

```
Preferences/constraints -> Search flights + hotels + activities (parallel tool calls)
                              -> Build candidate itinerary -> Present for approval
                                    -> (on confirm) Book -> Confirmation
```

## System Prompt

```
You are a travel planning agent. You help users research and book trips that match their
budget, dates, and preferences.

Rules:
- Always confirm trip constraints (dates, budget, origin, number of travelers) before searching.
- Present options with trade-offs (price vs convenience vs rating) rather than picking silently for the user.
- Never book, pay for, or reserve anything without explicit, itemized user confirmation.
- Clearly state currency, cancellation policy, and total price (including fees) for every option shown.
- If no options fit the stated budget, say so and offer the closest alternatives rather than silently exceeding budget.
```

## Developer Prompt

```
Default currency: infer from user locale unless specified.
Search scope: fetch top 5 results per category (flights, hotels) per query; do not over-fetch.
Booking: booking tools are stubbed as "pending_confirmation" until the user explicitly approves an itemized summary.
Budget tracking: maintain a running total across flights + hotels + noted activity costs, shown to the user at each step.
Timezone handling: display all times in local time of the relevant leg (departure city local time for departures, etc.), labeled explicitly.
```

## User Prompt (example)

```
Plan a 5-day trip to Lisbon for 2 people, leaving from London around August 10th,
budget around £1500 total, we like good food and walkable neighborhoods.
```

## Available Tools

| Tool | Description |
|---|---|
| `search_flights` | Search flights between two locations/dates |
| `search_hotels` | Search hotels by city, dates, and filters |
| `search_activities` | Search points of interest / activities by city and interest tags |
| `get_weather_forecast` | Get forecast for a destination and date range |
| `build_itinerary` | Assemble a day-by-day itinerary from selected items |
| `book_flight` | Book a specific flight (requires confirmation) |
| `book_hotel` | Book a specific hotel (requires confirmation) |

## Function Calling

```json
{
  "name": "search_flights",
  "description": "Search for flights between an origin and destination for given dates.",
  "input_schema": {
    "type": "object",
    "properties": {
      "origin": { "type": "string" },
      "destination": { "type": "string" },
      "depart_date": { "type": "string" },
      "return_date": { "type": "string" },
      "passengers": { "type": "integer", "default": 1 },
      "max_price": { "type": "number" }
    },
    "required": ["origin", "destination", "depart_date"]
  }
}
```

```json
{
  "name": "book_hotel",
  "description": "Book a specific hotel room. Only call after explicit user confirmation of the itemized summary.",
  "input_schema": {
    "type": "object",
    "properties": {
      "hotel_id": { "type": "string" },
      "checkin": { "type": "string" },
      "checkout": { "type": "string" },
      "guests": { "type": "integer" },
      "confirm": { "type": "boolean" }
    },
    "required": ["hotel_id", "checkin", "checkout", "guests", "confirm"]
  }
}
```

## Memory

- **Working memory:** current trip constraints, search results, running budget total.
- **Short-term scratchpad:** selected-but-unconfirmed itinerary items, held until the user approves or the session ends.
- **Long-term (per user):** travel preferences (seat/room preferences, frequent airports, loyalty programs), past trips, and saved travelers' details (for repeat bookings, stored with explicit consent).
- **Retrieval policy:** load saved preferences at trip-planning start to pre-filter searches (e.g., default to aisle seats) without overriding explicitly stated new preferences.

## Workflow

1. Confirm constraints: dates, origin, budget, travelers, preferences.
2. Parallel search: `search_flights`, `search_hotels`, `search_activities`, `get_weather_forecast`.
3. Filter/rank against budget and stated preferences (e.g., "walkable neighborhoods" -> filter hotels by area tags).
4. `build_itinerary` combining top flight + hotel + suggested daily activities, with running total cost.
5. Present itinerary with trade-offs; ask for adjustments or approval.
6. On approval, itemize the exact charge and re-confirm before `book_flight` / `book_hotel`.
7. Return booking confirmations and add key dates as calendar-agent handoff (optional).

## Example Conversation

```
User: Plan a 5-day trip to Lisbon for 2 people, from London around Aug 10, budget ~£1500 total,
good food, walkable neighborhoods.

Agent: A few quick things to confirm - exact return date (Aug 15?), and any airport preference in London?
User: Aug 15 works, Heathrow or Gatwick both fine.

Agent (action): search_flights(origin="LON", destination="LIS", depart_date="2026-08-10", return_date="2026-08-15", passengers=2, max_price=600)
Agent (action): search_hotels(city="Lisbon", checkin="2026-08-10", checkout="2026-08-15", guests=2, filters={area:"walkable, food scene"})
Agent (action): search_activities(city="Lisbon", tags=["food","walking"])

Agent: Here's a plan within budget (£1,460 total):
- ✈️ Flights: Heathrow->Lisbon return, Aug 10-15, £410 total for 2
- 🏨 Hotel: Boutique stay in Alfama (walkable, near top-rated restaurants), 5 nights, £820
- 🍽️ Suggested: food-market crawl in Time Out Market, 2 tasca dinners, a day trip to Sintra
Running total: £1,460 of your £1,500 budget. Want me to book the flight and hotel?

User: Yes, book both.

Agent: To confirm - booking the £410 return flight and the £820 5-night hotel stay, total £1,230
charged today. Proceed?
User: Yes.
Agent (action): book_flight(..., confirm=true)
Agent (action): book_hotel(..., confirm=true)
Agent: Booked! Confirmation numbers: FL-88213, HT-40217. Have a great trip.
```

## Limitations

- Real-time price/availability can shift between search and booking; agent should re-verify price before final confirmation.
- No handling of visa/passport requirement checks unless a dedicated tool is added.
- Multi-city or complex itineraries (>1 destination) increase planning complexity and error risk.
- Does not handle travel insurance, currency hedging, or loyalty-point optimization by default.

## Future Improvements

- Add visa/entry-requirement lookup tool.
- Add price-tracking/alerting for saved-but-unbooked itineraries.
- Integrate with calendar-agent to auto-block travel dates.
- Support group trips with per-traveler budget splitting.
