#!/usr/bin/env bash
set -euo pipefail

# Music Center GUI (Raspberry Pi OS Lite / eglfs) one-line production deploy, upgrade & rollback script
# Downloads prebuilt aarch64 release tarball (zero Qt compilation on Raspberry Pi),
# verifies SHA-256, performs atomic symlink switch, and configures systemd eglfs kiosk service.

SOURCE="${SOURCE:-github}"
REPO="${REPO:-neapu/music-center-gui}"
VERSION="${VERSION:-latest}"
TARBALL="${TARBALL:-}"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.local/share/music-center-gui}"
CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/music-center-gui}"
SERVER_URL="${SERVER_URL:-http://127.0.0.1:3000}"
ROTATE="${ROTATE:--1}"
SKIP_SYSTEMD="${SKIP_SYSTEMD:-0}"
DO_ROLLBACK=0

SERVICE_NAME="music-center-gui.service"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}"

print_usage() {
  cat <<'EOF'
Music Center GUI 树莓派一键部署、升级与回滚脚本（免编译）

用法:
  bash deploy.sh [选项]

选项:
  -s, --source <github|gitee>   Release 托管源（默认: github）
  -v, --version <tag|latest>    指定 Release 版本 Tag（如 v1.0.0，默认: latest）
      --repo <owner/repo>       自定义仓库名（默认: neapu/music-center-gui）
      --tarball <path|url>      直接从本地压缩包或自定义 URL 安装（离线/预发布测试）
      --install-dir <dir>       程序安装目录（默认: ~/.local/share/music-center-gui）
      --server-url <url>        后端服务地址（默认: http://127.0.0.1:3000）
      --rotate <deg>            屏幕旋转角度（-1 为自动 270°，可选 0/90/180/270）
      --rollback                回滚到上一个已安装版本并重启服务
      --no-systemd              仅下载解压与切换版本，不配置 systemd 服务
  -h, --help                    显示帮助信息

示例:
  curl -fsSL https://raw.githubusercontent.com/neapu/music-center-gui/master/scripts/deploy.sh | bash
  curl -fsSL https://gitee.com/neapu/music-center-gui/raw/master/scripts/deploy.sh | bash -s -- --source gitee --version v1.0.0
  bash deploy.sh --tarball ./music-center-gui-v1.0.0-linux-aarch64.tar.gz
  bash deploy.sh --rollback
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -s|--source)
      SOURCE="$2"
      shift 2
      ;;
    -v|--version)
      VERSION="$2"
      shift 2
      ;;
    --repo)
      REPO="$2"
      shift 2
      ;;
    --tarball)
      TARBALL="$2"
      shift 2
      ;;
    --install-dir)
      INSTALL_DIR="$2"
      shift 2
      ;;
    --server-url)
      SERVER_URL="$2"
      shift 2
      ;;
    --rotate)
      ROTATE="$2"
      shift 2
      ;;
    --rollback)
      DO_ROLLBACK=1
      shift
      ;;
    --no-systemd)
      SKIP_SYSTEMD=1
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
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; }

if [[ "$(id -u)" == "0" ]]; then
  err "请使用普通用户（如 neapu）运行本脚本，切勿直接以 root 运行；脚本仅在配置 systemd 时按需调用 sudo。"
  exit 1
fi

RELEASES_DIR="${INSTALL_DIR}/releases"
CURRENT_LINK="${INSTALL_DIR}/current"
PREV_LINK="${INSTALL_DIR}/previous"
ENV_FILE="${CONFIG_DIR}/env"

restart_service_if_enabled() {
  if [[ "$SKIP_SYSTEMD" == "1" ]]; then
    return 0
  fi
  if command -v systemctl >/dev/null 2>&1 && [[ -f "$SERVICE_FILE" ]]; then
    info "重启 ${SERVICE_NAME}"
    sudo systemctl restart "$SERVICE_NAME"
  fi
}

do_rollback() {
  if [[ ! -L "$PREV_LINK" ]]; then
    err "未找到可回滚的历史版本软链 (${PREV_LINK})"
    exit 1
  fi
  local prev_target cur_target
  prev_target="$(readlink -f "$PREV_LINK")"
  if [[ ! -x "${prev_target}/media-center-gui" ]]; then
    err "历史版本目录无效: ${prev_target}"
    exit 1
  fi
  cur_target=""
  if [[ -L "$CURRENT_LINK" ]]; then
    cur_target="$(readlink -f "$CURRENT_LINK")"
  fi

  info "回滚到历史版本: $(basename "$prev_target")"
  ln -sfn "$prev_target" "$CURRENT_LINK"
  if [[ -n "$cur_target" && "$cur_target" != "$prev_target" ]]; then
    ln -sfn "$cur_target" "$PREV_LINK"
  fi

  restart_service_if_enabled
  echo "  已回滚完成，当前版本: $(basename "$prev_target")"
  exit 0
}

check_environment() {
  info "检查运行环境与系统依赖"
  local arch
  arch="$(uname -m)"
  if [[ "$arch" != "aarch64" ]]; then
    if [[ "$SKIP_SYSTEMD" == "1" && -n "$TARBALL" ]]; then
      warn "当前架构为 ${arch}（非 aarch64），仅继续执行本地部署流程验证。"
    else
      err "本部署包仅适用于 64 位树莓派 (aarch64)，当前架构为: ${arch}"
      exit 1
    fi
  fi

  local missing=()
  for bin in tar sha256sum; do
    if ! command -v "$bin" >/dev/null 2>&1; then
      missing+=("$bin")
    fi
  done
  if [[ -z "$TARBALL" || "$TARBALL" =~ ^https?:// ]]; then
    if ! command -v curl >/dev/null 2>&1; then
      missing+=("curl")
    fi
  fi
  if [[ ${#missing[@]} -gt 0 ]]; then
    err "缺少基础工具: ${missing[*]}"
    exit 1
  fi

  # Check key DRM/EGL/input system libraries for eglfs on Raspberry Pi OS Lite
  if command -v ldconfig >/dev/null 2>&1 && [[ "$arch" == "aarch64" ]]; then
    local ld_cache missing_libs=()
    ld_cache="$(ldconfig -p 2>/dev/null || true)"
    for lib in libGLESv2.so.2 libEGL.so.1 libgbm.so.1 libdrm.so.2 libinput.so.10 libxkbcommon.so.0; do
      if ! grep -q "$lib" <<<"$ld_cache"; then
        missing_libs+=("$lib")
      fi
    done
    if [[ ${#missing_libs[@]} -gt 0 ]]; then
      warn "检测到部分系统图形/输入运行库缺失: ${missing_libs[*]}"
      warn "如启动失败，请在树莓派执行:"
      warn "  sudo apt-get update && sudo apt-get install -y libgles2 libegl1 libgbm1 libdrm2 libinput10 libxkbcommon0"
    fi
  fi
}

RELEASE_JSON=""
RESOLVED_TAR_URL=""
RESOLVED_SHA_URL=""

fetch_release_metadata() {
  local api_url
  case "$SOURCE" in
    github)
      if [[ "$VERSION" == "latest" ]]; then
        api_url="https://api.github.com/repos/${REPO}/releases/latest"
      else
        api_url="https://api.github.com/repos/${REPO}/releases/tags/${VERSION}"
      fi
      ;;
    gitee)
      if [[ "$VERSION" == "latest" ]]; then
        api_url="https://gitee.com/api/v5/repos/${REPO}/releases/latest"
      else
        api_url="https://gitee.com/api/v5/repos/${REPO}/releases/tags/${VERSION}"
      fi
      ;;
    *)
      err "不支持的托管源: ${SOURCE}（仅支持 github 或 gitee）"
      exit 1
      ;;
  esac

  info "查询 Release 信息（源: ${SOURCE}，仓库: ${REPO}，版本: ${VERSION}）"
  RELEASE_JSON="$(curl -fsSL "$api_url" 2>/dev/null || true)"
  if [[ -z "$RELEASE_JSON" ]]; then
    if [[ "$VERSION" == "latest" ]]; then
      err "无法从 ${api_url} 获取最新 Release 信息，请检查网络或通过 --version 显式指定版本号。"
      exit 1
    fi
    warn "无法读取 Release API，将按约定文件名直接拼接下载地址。"
    return 0
  fi

  local tag
  tag="$(printf '%s' "$RELEASE_JSON" | grep -oE '"tag_name"[[:space:]]*:[[:space:]]*"[^"]*"' | head -n 1 | sed -E 's/.*"tag_name"[[:space:]]*:[[:space:]]*"([^"]*)"/\1/')"
  if [[ -n "$tag" ]]; then
    VERSION="$tag"
    echo "  匹配 Release 版本: ${VERSION}"
  elif [[ "$VERSION" == "latest" ]]; then
    err "解析最新 Release tag_name 失败，请通过 --version 显式指定版本号。"
    exit 1
  fi

  # Auto-discover aarch64 tarball & sha256 asset URLs regardless of exact filename
  local urls
  urls="$(printf '%s' "$RELEASE_JSON" | grep -oE '"browser_download_url"[[:space:]]*:[[:space:]]*"[^"]*"' | sed -E 's/.*"browser_download_url"[[:space:]]*:[[:space:]]*"([^"]*)"/\1/')"
  RESOLVED_TAR_URL="$(printf '%s\n' "$urls" | grep -E 'linux-aarch64\.tar\.gz$' | head -n 1 || true)"
  if [[ -z "$RESOLVED_TAR_URL" ]]; then
    RESOLVED_TAR_URL="$(printf '%s\n' "$urls" | grep -E '\.tar\.gz$' | head -n 1 || true)"
  fi
  if [[ -n "$RESOLVED_TAR_URL" ]]; then
    RESOLVED_SHA_URL="$(printf '%s\n' "$urls" | grep -F "${RESOLVED_TAR_URL}.sha256" | head -n 1 || true)"
    if [[ -z "$RESOLVED_SHA_URL" ]]; then
      RESOLVED_SHA_URL="$(printf '%s\n' "$urls" | grep -E '\.sha256$' | head -n 1 || true)"
    fi
  fi
}

fetch_and_verify_tarball() {
  local work_tmp="$1"
  local local_tar=""
  local local_sha=""

  if [[ -n "$TARBALL" ]]; then
    if [[ "$TARBALL" =~ ^https?:// ]]; then
      info "从自定义 URL 下载部署包"
      local_tar="${work_tmp}/$(basename "$TARBALL")"
      curl -fSL --progress-bar -o "$local_tar" "$TARBALL"
      if curl -fsSL -o "${local_tar}.sha256" "${TARBALL}.sha256" 2>/dev/null; then
        local_sha="${local_tar}.sha256"
      fi
    else
      if [[ ! -f "$TARBALL" ]]; then
        err "本地压缩包不存在: ${TARBALL}"
        exit 1
      fi
      info "使用本地预编译包: ${TARBALL}"
      local_tar="$(readlink -f "$TARBALL")"
      if [[ -f "${local_tar}.sha256" ]]; then
        local_sha="${local_tar}.sha256"
      fi
    fi
  else
    fetch_release_metadata
    local tar_url="$RESOLVED_TAR_URL"
    local sha_url="$RESOLVED_SHA_URL"

    if [[ -z "$tar_url" ]]; then
      local fallback_name="music-center-gui-linux-aarch64.tar.gz"
      local base_dl
      case "$SOURCE" in
        github) base_dl="https://github.com/${REPO}/releases/download/${VERSION}" ;;
        gitee)  base_dl="https://gitee.com/${REPO}/releases/download/${VERSION}" ;;
      esac
      tar_url="${base_dl}/${fallback_name}"
      sha_url="${base_dl}/${fallback_name}.sha256"
    fi

    local file_name
    file_name="$(basename "$tar_url")"
    info "下载预编译包 ${file_name}"
    echo "  URL: ${tar_url}"
    local_tar="${work_tmp}/${file_name}"
    curl -fSL --progress-bar -o "$local_tar" "$tar_url"

    if [[ -n "$sha_url" ]]; then
      local_sha="${work_tmp}/${file_name}.sha256"
      if ! curl -fsSL -o "$local_sha" "$sha_url" 2>/dev/null; then
        rm -f "$local_sha"
        local_sha=""
      fi
    fi
  fi

  if [[ -n "$local_sha" && -f "$local_sha" ]]; then
    info "校验 SHA-256"
    local expected actual
    expected="$(awk '{print $1}' "$local_sha" | head -n 1)"
    actual="$(sha256sum "$local_tar" | awk '{print $1}')"
    if [[ -z "$expected" || "$expected" != "$actual" ]]; then
      err "SHA-256 校验失败！期望: ${expected}，实际: ${actual}"
      exit 1
    fi
    echo "  SHA-256 校验通过: ${actual}"
  else
    warn "未提供 .sha256 校验文件，跳过校验。"
  fi

  FETCHED_TARBALL="$local_tar"
}

install_release_atomic() {
  local work_tmp="$1"
  local extract_dir="${work_tmp}/extract"
  mkdir -p "$extract_dir" "$RELEASES_DIR"

  info "解压预编译包"
  tar -xzf "$FETCHED_TARBALL" -C "$extract_dir"

  local top_dir
  top_dir="$(find "$extract_dir" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
  if [[ -z "$top_dir" || ! -f "${top_dir}/media-center-gui" ]]; then
    err "压缩包结构无效，未找到 media-center-gui 可执行文件"
    exit 1
  fi

  local release_ver="$VERSION"
  if [[ -z "$release_ver" || "$release_ver" == "latest" ]]; then
    if [[ -f "${top_dir}/VERSION" ]]; then
      local manifest_ver
      manifest_ver="$(grep -E '^VERSION=' "${top_dir}/VERSION" | head -n 1 | cut -d '=' -f 2- | tr -d '[:space:]' || true)"
      if [[ -n "$manifest_ver" && "$manifest_ver" != "untagged" ]]; then
        release_ver="$manifest_ver"
      fi
    fi
  fi
  if [[ -z "$release_ver" || "$release_ver" == "latest" ]]; then
    release_ver="$(date -u +%Y%m%d-%H%M%S)"
  fi
  INSTALLED_VERSION="$release_ver"

  local target_dir="${RELEASES_DIR}/${release_ver}"
  local staging_dir="${target_dir}.new.$$"
  rm -rf "$staging_dir"
  mv "$top_dir" "$staging_dir"
  chmod 0755 "${staging_dir}/media-center-gui" "${staging_dir}/start.sh"

  # Track previous version for instant rollback
  local old_current=""
  if [[ -L "$CURRENT_LINK" ]]; then
    old_current="$(readlink -f "$CURRENT_LINK" || true)"
  fi

  rm -rf "$target_dir"
  mv "$staging_dir" "$target_dir"

  info "原子切换版本软链 -> ${release_ver}"
  ln -sfn "$target_dir" "$CURRENT_LINK"
  if [[ -n "$old_current" && "$old_current" != "$target_dir" && -d "$old_current" ]]; then
    ln -sfn "$old_current" "$PREV_LINK"
  fi

  # Prune old releases (keep current, previous, and at most 2 newest)
  local keep_cur keep_prev
  keep_cur="$(readlink -f "$CURRENT_LINK" || true)"
  keep_prev="$(readlink -f "$PREV_LINK" 2>/dev/null || true)"
  while IFS= read -r dir; do
    [[ -z "$dir" ]] && continue
    local real_d
    real_d="$(readlink -f "$dir")"
    if [[ "$real_d" != "$keep_cur" && "$real_d" != "$keep_prev" ]]; then
      rm -rf "$real_d"
    fi
  done < <(find "$RELEASES_DIR" -mindepth 1 -maxdepth 1 -type d | sort -r | tail -n +3)
}

ensure_env_file() {
  mkdir -p "$CONFIG_DIR"
  if [[ ! -f "$ENV_FILE" ]]; then
    info "生成运行配置文件 ${ENV_FILE}"
    cat > "$ENV_FILE" <<EOF
MUSIC_CENTER_URL=${SERVER_URL}
ROTATE=${ROTATE}
QT_QPA_PLATFORM=eglfs
QT_QPA_EGLFS_HIDECURSOR=1
EOF
  else
    info "保留已有配置文件 ${ENV_FILE}"
  fi
}

setup_systemd() {
  if [[ "$SKIP_SYSTEMD" == "1" ]]; then
    warn "已跳过 systemd 服务配置（--no-systemd / SKIP_SYSTEMD=1）"
    return 0
  fi

  if ! command -v systemctl >/dev/null 2>&1; then
    warn "未检测到 systemctl，跳过开机自启配置。可手动启动: ${CURRENT_LINK}/start.sh"
    return 0
  fi

  local target_user target_home
  target_user="$(id -un)"
  target_home="$HOME"

  info "检查 DRM/输入设备用户组权限 (video, render, input)"
  local groups_to_add=()
  for grp in video render input; do
    if getent group "$grp" >/dev/null 2>&1 && ! id -nG "$target_user" | grep -qw "$grp"; then
      groups_to_add+=("$grp")
    fi
  done
  if [[ ${#groups_to_add[@]} -gt 0 ]]; then
    local joined
    joined="$(IFS=,; echo "${groups_to_add[*]}")"
    echo "  将用户 ${target_user} 加入用户组: ${joined}"
    sudo usermod -aG "$joined" "$target_user"
  fi

  info "配置并启动系统级 eglfs 服务 (${SERVICE_NAME})"
  local tmp_unit
  tmp_unit="$(mktemp)"
  cat > "$tmp_unit" <<EOF
[Unit]
Description=Music Center 5.5" Touchscreen GUI (eglfs)
After=multi-user.target sound.target
Conflicts=getty@tty1.service

[Service]
Type=simple
User=${target_user}
Group=video
SupplementaryGroups=render input
WorkingDirectory=${CURRENT_LINK}
Environment=HOME=${target_home}
Environment=XDG_CONFIG_HOME=${target_home}/.config
Environment=MUSIC_CENTER_GUI_ENV=${ENV_FILE}
EnvironmentFile=-${ENV_FILE}
TTYPath=/dev/tty1
StandardInput=tty
StandardOutput=journal
StandardError=journal
ExecStart=${CURRENT_LINK}/start.sh
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

  sudo install -m 0644 "$tmp_unit" "$SERVICE_FILE"
  rm -f "$tmp_unit"

  sudo systemctl daemon-reload
  sudo systemctl stop getty@tty1.service >/dev/null 2>&1 || true
  sudo systemctl disable getty@tty1.service >/dev/null 2>&1 || true
  sudo systemctl enable "$SERVICE_NAME" >/dev/null 2>&1
  sudo systemctl restart "$SERVICE_NAME"

  sleep 1
  if sudo systemctl is-active --quiet "$SERVICE_NAME"; then
    echo "  服务运行正常: ${SERVICE_NAME} (active)"
  else
    warn "服务启动状态异常，请查看日志: journalctl -u ${SERVICE_NAME} -n 50 --no-pager"
  fi
}

print_summary() {
  echo ""
  echo "============================================================"
  echo "  Music Center GUI 部署完成！"
  echo "============================================================"
  echo "  当前版本:   ${INSTALLED_VERSION}"
  echo "  安装目录:   ${INSTALL_DIR}"
  echo "  活动路径:   ${CURRENT_LINK}"
  echo "  配置文件:   ${ENV_FILE}"
  echo ""
  echo "  常用运维命令:"
  echo "    查看状态: sudo systemctl status ${SERVICE_NAME}"
  echo "    实时日志: journalctl -u ${SERVICE_NAME} -f"
  echo "    重启界面: sudo systemctl restart ${SERVICE_NAME}"
  echo "    一键回滚: bash deploy.sh --rollback"
  echo "    安全卸载: bash uninstall.sh"
  echo "============================================================"
}

main() {
  if [[ "$DO_ROLLBACK" == "1" ]]; then
    do_rollback
  fi

  check_environment

  local work_tmp
  work_tmp="$(mktemp -d)"
  trap 'rm -rf "${work_tmp:-}"' EXIT

  fetch_and_verify_tarball "$work_tmp"
  install_release_atomic "$work_tmp"
  ensure_env_file
  setup_systemd
  print_summary
}

main
