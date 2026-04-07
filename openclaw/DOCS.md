# OpenClaw Add-on — Documentation

## Configuration Options

### AI Model

| Option | Description | Default |
|--------|-------------|---------|
| `model_provider` | `anthropic`, `openai`, `ollama`, `groq` | `anthropic` |
| `model_name` | Model name for the chosen provider | `claude-sonnet-4-6` |
| `anthropic_api_key` | Required for Anthropic | — |
| `openai_api_key` | Required for OpenAI / Groq | — |
| `openai_base_url` | Custom base URL (e.g. LiteLLM proxy, local OpenAI-compatible server) | — |

**Model name examples:**

| Provider | Example models |
|----------|---------------|
| anthropic | `claude-sonnet-4-6`, `claude-opus-4-6`, `claude-haiku-4-5-20251001` |
| openai | `gpt-4o`, `gpt-4o-mini`, `o3-mini` |
| ollama | `llama3.2`, `mistral`, `qwen2.5` |
| groq | `llama-3.3-70b-versatile`, `mixtral-8x7b-32768` |

### Home Assistant Integration

The add-on connects to Home Assistant automatically using the HA Supervisor internal token. You do **not** need to set `homeassistant_token` for basic usage.

If you want the add-on to authenticate as a specific HA user (useful for audit logs), generate a long-lived access token in **your HA Profile → Long-Lived Access Tokens** and paste it into the `homeassistant_token` field.

### Persona

Customise your assistant's name and personality via `persona_name` and `persona_description`. The description is injected into OpenClaw's `SOUL.md` and shapes every response.

### Telegram Integration

1. Message `@BotFather` on Telegram → `/newbot` → copy the token.
2. Paste it into `telegram_token`.
3. (Optional) Set `telegram_chat_ids` to a comma-separated list of your Telegram user ID(s) to restrict access.
4. Restart the add-on and message your bot.

### Discord Integration

1. Create an application at [discord.com/developers](https://discord.com/developers/applications).
2. Add a Bot, enable **Message Content Intent**, and copy the token.
3. Paste it into `discord_token`.
4. Invite the bot to your server with `bot` + `applications.commands` scopes.
5. (Optional) Set `discord_channel_ids` to restrict the bot to specific channels.

### Web Terminal

When `enable_terminal` is `true`, a ttyd web terminal is available at `/terminal/` in the ingress URL. Use it to:

- Run `openclaw` CLI commands
- Install skills: `openclaw skill install <name>`
- Check status: `openclaw status`
- View logs in real time

## Persistent Storage

| Path | Description |
|------|-------------|
| `/data/openclaw/` | OpenClaw config, memory, and credentials |
| `/config/openclaw/` | Workspace files shared with HA `/config` |

Both paths survive add-on updates and restarts.

## Ports

| Port | Service |
|------|---------|
| 48099 | nginx ingress (used by HA UI) |
| 7788 | OpenClaw gateway API |
| 7681 | ttyd web terminal |

Ports 7788 and 7681 are not exposed by default. Enable them in the **Network** tab if you need direct external access.

## Troubleshooting

**Add-on won't start**
- Check the Log tab for errors.
- Ensure your API key is correct and the provider is reachable from your network.

**OpenClaw can't control HA devices**
- Try setting an explicit `homeassistant_token` (long-lived access token from HA profile).
- Verify the token has sufficient permissions (admin recommended).

**Telegram / Discord bot not responding**
- Confirm the token is correct.
- Check logs for connection errors.
- If using `telegram_chat_ids`, make sure your ID is in the list. You can find your Telegram user ID by messaging `@userinfobot`.

**OpenClaw keeps restarting**
- Set `log_level` to `debug` and review the log output.
- Ensure the configured model name is correct for the provider.
