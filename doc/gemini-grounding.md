# Google Search Grounding Documentation

> Source: https://ai.google.dev/gemini-api/docs/grounding
> Last Updated: February 2025

## Overview

Google Search grounding connects Gemini models to real-time web content, enabling more accurate responses with verifiable sources. It helps:

- **Increase factual accuracy** by reducing hallucinations
- **Access real-time information** about recent events
- **Provide citations** to build user trust

---

## Basic Configuration

### Python

```python
from google import genai
from google.genai import types

client = genai.Client()

grounding_tool = types.Tool(
    google_search=types.GoogleSearch()
)

config = types.GenerateContentConfig(
    tools=[grounding_tool]
)

response = client.models.generate_content(
    model="gemini-3-flash-preview",
    contents="Who won the euro 2024?",
    config=config,
)
```

### JavaScript

```javascript
import { GoogleGenAI } from "@google/genai";

const ai = new GoogleGenAI({});

const groundingTool = {
  googleSearch: {},
};

const config = {
  tools: [groundingTool],
};

const response = await ai.models.generateContent({
  model: "gemini-3-flash-preview",
  contents: "Who won the euro 2024?",
  config,
});
```

### REST

```bash
curl "https://generativelanguage.googleapis.com/v1beta/models/gemini-3-flash-preview:generateContent" \
  -H "x-goog-api-key: $GEMINI_API_KEY" \
  -H "Content-Type: application/json" \
  -X POST \
  -d '{
    "contents": [{"parts": [{"text": "Who won the euro 2024?"}]}],
    "tools": [{"google_search": {}}]
  }'
```

---

## Response Structure

The API returns `groundingMetadata` containing:

| Field | Description |
|-------|-------------|
| `webSearchQueries` | Array of search queries executed |
| `searchEntryPoint` | HTML/CSS for rendering search suggestions widget |
| `groundingChunks` | Web sources with `uri` and `title` |
| `groundingSupports` | Links text segments to source chunks via `groundingChunkIndices` |

### Example Response

```json
{
  "candidates": [{
    "content": {
      "parts": [{"text": "Spain won Euro 2024, defeating England 2-1..."}]
    },
    "groundingMetadata": {
      "webSearchQueries": ["UEFA Euro 2024 winner", "who won euro 2024"],
      "groundingChunks": [
        {"web": {"uri": "https://...", "title": "aljazeera.com"}}
      ],
      "groundingSupports": [{
        "segment": {"startIndex": 0, "endIndex": 85, "text": "Spain won Euro 2024..."},
        "groundingChunkIndices": [0]
      }]
    }
  }]
}
```

---

## Adding Citations

### Python

```python
def add_citations(response):
    text = response.text
    supports = response.candidates[0].grounding_metadata.grounding_supports
    chunks = response.candidates[0].grounding_metadata.grounding_chunks

    sorted_supports = sorted(supports, key=lambda s: s.segment.end_index, reverse=True)

    for support in sorted_supports:
        end_index = support.segment.end_index
        if support.grounding_chunk_indices:
            citation_links = []
            for i in support.grounding_chunk_indices:
                if i < len(chunks):
                    uri = chunks[i].web.uri
                    citation_links.append(f"[{i + 1}]({uri})")

            citation_string = ", ".join(citation_links)
            text = text[:end_index] + citation_string + text[end_index:]

    return text
```

### JavaScript

```javascript
function addCitations(response) {
    let text = response.text;
    const supports = response.candidates[0]?.groundingMetadata?.groundingSupports;
    const chunks = response.candidates[0]?.groundingMetadata?.groundingChunks;

    const sortedSupports = [...supports].sort(
        (a, b) => (b.segment?.endIndex ?? 0) - (a.segment?.endIndex ?? 0)
    );

    for (const support of sortedSupports) {
        const endIndex = support.segment?.endIndex;
        if (endIndex === undefined || !support.groundingChunkIndices?.length) continue;

        const citationLinks = support.groundingChunkIndices
            .map(i => {
                const uri = chunks[i]?.web?.uri;
                return uri ? `[${i + 1}](${uri})` : null;
            })
            .filter(Boolean);

        if (citationLinks.length > 0) {
            const citationString = citationLinks.join(", ");
            text = text.slice(0, endIndex) + citationString + text.slice(endIndex);
        }
    }
    return text;
}
```

---

## Pricing

- **Gemini 3**: Billing is per search query executed by the model. Multiple queries in one request count separately.
- **Gemini 2.5 and older**: Bill per prompt instead.

---

## Supported Models

- Gemini 3 Pro, Flash
- Gemini 2.5 Pro, Flash, Flash-Lite
- Gemini 2.0 Flash

**Note:** Older models use `google_search_retrieval` tool; current models use `google_search`.

---

## Tool Combinations

Can be combined with:
- Code execution
- URL context tools
- Function calling

```python
tools = [
    types.Tool(google_search=types.GoogleSearch()),
    types.Tool(code_execution=types.CodeExecution()),
]
```

---

## VoiceForge Application

For VoiceForge assistants, enable web search for:

- **Shopping assistants**: Real-time price comparisons
- **News readers**: Current events and headlines
- **Travel helpers**: Live transit schedules, weather
- **Recipe finders**: Search for recipes matching dietary needs
- **Medication info**: Drug interactions, side effects (with disclaimers)

```python
# Example: Shopping assistant with web search
config = types.GenerateContentConfig(
    tools=[types.Tool(google_search=types.GoogleSearch())],
    system_instruction="""You are a shopping assistant for a visually impaired user.
    When asked about products, search for current prices and availability.
    Always mention the source of price information."""
)
```
