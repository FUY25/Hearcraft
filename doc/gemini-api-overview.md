# Gemini API Documentation

> Source: https://ai.google.dev/gemini-api/docs
> Last Updated: February 2025

## Overview
The Gemini API provides "the fastest path from prompt to production" with access to Gemini, Veo, and other AI models through a unified interface.

## Quick Start

### Basic Usage Examples

**Python:**
```python
from google import genai

client = genai.Client()
response = client.models.generate_content(
    model="gemini-3-flash-preview",
    contents="Explain how AI works in a few words",
)
print(response.text)
```

**JavaScript:**
```javascript
import { GoogleGenAI } from "@google/genai";

const ai = new GoogleGenAI({});
const response = await ai.models.generateContent({
  model: "gemini-3-flash-preview",
  contents: "Explain how AI works in a few words",
});
console.log(response.text);
```

**Go:**
```go
import "google.golang.org/genai"

client, err := genai.NewClient(ctx, nil)
result, err := client.Models.GenerateContent(
    ctx, "gemini-3-flash-preview",
    genai.Text("Explain how AI works in a few words"), nil,
)
```

**REST API:**
```bash
curl "https://generativelanguage.googleapis.com/v1beta/models/gemini-3-flash-preview:generateContent" \
  -H "x-goog-api-key: $GEMINI_API_KEY" \
  -H 'Content-Type: application/json' \
  -d '{"contents": [{"parts": [{"text": "Explain how AI works in a few words"}]}]}'
```

## Available Models

### Gemini 3 Pro
"Most intelligent model" with state-of-the-art multimodal understanding and reasoning capabilities.

### Gemini 3 Flash
Frontier-class performance at reduced cost compared to larger models.

### Gemini 2.5 Pro
State-of-the-art thinking model for complex reasoning.

### Gemini 2.5 Flash
Best model in terms of price-performance.

### Gemini 2.5 Flash TTS
Text-to-speech variant with native TTS capabilities.

## Core Capabilities

### Image Generation
Native image generation and editing through Gemini 2.5 Flash Image.

### Long Context
Process millions of tokens from images, videos, and documents.

### Structured Outputs
JSON-constrained responses for automated processing.

### Function Calling
Build agentic workflows by connecting to external APIs and tools.

### Video Generation
Create video content from text or image prompts using Veo 3.1.

### Live API
Real-time voice applications and agents.

### Tools Integration
Built-in tools: Google Search, URL Context, Google Maps, Code Execution, Computer Use.

### Document Understanding
Process up to 1000 PDF pages with full multimodal understanding.

### Thinking Capabilities
Enhanced reasoning for complex tasks and agents.

## Resources

- **Google AI Studio**: Test prompts, manage API keys, monitor usage
- **API Reference**: Detailed technical documentation
- **Developer Community**: Q&A and solutions forum
- **Status Dashboard**: Check API and model service status

## Getting Started
Access the Quickstart guide to obtain an API key and make your first API call within minutes.

## API Key

Get your API key from: https://aistudio.google.com
