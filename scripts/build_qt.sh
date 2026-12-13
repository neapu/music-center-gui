#!/bin/bash

set -e

WORKDIR="$(cd "$(dirname "$0")/.." && pwd)"

MIRROR="https://mirrors.aliyun.com/qt"
MODULES=("qtshadertools" "qtlanguageserver" "qtdeclarative" "qtwebsockets" "qtsvg")
QT_VERSION="6.12.1"
QT_SERIES="6.12"
BASE_URL="$MIRROR/official_releases/qt/${QT_SERIES}/${QT_VERSION}/submodules/"
QT_DIR="$WORKDIR/qt"
CACHE_DIR="$QT_DIR/cache"
SRC_DIR="$CACHE_DIR/src"
BUILD_DIR="$CACHE_DIR/build"
HOST_PREFIX="$QT_DIR/$QT_VERSION/host"
TARGET_PREFIX="$QT_DIR/$QT_VERSION/aarch64"

echo "Building Qt project"

# echo "Workdir: $WORKDIR"
# echo "Qt dir: $QT_DIR"
# echo "Cache: $CACHE_DIR"
# echo "Host: $HOST_PREFIX"
# echo "Target: $TARGET_PREFIX"

mkdir -p "$CACHE_DIR" "$SRC_DIR"

curl -fSL -o "$CACHE_DIR/md5sums.txt" "${BASE_URL}md5sums.txt"

verify_md5() {
    local file_name="$1"
    local expected

    expected=$(awk -v f="$file_name" '{ sub(/^\*/, "", $2); if ($2 == f) print }' "$CACHE_DIR/md5sums.txt")
    if [ -z "$expected" ]; then
        echo "Error: $file_name not found in md5sums.txt" >&2
        return 1
    fi

    (cd "$CACHE_DIR" && printf '%s\n' "$expected" | md5sum -c -)
}

download_module() {
    local module="$1"
    local file_name="${module}-everywhere-src-${QT_VERSION}.tar.xz"
    local file_path="$CACHE_DIR/$file_name"
    local src_dir="$SRC_DIR/$module-$QT_VERSION"
    local tmp_dir="${src_dir}.tmp"

    # 若源码目录已存在，直接跳过下载和解压
    if [ -d "$src_dir" ]; then
        echo "Source directory already exists for $module, skipping"
        return 0
    fi

    # 若本地已有缓存且校验通过，可跳过下载
    if [ -f "$file_path" ] && verify_md5 "$file_name" >/dev/null 2>&1; then
        echo "Verified cached $file_name"
    else
        curl -fSL -o "$file_path" "${BASE_URL}${file_name}"
        verify_md5 "$file_name"
    fi

    echo "Extracting $file_name to $src_dir"
    rm -rf "$tmp_dir"
    mkdir -p "$tmp_dir"
    if tar -xJf "$file_path" -C "$tmp_dir" --strip-components=1; then
        mv "$tmp_dir" "$src_dir"
    else
        rm -rf "$tmp_dir"
        return 1
    fi
}

build_qt_host() {
    local module="$1"
    echo "Building host for $module"
    local src="$SRC_DIR/$module-$QT_VERSION"

    # configure
    if [[ "$module" == "qtbase" ]]; then
        cmake -S "$src" -B "$BUILD_DIR/$module-$QT_VERSION-host" \
            -G "Ninja" \
            -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_INSTALL_PREFIX="$HOST_PREFIX" \
            -DCMAKE_PREFIX_PATH="$HOST_PREFIX" \
            -DQT_BUILD_EXAMPLES=OFF \
            -DQT_BUILD_TESTS=OFF \
            -DFEATURE_fontconfig=ON
    else
        cmake -S "$src" -B "$BUILD_DIR/$module-$QT_VERSION-host" \
            -G "Ninja" \
            -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_INSTALL_PREFIX="$HOST_PREFIX" \
            -DCMAKE_PREFIX_PATH="$HOST_PREFIX" \
            -DQT_BUILD_EXAMPLES=OFF \
            -DQT_BUILD_TESTS=OFF
    fi

    cmake --build "$BUILD_DIR/$module-$QT_VERSION-host" --parallel $(nproc)
    cmake --install "$BUILD_DIR/$module-$QT_VERSION-host"
}

build_qt_target() {
    local module="$1"
    echo "Building target for $module"
    local src="$SRC_DIR/$module-$QT_VERSION"

    # configure
    if [[ "$module" == "qtbase" ]]; then
        cmake -S "$src" -B "$BUILD_DIR/$module-$QT_VERSION-target" \
            -G "Ninja" \
            -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_TOOLCHAIN_FILE="$WORKDIR/scripts/aarch64-toolchain.cmake" \
            -DCMAKE_INSTALL_PREFIX="$TARGET_PREFIX" \
            -DCMAKE_PREFIX_PATH="$TARGET_PREFIX" \
            -DQT_BUILD_EXAMPLES=OFF \
            -DQT_BUILD_TESTS=OFF \
            -DQT_TARGET_PREFIX="$TARGET_PREFIX" \
            -DQT_HOST_PATH="$HOST_PREFIX" \
            -DINPUT_OPENGL=es2 \
            -DFEATURE_eglfs=ON
    else
        cmake -S "$src" -B "$BUILD_DIR/$module-$QT_VERSION-target" \
            -G "Ninja" \
            -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_TOOLCHAIN_FILE="$WORKDIR/scripts/aarch64-toolchain.cmake" \
            -DCMAKE_INSTALL_PREFIX="$TARGET_PREFIX" \
            -DCMAKE_PREFIX_PATH="$TARGET_PREFIX" \
            -DQT_BUILD_EXAMPLES=OFF \
            -DQT_BUILD_TESTS=OFF \
            -DQT_TARGET_PREFIX="$TARGET_PREFIX" \
            -DQT_HOST_PATH="$HOST_PREFIX"
    fi

    cmake --build "$BUILD_DIR/$module-$QT_VERSION-target" --parallel $(nproc)
    cmake --install "$BUILD_DIR/$module-$QT_VERSION-target"
}

# qtbase是基础
download_module "qtbase"
build_qt_host "qtbase"
build_qt_target "qtbase"

for module in "${MODULES[@]}"; do
    download_module "$module"
    build_qt_host "$module"
    build_qt_target "$module"
done

# 创建版本软链
ln -sf "$QT_DIR/$QT_VERSION" "$QT_DIR/current"