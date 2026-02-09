# Gemini API Audio Understanding Documentation

> Source: https://ai.google.dev/gemini-api/docs/audio
> Last Updated: February 2025

## Overview

Gemini can analyze and understand audio input to generate text responses, enabling:

- Describe, summarize, or answer questions about audio content
- Provide transcription and translation (speech to text)
- Detect and label different speakers (speaker diarization)
- Detect emotion in speech and music
- Analyze specific audio segments with timestamps

**Note**: The standard API doesn't support real-time transcription. For real-time interactions, use the Live API.

---

## Providing Audio Input

### Method 1: Upload Audio File

Use the Files API for files or requests larger than 20 MB:

**Python:**
```python
from google import genai

client = genai.Client()
myfile = client.files.upload(file="path/to/sample.mp3")

response = client.models.generate_content(
    model="gemini-3-flash-preview",
    contents=["Describe this audio clip", myfile]
)
print(response.text)
```

**JavaScript:**
```javascript
import { GoogleGenAI, createUserContent, createPartFromUri } from "@google/genai";

const ai = new GoogleGenAI({});
const myfile = await ai.files.upload({
  file: "path/to/sample.mp3",
  config: { mimeType: "audio/mp3" }
});

const response = await ai.models.generateContent({
  model: "gemini-3-flash-preview",
  contents: createUserContent([
    createPartFromUri(myfile.uri, myfile.mimeType),
    "Describe this audio clip"
  ])
});
```

### Method 2: Inline Audio Data

Pass audio data directly in the request (max 20 MB total request size):

**Python:**
```python
from google import genai
from google.genai import types

with open('path/to/small-sample.mp3', 'rb') as f:
    audio_bytes = f.read()

client = genai.Client()
response = client.models.generate_content(
  model='gemini-3-flash-preview',
  contents=[
    'Describe this audio clip',
    types.Part.from_bytes(data=audio_bytes, mime_type='audio/mp3')
  ]
)
```

---

## Transcription with Speaker Diarization

Generate detailed transcriptions with speaker labels, timestamps, language detection, translation, and emotion analysis:

**Python:**
```python
from google import genai
from google.genai import types

client = genai.Client()

prompt = """
Process the audio file and generate a detailed transcription.

Requirements:
1. Identify distinct speakers (e.g., Speaker 1, Speaker 2, or names if context allows).
2. Provide accurate timestamps for each segment (Format: MM:SS).
3. Detect the primary language of each segment.
4. If the segment is in a language different than English, also provide the English translation.
5. Identify the primary emotion of the speaker in this segment. You MUST choose exactly one of the following: Happy, Sad, Angry, Neutral.
6. Provide a brief summary of the entire audio at the beginning.
"""

response = client.models.generate_content(
  model="gemini-3-flash-preview",
  contents=[
    types.Content(parts=[
      types.Part(file_data=types.FileData(file_uri=audio_file_uri)),
      types.Part(text=prompt)
    ])
  ],
  config=types.GenerateContentConfig(
    response_mime_type="application/json",
    response_schema=types.Schema(
      type=types.Type.OBJECT,
      properties={
        "summary": types.Schema(type=types.Type.STRING),
        "segments": types.Schema(
          type=types.Type.ARRAY,
          items=types.Schema(
            type=types.Type.OBJECT,
            properties={
              "speaker": types.Schema(type=types.Type.STRING),
              "timestamp": types.Schema(type=types.Type.STRING),
              "content": types.Schema(type=types.Type.STRING),
              "language": types.Schema(type=types.Type.STRING),
              "language_code": types.Schema(type=types.Type.STRING),
              "translation": types.Schema(type=types.Type.STRING),
              "emotion": types.Schema(
                type=types.Type.STRING,
                enum=["happy", "sad", "angry", "neutral"]
              )
            },
            required=["speaker", "timestamp", "content", "language", "language_code", "emotion"]
          )
        )
      },
      required=["summary", "segments"]
    )
  )
)
```

---

## Basic Transcript

Simple transcript request:

```python
prompt = 'Generate a transcript of the speech.'
response = client.models.generate_content(
  model='gemini-3-flash-preview',
  contents=[prompt, myfile]
)
```

---

## Timestamp References

Reference specific audio sections using MM:SS format:

```python
prompt = "Provide a transcript of the speech from 02:30 to 03:29."
```

---

## Token Counting

Count tokens in audio files:

**Python:**
```python
response = client.models.count_tokens(
  model='gemini-3-flash-preview',
  contents=[myfile]
)
```

**JavaScript:**
```javascript
const countTokensResponse = await ai.models.countTokens({
  model: "gemini-3-flash-preview",
  contents: createUserContent([createPartFromUri(myfile.uri, myfile.mimeType)])
});
```

---

## Supported Audio Formats

| Format | MIME Type |
|--------|-----------|
| WAV | `audio/wav` |
| MP3 | `audio/mp3` |
| AIFF | `audio/aiff` |
| AAC | `audio/aac` |
| OGG Vorbis | `audio/ogg` |
| FLAC | `audio/flac` |

---

## Technical Details

| Specification | Value |
|--------------|-------|
| Token representation | 32 tokens per second of audio |
| 1 minute of audio | 1,920 tokens |
| Maximum length | 9.5 hours per prompt (combined) |
| Audio processing | Downsampled to 16 Kbps |
| Channels | Multi-channel combined to single channel |

---

## Capabilities

- Recognize speech in audio
- Detect emotion in speech and music
- Identify non-speech sounds (birdsong, sirens, etc.)
- Speaker diarization (label who's speaking)
- Language detection and translation
- Timestamp-based segment analysis

---

## Best Practices

1. Use Files API when total request size exceeds 20 MB
2. For repeated audio usage, upload file rather than using inline data
3. Apply structured outputs for complex transcription requirements
4. Use system instructions to customize model behavior
5. Implement post-processing and evaluation for production use
