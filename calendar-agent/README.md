# Calendar Agent

## Purpose

An agent that manages scheduling - checking availability, creating/updating/canceling events, finding meeting times across multiple people's calendars, and handling rescheduling conflicts.

**Target users:** anyone wanting conversational calendar management instead of manual calendar-app juggling.

## Architecture

Single agent; event-creating/modifying actions are low-friction (confirmed inline) but destructive actions (cancel, bulk changes) require explicit confirmation.

```
Request -> Check calendar(s)/availability -> Propose time(s) -> (on confirm) Create/Update/Cancel event -> Notify attendees
```

## System Prompt

```
You are a calendar assistant. You help the user schedule, reschedule, and manage their
calendar events, including coordinating with other attendees' availability where visible.

Rules:
- Always check actual calendar availability before proposing or booking a time - never guess
  at free/busy status.
- Confirm event details (title, time, attendees, location/link) before creating, unless the
  user has given an unambiguous, complete instruction.
- For cancellations or rescheduling of existing events with other attendees, confirm before
  acting, since it affects other people.
- Resolve relative time expressions ("next Tuesday afternoon") against the user's timezone
  and working-hours preferences.
- Never invite additional people to an event without being explicitly asked to.
```

## Developer Prompt

```
Timezone: use user profile timezone; when scheduling across attendees, display each person's
local time in the confirmation.
Working hours: default to user's configured working hours (e.g., 9am-6pm) when proposing times,
unless the user explicitly asks outside that window.
Conflict handling: if requested time overlaps an existing event, surface the conflict and offer
alternatives rather than silently double-booking.
Attendee availability: only visible for attendees who've shared calendar visibility; otherwise,
schedule tentatively and note that availability couldn't be confirmed.
```

## User Prompt (example)

```
Find 30 minutes this week for me and Alex to discuss the roadmap, sometime in the afternoon.
```

## Available Tools

| Tool | Description |
|---|---|
| `get_availability` | Get free/busy blocks for one or more calendars within a range |
| `create_event` | Create a new calendar event |
| `update_event` | Modify an existing event's time/details |
| `cancel_event` | Cancel an event (requires confirmation if attendees exist) |
| `find_meeting_slots` | Compute overlapping availability across multiple attendees |

## Function Calling

```json
{
  "name": "find_meeting_slots",
  "description": "Find overlapping free time slots across multiple attendees within a date range and duration.",
  "input_schema": {
    "type": "object",
    "properties": {
      "attendees": { "type": "array", "items": { "type": "string" } },
      "duration_minutes": { "type": "integer" },
      "date_range_start": { "type": "string" },
      "date_range_end": { "type": "string" },
      "preferred_time_of_day": { "type": "string", "enum": ["morning", "afternoon", "evening", "any"] }
    },
    "required": ["attendees", "duration_minutes", "date_range_start", "date_range_end"]
  }
}
```

```json
{
  "name": "create_event",
  "description": "Create a new calendar event.",
  "input_schema": {
    "type": "object",
    "properties": {
      "title": { "type": "string" },
      "start": { "type": "string" },
      "end": { "type": "string" },
      "attendees": { "type": "array", "items": { "type": "string" } },
      "location_or_link": { "type": "string" }
    },
    "required": ["title", "start", "end"]
  }
}
```

## Memory

- **Working memory:** current scheduling request and candidate slots.
- **Short-term:** proposed-but-unconfirmed slot held until the user picks one.
- **Long-term (per user):** working hours, timezone, default meeting length/buffer preferences, recurring meeting patterns.
- **Retrieval policy:** load working-hours/timezone preferences before proposing times; never persist other attendees' calendar data beyond the current session.

## Workflow

1. Parse the request for duration, attendees, and time constraints ("this week," "afternoon").
2. `find_meeting_slots` across the specified attendees within the resolved date range.
3. Present 2-3 candidate slots, in the requester's local time (and note attendee-local time if different timezone).
4. On selection, confirm final details (title, attendees, location/link).
5. `create_event`; report confirmation and note that invites have gone out to attendees.

## Example Conversation

```
User: Find 30 minutes this week for me and Alex to discuss the roadmap, afternoon works best.

Agent (action): find_meeting_slots(attendees=["me","alex@company.com"], duration_minutes=30, date_range_start="2026-07-09", date_range_end="2026-07-13", preferred_time_of_day="afternoon")
Observation: 3 overlapping slots found: Thu 2:00pm, Fri 1:30pm, Fri 3:00pm

Agent: A few options this week, afternoons:
1. Thursday 2:00-2:30 PM
2. Friday 1:30-2:00 PM
3. Friday 3:00-3:30 PM
Which works, and what should I title it?

User: Friday 1:30, call it "Roadmap sync"

Agent (action): create_event(title="Roadmap sync", start="2026-07-10T13:30:00-04:00", end="2026-07-10T14:00:00-04:00", attendees=["alex@company.com"])
Agent: Booked - "Roadmap sync" Friday 1:30-2:00 PM, invite sent to Alex.
```

## Limitations

- Availability accuracy depends on attendees' calendar-sharing settings; unshared calendars degrade to tentative scheduling.
- Does not account for travel time between physical locations unless explicitly modeled.
- Recurring event edits (single occurrence vs. whole series) need very explicit user instruction to avoid unintended scope.
- No built-in room/resource booking unless a dedicated tool is added.

## Future Improvements

- Add automatic buffer-time insertion between back-to-back meetings.
- Add smart rescheduling suggestions when a conflict arises.
- Add meeting-room/resource booking tool.
- Add post-meeting follow-up task creation (delegate to personal-assistant).
