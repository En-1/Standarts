# Специфика агента: Claude Code

Этот блок добавляется к [llm-repo-init-prompt.md](llm-repo-init-prompt.md) при инициализации репозитория **Claude Code**. Скопируйте универсальную часть, затем приложите блок ниже.

---

## Специфика Claude Code

### Скиллы

1. Скопируй обязательный набор скиллов из `skills/` стандарта в `.claude/skills/` нового проекта. Состав и правила — `skills/README.md` стандарта.
2. Перечисли скопированные скиллы в результате с краткой подписью «когда вызывать».
3. Стековые скиллы (Go, React, 1С, DB и т.п.) подключай **после** `/speckit-plan`, по результатам выбора стека.

### CLAUDE.md в корне проекта

Создай файл `CLAUDE.md` со следующими разделами:

- что это за проект (1-2 предложения);
- стек и основные ограничения;
- ссылки: `docs/01-start-here.md`, `ai/constraints.md`, `ai/self-checks.md`, `templates/task-spec.md`;
- правило безопасности: «не хранить секреты в репозитории, не запускать прод-выкладку самостоятельно».

Файл должен быть коротким — это быстрый контекст, а не дублирование документации.

### MCP-конфигурация

1. Проверь, заданы ли переменные `MCP_GITLAB_URL` и `MCP_CATALOG_URL` в окружении (`echo "$MCP_GITLAB_URL"`).
2. Если **заданы** — создай `.claude/mcp.json` с **плейсхолдерами**, не подставляя реальные значения:

   ```json
   {
     "mcpServers": {
       "gitlab": { "transport": "sse", "url": "${MCP_GITLAB_URL}" },
       "service-catalog": { "transport": "sse", "url": "${MCP_CATALOG_URL}" }
     }
   }
   ```

   Claude Code раскрывает `${VAR}` при чтении конфига. Реальные URL в файле репозитория не появляются — точка правды остаётся `~/.archi-vibe/mcp-endpoints.env` (см. [docs/process/mcp-endpoints.md](../docs/process/mcp-endpoints.md) стандарта).

3. Если **не заданы** — оставь TODO и в конце ответа попроси пользователя выполнить:

   ```bash
   bash scripts/setup-mcp-endpoints.sh
   ```

   Не запрашивай URL у пользователя в чате открытым текстом и не подставляй фиктивные значения.

### Структура каталогов проекта

```text
README.md
CLAUDE.md
docs/
  00-index.md
  project-profile.md
  deployment-profile.md
  service-catalog-entry.yml
ai/
  constraints.md
  allowed-tools.md
  self-checks.md
  output-format.md
  anti-patterns.md
  escalation-rules.md
.claude/
  skills/
  mcp.json    # либо настроено в пользовательском конфиге
templates/
.gitlab-ci.yml
CODEOWNERS
```
