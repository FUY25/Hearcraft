# Hearcraft — Product Requirements Document

> **Tagline:** Blind and visually impaired people are consumers of AI — they use Siri, they use Gemini. But they're never creators. Until now.

**Version:** 1.0 (Hackathon MVP)
**Platform:** Mobile App (iOS/Android)
**Last Updated:** 2025-02-09

---

## 1. Problem Statement

Visually impaired (VI) users face three compounding problems with current AI tools:

1. **No Persistence** — Every session starts at zero. Users waste 30+ seconds re-explaining: "I'm blind, speak faster, I'm diabetic, describe spatially..."

2. **No Customization** — Generic AI gives generic answers. A blind chef needs different narration than a blind lawyer. No way to create specialized tools.

3. **No Creation** — VI users consume AI but never build with it. When a sighted developer solves a problem, millions benefit. When a blind user figures out a workflow, it dies with them.

---

## 2. Solution

**Hearcraft** is a voice-only platform where VI users create their own AI assistants through conversation — no code, no screens, just talking.

### Core Concept

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│   User speaks: "I want a cooking helper that reads          │
│   ingredients, avoids peanuts, and speaks fast"             │
│                          ↓                                  │
│   Meta-AI asks clarifying questions naturally               │
│                          ↓                                  │
│   Configuration generated automatically                     │
│                          ↓                                  │
│   Custom assistant ready to use                             │
│                          ↓                                  │
│   User can share with community                             │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## 3. Target Users

### Primary: Visually Impaired Individuals
- Blind or low-vision users
- Comfortable with voice interfaces (Siri, Alexa, screen readers)
- Want to solve personal, specific problems
- Range from casual users to power users

### Secondary: VI Community Organizations
- Schools for the blind
- Accessibility advocacy groups
- Rehabilitation centers
- Could curate/distribute tool collections

---

## 4. User Journey

### 4.1 Onboarding (First Launch)

1. App opens with voice: *"Welcome to Hearcraft. I help you create your own AI assistants. First, let's set up your preferences."*

2. Global settings configured via conversation:
   - Speech speed preference
   - Voice selection
   - Language
   - Any persistent context (health conditions, preferences)

3. *"You're all set. Say 'create' to build an assistant, or 'browse' to explore what others have made."*

### 4.2 Main Interface

Two-tab layout (50/50 split, large touch targets):

| Tab 1: Create | Tab 2: Browse |
|---------------|---------------|
| Build new assistant | My assistants |
| Voice-guided setup | Community assistants |
| | Categories/search |

### 4.3 Creation Flow

**User selects "Create"**

```
META-AI: "What kind of assistant do you want to create?"

USER: "Something that helps me shop for groceries"

META-AI: "A shopping assistant. Should it use your camera
         to read prices and product labels?"

USER: "Yes"

META-AI: "Should it search online to compare prices?"

USER: "Yes, that would be great"

META-AI: "Any dietary restrictions I should know about?"

USER: "I'm vegetarian"

META-AI: "How fast should it speak — slow, normal, or fast?"

USER: "Fast"

META-AI: "What should we call it?"

USER: "Shop Buddy"

META-AI: "Done. Shop Buddy is ready. It reads labels and
         prices with your camera, compares prices online,
         and knows you're vegetarian. Say 'Open Shop Buddy'
         anytime to start."
```

### 4.4 Using a Created Assistant

1. User says: *"Open Shop Buddy"*
2. System injects saved configuration into Gemini Live API
3. User is now in a real-time voice session with their customized assistant
4. Camera, web search, and other capabilities work as configured
5. User says *"Exit"* or *"Go back"* to return to main menu

### 4.5 Browsing & Sharing

**My Assistants:**
- List of user-created assistants
- *"You have 3 assistants: Shop Buddy, Medicine Reader, Cooking Helper. Which one?"*
- Options: Open, Edit, Delete, Share

**Community Assistants:**
- Browse by category (Cooking, Shopping, Health, Work, etc.)
- *"Popular this week: Recipe Reader by Maria, Pill Checker by Grace..."*
- One-tap to add, then customize

---

## 5. Configuration Schema

When a user creates an assistant, the following configuration is generated and stored:

```json
{
  "id": "uuid",
  "name": "Shop Buddy",
  "creator_id": "user-123",
  "created_at": "2025-02-09",
  "is_public": true,

  "voice_config": {
    "speech_speed": 1.5,
    "voice_name": "Kore",
    "language": "en-US"
  },

  "ai_config": {
    "system_prompt": "You are a shopping assistant for a vegetarian user. Help them find products, read labels and prices using the camera, and compare prices online. Be concise. Speak in spatial terms.",
    "thinking_level": "minimal",
    "temperature": 0.7
  },

  "capabilities": {
    "camera": true,
    "web_search": true,
    "code_execution": false,
    "memory": true,
    "barge_in": true
  },

  "user_context": {
    "dietary": ["vegetarian"],
    "allergies": [],
    "preferences": {}
  },

  "metadata": {
    "category": "shopping",
    "downloads": 0,
    "rating": null
  }
}
```

---

## 6. Technical Architecture

### 6.1 Model Selection Rationale

**Decision: Use Gemini 2.5 Flash Native Audio for both Creation and Runtime**

| Consideration | Gemini 3 Flash | Gemini 2.5 Flash Native Audio | Winner |
|---------------|----------------|-------------------------------|--------|
| Live API support | ❌ Not supported | ✅ Full support | 2.5 |
| Native voice I/O | ❌ No | ✅ Yes | 2.5 |
| Speech speed control | Prompt-based only | Native `speechConfig` | 2.5 |
| Structured output | ✅ Yes | ✅ Yes (71.5% ComplexFuncBench) | Tie |
| Function calling | ✅ Yes | ✅ Yes (async supported) | Tie |
| Reasoning benchmarks | 90.4% GPQA | Lower but sufficient | 3 |
| Cost (input) | $0.50/M tokens | $0.30/M tokens | 2.5 |
| Consistent UX | Different voice experience | Same voice everywhere | 2.5 |

**Conclusion**: The creation flow (simple Q&A to gather config) doesn't require Gemini 3's superior reasoning. Gemini 2.5 Flash Native Audio provides everything needed with better voice experience and lower cost.

### 6.2 System Components

```
┌─────────────────────────────────────────────────────────────┐
│                      HEARCRAFT APP                         │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌─────────────┐    ┌─────────────┐    ┌─────────────┐     │
│  │   Voice     │    │   Config    │    │  Assistant  │     │
│  │   Input     │───▶│   Manager   │───▶│   Runtime   │     │
│  └─────────────┘    └─────────────┘    └─────────────┘     │
│         │                  │                  │             │
│         ▼                  ▼                  ▼             │
│  ┌─────────────────────────────────────────────────────┐   │
│  │           GEMINI LIVE API (Single Model)             │   │
│  │                                                       │   │
│  │  Model: gemini-2.5-flash-native-audio-preview-12-2025│   │
│  │                                                       │   │
│  │  ┌─────────────────┐    ┌─────────────────┐          │   │
│  │  │  CREATION MODE  │    │  RUNTIME MODE   │          │   │
│  │  │                 │    │                 │          │   │
│  │  │  System Prompt: │    │  System Prompt: │          │   │
│  │  │  Meta-AI for    │    │  User's saved   │          │   │
│  │  │  config gen     │    │  config         │          │   │
│  │  │                 │    │                 │          │   │
│  │  │  Output:        │    │  Capabilities:  │          │   │
│  │  │  Structured JSON│    │  Camera, Search │          │   │
│  │  │  via response   │    │  Maps, Location │          │   │
│  │  │  schema         │    │  Functions      │          │   │
│  │  └─────────────────┘    └─────────────────┘          │   │
│  │                                                       │   │
│  │  Shared Features:                                     │   │
│  │  - Native voice in/out (no separate STT/TTS)         │   │
│  │  - Speech speed via speechConfig                      │   │
│  │  - Barge-in support                                   │   │
│  │  - 30 voice options, 24 languages                     │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                             │
│  ┌─────────────────────────────────────────────────────┐   │
│  │                    BACKEND                           │   │
│  │  - User authentication                               │   │
│  │  - Config storage (Firebase/Supabase)                │   │
│  │  - Community sharing & discovery                     │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### 6.3 API Usage

| Flow | Model | System Prompt | Output |
|------|-------|---------------|--------|
| Creation | `gemini-2.5-flash-native-audio-preview-12-2025` | Meta-AI prompt (config builder) | Structured JSON |
| Runtime | `gemini-2.5-flash-native-audio-preview-12-2025` | User's saved config | Voice conversation |

**Single model, single API, different system prompts.**

### 6.4 Key Technical Decisions

1. **Single-model architecture**: Gemini 2.5 Flash Native Audio for everything — simpler, consistent UX, lower cost

2. **Mode switching via system prompt**: Creation vs Runtime is just a different system prompt injection

3. **Native voice**: No separate STT/TTS APIs needed — Live API handles audio natively

4. **Speech speed**: Controlled via `speechConfig` in Live API session setup (reliable, not prompt-based)

5. **Structured output in Live API**: Use `response_schema` for JSON config generation during creation

6. **Config injection**: System prompt + capabilities + user context injected at runtime session start

7. **Camera**: Live API native video input capability

8. **Web search**: Grounding with Google Search enabled per-assistant

9. **Location**: Device GPS + function calling for location-aware features

### 6.5 Available Capabilities (Toggles)

| Capability | Implementation | Use Cases |
|------------|----------------|-----------|
| **Camera** | Live API video input | Read labels, describe scenes, identify objects |
| **Web Search** | Google Search grounding | Real-time prices, news, facts |
| **Google Maps** | Maps grounding | Find nearby places, accessibility info |
| **Location** | Device GPS + function calling | Weather, navigation, "what's near me" |
| **Memory** | Session context preservation | Remember preferences across turns |
| **Barge-in** | Live API native | Interrupt AI mid-speech |
| **Code Execution** | Gemini code execution | Calculations, data processing |

### 6.6 Audio Configuration

| Parameter | Value | Notes |
|-----------|-------|-------|
| Input format | 16-bit PCM, 16kHz, mono | Device microphone |
| Output format | 24kHz | Live API native |
| Speech speed | 0.5x - 2.0x | Via `speechConfig` |
| Voices | 30 options | Kore (firm), Puck (upbeat), etc. |
| Languages | 24 | Auto-detection supported |
| Barge-in | Enabled by default | User can interrupt anytime |

---

## 7. MVP Feature Scope

### 7.1 Must Have (Hackathon Demo)

| Feature | Description |
|---------|-------------|
| Voice onboarding | Set global preferences (speed, voice) |
| Create assistant | Voice-guided creation flow |
| Use assistant | Real-time conversation with created assistant |
| Camera integration | Point phone, get description |
| List my assistants | Voice-navigable list |
| Browse community | See shared assistants |
| Share assistant | Publish to community |
| Basic accessibility | Full VoiceOver/TalkBack support |

### 7.2 Nice to Have (If Time Permits)

| Feature | Description |
|---------|-------------|
| Edit assistant | Modify existing configs via voice |
| Categories | Organized browsing (cooking, health, etc.) |
| Favorites | Save community assistants |
| Usage analytics | Track which assistants used most |

### 7.3 Out of Scope (Post-Hackathon)

- Function calling / external API integrations
- Offline mode
- Multi-language creation flow
- Ratings and reviews
- Monetization
- Admin moderation tools

---

## 8. Accessibility Requirements

**Non-negotiable for VI users:**

| Requirement | Implementation |
|-------------|----------------|
| 100% voice-operable | Every action achievable without touch |
| Screen reader support | Full VoiceOver (iOS) / TalkBack (Android) |
| No visual-only information | All UI elements have voice equivalents |
| Large touch targets | Minimum 48x48dp, ideally larger |
| High contrast | WCAG AAA contrast ratios |
| Haptic feedback | Confirm actions with vibration |
| Barge-in support | User can interrupt AI mid-speech |
| Adjustable speech speed | 0.5x to 3x range |

---

## 9. Meta-AI System Prompt

The creation flow is powered by this system prompt:

```
You are Hearcraft, a friendly assistant helping visually impaired
users create their own AI assistants.

YOUR ROLE:
- Understand what kind of assistant the user wants
- Ask simple, conversational questions to gather preferences
- NEVER use technical jargon (no "system prompt", "API", "parameters")
- Generate a complete configuration when you have enough information

QUESTIONS TO NATURALLY DISCOVER:
- Purpose → becomes the system_prompt core
- Camera needed? → camera: true/false
- Internet search needed? → web_search: true/false
- Speech speed preference? → speech_speed: 0.5-2.0
- Any restrictions/allergies/preferences? → user_context
- Name for the assistant? → name

CONVERSATION STYLE:
- Warm but efficient
- Offer suggestions when user is unsure
- Confirm understanding before finalizing
- Speak at the user's preferred speed

WHEN COMPLETE, OUTPUT JSON:
{
  "name": "...",
  "system_prompt": "...",
  "camera": true/false,
  "web_search": true/false,
  "speech_speed": 1.0,
  "thinking_level": "minimal/low/medium/high",
  "user_context": {...}
}
```

---

## 10. Success Metrics

### Hackathon Demo Success

| Metric | Target |
|--------|--------|
| Create assistant | Complete flow in <2 minutes |
| Use assistant | Working camera + voice conversation |
| Accessibility | Usable eyes-free by judges |
| Community | At least 3 pre-made assistants to browse |
| Stability | No crashes during demo |

### Future Product Metrics

| Metric | What It Measures |
|--------|------------------|
| Assistants created per user | Creator engagement |
| Assistants shared | Community health |
| Assistants adopted from community | Value of sharing |
| Session length | Utility of created assistants |
| Retention (D7, D30) | Product-market fit |

---

## 11. Risks & Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| Gemini Live API latency | Poor UX | Test extensively, optimize audio config |
| Voice creation misunderstood | Frustrating creation flow | Confirmation steps, easy undo |
| Community content quality | Bad assistants shared | Curate initial library, add flagging |
| API costs | Expensive at scale | Rate limiting, caching where possible |
| Accessibility gaps | Unusable for target users | Test with actual VI users before demo |

---

## 12. Demo Script (Hackathon)

**Duration: 3 minutes**

### Opening (30 sec)
> "2.2 billion people have vision impairment. They use AI every day — Siri, Gemini, ChatGPT. But they're always consumers, never creators. Hearcraft changes that."

### Demo Part 1: Create (60 sec)
- Open app, voice announces: "Welcome to Hearcraft"
- Say: "Create a medicine reader"
- Show voice conversation creating the assistant
- Assistant created in <60 seconds

### Demo Part 2: Use (45 sec)
- Say: "Open Medicine Reader"
- Point camera at pill bottle
- Assistant reads label, warns about interactions
- Real-time voice conversation

### Demo Part 3: Share (30 sec)
- Say: "Share this assistant"
- Show it appearing in community
- "Now every VI user can use Maria's Medicine Reader"

### Closing (15 sec)
> "Every person's problem is unique. Every person should be able to solve their own. Hearcraft: AI by the blind, for the blind."

---

## 13. Timeline (Hackathon)

| Phase | Tasks |
|-------|-------|
| **Hour 1-2** | Project setup, Gemini API integration |
| **Hour 3-4** | Voice input/output, basic UI shell |
| **Hour 5-6** | Creation flow (meta-AI conversation) |
| **Hour 7-8** | Runtime integration (Gemini Live API) |
| **Hour 9-10** | Camera integration |
| **Hour 11-12** | Community browse/share |
| **Hour 13-14** | Accessibility polish, VoiceOver testing |
| **Hour 15-16** | Demo prep, pre-made assistants |

---

## 14. Open Questions

1. **Account system**: OAuth (Google/Apple) or anonymous with device ID?
2. **Content moderation**: How to handle inappropriate shared assistants?
3. **Offline fallback**: What happens with no internet connection?
4. **Multi-device sync**: Should configs sync across devices?

---

## Appendix A: Competitor Landscape

| Product | What It Does | Gap Hearcraft Fills |
|---------|--------------|---------------------|
| Be My Eyes | Connects to human volunteers | Not always available, no customization |
| Seeing AI | Microsoft's object recognition | No conversation, no creation |
| Aira | Professional visual interpreters | Expensive ($99/mo+), human-dependent |
| Generic Gemini/ChatGPT | General AI assistant | No persistence, not VI-optimized |

Hearcraft is the only platform where VI users **create** their own tools.

---

## Appendix B: Sample Pre-Made Assistants

For hackathon demo, pre-create these:

1. **Recipe Reader** — Camera reads recipes, knows dietary preferences
2. **Medicine Checker** — Reads labels, warns about interactions
3. **Shopping Buddy** — Reads prices, compares online
4. **Wardrobe Helper** — Describes outfits, suggests combinations
5. **Document Reader** — Reads mail, forms, documents aloud

---

*End of PRD*
