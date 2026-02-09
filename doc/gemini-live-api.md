# Gemini Live API Documentation

> Source: https://ai.google.dev/api/live
> Last Updated: February 2025

## Overview

The Live API is a **stateful API using WebSockets** that enables real-time bidirectional communication with Gemini models. It supports streaming text, audio, and video inputs while receiving model-generated responses.

### Key Features
- **Multimodality**: The model can see, hear, and speak
- **Low-latency**: Real-time interaction with sub-second response
- **Session memory**: Maintains context throughout conversation
- **Native audio**: Direct audio in/out without separate STT/TTS

## WebSocket Connection

### Endpoint
```
wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent
```

**Note**: Uses API version `v1beta`

---

## Session Management

### Initial Configuration
The first message after connection establishes session settings. Configuration cannot be updated during an active connection but can be modified when pausing/resuming via session resumption.

### Configuration Structure
```json
{
  "model": "string",
  "generationConfig": {
    "candidateCount": "integer",
    "maxOutputTokens": "integer",
    "temperature": "number",
    "topP": "number",
    "topK": "integer",
    "presencePenalty": "number",
    "frequencyPenalty": "number",
    "responseModalities": ["string"],
    "speechConfig": "object",
    "mediaResolution": "object"
  },
  "systemInstruction": "string",
  "tools": ["object"]
}
```

---

## Client Messages

Send JSON objects with **exactly one** of these fields:

### 1. BidiGenerateContentSetup
- **Purpose**: Session configuration (first message only)
- **Fields**:
  - `model` (required): Model resource name format `models/{model}`
  - `generationConfig` (optional): Generation parameters
  - `systemInstruction` (optional): System instructions
  - `tools[]` (optional): Available tools
  - `realtimeInputConfig` (optional): Realtime input handling
  - `sessionResumption` (optional): Session resumption config
  - `contextWindowCompression` (optional): Context window management
  - `inputAudioTranscription` (optional): Enable input transcription
  - `outputAudioTranscription` (optional): Enable output transcription
  - `proactivity` (optional): Proactivity configuration

### 2. BidiGenerateContentClientContent
- **Purpose**: Incremental conversation updates
- **Behavior**: Interrupts current model generation
- **Fields**:
  - `turns[]`: Content array
  - `turnComplete`: Boolean indicating generation should start

### 3. BidiGenerateContentRealtimeInput
- **Purpose**: Real-time audio/video/text streaming
- **Behavior**: Continuous sending without interruption
- **Fields**:
  - `audio`: Real-time audio chunks
  - `video`: Real-time video chunks
  - `text`: Real-time text input
  - `activityStart`: Marks user activity start
  - `activityEnd`: Marks user activity end
  - `audioStreamEnd`: Indicates audio stream closed

### 4. BidiGenerateContentToolResponse
- **Purpose**: Response to server tool call requests
- **Fields**:
  - `functionResponses[]`: Array of function responses matching tool call IDs

---

## Server Messages

Messages include **exactly one** field (plus optional `usageMetadata`):

### 1. BidiGenerateContentSetupComplete
- Confirms setup completion

### 2. BidiGenerateContentServerContent
- **Fields**:
  - `modelTurn`: Generated content
  - `generationComplete`: Boolean indicating generation done
  - `turnComplete`: Boolean indicating turn finished
  - `interrupted`: Boolean if interrupted
  - `groundingMetadata`: Grounding information
  - `inputTranscription`: Input audio transcription
  - `outputTranscription`: Output audio transcription

### 3. BidiGenerateContentToolCall
- Requests function execution
- **Fields**: `functionCalls[]`

### 4. BidiGenerateContentToolCallCancellation
- Cancels previous tool calls
- **Fields**: `ids[]` of calls to cancel

### 5. GoAway
- Disconnect notice
- **Fields**: `timeLeft` duration

### 6. SessionResumptionUpdate
- **Fields**:
  - `newHandle`: Resume token
  - `resumable`: Boolean if resumable now

---

## Realtime Input Configuration

### Automatic Activity Detection (Voice Activity Detection)
```json
{
  "disabled": "bool",
  "startOfSpeechSensitivity": "START_SENSITIVITY_HIGH|LOW",
  "prefixPaddingMs": "int32",
  "endOfSpeechSensitivity": "END_SENSITIVITY_HIGH|LOW",
  "silenceDurationMs": "int32"
}
```

### Activity Handling Options
- `START_OF_ACTIVITY_INTERRUPTS`: Barge-in enabled (default)
- `NO_INTERRUPTION`: No interruption

### Turn Coverage Options
- `TURN_INCLUDES_ONLY_ACTIVITY`: Only active input (default)
- `TURN_INCLUDES_ALL_INPUT`: Includes silence/inactivity

---

## Audio Format Requirements

| Direction | Format |
|-----------|--------|
| Input | 16-bit PCM, 16kHz, mono |
| Output | 24kHz sample rate |

Supported MIME types: `audio/flac`, `audio/mp3`, `audio/wav`, `audio/pcm`

---

## Python Example (Microphone Streaming)

```python
import asyncio
from google import genai
import pyaudio

client = genai.Client()

# Audio configuration
FORMAT = pyaudio.paInt16
CHANNELS = 1
SEND_SAMPLE_RATE = 16000
RECEIVE_SAMPLE_RATE = 24000
CHUNK_SIZE = 1024

pya = pyaudio.PyAudio()

# Live API config
MODEL = "gemini-2.5-flash-native-audio-preview-12-2025"
CONFIG = {
    "response_modalities": ["AUDIO"],
    "system_instruction": "You are a helpful and friendly AI assistant.",
}

audio_queue_output = asyncio.Queue()
audio_queue_mic = asyncio.Queue(maxsize=5)

async def listen_audio():
    """Captures microphone input and queues it"""
    mic_info = pya.get_default_input_device_info()
    audio_stream = await asyncio.to_thread(
        pya.open,
        format=FORMAT,
        channels=CHANNELS,
        rate=SEND_SAMPLE_RATE,
        input=True,
        input_device_index=mic_info["index"],
        frames_per_buffer=CHUNK_SIZE,
    )
    while True:
        data = await asyncio.to_thread(audio_stream.read, CHUNK_SIZE)
        await audio_queue_mic.put({"data": data, "mime_type": "audio/pcm"})

async def send_realtime(session):
    """Sends queued audio to the API"""
    while True:
        msg = await audio_queue_mic.get()
        await session.send_realtime_input(audio=msg)

async def receive_audio(session):
    """Receives API responses and queues audio for playback"""
    while True:
        turn = session.receive()
        async for response in turn:
            if response.server_content and response.server_content.model_turn:
                for part in response.server_content.model_turn.parts:
                    if part.inline_data and isinstance(part.inline_data.data, bytes):
                        audio_queue_output.put_nowait(part.inline_data.data)
        # Clear queue on interruption
        while not audio_queue_output.empty():
            audio_queue_output.get_nowait()

async def play_audio():
    """Plays queued audio through speakers"""
    stream = await asyncio.to_thread(
        pya.open, format=FORMAT, channels=CHANNELS,
        rate=RECEIVE_SAMPLE_RATE, output=True
    )
    while True:
        bytestream = await audio_queue_output.get()
        await asyncio.to_thread(stream.write, bytestream)

async def run():
    async with client.aio.live.connect(model=MODEL, config=CONFIG) as live_session:
        print("Connected to Gemini. Start speaking!")
        async with asyncio.TaskGroup() as tg:
            tg.create_task(send_realtime(live_session))
            tg.create_task(listen_audio())
            tg.create_task(receive_audio(live_session))
            tg.create_task(play_audio())

if __name__ == "__main__":
    asyncio.run(run())
```

---

## JavaScript Example

```javascript
import { GoogleGenAI, Modality } from '@google/genai';
import mic from 'mic';
import Speaker from 'speaker';

const ai = new GoogleGenAI({});

const model = 'gemini-2.5-flash-native-audio-preview-12-2025';
const config = {
  responseModalities: [Modality.AUDIO],
  systemInstruction: "You are a helpful and friendly AI assistant.",
};

async function live() {
  const audioQueue = [];

  const session = await ai.live.connect({
    model: model,
    config: config,
    callbacks: {
      onopen: () => console.log('Connected to Gemini Live API'),
      onmessage: (message) => {
        if (message.serverContent?.interrupted) {
          audioQueue.length = 0; // Clear on interruption
        }
        if (message.serverContent?.modelTurn?.parts) {
          for (const part of message.serverContent.modelTurn.parts) {
            if (part.inlineData?.data) {
              audioQueue.push(Buffer.from(part.inlineData.data, 'base64'));
            }
          }
        }
      }
    },
  });

  // Setup microphone
  const micInstance = mic({ rate: '16000', bitwidth: '16', channels: '1' });
  const micInputStream = micInstance.getAudioStream();

  micInputStream.on('data', (data) => {
    session.sendRealtimeInput({
      audio: {
        data: data.toString('base64'),
        mimeType: "audio/pcm;rate=16000"
      }
    });
  });

  micInstance.start();
}
```

---

## Context Window Compression

### Sliding Window Mechanism
- Discards content from beginning
- Preserves system instructions
- **Fields**:
  - `triggerTokens`: When to trigger (default 80% of limit)
  - `targetTokens`: Target size (default triggerTokens/2)

---

## Session Resumption

Enable with `sessionResumption` in setup:
- Server sends `SessionResumptionUpdate` messages
- Use `handle` from previous session to resume
- Not possible during function calls or active generation

---

## Proactivity Configuration

```json
{
  "proactiveAudio": true  // Model can reject irrelevant prompts
}
```

---

## Ephemeral Authentication (For Client-Side Apps)

Create tokens via `AuthTokenService.CreateToken`:
- Pass in `access_token` query parameter
- Or use `Authorization: Token {token}` header
- **Token Fields**:
  - `expireTime`: Message rejection time (max 20 hours)
  - `newSessionExpireTime`: New session cutoff (max 20 hours)
  - `uses`: Usage limit (0 = unlimited, default 1)
  - `bidiGenerateContentSetup`: Override connection setup

---

## Partner Integrations
- Pipecat by Daily
- LiveKit Agents
- Fishjam by Software Mansion
- Agent Development Kit (ADK)
- Vision Agents by Stream
- Voximplant

---

## Listening for Messages (Simple Example)

```python
async with client.aio.live.connect(model='...', config=config) as session:
    await session.send(input='Hello world!', end_of_turn=True)
    async for message in session.receive():
        print(message)
```
