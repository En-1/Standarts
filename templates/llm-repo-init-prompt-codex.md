# Специфика агента: Codex

Этот блок добавляется к [llm-repo-init-prompt.md](llm-repo-init-prompt.md) при инициализации репозитория **Codex**. Скопируйте универсальную часть, затем приложите блок ниже.

---

## Специфика Codex

> Поле «Контур развёртывания» из универсального блока — обязательное; ответ модели должен начинаться с подтверждения выбранного контура и его влияния на `.gitlab-ci.yml`.

### AGENTS.md в корне проекта

Codex читает `AGENTS.md` (либо `CODEX.md`/`.codex/agent.md` в зависимости от версии) как стартовый контекст. Структура `AGENTS.md` целиком задана пунктом 4 универсального блока (Спецификация → План → Разработка, веточная модель, обязательные ссылки, запрет кодинга без spec/plan). Здесь — только Codex-специфика, которую нужно добавить:

- В разделе «Маршрут разработки» опиши шаги без слэш-команд: spec заполняется по `templates/task-spec.md`, план — по `templates/implementation-plan.md`, шаги задачи и self-check — по `templates/llm-task-prompt.md` и `ai/self-checks.md`. Перед стартом любой задачи модель открывает `templates/llm-task-prompt.md` и подставляет контекст в него.
- В разделе «Как отправить MR» явно зафиксируй post-push поведение: после успешного `git push` в `origin` Codex должен написать пользователю `Создайте запрос на слияние и дождитесь проверки архитектора.`
- Если в проекте используется spec-kit CLI, отдельно укажи: установить его по инструкции из `docs/03-initialize-new-repo.md`, шаг 2; запуск spec-kit команд — отдельный шаг до начала задачи.
- В разделе «Установленные скиллы» — карта скиллов проекта со ссылками; для Codex это документы стандарта (`ai/constraints.md`, `ai/self-checks.md`, `docs/01-start-here.md`, `templates/task-spec.md`).

### MCP-конфигурация

MCP для Codex настраивается в пользовательском `~/.codex/config.toml`. В сам репозиторий конфиг не коммитится. В `README.md` или `AGENTS.md` подскажи пользователю, как добавить серверы:

```toml
[features]
"rmcp_client" = true

[mcp_servers.gitlab]
url = "http://10.0.3.71:8990/mcp"

[mcp_servers."service-catalog"]
url = "http://10.0.3.71:8991/mcp"
```

### Скиллы

В Codex нет каталога `.claude/skills/`. Вместо копирования скиллов:

1. В `AGENTS.md` укажи ссылки на актуальные документы стандарта: `ai/constraints.md`, `ai/self-checks.md`, `docs/01-start-here.md`, `templates/task-spec.md`.
2. Если в проекте используется spec-driven (spec-kit), установи CLI отдельно по инструкции в `docs/03-initialize-new-repo.md`.

### Структура каталогов проекта

```text
README.md
AGENTS.md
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
templates/
Dockerfile
docker-compose.dev.yml
.gitlab-ci.yml
CODEOWNERS
```
