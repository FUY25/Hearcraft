# Hearcraft

Hearcraft is a voice-first iOS app for vision‑impaired creators. It lets you **build “crafts” (voice agents)** by talking, then run them as real‑time assistants with their own prompts, tools, and voice settings.

## Vision
Make creation joyful and accessible: no fiddly UI, no visual complexity, just conversation.

## Problem → Solution
- **Problem: Creating useful agents is hard and text‑heavy.**
  **Solution:** A guided voice‑only creation flow that turns speech into a structured JSON config.
- **Problem: Vision‑impaired users need fast, low‑friction interaction.**
  **Solution:** Large tappable areas, minimal screens, VoiceOver‑friendly labels, and auto‑spoken onboarding.
- **Problem: Real‑time voice feels laggy and fragile.**
  **Solution:** Real‑time streaming audio, tuned VAD, smaller audio chunks, and resilient connection handling.
- **Problem: Users need clarity when tools are used.**
  **Solution:** The assistant verbally cues web search before it happens.

## Key Features
- **Voice‑first creation**: Speak your idea, get a craft (JSON config) automatically.
- **Real‑time crafts**: Each craft has its own system prompt, tools, and voice.
- **Accessibility‑first UI**: Big controls, minimal text, VoiceOver‑friendly flows.
- **Craft management**: Manage mode for safe, accessible deletion.
- **Camera mode**: Camera‑enabled crafts show a live preview and describe what they see.
- **Web research**: Optional live search for up‑to‑date info (with verbal cue).

## Built‑in Community Crafts (examples)
- **Accessible Travel Scout**: Plans trips using real blind/low‑vision travel experiences.
- **Top Grade Persuasion**: A 10‑round persuasion game.
- **Local News Flash**: Starts immediately with a 5‑item local news brief.

## Tech Stack
- **SwiftUI** (iOS 17+)
- **Gemini Live API** for real‑time audio
- **Gemini Text API** for structured JSON generation
- **AVFoundation** for audio + camera

## Setup
1. Open `Hearcraft.xcodeproj` in Xcode.
2. Build/run on iOS 17+ device or simulator.
3. Enter your Gemini API key when prompted.

## Notes
- API keys are entered in‑app and stored locally.
- No keys are committed to this repo.

## Folder Structure
- `Hearcraft/` — app source
- `doc/` — product + API notes
- `scripts/` — local test helpers

## License
TBD
