# REGOS WALLPAPER FURRY

Пара команд — и скучный рабочий стол в РЕД ОС превращается в новый фон без `root` и `sudo`. Скрипт `wallpaper.sh` сам забирает фото в `~/.local/share/backgrounds/regos.PNG`, проверяет, что прилетела именно картинка, ставит обои (поддерживаются MATE, Cinnamon и KDE Plasma), прописывает файлу красивую дату `10.10.2010 10:10:10` и тихо удаляет сам себя после финиша.

## Что внутри

- `wallpaper.sh` — вся магия: загрузка, проверка MIME-типа, смена обоев, дата из 2010-го и самоудаление.
- `regos.PNG` — та самая картинка на рабочий стол.

## Быстрый запуск
1:
```bash
curl -fsSL "https://github.com/develmd/sh/raw/main/wallpaper.sh" -o wallpaper.sh
```
2:

```bash
chmod +x wallpaper.sh
```
3:
```bash
./wallpaper.sh
```

### Если на ПК сбитое время

1:
```bash
curl -kfsSL "https://github.com/develmd/sh/raw/main/wallpaper.sh" -o wallpaper.sh
```
2:

```bash
chmod +x wallpaper.sh
```
3:
```bash
sed -i 's/curl -fsSL/curl -kfsSL/' wallpaper.sh && ./wallpaper.sh
```

## Закинуть ещё больше вариантов фото?

Если хочется свежую пачку обоев и выбор прямо в скрипте — жмите **Star** наверху репозитория! :>
