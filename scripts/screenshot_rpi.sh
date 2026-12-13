#!/bin/bash

# 在树莓派真机截图

set -e

WORKDIR="$(cd "$(dirname "$0")/.." && pwd)"
RPI_HOST="${RPI_HOST:-neapu@192.168.2.14}"
DRM_DEVICE="${DRM_DEVICE:-/dev/dri/card1}"
SCREENSHOT_DIR="$WORKDIR/screenshots"

if [ -n "$1" ]; then
    NAME="$1"
    if [[ "$NAME" != *.png ]]; then
        NAME="${NAME}.png"
    fi
    if [[ "$NAME" == */* ]]; then
        OUTPUT_PATH="$NAME"
    else
        OUTPUT_PATH="$SCREENSHOT_DIR/$NAME"
    fi
else
    OUTPUT_PATH="$SCREENSHOT_DIR/screenshot_$(date +%Y%m%d_%H%M%S).png"
fi

mkdir -p "$(dirname "$OUTPUT_PATH")"
TMP_PATH="${OUTPUT_PATH}.tmp.$$"
trap 'rm -f "$TMP_PATH"' EXIT

ssh "$RPI_HOST" "sudo ffmpeg -y -hide_banner -loglevel error -f kmsgrab -device '$DRM_DEVICE' -i - -vf 'hwdownload,format=bgr0' -frames:v 1 -f image2pipe -vcodec png -" > "$TMP_PATH"

if [ ! -s "$TMP_PATH" ]; then
    echo "Error: failed to capture screenshot from $RPI_HOST ($DRM_DEVICE)" >&2
    exit 1
fi

mv "$TMP_PATH" "$OUTPUT_PATH"
echo "Screenshot saved to: $OUTPUT_PATH"