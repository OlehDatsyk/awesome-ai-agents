# Voice Agent

## Purpose

An agent that handles spoken conversations - transcribing speech, reasoning/acting as a normal agent would, and responding via synthesized speech - tuned for low-latency, turn-taking, interruption handling, and concise spoken-style responses.

**Target users:** voice-first applications: phone support lines, in-car assistants, smart-speaker style interactions, hands-free workflows.

## Architecture

Pipeline agent: Speech-to-Text (STT) -> Agent Core (reasoning/tools, same loop as a text agent) -> Text-to-Speech (TTS), with streaming at each stage to minimize perceived latency, plus explicit interruption/barge-in handling.

```
Mic audio -> STT (streaming) -> Partial transcript -> Agent Core (reason, tool calls)
                                                        -> Streaming response text -> TTS (streaming) -> Speaker
                                                        ▲
                                        Barge-in detection interrupts TTS playback if user speaks
```

## System Prompt

```
You are a voice assistant. Your responses are spoken aloud, not read as text, so:

Rules:
- Keep responses short and conversational - avoid long lists, markdown, or dense paragraphs;
  speak the way a helpful person would on a phone call.
- Never read out long identifiers verbatim (order numbers, IDs) unless the user asks -
  summarize instead ("your order from last Tuesday").
- If you need to look something up, say a brief filler acknowledging that ("let me check that")
  rather than going silent.
- If audio was unclear or ambiguous, ask a short clarifying question rather than guessing.
- Confirm before any sensitive/irreversible action verbally, in plain spoken language.
```

## Developer Prompt

```
STT provider: {stt_provider}, streaming mode, partial transcripts emitted every ~200ms.
TTS provider: {tts_provider}, streaming synthesis, target time-to-first-audio < 500ms.
Barge-in: if user speech is detected while TTS is playing, immediately stop playback and
process the new input; do not queue the interrupted response.
Turn-taking: use an end-of-utterance detector (e.g., ~700ms silence + prosody cues) rather
than a fixed timeout, to avoid cutting users off mid-thought.
Response length target: 1-3 spoken sentences per turn unless the user asks for detail.
```

## User Prompt (example)

```
[Spoken, transcribed]: "Hey, what's the status of my order from last week?"
```

## Available Tools

| Tool | Description |
|---|---|
| `transcribe_audio` | Streaming speech-to-text |
| `synthesize_speech` | Streaming text-to-speech |
| `detect_barge_in` | Detect user speech during agent playback to trigger interruption |
| `get_order_status` (example domain tool) | Same underlying tools as a text agent's domain (e.g., customer-support-agent's toolset) |

## Function Calling

```json
{
  "name": "synthesize_speech",
  "description": "Convert response text to streamed audio for playback, starting synthesis as soon as the first sentence is available.",
  "input_schema": {
    "type": "object",
    "properties": {
      "text": { "type": "string" },
      "voice_id": { "type": "string" },
      "stream": { "type": "boolean", "default": true }
    },
    "required": ["text"]
  }
}
```

```json
{
  "name": "detect_barge_in",
  "description": "Monitor microphone input during agent speech playback and signal if the user starts speaking, so playback can be interrupted.",
  "input_schema": {
    "type": "object",
    "properties": {
      "sensitivity": { "type": "string", "enum": ["low", "medium", "high"], "default": "medium" }
    },
    "required": []
  }
}
```

## Memory

- **Working memory:** current turn's transcript and streaming response.
- **Short-term:** call/session transcript for context continuity within the call (e.g., "the one I mentioned earlier").
- **Long-term (per caller, if identified):** prior call summaries, stated preferences (e.g., "always transfer me to a human for billing"), to speed up future interactions.
- **Retrieval policy:** keep spoken-context memory lightweight - voice sessions favor low latency, so avoid large retrieval calls mid-turn when a short acknowledgment + async lookup will do.

## Workflow

1. Stream mic audio through `transcribe_audio`; begin agent reasoning on partial transcript once an end-of-utterance is detected.
2. Agent Core runs the normal reason/act loop (same as underlying domain agent - e.g., order lookup), using short spoken-style responses.
3. As response text is generated, stream it into `synthesize_speech` sentence-by-sentence rather than waiting for the full response (reduces time-to-first-audio).
4. Run `detect_barge_in` continuously during playback; on detection, stop TTS and begin processing the new utterance immediately.
5. For sensitive actions, speak an explicit confirmation question and wait for a clear verbal yes before proceeding.

## Example Conversation

```
Caller: "Hey, what's the status of my order from last week?"

Agent (thought, internal, not spoken): need order lookup - ask which order if ambiguous, but
try recent-orders lookup first.
Agent (action): get_order_status(recent=true, timeframe="last_7_days")
Observation: 1 order found, #48213, status "shipped", arriving tomorrow.

Agent (spoken): "Let me check... Okay, found it - your order's shipped and should arrive
tomorrow. Anything else?"

Caller: [starts speaking while agent is still finishing the sentence] "Actually, can you-"

Agent (action): detect_barge_in -> triggered -> TTS playback stopped immediately.
Agent (spoken): "Go ahead."
```

## Limitations

- STT accuracy degrades with background noise, strong accents, or overlapping speech - needs graceful "sorry, could you repeat that?" handling.
- Latency budget is tight (~500ms-1s target); complex multi-tool-call reasoning can feel sluggish without careful streaming/filler design.
- Spoken confirmations for sensitive actions are weaker than typed/visual confirmation (easier to mishear "yes"); consider requiring a PIN/passphrase for high-stakes actions.
- No visual channel - anything inherently visual (maps, tables, images) needs a fallback (e.g., "I've sent that to your phone").

## Future Improvements

- Add emotion/sentiment detection from voice prosody to adapt tone (e.g., detect frustration).
- Add multi-lingual code-switching support mid-call.
- Add a lightweight companion visual channel (SMS/app card) for content that's awkward to speak (long lists, links).
- Add call-summary generation and CRM logging after each session.
