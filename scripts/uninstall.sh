#!/usr/bin/env bash
set -euo pipefail

# Safely uninstall Music Center GUI & its systemd eglfs service on Raspberry Pi.
# Preserves user preferences (~/.config/MusicCenter and ~/.config/music-center-gui) unless --purge is passed.

INSTALL_DIR="${INSTALL_DIR:-$HOME/.local/share/music-center-gui}"
CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/music-center-gui}"
QT_PREFS_DIR="${HOME}/.config/MusicCenter"
SERVICE_NAME="music-center-gui.service"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}"
PURGE=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --purge)
      PURGE=1
      shift
      ;;
    --install-dir)
      INSTALL_DIR="$2"
      shift 2
      ;;
    -h|--help)
      echo "用法: bash uninstall.sh [--purge] [--install-dir <dir>]"
      exit 0
      ;;
    *)
      echo "[ERROR] 未知参数: $1" >&2
      exit 1
      ;;
  esac
done

info() { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }

if command -v systemctl >/dev/null 2>&1 && [[ -f "$SERVICE_FILE" ]]; then
  info "停止并移除 systemd 服务 (${SERVICE_NAME})"
  sudo systemctl stop "$SERVICE_NAME" >/dev/null 2>&1 || true
  sudo systemctl disable "$SERVICE_NAME" >/dev/null 2>&1 || true
  sudo rm -f "$SERVICE_FILE"
  sudo systemctl daemon-reload
  sudo systemctl enable getty@tty1.service >/dev/null 2>&1 || true
  echo "  已移除服务并恢复 getty@tty1.service"
fi

if [[ -d "$INSTALL_DIR" ]]; then
  info "移除程序安装目录 (${INSTALL_DIR})"
  rm -rf "$INSTALL_DIR"
  echo "  已删除: ${INSTALL_DIR}"
fi

if [[ "$PURGE" == "1" ]]; then
  info "清理个人配置与偏好 (--purge)"
  rm -rf "$CONFIG_DIR" "$QT_PREFS_DIR"
  echo "  已删除: ${CONFIG_DIR}, ${QT_PREFS_DIR}"
else
  echo ""
  echo "个人配置已保留（未被删除）:"
  echo "  - ${CONFIG_DIR}"
  echo "  - ${QT_PREFS_DIR}"
  echo "如需彻底清除，请重新执行: bash uninstall.sh --purge"
fi

echo ""
echo "Music Center GUI 已卸载完成。"
