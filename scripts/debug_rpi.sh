#!/bin/bash

# 在树莓派真机调试

set -e

WORKDIR="$(cd "$(dirname "$0")/.." && pwd)"
RPI_HOST="${RPI_HOST:-neapu@192.168.2.14}"
REMOTE_DIR="${REMOTE_DIR:-~/music-center-gui}"
APP_NAME="media-center-gui"
QT_TARGET_DIR="$WORKDIR/qt/current/aarch64"

cd "$WORKDIR"

# 先编译 raspberry 版本
cmake --preset rpi
cmake --build "$WORKDIR/build-rpi" --parallel "$(nproc)"

# 确保远程目录存在
ssh "$RPI_HOST" "mkdir -p $REMOTE_DIR/qt"

# 推送可执行文件
rsync -avz "$WORKDIR/rpi_bin/$APP_NAME" "$RPI_HOST:$REMOTE_DIR/"

# 增量同步 Qt 运行时（排除静态库和构建元数据）
rsync -az --delete \
    --exclude='cmake' \
    --exclude='*.a' \
    --exclude='*.prl' \
    --exclude='objects-*' \
    "$QT_TARGET_DIR/lib" \
    "$QT_TARGET_DIR/plugins" \
    "$QT_TARGET_DIR/qml" \
    "$RPI_HOST:$REMOTE_DIR/qt/"

# 在树莓派上重启并运行程序
SSH_OPTS=()
if [ -t 0 ]; then
    SSH_OPTS+=("-t")
fi

REMOTE_ARGS=""
if [ "$#" -gt 0 ]; then
    printf -v REMOTE_ARGS ' %q' "$@"
fi

ssh "${SSH_OPTS[@]}" "$RPI_HOST" "
    PROC_COMM=\"${APP_NAME:0:15}\"
    if pkill -x \"\$PROC_COMM\" 2>/dev/null; then
        for _ in 1 2 3 4 5 6 7 8 9 10; do
            pgrep -x \"\$PROC_COMM\" >/dev/null 2>&1 || break
            sleep 0.2
        done
        pkill -9 -x \"\$PROC_COMM\" 2>/dev/null || true
    fi
    cd $REMOTE_DIR
    export MUSIC_CENTER_URL=http://localhost:7458
    export LD_LIBRARY_PATH=\"\$PWD/qt/lib\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}\"
    export QT_PLUGIN_PATH=\"\$PWD/qt/plugins\"
    export QML_IMPORT_PATH=\"\$PWD/qt/qml\"
    export QT_QPA_PLATFORM=\"\${QT_QPA_PLATFORM:-eglfs}\"
    exec ./$APP_NAME$REMOTE_ARGS
"

