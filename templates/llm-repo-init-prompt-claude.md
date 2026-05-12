# Специфика агента: Claude Code

Этот блок добавляется к [llm-repo-init-prompt.md](llm-repo-init-prompt.md) при инициализации репозитория **Claude Code**. Скопируйте универсальную часть, затем приложите блок ниже.

---

## Специфика Claude Code

> Поле «Контур развёртывания» из универсального блока — обязательное; ответ модели должен начинаться с подтверждения выбранного контура и его влияния на `.gitlab-ci.yml`.

### Скиллы

1. Скопируй обязательный набор скиллов из `skills/` стандарта в `.claude/skills/` нового проекта. Состав и правила — `skills/README.md` стандарта.
2. Перечисли скопированные скиллы в результате с краткой подписью «когда вызывать».
3. Стековые скиллы (Go, React, 1С, DB и т.п.) подключай **после** `/speckit-plan`, по результатам выбора стека.

### CLAUDE.md в корне проекта

Структура `CLAUDE.md` целиком задана пунктом 4 универсального блока (Спецификация → План → Разработка, веточная модель, обязательные ссылки, запрет кодинга без spec/plan). Здесь — только Claude-специфика, которую нужно добавить:

- В разделе «Маршрут разработки» используй именно слэш-команды Claude Code: `/speckit-specify`, `/speckit-clarify`, `/speckit-plan`, `/speckit-tasks`, `/speckit-implement`, `/speckit-git-commit`. Если spec-kit ещё не установлен — первой командой пользователю пройти `uvx --from git+https://github.com/github/spec-kit.git specify init .` (см. `docs/03-initialize-new-repo.md`, шаг 2).
- В разделе «Установленные скиллы» перечисли, что лежит в `.claude/skills/`, с одной строкой «когда вызывать» на каждый скилл.
- Если стек ещё не выбран (т.е. `/speckit-plan` не запускался), прямо напиши: «Стековые скиллы (Go, React, 1С, DB и т.п.) подключаются после `/speckit-plan` по результатам выбора стека».

### MCP-конфигурация

Создай `.claude/mcp.json` (либо подскажи пользователю, как добавить серверы в его пользовательский `claude_code_config.json`):

```json
{
  "mcpServers": {
    "gitlab": { "transport": "sse", "url": "http://10.0.3.71:8990/mcp" },
    "service-catalog": { "transport": "sse", "url": "http://10.0.3.71:8991/mcp" }
  }
}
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
  mcp.json    # либо настроено в пользовательском конфиге
templates/
Dockerfile
docker-compose.dev.yml
.gitlab-ci.yml
CODEOWNERS
```
