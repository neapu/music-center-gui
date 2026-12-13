#!/usr/bin/env bash
set -euo pipefail

# Music Center GUI (Raspberry Pi aarch64) Release Packaging Script
# Runs in the cross-compile devcontainer (or on host with --skip-build).
# Produces a self-contained, relocatable tarball with a pruned Qt 6 runtime + .sha256 checksum.

WORKDIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="media-center-gui"
PKG_PREFIX="music-center-gui"
VERSION=""
OUTPUT_DIR="${WORKDIR}/dist"
SKIP_BUILD=0

print_usage() {
  cat <<'EOF'
Music Center GUI 树莓派 AArch64 Release 打包脚本

用法:
  bash scripts/package_rpi.sh [选项]

选项:
  -v, --version <ver>   发布版本号（例如 v1.0.0；默认自动读取 git tag 或 v1.0.0）
  -o, --output <dir>    输出目录（默认: dist/）
      --skip-build      跳过交叉编译，直接打包现有的 rpi_bin/media-center-gui
  -h, --help            显示帮助信息

示例:
  bash scripts/package_rpi.sh --version v1.0.0
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -v|--version)
      VERSION="$2"
      shift 2
      ;;
    -o|--output)
      OUTPUT_DIR="$2"
      shift 2
      ;;
    --skip-build)
      SKIP_BUILD=1
      shift
      ;;
    -h|--help)
      print_usage
      exit 0
      ;;
    *)
      echo "[ERROR] 未知参数: $1" >&2
      print_usage
      exit 1
      ;;
  esac
done

info() { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; }

resolve_qt_target_dir() {
  if [[ -d "${WORKDIR}/qt/current/aarch64/lib" ]]; then
    echo "${WORKDIR}/qt/current/aarch64"
    return 0
  fi
  local found
  found="$(find "${WORKDIR}/qt" -maxdepth 2 -type d -name "aarch64" 2>/dev/null | sort -V | tail -n 1 || true)"
  if [[ -n "$found" && -d "${found}/lib" ]]; then
    echo "$found"
    return 0
  fi
  return 1
}

if [[ -z "$VERSION" ]]; then
  if git -C "$WORKDIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    VERSION="$(git -C "$WORKDIR" describe --tags --exact-match 2>/dev/null || true)"
  fi
fi

QT_TARGET_DIR="$(resolve_qt_target_dir || true)"
if [[ -z "$QT_TARGET_DIR" ]]; then
  err "未找到 Qt aarch64 运行时目录（期望 ${WORKDIR}/qt/*/aarch64/lib）"
  exit 1
fi
QT_VERSION="$(basename "$(dirname "$QT_TARGET_DIR")")"

if [[ "$SKIP_BUILD" != "1" ]]; then
  info "交叉编译树莓派 AArch64 Release 版本"
  cmake -S "$WORKDIR" --preset rpi
  cmake --build "${WORKDIR}/build-rpi" --parallel "$(nproc)"
else
  info "跳过编译，复用已有产物 ${WORKDIR}/rpi_bin/${APP_NAME}"
fi

BIN_PATH="${WORKDIR}/rpi_bin/${APP_NAME}"
if [[ ! -f "$BIN_PATH" ]]; then
  err "未找到可执行文件: ${BIN_PATH}"
  exit 1
fi

for tool in python3 readelf tar sha256sum; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    err "缺少打包依赖工具: ${tool}"
    exit 1
  fi
done

STAGE_BASE="$(mktemp -d)"
trap 'rm -rf "$STAGE_BASE"' EXIT

if [[ -n "$VERSION" ]]; then
  ARCHIVE_NAME="${PKG_PREFIX}-${VERSION}-linux-aarch64"
else
  ARCHIVE_NAME="${PKG_PREFIX}-linux-aarch64"
fi
STAGE_DIR="${STAGE_BASE}/${ARCHIVE_NAME}"
mkdir -p "${STAGE_DIR}/qt/lib" "${STAGE_DIR}/qt/plugins" "${STAGE_DIR}/qt/qml"

info "组装主程序、qt.conf 与生产启动脚本"
cp -a "$BIN_PATH" "${STAGE_DIR}/${APP_NAME}"
chmod 0755 "${STAGE_DIR}/${APP_NAME}"

cat > "${STAGE_DIR}/qt.conf" <<'EOF'
[Paths]
Prefix = qt
Libraries = lib
Plugins = plugins
QmlImports = qml
EOF

cat > "${STAGE_DIR}/start.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

APP_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CONFIG_ENV="${MUSIC_CENTER_GUI_ENV:-${HOME}/.config/music-center-gui/env}"

if [[ -f "$CONFIG_ENV" ]]; then
  # shellcheck disable=SC1090
  set -a
  source "$CONFIG_ENV"
  set +a
fi

export LD_LIBRARY_PATH="${APP_DIR}/qt/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
export QT_PLUGIN_PATH="${APP_DIR}/qt/plugins"
export QML_IMPORT_PATH="${APP_DIR}/qt/qml"
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-eglfs}"
export QT_QPA_EGLFS_HIDECURSOR="${QT_QPA_EGLFS_HIDECURSOR:-1}"

ARGS=()
if [[ -n "${MUSIC_CENTER_URL:-}" ]]; then
  ARGS+=(--server "${MUSIC_CENTER_URL}")
fi
if [[ -n "${ROTATE:-}" && "${ROTATE}" != "-1" ]]; then
  ARGS+=(--rotate "${ROTATE}")
fi

exec "${APP_DIR}/media-center-gui" "${ARGS[@]}" "$@"
EOF
chmod 0755 "${STAGE_DIR}/start.sh"

GIT_SHA="unknown"
if git -C "$WORKDIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  GIT_SHA="$(git -C "$WORKDIR" rev-parse --short HEAD 2>/dev/null || echo "unknown")"
fi

cat > "${STAGE_DIR}/VERSION" <<EOF
VERSION=${VERSION:-untagged}
GIT_SHA=${GIT_SHA}
QT_VERSION=${QT_VERSION}
ARCH=aarch64
BUILT_AT=$(date -u +%Y-%m-%dT%H:%M:%SZ)
EOF

info "按需拷贝 Qt 插件与 QML 运行时（裁剪未使用的样式与测试模块）"

# 1. Plugins (eglfs + DRM/KMS + SVG/JPEG/GIF/ICO + input/tls)
if [[ -f "${QT_TARGET_DIR}/plugins/platforms/libqeglfs.so" ]]; then
  mkdir -p "${STAGE_DIR}/qt/plugins/platforms"
  cp -a "${QT_TARGET_DIR}/plugins/platforms/libqeglfs.so" "${STAGE_DIR}/qt/plugins/platforms/"
else
  err "缺少核心插件: ${QT_TARGET_DIR}/plugins/platforms/libqeglfs.so"
  exit 1
fi

for pdir in egldeviceintegrations imageformats iconengines generic tls networkinformation; do
  if [[ -d "${QT_TARGET_DIR}/plugins/${pdir}" ]]; then
    cp -a "${QT_TARGET_DIR}/plugins/${pdir}" "${STAGE_DIR}/qt/plugins/"
  fi
done

# 2. QML modules (only what MusicCenter actually imports)
for qfile in builtins.qmltypes jsroot.qmltypes; do
  if [[ -f "${QT_TARGET_DIR}/qml/${qfile}" ]]; then
    cp -a "${QT_TARGET_DIR}/qml/${qfile}" "${STAGE_DIR}/qt/qml/"
  fi
done

if [[ -d "${QT_TARGET_DIR}/qml/QtQml" ]]; then
  cp -a "${QT_TARGET_DIR}/qml/QtQml" "${STAGE_DIR}/qt/qml/"
fi

mkdir -p "${STAGE_DIR}/qt/qml/QtQuick"
for f in qmldir libqtquick2plugin.so plugins.qmltypes; do
  if [[ -f "${QT_TARGET_DIR}/qml/QtQuick/${f}" ]]; then
    cp -a "${QT_TARGET_DIR}/qml/QtQuick/${f}" "${STAGE_DIR}/qt/qml/QtQuick/"
  fi
done

for sub in Layouts Effects Templates Window; do
  if [[ -d "${QT_TARGET_DIR}/qml/QtQuick/${sub}" ]]; then
    cp -a "${QT_TARGET_DIR}/qml/QtQuick/${sub}" "${STAGE_DIR}/qt/qml/QtQuick/"
  fi
done

# QtQuick.Controls: only Basic style + impl + top-level plugin
mkdir -p "${STAGE_DIR}/qt/qml/QtQuick/Controls"
for f in qmldir libqtquickcontrols2plugin.so plugins.qmltypes; do
  if [[ -f "${QT_TARGET_DIR}/qml/QtQuick/Controls/${f}" ]]; then
    cp -a "${QT_TARGET_DIR}/qml/QtQuick/Controls/${f}" "${STAGE_DIR}/qt/qml/QtQuick/Controls/"
  fi
done
for sub in Basic impl; do
  if [[ -d "${QT_TARGET_DIR}/qml/QtQuick/Controls/${sub}" ]]; then
    cp -a "${QT_TARGET_DIR}/qml/QtQuick/Controls/${sub}" "${STAGE_DIR}/qt/qml/QtQuick/Controls/"
  fi
done

# Remove any build metadata files from staged plugins/qml
find "${STAGE_DIR}/qt" \( -name "*.a" -o -name "*.prl" -o -name "objects-*" \) -exec rm -rf {} + 2>/dev/null || true

info "基于 ELF DT_NEEDED 依赖闭包精确拷贝 Qt 动态库并校验零缺库"
python3 - "$STAGE_DIR" "${QT_TARGET_DIR}/lib" <<'PY'
import os
import re
import shutil
import subprocess
import sys

stage_dir = sys.argv[1]
qt_lib_src = sys.argv[2]
qt_lib_dst = os.path.join(stage_dir, "qt", "lib")

needed_re = re.compile(r"\(NEEDED\)\s+Shared library:\s+\[([^\]]+)\]")

def get_needed(elf_path: str):
    out = subprocess.check_output(["readelf", "-d", elf_path], text=True, stderr=subprocess.DEVNULL)
    return needed_re.findall(out)

seeds = [os.path.join(stage_dir, "media-center-gui")]
for root_sub in ("plugins", "qml"):
    base = os.path.join(stage_dir, "qt", root_sub)
    for r, _, files in os.walk(base):
        for fn in files:
            if fn.endswith(".so") or ".so." in fn:
                seeds.append(os.path.join(r, fn))

visited_elfs = set()
copied_libs = set()
missing_qt_libs = set()
queue = list(seeds)

while queue:
    elf = queue.pop(0)
    real_elf = os.path.realpath(elf)
    if real_elf in visited_elfs:
        continue
    visited_elfs.add(real_elf)

    for lib_name in get_needed(real_elf):
        src_entry = os.path.join(qt_lib_src, lib_name)
        if os.path.exists(src_entry):
            if lib_name not in copied_libs:
                copied_libs.add(lib_name)
                # Copy symlink chain and real file into qt/lib
                cur = lib_name
                while True:
                    s = os.path.join(qt_lib_src, cur)
                    d = os.path.join(qt_lib_dst, cur)
                    if os.path.islink(s):
                        target = os.readlink(s)
                        if not os.path.lexists(d):
                            os.symlink(target, d)
                        cur = target
                    else:
                        if not os.path.exists(d):
                            shutil.copy2(s, d)
                        queue.append(d)
                        break
        elif lib_name.startswith("libQt6"):
            missing_qt_libs.add(lib_name)

if missing_qt_libs:
    print(f"[ERROR] 缺失 Qt 动态库依赖: {sorted(missing_qt_libs)}", file=sys.stderr)
    sys.exit(1)

print(f"  ELF 依赖闭包校验通过：共扫描 {len(visited_elfs)} 个 ELF，精简打包 {len(copied_libs)} 个 Qt 运行时库。")
PY

mkdir -p "$OUTPUT_DIR"
TARBALL="${OUTPUT_DIR}/${ARCHIVE_NAME}.tar.gz"
CHECKSUM="${TARBALL}.sha256"

info "生成 Release 压缩包与 SHA-256 校验文件"
tar -C "$STAGE_BASE" -czf "$TARBALL" "$ARCHIVE_NAME"
(cd "$OUTPUT_DIR" && sha256sum "$(basename "$TARBALL")" > "$(basename "$CHECKSUM")")

RAW_QT_SIZE="$(du -sh "$QT_TARGET_DIR" | awk '{print $1}')"
STAGE_SIZE="$(du -sh "$STAGE_DIR" | awk '{print $1}')"
TAR_SIZE="$(du -sh "$TARBALL" | awk '{print $1}')"

echo ""
echo "============================================================"
echo "  Music Center GUI Release 打包完成！"
echo "============================================================"
echo "  版本号:       ${VERSION:-untagged} (${GIT_SHA})"
echo "  原始 Qt 目录: ${RAW_QT_SIZE}"
echo "  裁剪后展开:   ${STAGE_SIZE}（含 43M 主程序与内嵌中文字体）"
echo "  最终压缩包:   ${TARBALL} (${TAR_SIZE})"
echo "  校验文件:     ${CHECKSUM}"
echo ""
echo "  上传 GitHub Release 示例:"
echo "    gh release create ${VERSION:-v1.0.0} \\"
echo "      \"${TARBALL}\" \\"
echo "      \"${CHECKSUM}\" \\"
echo "      --title \"Music Center GUI ${VERSION:-v1.0.0}\""
echo "============================================================"
