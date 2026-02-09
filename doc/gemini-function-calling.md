# Gemini Function Calling Documentation

> Source: https://ai.google.dev/gemini-api/docs/function-calling
> Last Updated: February 2025

## Overview

Function calling enables Gemini models to connect with external tools and APIs. Instead of only generating text, models can determine when to call specific functions and provide necessary parameters for real-world actions.

### Primary Use Cases

1. **Augment Knowledge**: Access external data from databases, APIs, and knowledge bases
2. **Extend Capabilities**: Use external tools for computations beyond model limitations
3. **Take Actions**: Interact with external systems (schedule appointments, send emails, control IoT devices)

---

## How Function Calling Works

1. **Define Function Declaration**: Create function declarations describing name, parameters, and purpose
2. **Call LLM with declarations**: Send user prompt with function declaration(s); model analyzes and returns structured JSON
3. **Execute Function Code**: Your application extracts function name/args and executes the corresponding function
4. **Create User-Friendly Response**: Send execution result back to model for final response generation

The model supports calling multiple functions in one turn (parallel) and in sequence (compositional).

---

## Step-by-Step Implementation

### Step 1: Define a Function Declaration

**Python:**
```python
set_light_values_declaration = {
    "name": "set_light_values",
    "description": "Sets the brightness and color temperature of a light.",
    "parameters": {
        "type": "object",
        "properties": {
            "brightness": {
                "type": "integer",
                "description": "Light level from 0 to 100. Zero is off and 100 is full brightness",
            },
            "color_temp": {
                "type": "string",
                "enum": ["daylight", "cool", "warm"],
                "description": "Color temperature of the light fixture",
            },
        },
        "required": ["brightness", "color_temp"],
    },
}

def set_light_values(brightness: int, color_temp: str) -> dict[str, int | str]:
    """Set the brightness and color temperature of a room light."""
    return {"brightness": brightness, "colorTemperature": color_temp}
```

**JavaScript:**
```javascript
import { Type } from '@google/genai';

const setLightValuesFunctionDeclaration = {
  name: 'set_light_values',
  description: 'Sets the brightness and color temperature of a light.',
  parameters: {
    type: Type.OBJECT,
    properties: {
      brightness: {
        type: Type.NUMBER,
        description: 'Light level from 0 to 100',
      },
      color_temp: {
        type: Type.STRING,
        enum: ['daylight', 'cool', 'warm'],
        description: 'Color temperature of the light fixture',
      },
    },
    required: ['brightness', 'color_temp'],
  },
};
```

### Step 2: Call Model with Function Declarations

**Python:**
```python
from google.genai import types

client = genai.Client()
tools = types.Tool(function_declarations=[set_light_values_declaration])
config = types.GenerateContentConfig(tools=[tools])

contents = [
    types.Content(
        role="user", parts=[types.Part(text="Turn the lights down to a romantic level")]
    )
]

response = client.models.generate_content(
    model="gemini-3-flash-preview",
    contents=contents,
    config=config,
)

print(response.candidates[0].content.parts[0].function_call)
```

### Step 3: Execute Function Code

**Python:**
```python
tool_call = response.candidates[0].content.parts[0].function_call

if tool_call.name == "set_light_values":
    result = set_light_values(**tool_call.args)
    print(f"Function execution result: {result}")
```

### Step 4: Send Result Back to Model

**Python:**
```python
function_response_part = types.Part.from_function_response(
    name=tool_call.name,
    response={"result": result},
)

contents.append(response.candidates[0].content)
contents.append(types.Content(role="user", parts=[function_response_part]))

final_response = client.models.generate_content(
    model="gemini-3-flash-preview",
    config=config,
    contents=contents,
)

print(final_response.text)
```

---

## Function Declaration Structure

| Field | Type | Description |
|-------|------|-------------|
| `name` | string | Unique function identifier (use underscores/camelCase, no spaces) |
| `description` | string | Clear explanation of function purpose and capabilities |
| `parameters` | object | Parameter definitions |
| `parameters.type` | string | Overall data type (typically "object") |
| `parameters.properties` | object | Individual parameter definitions |
| `parameters.required` | array | Mandatory parameter names |

---

## Function Calling Modes

| Mode | Behavior |
|------|----------|
| **AUTO** (Default) | Model decides whether to generate text or call function |
| **ANY** | Model always predicts a function call; guarantees schema adherence |
| **NONE** | Model prohibited from making function calls |
| **VALIDATED** (Preview) | Model constrained to predict function calls or text; ensures schema adherence |

**Python Example:**
```python
tool_config = types.ToolConfig(
    function_calling_config=types.FunctionCallingConfig(
        mode="ANY",
        allowed_function_names=["get_current_temperature"]
    )
)

config = types.GenerateContentConfig(
    tools=[tools],
    tool_config=tool_config,
)
```

---

## Parallel Function Calling

Execute multiple independent functions simultaneously:

```python
# Model returns multiple function calls for "Turn this place into a party!"
for fn in response.function_calls:
    args = ", ".join(f"{key}={val}" for key, val in fn.args.items())
    print(f"{fn.name}({args})")

# Output:
# power_disco_ball(power=True)
# start_music(genre="party", volume=80)
# dim_lights(brightness=30)
```

---

## Compositional Function Calling

Chain multiple function calls to fulfill complex requests:

```python
def get_weather_forecast(location: str) -> dict:
    """Gets the current weather temperature for a given location."""
    return {"temperature": 25, "unit": "celsius"}

def set_thermostat_temperature(temperature: int) -> dict:
    """Sets the thermostat to a desired temperature."""
    return {"status": "success"}

config = types.GenerateContentConfig(
    tools=[get_weather_forecast, set_thermostat_temperature]
)

response = client.models.generate_content(
    model="gemini-3-flash-preview",
    contents="If it's warmer than 20°C in London, set thermostat to 20°C, else 18°C",
    config=config,
)
```

---

## Automatic Function Calling (Python Only)

Python SDK can automatically convert functions to declarations and handle execution:

```python
def get_current_temperature(location: str) -> dict:
    """Gets the current temperature for a given location.

    Args:
        location: The city and state, e.g. San Francisco, CA

    Returns:
        A dictionary containing the temperature and unit.
    """
    return {"temperature": 25, "unit": "Celsius"}

config = types.GenerateContentConfig(
    tools=[get_current_temperature]  # Pass function directly
)

response = client.models.generate_content(
    model="gemini-3-flash-preview",
    contents="What's the temperature in Boston?",
    config=config,
)
```

---

## Multi-Tool Use

Combine native tools (Google Search, code execution) with function calling:

```python
tools = [
    {'google_search': {}},
    {'code_execution': {}},
    {'function_declarations': [turn_on_lights_schema, turn_off_lights_schema]}
]
```

---

## Supported Models

| Model | Function Calling | Parallel | Compositional |
|-------|-----------------|----------|---------------|
| Gemini 3 Pro | ✔️ | ✔️ | ✔️ |
| Gemini 3 Flash | ✔️ | ✔️ | ✔️ |
| Gemini 2.5 Pro | ✔️ | ✔️ | ✔️ |
| Gemini 2.5 Flash | ✔️ | ✔️ | ✔️ |
| Gemini 2.5 Flash-Lite | ✔️ | ✔️ | ✔️ |
| Gemini 2.0 Flash | ✔️ | ✔️ | ✔️ |
| Gemini 2.0 Flash-Lite | ❌ | ❌ | ❌ |

---

## Best Practices

1. **Descriptions**: Be extremely clear and specific; model relies on these for function selection
2. **Naming**: Use descriptive names without spaces/periods/dashes
3. **Strong Typing**: Use specific types; use enums for limited value sets
4. **Tool Selection**: Provide only relevant tools (max 10-20 recommended)
5. **Prompt Engineering**:
   - Provide context (define role)
   - Give instructions on when/how to use functions
   - Encourage clarification questions
6. **Temperature**: Use low temperature (0) for deterministic calls; keep at 1.0 for Gemini 3
7. **Validation**: Validate significant function calls with users before execution
8. **Error Handling**: Return informative error messages
9. **Security**: Use proper authentication; avoid exposing sensitive data
10. **Token Limits**: Function descriptions count toward token limits; simplify if needed

---

## VoiceForge Application

For VoiceForge, function calling enables:

```python
# Location-based functions
get_current_location_declaration = {
    "name": "get_current_location",
    "description": "Gets the user's current GPS location",
    "parameters": {"type": "object", "properties": {}}
}

get_weather_declaration = {
    "name": "get_weather",
    "description": "Gets weather for a location",
    "parameters": {
        "type": "object",
        "properties": {
            "latitude": {"type": "number"},
            "longitude": {"type": "number"}
        },
        "required": ["latitude", "longitude"]
    }
}

find_nearby_places_declaration = {
    "name": "find_nearby_places",
    "description": "Finds nearby places like pharmacies, restaurants, bus stops",
    "parameters": {
        "type": "object",
        "properties": {
            "place_type": {"type": "string", "enum": ["pharmacy", "restaurant", "bus_stop", "hospital"]},
            "latitude": {"type": "number"},
            "longitude": {"type": "number"}
        },
        "required": ["place_type", "latitude", "longitude"]
    }
}
```
