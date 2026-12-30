# Pin the Alpine 3.25.1 multi-arch index. Renovate can bump the tag and digest together.
FROM alpine:3.25.1@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e

ENV TZ="Australia/Adelaide"

# Buildx sets TARGETARCH. The uname fallback keeps a plain `docker build` working.
ARG TARGETARCH
# renovate: datasource=github-releases depName=grafana/k6
ARG K6_VERSION=v2.4.0
ARG K6_SHA256_AMD64=5a5ecf23529ccf93135bc7e5b0c1cd5126ecf5f2672e22eed1556a0ab74abb87
ARG K6_SHA256_ARM64=7bb415f59d81ad649a86f6da6b3e1bd2e4e64e84909deef13e9bca70608abccb
# renovate: datasource=git-refs depName=https://github.com/ohmyzsh/ohmyzsh
ARG OHMYZSH_COMMIT=fb8eb6ccb610ea99351a3c8bb76d147f2571fd02

WORKDIR /app

COPY sleeper.sh /app/runner.sh
COPY welcome.sh /app/welcome.sh

RUN set -eux; \
    apk upgrade --no-cache; \
    apk add --no-cache \
        bind-tools \
        netcat-openbsd \
        curl \
        wget \
        git \
        jq \
        vim \
        tmux \
        zsh \
        postgresql-client \
        redis \
        npm \
        tar \
        ca-certificates \
        sudo; \
    addgroup -g 1000 cluster; \
    adduser -D -u 1000 -G cluster -s /bin/zsh -h /home/cluster cluster; \
    echo 'cluster ALL=(ALL:ALL) NOPASSWD: ALL' > /etc/sudoers.d/cluster; \
    chmod 0440 /etc/sudoers.d/cluster; \
    visudo -c; \
    git init /tmp/oh-my-zsh; \
    git -C /tmp/oh-my-zsh remote add origin https://github.com/ohmyzsh/ohmyzsh.git; \
    git -C /tmp/oh-my-zsh fetch --depth 1 origin "${OHMYZSH_COMMIT}"; \
    git -C /tmp/oh-my-zsh checkout --detach FETCH_HEAD; \
    test "$(git -C /tmp/oh-my-zsh rev-parse HEAD)" = "${OHMYZSH_COMMIT}"; \
    rm -rf /tmp/oh-my-zsh/.git; \
    mv /tmp/oh-my-zsh /home/cluster/.oh-my-zsh; \
    cp /home/cluster/.oh-my-zsh/templates/zshrc.zsh-template /home/cluster/.zshrc; \
    arch="${TARGETARCH:-}"; \
    if [ -z "${arch}" ]; then \
        case "$(uname -m)" in \
            x86_64) arch=amd64 ;; \
            aarch64) arch=arm64 ;; \
            *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
        esac; \
    fi; \
    case "${arch}" in \
        amd64) k6_sha256="${K6_SHA256_AMD64}" ;; \
        arm64) k6_sha256="${K6_SHA256_ARM64}" ;; \
        *) echo "unsupported TARGETARCH=${arch}" >&2; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/k6.tar.gz "https://github.com/grafana/k6/releases/download/${K6_VERSION}/k6-${K6_VERSION}-linux-${arch}.tar.gz"; \
    echo "${k6_sha256}  /tmp/k6.tar.gz" | sha256sum -c -; \
    tar -xzf /tmp/k6.tar.gz -C /tmp; \
    mv "/tmp/k6-${K6_VERSION}-linux-${arch}/k6" /usr/local/bin/k6; \
    chmod 755 /usr/local/bin/k6; \
    chmod 755 /app/runner.sh /app/welcome.sh; \
    { \
        echo '# Show welcome message on interactive shell login'; \
        echo 'if [[ $- == *i* ]] && [[ -z $WELCOME_SHOWN ]]; then'; \
        echo '    export WELCOME_SHOWN=1'; \
        echo '    /app/welcome.sh'; \
        echo 'fi'; \
        echo 'export SHELL=/bin/zsh'; \
    } >> /home/cluster/.zshrc; \
    { \
        echo 'export SHELL=/bin/zsh'; \
        echo '# Auto-switch to zsh if in interactive mode and not already in zsh'; \
        echo 'if [ -t 0 ] && [ "$0" != "/bin/zsh" ] && [ "$0" != "zsh" ] && [ -z "$ZSH_SWITCHED" ]; then'; \
        echo '    export ZSH_SWITCHED=1'; \
        echo '    exec /bin/zsh'; \
        echo 'fi'; \
    } >> /home/cluster/.profile; \
    ln -sf /home/cluster/.profile /home/cluster/.ashrc; \
    chown -R cluster:cluster /home/cluster; \
    rm -rf /tmp/* /var/cache/apk/*

# Default to UID 1000. Passwordless sudo is available when the runtime allows
# privilege escalation. Restricted pods need `runAsUser: 0` or an ephemeral
# debug container instead.
USER cluster
ENV HOME=/home/cluster

ENTRYPOINT ["sh", "/app/runner.sh"]
