FROM debian:trixie AS base

ENV DEBIAN_FRONTEND=noninteractive TZ=Asia/Shanghai

RUN printf '%s\n' \
    'Types: deb' \
    'URIs: http://mirrors.tuna.tsinghua.edu.cn/debian' \
    'Suites: trixie trixie-updates' \
    'Components: main contrib non-free non-free-firmware' \
    'Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg' \
    '' \
    'Types: deb' \
    'URIs: http://mirrors.tuna.tsinghua.edu.cn/debian-security' \
    'Suites: trixie-security' \
    'Components: main contrib non-free non-free-firmware' \
    'Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg' \
    > /etc/apt/sources.list.d/debian.sources

RUN apt update \
    && apt install -y sudo build-essential git cmake ninja-build pkg-config \
    libwayland-dev libdecor-0-dev libxkbcommon-dev libdrm-dev libgbm-dev \
    libx11-dev libxext-dev libxrandr-dev libxcursor-dev libxfixes-dev libxi-dev \
    libasound2-dev libpulse-dev libpipewire-0.3-dev libgl-dev libegl-dev libvulkan-dev \
    libxss-dev libxtst-dev libfontconfig-dev libfreetype-dev fonts-dejavu-core \
    curl python3 rsync \
    gcc-aarch64-linux-gnu g++-aarch64-linux-gnu binutils-aarch64-linux-gnu \
    && rm -rf /var/lib/apt/lists/*

RUN dpkg --add-architecture arm64 \
    && apt update \
    && apt install -y --no-install-recommends \
        libegl-dev:arm64 \
        libgles-dev:arm64 \
        libgbm-dev:arm64 \
        libdrm-dev:arm64 \
        libxkbcommon-dev:arm64 \
        libfontconfig-dev:arm64 \
        libfreetype-dev:arm64 \
    && rm -rf /var/lib/apt/lists/*


RUN ln -fs /usr/share/zoneinfo/${TZ} /etc/localtime \
    && echo ${TZ} > /etc/timezone

ARG USERNAME=vscode
ARG USER_UID=1000
ARG USER_GID=1000


RUN groupadd --gid "${USER_GID}" "${USERNAME}" \
    && useradd --uid "${USER_UID}" --gid "${USER_GID}" --create-home --shell /bin/bash "${USERNAME}" \
    && printf '%s ALL=(ALL) NOPASSWD:ALL\n' "${USERNAME}" > /etc/sudoers.d/devcontainer \
    && chmod 0440 /etc/sudoers.d/devcontainer \
    && visudo -cf /etc/sudoers.d/devcontainer \
    && install -d -m 700 -o "${USERNAME}" -g "${USERNAME}" "/home/${USERNAME}/.ssh" \
    && mkdir -p /workspace \
    && chown "${USERNAME}:${USERNAME}" /workspace

ARG NODE_VERSION=26.14.0
ENV PATH="/home/${USERNAME}/.local/node/bin:${PATH}"
RUN case "$(dpkg --print-architecture)" in \
        amd64) node_arch=x64 ;; \
        arm64) node_arch=arm64 ;; \
        *) echo "Unsupported Node.js architecture: $(dpkg --print-architecture)" >&2; exit 1 ;; \
    esac \
    && node_archive="node-v${NODE_VERSION}-linux-${node_arch}.tar.gz" \
    && node_url="https://mirrors.tuna.tsinghua.edu.cn/nodejs-release/v${NODE_VERSION}" \
    && node_dir="/home/${USERNAME}/.local/node" \
    && cd /tmp \
    && curl -fsSLO "${node_url}/${node_archive}" \
    && curl -fsSLO "${node_url}/SHASUMS256.txt" \
    && grep -F "  ${node_archive}" SHASUMS256.txt | sha256sum -c - \
    && mkdir -p "${node_dir}" \
    && tar -xzf "${node_archive}" -C "${node_dir}" --strip-components=1 --no-same-owner \
    && chown -R "${USERNAME}:${USERNAME}" "/home/${USERNAME}/.local" \
    && rm "${node_archive}" SHASUMS256.txt \
    && node --version \
    && npm --version \
    && npm install -g corepack

WORKDIR /workspace