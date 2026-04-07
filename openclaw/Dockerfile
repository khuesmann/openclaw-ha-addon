ARG BUILD_FROM=debian:bookworm-slim
FROM ${BUILD_FROM}

# Avoid interactive prompts during package install
ENV DEBIAN_FRONTEND=noninteractive

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash \
    curl \
    git \
    nginx \
    jq \
    ca-certificates \
    gnupg \
    procps \
    rsync \
    && rm -rf /var/lib/apt/lists/*

# Install Node.js 22 LTS via NodeSource
RUN mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
       | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_22.x nodistro main" \
       > /etc/apt/sources.list.d/nodesource.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/* \
    && node --version

# Install ttyd web terminal — architecture-aware
ARG BUILD_ARCH=amd64
RUN set -e; \
    case "${BUILD_ARCH}" in \
        amd64)   TTYD_ARCH=x86_64 ;; \
        aarch64) TTYD_ARCH=aarch64 ;; \
        armv7)   TTYD_ARCH=arm ;; \
        *) echo "Skipping ttyd for ${BUILD_ARCH}" && exit 0 ;; \
    esac; \
    TTYD_VER=$(curl -fsSL https://api.github.com/repos/tsl0922/ttyd/releases/latest \
        | jq -r '.tag_name'); \
    curl -fsSL \
        "https://github.com/tsl0922/ttyd/releases/download/${TTYD_VER}/ttyd.${TTYD_ARCH}" \
        -o /usr/local/bin/ttyd \
    && chmod +x /usr/local/bin/ttyd \
    && echo "Installed ttyd ${TTYD_VER} for ${TTYD_ARCH}"

# Install OpenClaw globally via npm
RUN npm install -g openclaw@latest --prefer-online \
    && openclaw --version

# Copy rootfs overlay into the container
COPY rootfs /

# Ensure scripts are executable
RUN chmod +x /run.sh /usr/local/bin/oc-setup.sh

EXPOSE 48099 7788 7681

LABEL \
    io.hass.name="OpenClaw" \
    io.hass.description="Personal AI assistant with Home Assistant smart home control" \
    io.hass.type="addon" \
    io.hass.version="1.0.0"

CMD ["/run.sh"]
