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
  гейт `verify` (→ субагент `verifier`) и гейт `review` (→ субагент `code-reviewer`); правки
  `src/` — только под активной задачей (энфорсит хук `guard-src`). Памятка —
  `templates/agent-workflow.template.md`.

### Провайдер и модели

Модели — GLM-5.3 / GLM-5.3-Flash (Z.ai), провайдер goose — `zai_coding_plan` (корпоративная
подписка Z.AI Coding Plan; OpenAI-совместимый endpoint, поддерживает `stream` и `tool_stream`).
Обычный провайдер `zai` (Anthropic-совместимый) не используется. Переменные окружения:

```text
GOOSE_PROVIDER=zai_coding_plan
GOOSE_MODEL=glm-5.3          # рабочая модель; glm-5.3-flash — лёгкая рутина/разведка
ZAI_CODING_PLAN_API_KEY=…    # только из защищённого источника, не в репозиторий
```

Уровень размышлений — свойство сессии, задаётся на старте окна вместе с моделью:
`GOOSE_THINKING_EFFORT` (`off` / `low` / `medium` / `high` / `max`); акты суждения — `high`,
рутина — `off`/`low`. Правила выбора, цена смены, наследование субагентами —
`docs/process/model-and-effort.md` стандарта.

### Каталог `.agents/`

Агентная обвязка живёт в `.agents/` (каталоги `.claude/*` в новых проектах не создаются):

1. **`.agents/skills/`** — скопируй обязательный набор скиллов из `skills/` стандарта
   (`speckit-constitution`, `speckit-specify`, `speckit-clarify`, `speckit-plan`,
   `speckit-tasks`, `speckit-checklist`, `speckit-analyze`, `speckit-implement`,
   git-обвязка, `gitlab-issue`, гейты `speckit-verify` / `speckit-review`).
   Формат `SKILL.md` совместим; скилл загружается по имени. Стековые скиллы — после выбора
   стека в `research.md`, не сразу.
2. **`.agents/agents/`** — субагенты из `agents/` стандарта (`explorer`, `verifier`,
   `code-reviewer`; фронтматтер `name`/`description`/`model`). Проверяющие роли (`verifier`,
   `code-reviewer`) работают без инструментов правки — состав прав задаётся Tool Permissions /
   расширениями субагента, не ключом `tools:`. Состав и роли — `agents/README.md` стандарта.
3. **`.agents/plugins/`** — плагин хуков-энфорсмента (см. ниже).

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
templates/
Dockerfile
docker-compose.dev.yml
.gitlab-ci.yml
CODEOWNERS
```
