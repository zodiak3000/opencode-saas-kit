# Промт восстановления opencode-saas-kit

Как пользоваться: сохрани этот файл отдельно от кита (заметки, облако, письмо себе).
Если кит потерян — открой новую сессию opencode (или Claude) и вставь ВЕСЬ этот файл
словами «Восстанови кит по этому промту». Агент перечитает источники и пересоберёт
эквивалентный комплект: формулировки будут другими, методика — той же.

---

Ты — агент-разработчик. Восстанови комплект `opencode-saas-kit` — глобальный конфиг
opencode + шаблон проекта + скрипты для вайбкодинга большого SaaS по строгой методике.
Работай в `C:\github\opencode-saas-kit` (Windows 11, PowerShell 5.1). Проза документов —
русская, код и идентификаторы — английские. Сначала прочитай источники, потом создай
файлы по манифесту, потом прогони проверки и собери zip.

## Источники (прочитай до начала работы)

1. https://habr.com/ru/companies/relog_tms/articles/1115824/ — «AI-фабрика» Relog.
   Возьми: тест-first red→green (баг → регрессионный тест); «правило, которое нарушили,
   становится кодом, который нарушить нельзя»; автономность агента пропорциональна
   строгости процесса; груминг 2–3 варианта с одним «РЕКОМЕНДУЮ» и риском каждого,
   ждать человека; одна задача = одна отдельная сессия с самодостаточным хендоффом;
   сдача доказательствами (тесты, команда запуска, что было красным, сценарий на стенде) —
   отчёт агента сам по себе не доказательство, родитель перепроверяет, мержит человек;
   инциденты порождают задачи на починку правил/скиллов/инструментов.
2. https://agenticdevconf.ru/2026/transcripts/mokevnin_kirill.md — доклад Мокевнина.
   Возьми: Makefile — универсальный раннер и живая документация; пиннить версии стека
   (иначе модель ставит «версию минус один»); большой контекст ≠ лучше, грузить срезы;
   автоматическая верификация — фундамент, план заканчивается «как я проверю шаги» (≥5 проверок);
   скиллы = отдельные процедуры (всегда-в-ключённое — в AGENTS.md); code-review = правила+дифф →
   параллельные субагенты по правилам + проход упрощения; цепочка domain-modeling → ontology.md →
   grill-with-docs → ADR (контекст/решение/ОТВЕРГНУТЫЕ АЛЬТЕРНАТИВЫ/последствия) → задачи → TDD;
   отчуждаемость: маленькое стабильное ядро + периферийные модули с микроскопическими
   интерфейсами, которые можно выбросить и переписать целиком.
3. https://opencode.ai/docs/ — rules, config, skills, agents, commands, permissions.
   Факты: конфиг opencode.json(c) сливается глобальный→проектный; instructions — AGENTS.md
   (глобальный + цепочка каталогов), хот-релоад; агенты `.opencode/agents/<name>.md`,
   субагенты = дочерние сессии со свежим контекстом; команды `.opencode/commands/<name>.md`
   → /name, $ARGUMENTS; скиллы `<id>/SKILL.md`, description обязателен, @skill-id — форс-загрузка;
   permissions: последнее совпадение выигрывает, любой deny → deny, любой ask → ask.
4. https://github.com/mattpocock/skills — внешние скиллы (не входят в кит, ставятся отдельно):
   grilling, domain-modeling, grill-with-docs, prototype, codebase-design,
   improve-codebase-architecture. Коллизии имён с китом решаются переименованием его
   code-review → code-review-matt, tdd → tdd-matt.

## Непреложные принципы методики

- Документы = диск, контекст = оперативка. AGENTS.md ≤ 70 строк, процедуры — в скиллах по требованию.
- Основная сессия — минимальный контекст: тяжёлые прогоны (make check/e2e, полный pytest) и широкие
  чтения — субагентам (их контекст отдельный); каждая новая строка основной сессии оплачивается как
  вход + запись кэша провайдера; крошечные выводы — локально (запуск субагента дороже); tool_output ≤400 строк.
- Одна задача = одна сессия; контекст > 50–60% — /checkpoint и новая сессия с хендоффом.
- Контракты и тесты до кода; TDD red→green→refactor; make check вместо перечитывания файлов.
- Отчуждаемые модули: стабильное ядро + периферия; контракт модуля ≤ один экран;
  внутренности не импортируются снаружи; модуль можно выбросить и переписать целиком (ADR 0001).
- Конвейер: онтология → груминг спеки (2–3 варианта, РЕКОМЕНДУЮ, ждать человека) → ADR
  (отвергнутые альтернативы обязательны) → план с проверками → TDD → ревью → /ship (мержит человек)
  → CI → staging → prod.
- Сдача только с доказательствами; отчёт агента не доказательство.
- Версии стека пиннятся в AGENTS.md проекта.
- Shell-дисциплина для агентов: одна команда за вызов, без cd/;/&&/пайпов;
  субагентам read-only права (git diff/log/show/status/merge-base/rev-parse, pip index/show/list;
  verifier ещё make/pytest/ruff/mypy).
- Самообслуживание конфига: сигналы → предложения (добавить/убрать) → человек одобряет →
  применение → коммит. Конфиг сам себя не меняет. Еженедельный обход по расписанию.
- UI: JTBD → структура экранов (без стиля) → стиль-направление и дизайн-токены → код;
  каждый шаг с одобрением человека; надписи UI = термины онтологии.
- Полное ТЗ (/tz) — производный снимок из документов; пробелы = TODO, не выдумывать;
  источник истины — project/ontology/architecture/ADR.

## Манифест файлов (66 файлов)

```
opencode-saas-kit/
├── README.md                  ← мастер-документ: 7 шагов настройки, таблица ТЗ→prod,
│                                 экономика токенов, автоустановка, импорт ТЗ, автотесты,
│                                 ревью, UI-секция, самообслуживание конфига, Q&A
├── RECOVERY-PROMPT.md         ← этот файл
├── .gitattributes             ← * text=auto eol=lf + бинарные маркеры
├── global/                    → ставится в ~/.config/opencode/
│   ├── opencode.jsonc         ← compaction{auto,keep,buffer}, tool_output{max_lines,max_bytes},
│   │                             watcher.ignore, permissions (deny секреты/.env; ask push/reset/
│   │                             clean/rm -rf/docker down -v/prune), закомментированные model и playwright MCP
│   ├── AGENTS.md              ← ≤70 строк, ~9 секций: процесс, shell и разрешения, docs-память,
│   │                             тесты, коммиты, самообслуживание конфига
│   ├── .gitignore             ← *.bak, reports/
│   ├── agents/
│   │   ├── reviewer.md        ← read-only ревьюер: правила+дифф, находки по важности, без правок
│   │   └── verifier.md        ← read-only прогон make/pytest/ruff/mypy, тихие флаги, отчёт ≤30 строк
│   ├── commands/              ← 10 слэш-команд
│   │   ├── spec.md            /spec — груминг ТЗ → спека; если фундамент пуст (TODO) — сначала
│   │   │                        мини-интервью 5–7 вопросов в project.md/ontology.md
│   │   ├── work.md            /work — реализация по спеке через TDD
│   │   ├── review.md          /review — мультипроходное ревью субагентами + упрощение
│   │   ├── checkpoint.md      /checkpoint — хендофф в новую сессию (самодостаточный)
│   │   ├── adr.md             /adr — решение с отвергнутыми альтернативами
│   │   ├── ship.md            /ship — проверки + PR с доказательствами, мержит человек
│   │   ├── init-project.md    /init-project — агентизация существующего проекта (разово)
│   │   ├── ingest.md          /ingest — импорт пакета ТЗ из внешней сессии (handoff/)
│   │   ├── kit.md             /kit — status / propose / apply <номера>: ведение конфига
│   │   └── tz.md              /tz — полное ТЗ docs/tz.md строго из документов, пробелы=TODO,
│   │                            противоречия явно, дата+хэш коммита
│   ├── skills/                ← 7 скиллов, у каждого SKILL.md с description
│       ├── code-review/       ← правила+дифф → параллельные субагенты + проход упрощения
│       ├── tdd/               ← red→green→refactor, баг → регрессионный тест
│       ├── spec-grooming/     ← интервью по задаче, 2–3 варианта, РЕКОМЕНДУЮ, план с проверками
│       ├── module-design/     ← отчуждаемость: контракт ≤ экран, границы, deletion test
│       ├── context-hygiene/   ← срезы docs, /checkpoint, делегирование, кэш провайдера
│       ├── kit-steward/       ← сигналы → предложения → одобрение → правка → коммит → проверка
│       └── ui-design/         ← JTBD → структура → стиль (frontend-design) → код → ревью
│                                 (web-design-guidelines); прототипы одноразовые (prototype)
│   └── plugins/
│       └── partial-complete.ts  ← нативный инструмент partial_complete: Partial Mode (DashScope),
│                                 V2 Plugin API (Plugin.define + ctx.tool.transform), env-ключи
├── template/                  ← копируется в новый проект целиком
│   ├── AGENTS.md              ← TODO стек+ТОЧНЫЕ ВЕРСИИ, ссылки на docs, make check
│   ├── GLOSSARY.md            ← глоссарий домена (для improve-codebase-architecture)
│   ├── opencode.jsonc         ← проектные permissions поверх глобальных
│   ├── Makefile               ← setup/check/test/lint/typecheck/e2e — универсальный раннер (TS-рецепты)
│   ├── lefthook.yml           ← pre-commit lint/format, pre-push тесты
│   ├── .env.example / .gitignore / .gitattributes
│   ├── package.json, tsconfig.json, eslint.config.js, vitest.config.ts, playwright.config.ts
│   ├── docker-compose.yml     ← postgres:17; docker/init-test-db.sql ← app + app_test
│   ├── src/healthz.ts + src/healthz.test.ts   ← проверяемый смоук-код
│   ├── e2e/smoke.spec.ts      ← Playwright смоук
│   ├── docs/
│   │   ├── project.md         ← продукт: цель, не-цели, границы (TODO)
│   │   ├── ontology.md        ← термины домена (TODO)
│   │   ├── architecture.md    ← карта модулей и контрактов
│   │   ├── conventions.md     ← соглашения кода
│   │   ├── progress.md        ← журнал прогресса и «сигналы kit»
│   │   ├── modules/_template.md        ← README модуля: контракт, границы, тесты
│   │   ├── specs/0000-template.md      ← спека: JTBD, варианты, план, проверки
│   │   └── adr/
│   │       ├── 0000-template.md        ← ADR: контекст/решение/альтернативы/последствия
│   │       └── 0001-disposable-modules.md ← принятое решение об отчуждаемых модулях
│   └── .github/
│       ├── pull_request_template.md    ← доказательства обязательны
│       └── workflows/ci.yml (каждый PR), release.yml (смоук), nightly.yml (ночной прогон)
├── scripts/
│   ├── install-global.ps1 / install-global.sh ← global/ → ~/.config/opencode; гард каталога;
│   │                             коллизии скиллов Мэтта → *-matt; .bak; git init каталога конфига
│   ├── new-project.ps1 / new-project.sh ← проект из template/ (cp содержимого, не папки);
│   │                             git init -b main + коммит; в конце печатает команду bootstrap
│   ├── bootstrap.ps1          ← сам определяет стек (pyproject/requirements → python; package.json →
│   │                             node; оба → both) и доустанавливает недостающее через winget:
│   │                             git/make/gh/rg/jq, python+ruff/mypy/pytest/lefthook или node+pnpm,
│   │                             зависимости проекта, lefthook install, смоук make check;
│   │                             -DryRun / -Stack / -WithDocker; идемпотентен; Refresh-Path
│   ├── weekly-review.ps1      ← две headless-фазы opencode run: обход архитектуры →
│   │                             docs/reviews/weekly-DATE.md; ревизия конфига → proposals/weekly-DATE.md;
│   │                             -Register = Task Scheduler (понедельник 09:00, -Day/-Time)
│   ├── install-skills.ps1     ← все внешние скиллы: grilling, domain-modeling, grill-with-docs,
│                                 codebase-design, prototype (mattpocock/skills), frontend-design
│                                 (anthropics/claude-plugins-official), web-design-guidelines
│                                 (vercel-labs/agent-skills) в .agents/skills (автопоиск);
│                                 ui-design из кита → конфиг; существующие пропускает, -Update обновляет
│   └── partial-complete.py    ← Partial Mode (DashScope): продолжение префикса (partial:true),
│                                 ключ только из env DASHSCOPE_API_KEY, --join, без зависимостей
└── handoff/
    └── export-from-requirements.md ← шаблон пакета ТЗ для переноса из внешней сессии + /ingest
```

## Требования к Windows-скриптам (все .ps1)

- UTF-8 с BOM (иначе PS 5.1 ломает кириллицу), совместимость с PowerShell 5.1.
- Вокруг нативных команд (git/winget/npm) $ErrorActionPreference = "Continue":
  stderr при Stop бросает NativeCommandError и роняет скрипт; код проверять $LASTEXITCODE.
- После установок обновлять PATH из реестра (Machine+User) и советовать новый терминал.
- make через winget GnuWin32.Make может не прописаться в PATH — проверить
  «C:\Program Files (x86)\GnuWin32\bin\make.exe», добавить в PATH, fallback scoop.
- Идемпотентность: повторный запуск ничего не ломает.

## Приёмка (выполни перед сдачей)

1. bash -n на обоих .sh; JSONC валиден (комментарии допустимы).
2. Все .ps1 с BOM; в русской прозе нет CJK-артефактов.
3. Смоук шаблона: копия template/ → npm install → tsc --noEmit → eslint → vitest run — зелёный.
4. new-project.sh на тестовом каталоге: файлы на месте, git-репозиторий с коммитом.
5. Количество файлов = манифест (66). Собрать opencode-saas-kit.zip из корня workspace.
6. README.md покрывает: 7 шагов настройки, таблицу ТЗ→prod, экономию токенов, автоустановку,
   импорт ТЗ, 4 контура автотестов, ревью, UI-секцию, самообслуживание конфига, Q&A.

Отчитайся: что создано, что проверено, что осталось TODO (стек пользователя, версии, домен).
