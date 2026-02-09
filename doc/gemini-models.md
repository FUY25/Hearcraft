# Gemini Models Overview

> Source: https://ai.google.dev/gemini-api/docs/models
> Last Updated: February 2025

## Current Generation Models

### Gemini 3 Pro
**Model Code:** `gemini-3-pro-preview`
- **Description:** "The best model in the world for multimodal understanding, and our most powerful agentic and vibe-coding model yet"
- **Input Types:** Text, Image, Video, Audio, PDF
- **Output:** Text
- **Token Limits:**
  - Input: 1,048,576
  - Output: 65,536
- **Key Capabilities:** Batch API, Caching, Code execution, File search, Function calling, Search grounding, Structured outputs, Thinking, URL context
- **Not Supported:** Audio generation, Google Maps grounding, Image generation, Live API
- **Knowledge Cutoff:** January 2025
- **Latest Update:** November 2025

### Gemini 3 Pro Image
**Model Code:** `gemini-3-pro-image-preview`
- **Input Types:** Image and Text
- **Output:** Image and Text
- **Token Limits:**
  - Input: 65,536
  - Output: 32,768
- **Key Capabilities:** Batch API, Image generation, Search grounding, Structured outputs, Thinking
- **Knowledge Cutoff:** January 2025

### Gemini 3 Flash
**Model Code:** `gemini-3-flash-preview`
- **Description:** "Our most balanced model built for speed, scale, and frontier intelligence"
- **Input Types:** Text, Image, Video, Audio, PDF
- **Output:** Text
- **Token Limits:**
  - Input: 1,048,576
  - Output: 65,536
- **Capabilities:** Same as Gemini 3 Pro
- **Knowledge Cutoff:** January 2025
- **Latest Update:** December 2025

---

## Gemini 2.5 Series

### Gemini 2.5 Flash
**Model Code:** `gemini-2.5-flash`
- **Description:** "Our best model in terms of price-performance, offering well-rounded capabilities"
- **Use Cases:** Large scale processing, low-latency, high volume tasks requiring thinking, agentic use cases
- **Input Types:** Text, images, video, audio
- **Output:** Text
- **Token Limits:**
  - Input: 1,048,576
  - Output: 65,536
- **Capabilities:** Batch API, Caching, Code execution, File search, Function calling, Google Maps grounding, Search grounding, Structured outputs, Thinking, URL context
- **Version:** Stable: `gemini-2.5-flash`
- **Knowledge Cutoff:** January 2025
- **Latest Update:** June 2025

### Gemini 2.5 Flash Preview
**Model Code:** `gemini-2.5-flash-preview-09-2025`
- Similar capabilities to stable version
- **Latest Update:** September 2025

### Gemini 2.5 Flash Image
**Model Code:** `gemini-2.5-flash-image`
- **Input Types:** Images and text
- **Output:** Images and text
- **Token Limits:**
  - Input: 65,536
  - Output: 32,768
- **Capabilities:** Batch API, Caching, Image generation, Structured outputs
- **Knowledge Cutoff:** June 2025
- **Latest Update:** October 2025

### Gemini 2.5 Flash Live (Native Audio)
**Model Code:** `gemini-2.5-flash-native-audio-preview-12-2025`
- **Input Types:** Audio, video, text
- **Output:** Audio and text
- **Token Limits:**
  - Input: 131,072
  - Output: 8,192
- **Capabilities:** Audio generation, Function calling, Live API, Search grounding, Thinking
- **Knowledge Cutoff:** January 2025

### Gemini 2.5 Flash TTS
**Model Code:** `gemini-2.5-flash-preview-tts`
- **Input:** Text
- **Output:** Audio
- **Token Limits:**
  - Input: 8,192
  - Output: 16,384
- **Primary Capability:** Audio generation (text-to-speech)
- **Latest Update:** December 2025

### Gemini 2.5 Flash-Lite
**Model Code:** `gemini-2.5-flash-lite`
- **Description:** "Our fastest flash model optimized for cost-efficiency and high throughput"
- **Input Types:** Text, image, video, audio, PDF
- **Token Limits:**
  - Input: 1,048,576
  - Output: 65,536
- **Full capabilities** including Google Maps grounding
- **Latest Update:** July 2025

### Gemini 2.5 Pro
**Model Code:** `gemini-2.5-pro`
- **Description:** "Our state-of-the-art thinking model" for complex reasoning in code, math, STEM
- **Specialties:** Analyzing large datasets, codebases, documents using long context
- **Input Types:** Audio, images, video, text, PDF
- **Output:** Text
- **Token Limits:**
  - Input: 1,048,576
  - Output: 65,536
- **Full capabilities** including all major features
- **Knowledge Cutoff:** January 2025
- **Latest Update:** June 2025

### Gemini 2.5 Pro TTS
**Model Code:** `gemini-2.5-pro-preview-tts`
- Same TTS specifications as 2.5 Flash TTS

---

## Previous Generation (Deprecated)

### Gemini 2.0 Flash
**Status:** Deprecated - shutdown on March 31, 2026
**Model Code:** `gemini-2.0-flash`
- **Features:** "next-gen features and improved capabilities, including superior speed, native tool use"
- **Token Limits:**
  - Input: 1,048,576
  - Output: 8,192
- **Thinking:** Experimental
- **Knowledge Cutoff:** August 2024

### Gemini 2.0 Flash-Lite
**Status:** Deprecated - shutdown on March 31, 2026
**Model Code:** `gemini-2.0-flash-lite`
- Optimized for cost efficiency and low latency
- Same token limits as 2.0 Flash

---

## Model Version Patterns

- **Stable:** Specific stable model for production (e.g., `gemini-2.5-flash`)
- **Preview:** Production-ready with billing, 2-week deprecation notice (e.g., `gemini-2.5-flash-preview-09-2025`)
- **Latest:** Points to newest release, changes with 2-week notice
- **Experimental:** Not suitable for production, subject to change

---

## Model Selection Guide for VoiceForge

| Use Case | Recommended Model |
|----------|-------------------|
| Creation flow (config generation) | `gemini-2.5-flash` or `gemini-3-flash-preview` |
| Runtime (Live voice conversation) | `gemini-2.5-flash-native-audio-preview-12-2025` |
| Text-to-speech | `gemini-2.5-flash-preview-tts` |
| Complex reasoning tasks | `gemini-2.5-pro` |
