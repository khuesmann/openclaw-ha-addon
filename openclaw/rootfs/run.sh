#!/usr/bin/env bash
# OpenClaw Home Assistant Add-on — main entrypoint
set -euo pipefail

OPTIONS_FILE="/data/options.json"

# ─── Logging helpers ───────────────────────────────────────────────────────────
log()     { echo "[openclaw] $(date '+%F %T') INFO  $*"; }
log_warn(){ echo "[openclaw] $(date '+%F %T') WARN  $*" >&2; }
log_err() { echo "[openclaw] $(date '+%F %T') ERROR $*" >&2; }

# ─── Read option from options.json ────────────────────────────────────────────
# Usage: opt <key> [default]
opt() {
    local val
    val="$(jq -r --arg k "$1" '.[$k] // empty' "${OPTIONS_FILE}" 2>/dev/null || true)"
    echo "${val:-${2:-}}"
}

log "Starting OpenClaw add-on..."
log "Reading add-on configuration from ${OPTIONS_FILE}..."

# ─── Read all config options ────────────────────────────────────────────────────
MODEL_PROVIDER="$(opt model_provider anthropic)"
MODEL_NAME="$(opt model_name claude-sonnet-4-6)"
PERSONA_NAME="$(opt persona_name ClawBot)"
PERSONA_DESC="$(opt persona_description 'I am ClawBot, your personal Home Assistant AI.')"
ENABLE_TERMINAL="$(opt enable_terminal true)"
TERMINAL_PORT="$(opt terminal_port 7681)"
LOG_LEVEL="$(opt log_level info)"

ANTHROPIC_API_KEY="$(opt anthropic_api_key)"
OPENAI_API_KEY="$(opt openai_api_key)"
OPENAI_BASE_URL="$(opt openai_base_url)"
HA_TOKEN="$(opt homeassistant_token)"
TELEGRAM_TOKEN="$(opt telegram_token)"
TELEGRAM_CHAT_IDS="$(opt telegram_chat_ids)"
DISCORD_TOKEN="$(opt discord_token)"
DISCORD_CHANNEL_IDS="$(opt discord_channel_ids)"

# ─── Validate required fields ────────────────────────────────────────────────────
if [[ "${MODEL_PROVIDER}" == "anthropic" && -z "${ANTHROPIC_API_KEY}" ]]; then
    log_err "anthropic_api_key is required when model_provider is 'anthropic'."
    exit 1
fi
if [[ "${MODEL_PROVIDER}" =~ ^(openai|groq)$ && -z "${OPENAI_API_KEY}" ]]; then
    log_err "openai_api_key is required when model_provider is '${MODEL_PROVIDER}'."
    exit 1
fi

# Validate terminal port
if ! [[ "${TERMINAL_PORT}" =~ ^[0-9]+$ ]] \
        || (( TERMINAL_PORT < 1024 || TERMINAL_PORT > 65535 )); then
    log_warn "terminal_port '${TERMINAL_PORT}' is invalid, defaulting to 7681."
    TERMINAL_PORT=7681
fi

# ─── Persistent storage paths ─────────────────────────────────────────────────
OPENCLAW_DATA_DIR="/data/openclaw"
OPENCLAW_WORKSPACE_DIR="/config/openclaw"
mkdir -p "${OPENCLAW_DATA_DIR}" "${OPENCLAW_WORKSPACE_DIR}"

# Point XDG dirs to persistent volume so config survives container rebuilds
export XDG_CONFIG_HOME="${OPENCLAW_DATA_DIR}/config"
export XDG_DATA_HOME="${OPENCLAW_DATA_DIR}/data"
export XDG_CACHE_HOME="${OPENCLAW_DATA_DIR}/cache"
mkdir -p "${XDG_CONFIG_HOME}" "${XDG_DATA_HOME}" "${XDG_CACHE_HOME}"

OPENCLAW_CFG_DIR="${XDG_CONFIG_HOME}/openclaw"
mkdir -p "${OPENCLAW_CFG_DIR}"

# ─── Home Assistant connection ────────────────────────────────────────────────
# The HA supervisor injects SUPERVISOR_TOKEN. Use it unless user provided one.
if [[ -n "${HA_TOKEN}" ]]; then
    HA_URL="http://homeassistant:8123"
    log "Using user-supplied Home Assistant token (${HA_URL})."
else
    HA_TOKEN="${SUPERVISOR_TOKEN:-}"
    HA_URL="http://supervisor/core"
    log "Using supervisor token for Home Assistant connection (${HA_URL})."
fi

# ─── Export API keys into environment ────────────────────────────────────────
[[ -n "${ANTHROPIC_API_KEY}" ]] && export ANTHROPIC_API_KEY
[[ -n "${OPENAI_API_KEY}" ]]    && export OPENAI_API_KEY
[[ -n "${OPENAI_BASE_URL}" ]]   && export OPENAI_BASE_URL

# ─── Write OpenClaw config and persona ───────────────────────────────────────
log "Writing OpenClaw configuration..."
/usr/local/bin/oc-setup.sh \
    "${MODEL_PROVIDER}" \
    "${MODEL_NAME}" \
    "${PERSONA_NAME}" \
    "${OPENCLAW_CFG_DIR}" \
    "${HA_URL}" \
    "${HA_TOKEN}" \
    "${TELEGRAM_TOKEN}" \
    "${TELEGRAM_CHAT_IDS}" \
    "${DISCORD_TOKEN}" \
    "${DISCORD_CHANNEL_IDS}"

# Write SOUL.md with persona description
cat > "${OPENCLAW_CFG_DIR}/SOUL.md" <<SOUL
# ${PERSONA_NAME}

${PERSONA_DESC}

## Home Assistant Context
You have direct access to the user's Home Assistant instance at ${HA_URL}.
You can query entity states, trigger automations, control lights, switches,
climate devices, media players, and more. Always prefer concise, actionable
responses. When controlling devices, confirm the action taken.
SOUL

# ─── Render nginx ingress config ──────────────────────────────────────────────
log "Configuring nginx ingress proxy on port 48099..."
mkdir -p /tmp/nginx_client_body /tmp/nginx_proxy /tmp/nginx_fastcgi \
         /tmp/nginx_uwsgi /tmp/nginx_scgi
sed "s|%%OC_PORT%%|7788|g; s|%%TERMINAL_PORT%%|${TERMINAL_PORT}|g" \
    /etc/nginx/nginx.conf.tmpl > /etc/nginx/nginx.conf

# ─── Signal handlers ──────────────────────────────────────────────────────────
NGINX_PID=""
TTYD_PID=""
OC_PID=""

cleanup() {
    log "Shutting down OpenClaw add-on..."
    [[ -n "${NGINX_PID}" ]] && kill "${NGINX_PID}" 2>/dev/null || true
    [[ -n "${TTYD_PID}" ]]  && kill "${TTYD_PID}"  2>/dev/null || true
    [[ -n "${OC_PID}" ]]    && kill "${OC_PID}"    2>/dev/null || true
    exit 0
}
trap cleanup SIGTERM SIGINT

# ─── Start nginx ──────────────────────────────────────────────────────────────
nginx -g "daemon off;" &
NGINX_PID=$!
log "nginx started (PID ${NGINX_PID})"

# ─── Start ttyd web terminal ──────────────────────────────────────────────────
if [[ "${ENABLE_TERMINAL}" == "true" ]]; then
    if command -v ttyd &>/dev/null; then
        ttyd \
            --port "${TERMINAL_PORT}" \
            --writable \
            --interface 127.0.0.1 \
            bash &
        TTYD_PID=$!
        log "ttyd web terminal started on port ${TERMINAL_PORT} (PID ${TTYD_PID})"
    else
        log_warn "ttyd not found — web terminal disabled."
    fi
fi

# ─── Start OpenClaw gateway ───────────────────────────────────────────────────
export OPENCLAW_LOG_LEVEL="${LOG_LEVEL}"
export OPENCLAW_WORKSPACE="${OPENCLAW_WORKSPACE_DIR}"
cd "${OPENCLAW_CFG_DIR}"

log "Starting OpenClaw gateway on port 7788..."

while true; do
    openclaw gateway --port 7788 --bind 0.0.0.0 &
    OC_PID=$!
    log "OpenClaw gateway started (PID ${OC_PID})"

    wait "${OC_PID}" || true
    EXIT_CODE=$?
    log_warn "OpenClaw exited (code ${EXIT_CODE}). Restarting in 5 seconds..."
    sleep 5
done
