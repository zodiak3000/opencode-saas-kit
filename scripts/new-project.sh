#!/usr/bin/env bash
# Создаёт новый проект из шаблона: docs-память, Makefile, CI/CD, хуки, AGENTS.md.
# Использование: ./scripts/new-project.sh ~/code/my-saas
set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET="${1:?Укажи путь нового проекта: ./scripts/new-project.sh ~/code/my-saas}"

if [ -e "$TARGET" ] && [ -n "$(ls -A "$TARGET" 2>/dev/null || true)" ]; then
  echo "Каталог $TARGET не пуст — прерываю, чтобы ничего не затереть." >&2
  exit 1
fi

mkdir -p "$TARGET"
cp -R "$KIT_DIR/template/." "$TARGET/"
cd "$TARGET"

git init -b main >/dev/null
git add -A
if git commit -m "chore: bootstrap agent-ready project template" >/dev/null 2>&1; then
  :
else
  echo "Первый коммит не сделан (настрой git: user.name / user.email) — файлы добавлены в индекс."
fi

cat <<'EOF'

Проект создан. Дальше:
  1. Заполни TODO: AGENTS.md (стек+ВЕРСИИ), docs/project.md, docs/ontology.md
  2. Адаптируй Makefile под стек; make setup; make check — должен быть зелёным
  3. pnpm add -D lefthook && npx lefthook install
  4. Создай GitHub-репо, включи branch protection на main (require CI),
     environments staging/production (production — required reviewers)
  5. opencode .  →  /spec «первая фича»
EOF
