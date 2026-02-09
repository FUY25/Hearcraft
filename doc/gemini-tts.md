# Gemini Text-to-Speech (TTS) Documentation

> Source: https://ai.google.dev/gemini-api/docs/speech-generation
> Last Updated: February 2025

## Overview

Gemini API provides controllable text-to-speech generation that allows you to use natural language to guide the style, accent, pace, and tone of audio output. It supports both single-speaker and multi-speaker audio generation.

## Key Features

- **Controllable speech**: Use prompts to control style, tone, accent, and pace
- **Single and multi-speaker support**: Generate conversations with up to 2 speakers
- **30 voice options**: Pre-built voices with different characteristics
- **60+ language support**: Automatic language detection
- **Context-aware**: Up to 32k token context window

---

## Supported Models

| Model | Capabilities |
|-------|-------------|
| `gemini-2.5-flash-preview-tts` | Single & multi-speaker |
| `gemini-2.5-pro-preview-tts` | Single & multi-speaker |

---

## Single-Speaker Example

### Python

```python
from google import genai
from google.genai import types
import wave

def wave_file(filename, pcm, channels=1, rate=24000, sample_width=2):
    with wave.open(filename, "wb") as wf:
        wf.setnchannels(channels)
        wf.setsampwidth(sample_width)
        wf.setframerate(rate)
        wf.writeframes(pcm)

client = genai.Client()

response = client.models.generate_content(
    model="gemini-2.5-flash-preview-tts",
    contents="Say cheerfully: Have a wonderful day!",
    config=types.GenerateContentConfig(
        response_modalities=["AUDIO"],
        speech_config=types.SpeechConfig(
            voice_config=types.VoiceConfig(
                prebuilt_voice_config=types.PrebuiltVoiceConfig(
                    voice_name='Kore',
                )
            )
        ),
    )
)

data = response.candidates[0].content.parts[0].inline_data.data
wave_file('out.wav', data)
```

### JavaScript

```javascript
import {GoogleGenAI} from '@google/genai';
import wav from 'wav';

async function saveWaveFile(filename, pcmData, channels = 1, rate = 24000, sampleWidth = 2) {
    return new Promise((resolve, reject) => {
        const writer = new wav.FileWriter(filename, {
            channels,
            sampleRate: rate,
            bitDepth: sampleWidth * 8,
        });
        writer.on('finish', resolve);
        writer.on('error', reject);
        writer.write(pcmData);
        writer.end();
    });
}

const ai = new GoogleGenAI({});

const response = await ai.models.generateContent({
    model: "gemini-2.5-flash-preview-tts",
    contents: [{ parts: [{ text: 'Say cheerfully: Have a wonderful day!' }] }],
    config: {
        responseModalities: ['AUDIO'],
        speechConfig: {
            voiceConfig: {
                prebuiltVoiceConfig: { voiceName: 'Kore' },
            },
        },
    },
});

const data = response.candidates?.[0]?.content?.parts?.[0]?.inlineData?.data;
const audioBuffer = Buffer.from(data, 'base64');
await saveWaveFile('out.wav', audioBuffer);
```

---

## Multi-Speaker Example

### Python

```python
prompt = """TTS the following conversation between Joe and Jane:
Joe: How's it going today Jane?
Jane: Not too bad, how about you?"""

response = client.models.generate_content(
    model="gemini-2.5-flash-preview-tts",
    contents=prompt,
    config=types.GenerateContentConfig(
        response_modalities=["AUDIO"],
        speech_config=types.SpeechConfig(
            multi_speaker_voice_config=types.MultiSpeakerVoiceConfig(
                speaker_voice_configs=[
                    types.SpeakerVoiceConfig(
                        speaker='Joe',
                        voice_config=types.VoiceConfig(
                            prebuilt_voice_config=types.PrebuiltVoiceConfig(
                                voice_name='Kore',
                            )
                        )
                    ),
                    types.SpeakerVoiceConfig(
                        speaker='Jane',
                        voice_config=types.VoiceConfig(
                            prebuilt_voice_config=types.PrebuiltVoiceConfig(
                                voice_name='Puck',
                            )
                        )
                    ),
                ]
            )
        )
    )
)
```

---

## Available Voices (30 Options)

| Voice Name | Characteristic |
|------------|----------------|
| Zephyr | Bright |
| Puck | Upbeat |
| Charon | Informative |
| Kore | Firm |
| Fenrir | Excitable |
| Leda | Youthful |
| Orus | Firm |
| Aoede | Breezy |
| Callirrhoe | Easy-going |
| Autonoe | Bright |
| Enceladus | Breathy |
| Iapetus | Clear |
| Umbriel | Easy-going |
| Algieba | Smooth |
| Despina | Smooth |
| Erinome | Clear |
| Algenib | Gravelly |
| Rasalgethi | Informative |
| Laomedeia | Upbeat |
| Achernar | Soft |
| Alnilam | Firm |
| Schedar | Even |
| Gacrux | Mature |
| Pulcherrima | Forward |
| Achird | Friendly |
| Zubenelgenubi | Casual |
| Vindemiatrix | Gentle |
| Sadachbia | Lively |
| Sadaltager | Knowledgeable |
| Sulafat | Warm |

---

## Controlling Speech Style with Prompts

### Single-Speaker Style Control

```
Say in a spooky whisper:
"By the pricking of my thumbs...
Something wicked this way comes"
```

### Multi-Speaker Style Control

```
Make Speaker1 sound tired and bored, and Speaker2 sound excited and happy:

Speaker1: So... what's on the agenda today?
Speaker2: You're never going to guess!
```

---

## Advanced Prompting Structure

A robust prompt includes:

1. **Audio Profile**: Character identity, archetype, age, background
2. **Scene**: Physical environment and emotional vibe
3. **Director's Notes**: Performance guidance (style, pacing, accent)
4. **Sample Context**: Contextual starting point
5. **Transcript**: The text to be spoken

### Example Full Prompt

```
# AUDIO PROFILE: Jaz R.
## "The Morning Hype"

## THE SCENE: The London Studio
It is 10:00 PM in a glass-walled studio overlooking the moonlit London skyline,
but inside, it is blindingly bright. The red "ON AIR" tally light is blazing.

### DIRECTOR'S NOTES
Style:
* The "Vocal Smile": You must hear the grin in the audio.
* Dynamics: High projection without shouting. Punchy consonants.

Pace: Speaks at an energetic pace, keeping up with the fast music.

Accent: Jaz is from Brixton, London

### TRANSCRIPT
Yes, massive vibes in the studio! You are locked in and it is absolutely
popping off in London right now...
```

---

## Supported Languages (60+)

Arabic, Bengali, Chinese, Dutch, English, French, German, Hindi, Indonesian, Italian, Japanese, Korean, Polish, Portuguese, Russian, Spanish, Tamil, Telugu, Thai, Turkish, Ukrainian, Vietnamese, and many more.

---

## Limitations

- Text-only inputs, audio-only outputs
- 32k token context window limit
- No interleaving with other modalities (use Live API for that)

---

## Configuration Parameters

| Parameter | Description |
|-----------|-------------|
| `response_modalities` | Set to `["AUDIO"]` |
| `speech_config` | Contains voice configuration |
| `voice_config` | Single-speaker configuration |
| `multi_speaker_voice_config` | Multi-speaker configuration |
| `prebuilt_voice_config` | Specifies voice name |
| `speaker` | Name used in multi-speaker prompts (must match transcript) |

---

## VoiceForge Application

For VoiceForge, recommended configuration:

```python
# Fast speech for VI users
speech_config=types.SpeechConfig(
    voice_config=types.VoiceConfig(
        prebuilt_voice_config=types.PrebuiltVoiceConfig(
            voice_name='Kore',  # Firm, clear voice
        )
    )
)

# In the prompt, control speed:
contents="Speak quickly and clearly: [your text here]"
```
