#!/usr/bin/env bash
set -euo pipefail

SCRIPT_PATH="$(realpath -- "$0" 2>/dev/null || readlink -f -- "$0" 2>/dev/null || printf '%s\n' "$0")"
STAMP="201010101010.10"

BRANCH="${1:-main}"
INSECURE_FLAG="${2:-}"
HOST="github.com"
API_SUB="api"
REPO="develmd/sh"
IMG_DIR="img"
TARGET_DIR="${HOME}/.local/share/backgrounds"

CURL_OPTS=(-fsSL)
if [[ "$INSECURE_FLAG" == "-k" || "${INSECURE_CURL:-0}" == "1" ]]; then
  CURL_OPTS=(-kfsSL)
fi

mkdir -p "$TARGET_DIR"
TMP_FILE=""
PREVIEW_PID=""

stop_preview() {
  if [[ -n "$PREVIEW_PID" ]] && kill -0 "$PREVIEW_PID" 2>/dev/null; then
    kill "$PREVIEW_PID" 2>/dev/null || true
    PREVIEW_PID=""
  fi
}

cleanup() {
  stop_preview
  if [[ -n "$TMP_FILE" ]]; then
    rm -f "$TMP_FILE"
  fi
}
trap cleanup EXIT

fetch_wallpaper_list() {
  local api_url
  api_url="https://${API_SUB}.${HOST}/repos/${REPO}/contents/${IMG_DIR}?ref=${BRANCH}"
  local json
  json="$(curl "${CURL_OPTS[@]}" -H "Accept: application/vnd.github+json" "$api_url")" || return 1

  if command -v python3 >/dev/null 2>&1; then
    python3 -c '
import json, re, sys
data = json.load(sys.stdin)
if not isinstance(data, list):
    sys.exit(1)
pat = re.compile(r"\.(png|jpe?g|webp|bmp|gif)$", re.I)
for item in data:
    if item.get("type") == "file" and pat.search(item.get("name", "")):
        print(item["name"])
' <<< "$json"
  elif command -v jq >/dev/null 2>&1; then
    jq -r '.[] | select(.type == "file") | .name | select(test("\\.(png|jpe?g|webp|bmp|gif)$"; "i"))' <<< "$json"
  else
    grep -oE '"name"[[:space:]]*:[[:space:]]*"[^"]+\.(png|PNG|jpg|JPG|jpeg|JPEG|webp|WEBP|bmp|BMP|gif|GIF)"' <<< "$json" \
      | sed -E 's/.*"([^"]+)"$/\1/'
  fi
}

download_and_verify() {
  local file_name="$1"
  local ext="${file_name##*.}"
  local raw_url
  raw_url="https://${HOST}/${REPO}/raw/${BRANCH}/${IMG_DIR}/${file_name}"

  if [[ -n "$TMP_FILE" ]]; then
    rm -f "$TMP_FILE"
  fi
  TMP_FILE="$(mktemp "${TARGET_DIR}/.regos.preview.XXXXXX.${ext}")"

  echo "Загружаю ${IMG_DIR}/${file_name}..."
  if ! curl "${CURL_OPTS[@]}" "$raw_url" -o "$TMP_FILE"; then
    echo "Ошибка: не удалось скачать ${raw_url}" >&2
    return 1
  fi

  if command -v file >/dev/null 2>&1; then
    local mime_type
    mime_type="$(file -b --mime-type "$TMP_FILE")"
    if [[ "$mime_type" != image/* ]]; then
      echo "Ошибка: по адресу ${raw_url} скачалось не изображение (${mime_type})." >&2
      return 1
    fi
  fi
  return 0
}

open_preview() {
  stop_preview

  if command -v chafa >/dev/null 2>&1; then
    chafa --size=60x20 "$TMP_FILE" || true
  elif command -v viu >/dev/null 2>&1; then
    viu -w 60 -h 20 "$TMP_FILE" || true
  elif command -v catimg >/dev/null 2>&1; then
    catimg -w 80 "$TMP_FILE" || true
  fi

  if [[ -n "${DISPLAY:-}" || -n "${WAYLAND_DISPLAY:-}" ]]; then
    for viewer in eom pix xviewer gwenview feh sxiv xdg-open; do
      if command -v "$viewer" >/dev/null 2>&1; then
        "$viewer" "$TMP_FILE" >/dev/null 2>&1 &
        PREVIEW_PID=$!
        echo "Предпросмотр открыт через ${viewer}."
        return 0
      fi
    done
  fi

  echo "Графический просмотрщик не найден; файл временно сохранён в ${TMP_FILE}."
}

apply_wallpaper() {
  local target_file="$1"

  if command -v gsettings >/dev/null 2>&1 && gsettings list-schemas | grep -qx "org.mate.background"; then
    gsettings set org.mate.background picture-filename "$target_file"
    gsettings set org.mate.background picture-options "zoom"
  elif command -v gsettings >/dev/null 2>&1 && gsettings list-schemas | grep -qx "org.cinnamon.desktop.background"; then
    gsettings set org.cinnamon.desktop.background picture-uri "file://${target_file}"
  elif command -v plasma-apply-wallpaperimage >/dev/null 2>&1; then
    plasma-apply-wallpaperimage "$target_file"
  else
    echo "Не удалось определить поддерживаемое окружение рабочего стола." >&2
    return 1
  fi
}

echo "Получаю список обоев из ${REPO}/${IMG_DIR} (ветка ${BRANCH})..."
mapfile -t WALLPAPERS < <(fetch_wallpaper_list || true)

if (( ${#WALLPAPERS[@]} == 0 )); then
  echo "Ошибка: не удалось найти изображения в ${REPO}/${IMG_DIR}." >&2
  exit 1
fi

while true; do
  echo ""
  echo "=== Выбор обоев (${REPO}/${IMG_DIR}) ==="
  for i in "${!WALLPAPERS[@]}"; do
    printf "  %d) %s\n" "$((i + 1))" "${WALLPAPERS[$i]}"
  done
  echo "  q) Выход"
  echo ""

  read -r -p "Введите номер обоев: " choice
  if [[ "$choice" == "q" || "$choice" == "Q" ]]; then
    echo "Выход без изменений."
    exit 0
  fi

  if ! [[ "$choice" =~ ^[0-9]+$ ]] || (( choice < 1 || choice > ${#WALLPAPERS[@]} )); then
    echo "Неверный выбор, попробуйте ещё раз."
    continue
  fi

  selected_file="${WALLPAPERS[$((choice - 1))]}"

  if ! download_and_verify "$selected_file"; then
    continue
  fi

  open_preview

  read -r -p "Установить «${selected_file}»? [y — да / n — выбрать другие / q — выход]: " confirm
  case "$confirm" in
    y|Y|д|Д)
      stop_preview
      target_file="${TARGET_DIR}/${selected_file}"
      mv -f "$TMP_FILE" "$target_file"
      TMP_FILE=""
      touch -t "$STAMP" "$target_file"
      apply_wallpaper "$target_file"
      touch -t "$STAMP" "$target_file"
      echo "Готово! Обои «${selected_file}» установлены."
      rm -f -- "$SCRIPT_PATH"
      exit 0
      ;;
    q|Q)
      echo "Выход без изменений."
      exit 0
      ;;
    *)
      continue
      ;;
  esac
done
