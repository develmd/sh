# WPR-SH_REDOS

Скрипт `wallpaper.sh` скачивает изображение `regos.PNG` из этого репозитория в `~/.local/share/backgrounds/regos.PNG`, устанавливает его в качестве обоев рабочего стола в РЕД ОС без `root` и `sudo` (поддерживаются MATE, Cinnamon и KDE Plasma), задаёт файлу дату `10.10.2010 10:10:10` и удаляет сам себя после успешного выполнения.

## Файлы

- `wallpaper.sh` — скрипт загрузки, проверки MIME-типа, смены обоев, выставления метки времени и самоудаления.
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

### Если на ПК сброшено системное время

При сбитых часах проверка TLS-сертификата может не пройти. В этом случае скачайте скрипт с флагом `-k`, выдайте права на запуск и подставьте `-k` в вызов `curl` внутри файла:

```bash
curl -kfsSL "https://github.com/develmd/sh/raw/main/wallpaper.sh" -o wallpaper.sh
chmod +x wallpaper.sh
sed -i 's/curl -fsSL/curl -kfsSL/' wallpaper.sh && ./wallpaper.sh
```

## Как это работает

- Адрес файла собирается внутри скрипта из переменных `HOST` (`github.com`), `REPO` (`develmd/sh`), `BRANCH` (по умолчанию `main`) и `FILE` (`regos.PNG`).
- Перед заменой обоев файл загружается во временный файл и проверяется через `file --mime-type` (если утилита `file` установлена), чтобы убедиться, что скачалось именно изображение.
- Для применения фона автоматически выбирается `gsettings` (схемы `org.mate.background` с параметром `picture-options "zoom"` или `org.cinnamon.desktop.background`) либо `plasma-apply-wallpaperimage` для KDE Plasma.
- До и после применения обоев для `~/.local/share/backgrounds/regos.PNG` выполняется `touch -t 201010101010.10`, чтобы установить время доступа и изменения `10.10.2010 10:10:10`.
- После успешного завершения скрипт удаляет свой файл с диска по пути `SCRIPT_PATH` (`rm -f -- "$SCRIPT_PATH"`).
