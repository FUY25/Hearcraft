#!/usr/bin/env python3
"""
Minimal Gemini Live API connectivity test.
- Uses WebSocket with TEXT response modality
- Sends a short user message and prints the first text response

Usage:
  GEMINI_API_KEY=... python3 scripts/test_live_api.py

Notes:
  Requires the 'websockets' package.
  If missing, install with: python3 -m pip install websockets
"""

import asyncio
import json
import math
import os
import sys

try:
    import websockets
except ImportError:
    print("Missing dependency: websockets")
    print("Install with: python3 -m pip install websockets")
    sys.exit(1)

WS_URL = "wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent"
MODEL = "models/gemini-2.5-flash-native-audio-preview-12-2025"


def build_setup_payload():
    return {
        "setup": {
            "model": MODEL,
            "generationConfig": {
                "responseModalities": ["AUDIO"],
                "temperature": 0.2,
                "maxOutputTokens": 256,
            },
            "systemInstruction": {
                "parts": [
                    {"text": "You are a concise test assistant. Reply with a short greeting."}
                ]
            },
        }
    }


def build_audio_chunk(pcm_bytes):
    return {
        "realtimeInput": {
            "audio": {
                "mimeType": "audio/pcm;rate=16000",
                "data": pcm_bytes,
            }
        }
    }


def build_audio_stream_end():
    return {"realtimeInput": {"audioStreamEnd": True}}


def generate_sine_pcm_base64(seconds=0.5, freq=440.0, sample_rate=16000):
    total_samples = int(sample_rate * seconds)
    pcm = bytearray()
    for i in range(total_samples):
        t = i / sample_rate
        sample = int(0.2 * 32767 * math.sin(2 * math.pi * freq * t))
        pcm += sample.to_bytes(2, byteorder="little", signed=True)
    return pcm


async def main():
    api_key = os.environ.get("GEMINI_API_KEY", "").strip()
    if not api_key:
        print("Set GEMINI_API_KEY in your environment.")
        sys.exit(1)

    ws_url = f"{WS_URL}?key={api_key}"

    try:
        async with websockets.connect(ws_url, ping_interval=20) as ws:
            await ws.send(json.dumps(build_setup_payload()))

            setup_ok = False
            for _ in range(20):
                try:
                    raw = await asyncio.wait_for(ws.recv(), timeout=5)
                except asyncio.TimeoutError:
                    print("Timed out waiting for response")
                    return
                msg = json.loads(raw)
                if "setupComplete" in msg:
                    setup_ok = True
                    break
            if not setup_ok:
                print("Did not receive setupComplete")
                return
            print("Setup complete")

            pcm_bytes = generate_sine_pcm_base64()
            import base64
            audio_b64 = base64.b64encode(pcm_bytes).decode("ascii")
            await ws.send(json.dumps(build_audio_chunk(audio_b64)))
            await ws.send(json.dumps(build_audio_stream_end()))
            print("Sent audio test tone")

            for _ in range(50):
                try:
                    raw = await asyncio.wait_for(ws.recv(), timeout=5)
                except asyncio.TimeoutError:
                    print("Timed out waiting for response")
                    return
                msg = json.loads(raw)
                server_content = msg.get("serverContent", {})
                model_turn = server_content.get("modelTurn", {})
                parts = model_turn.get("parts", [])
                for part in parts:
                    text = part.get("text")
                    if text:
                        print("Received text:", text)
                        return
                    inline = part.get("inlineData") or part.get("inline_data") or part.get("inlineData")
                    if inline and isinstance(inline, dict):
                        data_b64 = inline.get("data")
                        if data_b64:
                            print("Received audio bytes (base64 length):", len(data_b64))
                            return

            print("No text response received")
    except Exception as exc:
        print("WebSocket error:", exc)
        sys.exit(2)


if __name__ == "__main__":
    asyncio.run(main())
