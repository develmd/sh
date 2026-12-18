# WPR-SH_REDOS
Скрипт `wallpaper.sh` скачивает изображение `regos.PNG` из этого репозитория и устанавливает его в качестве обоев рабочего стола в РЕД ОС без `root` и `sudo` (поддерживаются MATE, Cinnamon и KDE Plasma).

## Файлы

- `wallpaper.sh` — скрипт загрузки и смены обоев.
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
