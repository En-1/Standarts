# Специфика агента: goose

Этот блок добавляется к [llm-repo-init-prompt.md](llm-repo-init-prompt.md) при инициализации репозитория **goose** (первичная платформа стандарта). Скопируйте универсальную часть, затем приложите блок ниже.

---

## Специфика goose

> Поле «Контур развёртывания» из универсального блока — обязательное; ответ модели должен начинаться с подтверждения выбранного контура и его влияния на `.gitlab-ci.yml`.

### `AGENTS.md` + `.goosehints` в корне проекта

goose читает `AGENTS.md` и `.goosehints` как стартовый контекст (дефолт `CONTEXT_FILE_NAMES`).
Структура `AGENTS.md` целиком задана пунктом 4 универсального блока (Спецификация → План →
Разработка, веточная модель, обязательные ссылки, запрет кодинга без spec/plan). Здесь — только
goose-специфика, которую нужно добавить:

- Маршрут разработки пиши **нейтральными именами** (скилл `speckit-specify`, гейт `verify`) —
  правило нейтральных имён и платформенная матрица: `docs/process/agent-platforms.md` стандарта.
  Слэш-префиксы Claude Code не используй.
- `.goosehints` — короткие указания для работы в подкаталогах (например, «исходники только в
  `src/`, тесты в `tests/`»); это не дубль `AGENTS.md`, а дополнение по мере надобности.
- В разделе «Установленные скиллы» перечисли содержимое `.agents/skills/` с одной строкой
  «когда вызывать» на каждый скилл.
- В разделе «Оркестрация агентов»: `explorer` перед планированием; кодовые гейты перед MR —
  гейт `verify` (рецепт `speckit-verify`, → субагент `verifier`) и гейт `review` (рецепт
  `speckit-review`, → субагент `code-reviewer`); правки `src/` — только под активной задачей
  (энфорсит хук `guard-src`). Памятка — `templates/agent-workflow.template.md`.

### Провайдер и модели

Модели — GLM-5.3 / GLM-5.3-Flash (Z.ai), провайдер goose — `zai` (Anthropic-совместимый
endpoint корпоративного аккаунта Z.AI; решение №1 канон-чейнджа 2026-10-13, уточнение
владельца 14:10: Coding Plan не используется, списание с корпоративного аккаунта). Ключ —
только из защищённого источника станции (config.yaml / env), не в репозиторий.

```text
GOOSE_MODEL=glm-5.3          # рабочая модель; glm-5.3-flash — лёгкая рутина/разведка
```

Уровень размышлений — свойство сессии, задаётся на старте окна вместе с моделью:
`GOOSE_THINKING_EFFORT` (`off` / `low` / `medium` / `high` / `max`); акты суждения — `high`,
рутина — `off`/`low`. Правила выбора, цена смены, наследование субагентами —
`docs/process/model-and-effort.md` стандарта.

### Каталог `.agents/`

Агентная обвязка живёт в `.agents/` (каталоги `.claude/*` в новых проектах не создаются):

1. **`.agents/skills/`** — скопируй обязательный набор скиллов из `.agents/skills/` стандарта
   (`speckit-constitution`, `speckit-specify`, `speckit-clarify`, `speckit-plan`,
   `speckit-tasks`, `speckit-checklist`, `speckit-analyze`, `speckit-implement`,
   `speckit-init-env`, git-обвязка, `gitlab-issue`). Формат `SKILL.md` (фронтматтер
   `name`+`description`); скилл загружается по имени, аргумент — из текста запроса
   пользователя (подстановки `$ARGUMENTS` нет). Стековые скиллы — после выбора стека в
   `research.md`, не сразу.
2. **`.agents/agents/`** — субагенты из `.agents/agents/` стандарта (`explorer` на
   `glm-5.3-flash`, `verifier` и `code-reviewer` на `glm-5.3`; фронтматтер
   `name`/`description`/`model`). Проверяющие роли (`verifier`, `code-reviewer`) работают без
   инструментов правки — «без правки» собирается из компенсаций: контракт гейт-рецепта +
   хук-сеть + контроль diff (жёсткого per-агентного запрета в goose нет, ключ `tools:`
   фронтматтера не поддерживается). Состав и роли — `agents/README.md` стандарта.
3. **`.agents/plugins/`** — плагин хуков-энфорсмента (см. ниже).
4. **`.goose/recipes/`** — гейт-рецепты из `.goose/recipes/` стандарта (`speckit-verify.yaml`,
   `speckit-review.yaml`): параметры, модель `glm-5.3`, состав расширений (summon + developer)
   и делегирование субагентам verifier/code-reviewer. Гейт `verify` дополнительно прогоняет
   наблюдательные скрипты плагина standards-hooks напрямую (CLI-режим `--gate`) и возвращает их
   замечания — компенсация наблюдательности PostToolUse. Рецепты обнаруживаются goose из
   `.goose/recipes/` проекта автоматически.

### Плагин хуков

Хуки подключаются плагином в `.agents/plugins/`, а не `settings.json`. Скопируй **готовый
плагин стандарта** `.agents/plugins/standards-hooks/` из репозитория стандарта целиком
(`plugin.json` + `hooks/hooks.json` + `scripts/` — шесть предохранителей: `guard-src`,
`secret-scan`, `read-guard`, `process-set-budget`, `task-spec-complete`, `posttool-check`,
плюс маячок `session-start` и чистка кэша `session-end`). События —
`PreToolUse`/`PostToolUse`/`SessionStart`/`SessionEnd`, матчинг — regex, `on_failure` —
`allow` (fail-open: сбой хука не блокирует работу). Блокирующие решения — только у
`PreToolUse`; наблюдательные хуки пишут замечания в журнал, до модели их доводят гейты.
Скрипты исполняются через `sh -c` — на Windows нужен Git Bash в `PATH` (проверка: строка
`[standards-hooks] активен` в журнале сессии). Состав, обоснования блоков и самотест —
README плагина; адаптация под стек (например `GUARDED_RE` под расположение исходников) —
правкой копии плагина в проекте.

### MCP-расширения

MCP подключаются к goose как remote-расширения (streamable HTTP) в конфиге рабочей среды
разработчика, **не в репозиторий**. Не изменяй конфигурацию MCP самостоятельно — её задаёт
корпоративный архитектор ПО:

- GitLab MCP: `http://10.0.3.71:8990/mcp`
- Service Catalog MCP: `http://10.0.3.71:8991/mcp`

В `AGENTS.md` проекта добавь раздел «MCP-инструменты» с правилами использования (по образцу
`docs/process/service-discovery.md` и `docs/process/mcp-installation.md` стандарта) и ссылкой,
где настраивается подключение.

### Структура каталогов проекта

```text
README.md
AGENTS.md
.goosehints
docs/
  00-index.md
  project-profile.md
  deployment-profile.md
  service-catalog-entry.yml
  architecture-brief.md
ai/
  constraints.md
  allowed-tools.md
  self-checks.md
  output-format.md
  anti-patterns.md
  escalation-rules.md
src/                # весь прикладной исходный код; для монорепо — apps/<имя>/src/, services/<имя>/src/
tests/              # модульные и интеграционные тесты, отдельно от src/
.agents/
  skills/
  agents/           # explorer, verifier, code-reviewer
  plugins/          # standards-hooks (guard-src, secret-scan, …)
.goose/
  recipes/          # гейт-рецепты speckit-verify, speckit-review
templates/
Dockerfile
docker-compose.dev.yml
.gitlab-ci.yml
CODEOWNERS
```

### Гейты: запуск и дисциплина (2026-10-22)

- Гейт-рецепты запускаются обвязкой `scripts/run-gate.ps1` (копируется из канона) с cwd
  `<project>/tmp/util/` — сессии гейтов группируются как служебные и не захламляют список
  чатов проекта; рецепты сами делают `cd` в корень репозитория (шаг 0).
- Обвязка ретраит запуск при ненулевом exit (сетевой сбой хода): до 3 попыток, пауза 30 с.
  Ретрай обвязки не считается перезапуском гейта — вердикта ещё не было.
- Предел гейтов — канон `docs/process/quality-gates.md` («Конечный цикл гейтов»).

### Кириллица на Windows (PS 5.1)

**Если на станции есть PowerShell 7 (`pwsh`) — предпочитай его** (ставится в пользовательский
каталог, без админа): PS7 читает .ps1 без BOM как UTF-8 и передаёт аргументы юникодом —
грабли ниже на нём не воспроизводятся (проверено живьём 2026-10-24: `git -C` по
кириллическому пути и no-BOM скрипты). Остальное — поведение PS 5.1:

Если путь репо или артефакты содержат кириллицу (частый случай русскоязычных проектов):

- **.ps1 с кириллицей — только UTF-8 с BOM**: PS 5.1 читает без-BOM как ANSI → mojibake
  (замер пилота: 4+ инцидента, включая порчу комментариев в коде проекта).
- **Кириллический путь репо ломает аргументы PS5→exe** (goose, git получают мусор):
  инструменты звать по имени или латинскому пути (гейт-рецепты синхронизируются в
  `~/.agents/recipes` — `scripts/run-gate.ps1` канона делает это сам); корень репо —
  `Resolve-Path` от каталога скрипта, не `git -C`.
- **Кириллические литералы в append-обёртках битятся**: писать через
  `[IO.File]::WriteAllText` (UTF-8) или брать литералы из констант основного тела кода.
- **Ввод-вывод**: `chcp 65001` + `[Console]::OutputEncoding=UTF8`; `Get-Content -Encoding UTF8`;
  вывод >50KB — mojibake, читать кусками; правки файлов с кириллицей — файл-скриптами
  (с BOM), не `-Command`.

Полный раздел — [../docs/04-control-tips.md](../docs/04-control-tips.md) §9.

### Канон проекта в бою (2026-10-22)

- Если clarify-ответы владельца требуют правки канона проекта (constitution, §-документы) —
  фиче-чат правит канон сам, тем же коммитом, с пометкой в заморозке (отдельная эскалация
  не нужна).
