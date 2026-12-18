# WPR-SH_REDOS

Скрипт `wallpaper.sh` скачивает изображение `regos.PNG` из этого репозитория в `~/.local/share/backgrounds/regos.PNG` и устанавливает его в качестве обоев рабочего стола в РЕД ОС без `root` и `sudo` (поддерживаются MATE, Cinnamon и KDE Plasma).

## Файлы

- `wallpaper.sh` — скрипт загрузки, проверки MIME-типа и смены обоев.
- `regos.PNG` — изображение для фона рабочего стола.

## Запуск

```bash
curl -fsSL "https://github.com/develmd/sh/raw/main/wallpaper.sh" -o wallpaper.sh
chmod +x wallpaper.sh
./wallpaper.sh
```

Если используется ветка, отличная от `main`, передайте её имя первым аргументом:

```bash
./wallpaper.sh master
```

## Как это работает

- Адрес файла собирается внутри скрипта из переменных `HOST` (`github.com`), `REPO` (`develmd/sh`), `BRANCH` (по умолчанию `main`) и `FILE` (`regos.PNG`).
- Перед заменой обоев файл загружается во временный файл и проверяется через `file --mime-type` (если утилита `file` установлена), чтобы убедиться, что скачалось именно изображение.
- Для применения фона автоматически выбирается `gsettings` (схемы `org.mate.background` с параметром `picture-options "zoom"` или `org.cinnamon.desktop.background`) либо `plasma-apply-wallpaperimage` для KDE Plasma.
