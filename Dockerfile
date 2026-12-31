# Build k6 from source so it picks up Go and x/net fixes the official binary doesn't have yet.
# The source is pinned to the commit the v2.4.0 tag points at.
FROM --platform=$BUILDPLATFORM golang:1.27.5-alpine3.25@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS k6

# renovate: datasource=github-releases depName=grafana/k6
ARG K6_VERSION=v2.4.0
ARG K6_COMMIT=dd9395906d48437a8d7ab53e309afa47ad8d67e0
ARG TARGETARCH

WORKDIR /src
RUN set -eux; \
    apk add --no-cache git; \
    git init; \
    git remote add origin https://github.com/grafana/k6.git; \
    git fetch --depth 1 origin "${K6_COMMIT}"; \
    git checkout --detach FETCH_HEAD; \
    test "$(git rev-parse HEAD)" = "${K6_COMMIT}"; \
    git fetch --depth 1 origin "refs/tags/${K6_VERSION}"; \
    test "$(git rev-parse "FETCH_HEAD^{commit}")" = "${K6_COMMIT}"; \
    go get golang.org/x/net@v0.64.0; \
    go mod tidy; \
    go mod vendor; \
    arch="${TARGETARCH:-}"; \
    if [ -z "${arch}" ]; then \
        case "$(uname -m)" in \
            x86_64) arch=amd64 ;; \
            aarch64) arch=arm64 ;; \
            *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
        esac; \
    fi; \
    CGO_ENABLED=0 GOOS=linux GOARCH="${arch}" go build -trimpath -buildvcs=false -o /out/k6 .; \
    echo "built k6 ${K6_VERSION} for ${arch}"

# Pin the Alpine 3.25.1 multi-arch index. Renovate can bump the tag and digest together.
FROM alpine:3.25.1@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e

ENV TZ="Australia/Adelaide"

# renovate: datasource=git-refs depName=https://github.com/ohmyzsh/ohmyzsh
ARG OHMYZSH_COMMIT=fb8eb6ccb610ea99351a3c8bb76d147f2571fd02

COPY --from=k6 /out/k6 /usr/local/bin/k6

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
    chmod 755 /usr/local/bin/k6 /app/runner.sh /app/welcome.sh; \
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
