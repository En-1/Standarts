# Специфика агента: Claude Code

Этот блок добавляется к [llm-repo-init-prompt.md](llm-repo-init-prompt.md) при инициализации репозитория **Claude Code**. Скопируйте универсальную часть, затем приложите блок ниже.

---

## Специфика Claude Code

> Поле «Контур развёртывания» из универсального блока — обязательное; ответ модели должен начинаться с подтверждения выбранного контура и его влияния на `.gitlab-ci.yml`.

В `CLAUDE.md` зафиксируй post-push поведение под модель двух контуров: рутинный `git push` в `main` форка (`origin`) **MR не требует** — работаем прямо в форке, без напоминания о слиянии. Напоминание `Создайте запрос на слияние (форк → upstream) и дождитесь проверки архитектора.` выводить **только** когда пользователь готовит релиз (MR `origin/main → upstream/main` при обновлении версии).

### Скиллы

1. Скопируй обязательный набор скиллов из `skills/` стандарта в `.claude/skills/` нового проекта. Состав и правила — `skills/README.md` стандарта.
2. Перечисли скопированные скиллы в результате с краткой подписью «когда вызывать».
3. Стековые скиллы (Go, React, 1С, DB и т.п.) подключай **после** `/speckit-plan`, по результатам выбора стека.

### Агенты и хуки

1. Скопируй обязательных субагентов из `agents/` стандарта в `.claude/agents/` (`explorer`, `verifier`, `code-reviewer`). Состав — `agents/README.md`.
2. Скопируй хуки из `hooks/` в `.claude/hooks/` и слей `hooks/settings.example.json` в `.claude/settings.json` (секция `hooks`). Состав — `hooks/README.md`.
3. Агенты и хуки активируются в новой сессии Claude Code.

### CLAUDE.md в корне проекта

Структура `CLAUDE.md` целиком задана пунктом 4 универсального блока (Спецификация → План → Разработка, веточная модель, обязательные ссылки, запрет кодинга без spec/plan). Здесь — только Claude-специфика, которую нужно добавить:

- В разделе «Маршрут разработки» используй именно слэш-команды Claude Code: `/speckit-specify`, `/speckit-clarify`, `/speckit-plan`, `/speckit-tasks`, `/speckit-implement`, `/speckit-git-commit`. Если spec-kit ещё не установлен — первой командой пользователю пройти `uvx --from git+https://github.com/github/spec-kit.git@292eaa6c specify init .` (пиновано, spec-kit 0.12.10.dev0; см. `docs/03-initialize-new-repo.md`, шаг 2).
- В разделе «Установленные скиллы» перечисли, что лежит в `.claude/skills/`, с одной строкой «когда вызывать» на каждый скилл.
- Добавь раздел «Оркестрация агентов»: `explorer` перед `/speckit-plan`; кодовые гейты перед MR — `/speckit-verify` (→ `verifier`) и `/speckit-review` (→ `code-reviewer`); правки `src/` — под хуком `guard-src`. Памятка для человека — `templates/agent-workflow.template.md`.
- Добавь раздел «Планирование и роадмап»: планирующий чат создаёт/обновляет `docs/roadmap.md` (эпик → фичи с риском/статусом/порядком) после согласования плана; фиче-чат в начале читает его (если существует) и по завершении обновляет статус своей строки. Принцип «одно окно = одна фича».
- Если стек ещё не выбран (т.е. `/speckit-plan` не запускался), прямо напиши: «Стековые скиллы (Go, React, 1С, DB и т.п.) подключаются после `/speckit-plan` по результатам выбора стека».

### MCP-конфигурация

MCP-серверы **не создаются в проектном репозитории**. Они настраиваются один раз на уровне рабочей среды пользователя в `~/.claude/claude_code_config.json` (или в `claude_desktop_config.json` для Claude Desktop) и управляются корпоративным архитектором ПО.

При инициализации проекта:
1. Проверь вместе с пользователем, настроены ли MCP в его среде по инструкции [docs/process/mcp-installation.md](../docs/process/mcp-installation.md), шаг 6. Если нет — предложи настроить сейчас, не создавая никаких файлов в репозитории проекта.
2. В `CLAUDE.md` проекта добавь раздел «MCP-инструменты»:

```markdown
## MCP-инструменты

Проект использует два MCP, развёрнутых на сервере компании:

- `gitlab` — поиск по проектам, файлам, issues, MR в GitLab.
- `service-catalog` — поиск по каталогу сервисов (capabilities, keywords, tags).

Правила использования — в `docs/process/service-discovery.md`.
Настройка подключения — в `docs/process/mcp-installation.md`, шаг 6.
```

### Структура каталогов проекта

```text
README.md
CLAUDE.md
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
.claude/
  skills/
  agents/           # explorer, verifier, code-reviewer
  hooks/            # guard-src, secret-scan
  settings.json     # подключение хуков
  mcp.json    # либо настроено в пользовательском конфиге
templates/
Dockerfile
docker-compose.dev.yml
.gitlab-ci.yml
CODEOWNERS
```
