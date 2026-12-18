#!/usr/bin/env bash
set -euo pipefail

SCRIPT_PATH="$(realpath -- "$0" 2>/dev/null || readlink -f -- "$0" 2>/dev/null || printf '%s\n' "$0")"
STAMP="201010101010.10"

BRANCH="${1:-main}"
HOST="github.com"
REPO="develmd/sh"
FILE="regos.PNG"
RAW_URL="https://${HOST}/${REPO}/raw/${BRANCH}/${FILE}"

TARGET_DIR="${HOME}/.local/share/backgrounds"
TARGET_FILE="${TARGET_DIR}/${FILE}"

mkdir -p "$TARGET_DIR"
TMP_FILE="$(mktemp "${TARGET_DIR}/.regos.XXXXXX.PNG")"
trap 'rm -f "$TMP_FILE"' EXIT

curl -fsSL "$RAW_URL" -o "$TMP_FILE"

if command -v file >/dev/null 2>&1; then
  MIME_TYPE="$(file -b --mime-type "$TMP_FILE")"
  if [[ "$MIME_TYPE" != image/* ]]; then
    echo "Ошибка: по адресу ${RAW_URL} скачалось не изображение (${MIME_TYPE})." >&2
    exit 1
  fi
fi

mv -f "$TMP_FILE" "$TARGET_FILE"
touch -t "$STAMP" "$TARGET_FILE"

if command -v gsettings >/dev/null 2>&1 && gsettings list-schemas | grep -qx "org.mate.background"; then
  gsettings set org.mate.background picture-filename "$TARGET_FILE"
  gsettings set org.mate.background picture-options "zoom"
elif command -v gsettings >/dev/null 2>&1 && gsettings list-schemas | grep -qx "org.cinnamon.desktop.background"; then
  gsettings set org.cinnamon.desktop.background picture-uri "file://${TARGET_FILE}"
elif command -v plasma-apply-wallpaperimage >/dev/null 2>&1; then
  plasma-apply-wallpaperimage "$TARGET_FILE"
else
  echo "Не удалось определить поддерживаемое окружение рабочего стола." >&2
  exit 1
fi

touch -t "$STAMP" "$TARGET_FILE"
rm -f -- "$SCRIPT_PATH"
