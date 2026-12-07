#!/usr/bin/env bash
# Ставит глобальную конфигурацию opencode: правила, агентов, команды, скиллы.
# Действует на ВСЕ проекты пользователя. Существующие файлы не перезаписывает молча.
set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$KIT_DIR/global"
DEST="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"

mkdir -p "$DEST"

if command -v rsync >/dev/null 2>&1; then
  # --backup: конфликтующие файлы сохраняются как *.bak
  rsync -av --backup --suffix=.bak "$SRC/" "$DEST/"
else
  cp -Rv "$SRC/." "$DEST/"
fi

echo
echo "Готово. Глобальная конфигурация: $DEST"
echo "Проверь: opencode → /models (выбери модель) → в любом проекте спроси агента:"
echo "  «какие у тебя правила и как ты верифицируешь свои шаги?»"
