# OpenClaw — Home Assistant Add-on

Run [OpenClaw](https://openclaw.ai) as a supervised Home Assistant add-on. OpenClaw is a personal AI assistant that can understand natural language and control your smart home.

## Features

- **Natural language control** — "Turn off all downstairs lights", "Set bedroom to 21 degrees"
- **Status queries** — "Is the garage door open?", "What's the temperature in the kitchen?"
- **Automation triggering** — Run any HA automation by name
- **Multi-model** — Claude, GPT-4, Ollama local models, Groq
- **Messaging** — Optionally connect via Telegram or Discord
- **Web UI** — Full browser-based chat interface via HA Ingress
- **Web terminal** — Optional ttyd terminal for advanced configuration

## Quick Start

1. Install the add-on.
2. Set your **AI Model Provider** and **API Key** in the Configuration tab.
3. Start the add-on.
4. Open the Web UI via the **Open Web UI** button.

The add-on automatically connects to your Home Assistant instance using the supervisor token — no separate HA token needed.

## Full documentation

See [DOCS.md](DOCS.md) for detailed setup, messaging integrations, and troubleshooting.
