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

CURL_OPTS=(-fsSL --compressed --connect-timeout 5)
if [[ "$INSECURE_FLAG" == "-k" || "${INSECURE_CURL:-0}" == "1" ]]; then
  CURL_OPTS=(-kfsSL --compressed --connect-timeout 5)
fi

mkdir -p "$TARGET_DIR"
CACHE_DIR="$(mktemp -d "${TMPDIR:-/tmp}/regos.cache.XXXXXX")"
trap 'rm -rf "$CACHE_DIR"' EXIT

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

get_wallpaper() {
  local file_name="$1"
  local cached="${CACHE_DIR}/${file_name}"
  if [[ -s "$cached" ]]; then
    return 0
  fi

  local raw_url
  raw_url="https://${HOST}/${REPO}/raw/${BRANCH}/${IMG_DIR}/${file_name}"
  echo "Получаю обои..."
  if ! curl "${CURL_OPTS[@]}" "$raw_url" -o "$cached"; then
    rm -f "$cached"
    echo "Ошибка загрузки." >&2
    return 1
  fi

  if command -v file >/dev/null 2>&1; then
    local mime_type
    mime_type="$(file -b --mime-type "$cached")"
    if [[ "$mime_type" != image/* ]]; then
      rm -f "$cached"
      echo "Файл не является изображением (${mime_type})." >&2
      return 1
    fi
  fi
  return 0
}

render_terminal_preview() {
  local img_path="$1"

  if command -v chafa >/dev/null 2>&1; then
    chafa --size=60x20 "$img_path"
    return 0
  elif command -v viu >/dev/null 2>&1; then
    viu -w 60 -h 20 "$img_path"
    return 0
  elif command -v catimg >/dev/null 2>&1; then
    catimg -w 60 "$img_path"
    return 0
  elif command -v python3 >/dev/null 2>&1 && python3 -c "import PIL" 2>/dev/null; then
    python3 - "$img_path" <<'PY'
import sys
from PIL import Image

img = Image.open(sys.argv[1]).convert("RGB")
w = 60
h = max(2, int(img.height * w / img.width))
if h % 2:
    h += 1
h = min(h, 36)
img = img.resize((w, h), Image.Resampling.BILINEAR)
px = img.load()
for y in range(0, h, 2):
    row = []
    for x in range(w):
        r1, g1, b1 = px[x, y]
        r2, g2, b2 = px[x, y + 1]
        row.append(f"\x1b[38;2;{r1};{g1};{b1};48;2;{r2};{g2};{b2}m▀")
    print("".join(row) + "\x1b[0m")
PY
    return 0
  elif command -v ffmpeg >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
    ffmpeg -loglevel error -i "$img_path" -vf "scale=60:32:flags=fast_bilinear" -f rawvideo -pix_fmt rgb24 - \
      | python3 -c '
import sys
w, h = 60, 32
data = sys.stdin.buffer.read(w * h * 3)
if len(data) < w * h * 3:
    sys.exit(0)
for y in range(0, h, 2):
    row = []
    for x in range(w):
        i1 = (y * w + x) * 3
        i2 = ((y + 1) * w + x) * 3
        row.append(f"\x1b[38;2;{data[i1]};{data[i1+1]};{data[i1+2]};48;2;{data[i2]};{data[i2+1]};{data[i2+2]}m▀")
    print("".join(row) + "\x1b[0m")
'
    return 0
  fi

  echo "Для превью в терминале установите chafa или python3-pillow."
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
    echo "Не удалось определить окружение рабочего стола." >&2
    return 1
  fi
}

echo "Получаю обои..."
mapfile -t WALLPAPERS < <(fetch_wallpaper_list || true)

if (( ${#WALLPAPERS[@]} == 0 )); then
  echo "Не удалось найти изображения." >&2
  exit 1
fi

while true; do
  echo ""
  for i in "${!WALLPAPERS[@]}"; do
    printf "  %d) %s\n" "$((i + 1))" "${WALLPAPERS[$i]}"
  done
  echo "  q) Выход"
  echo ""

  read -r -p "Номер: " choice
  if [[ "$choice" == "q" || "$choice" == "Q" ]]; then
    exit 0
  fi

  if ! [[ "$choice" =~ ^[0-9]+$ ]] || (( choice < 1 || choice > ${#WALLPAPERS[@]} )); then
    continue
  fi

  selected_file="${WALLPAPERS[$((choice - 1))]}"
  if ! get_wallpaper "$selected_file"; then
    continue
  fi

  echo ""
  render_terminal_preview "${CACHE_DIR}/${selected_file}"
  echo ""

  read -r -p "Установить «${selected_file}»? [y — да / n — другие / q — выход]: " confirm
  case "$confirm" in
    y|Y|д|Д)
      target_file="${TARGET_DIR}/${selected_file}"
      cp -f "${CACHE_DIR}/${selected_file}" "$target_file"
      touch -t "$STAMP" "$target_file"
      apply_wallpaper "$target_file"
      touch -t "$STAMP" "$target_file"
      echo "Обои сохранены: ${target_file}"
      read -r -p "Удалить wallpaper.sh? (обои останутся) [y/N]: " del_script
      if [[ "$del_script" =~ ^[yYдД]$ ]]; then
        rm -f -- "$SCRIPT_PATH"
      fi
      exit 0
      ;;
    q|Q)
      exit 0
      ;;
    *)
      continue
      ;;
  esac
done
