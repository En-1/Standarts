# Специфика агента: Codex

Этот блок добавляется к [llm-repo-init-prompt.md](llm-repo-init-prompt.md) при инициализации репозитория **Codex**. Скопируйте универсальную часть, затем приложите блок ниже.

---

## Специфика Codex

### AGENTS.md в корне проекта

Codex читает `AGENTS.md` (либо `CODEX.md`/`.codex/agent.md` в зависимости от версии) как стартовый контекст. Создай `AGENTS.md` со следующими разделами:

- что это за проект (1-2 предложения);
- стек и основные ограничения;
- ссылки: `docs/01-start-here.md`, `ai/constraints.md`, `ai/self-checks.md`, `templates/task-spec.md`;
- правило безопасности: «не хранить секреты в репозитории, не запускать прод-выкладку самостоятельно».

### MCP-конфигурация

MCP для Codex настраивается **один раз** в пользовательском `~/.codex/config.toml`. В сам репозиторий конфиг не коммитится.

1. Проверь, заданы ли `MCP_GITLAB_URL` и `MCP_CATALOG_URL` в окружении.
2. В `AGENTS.md` или `README.md` проекта добавь блок-инструкцию пользователю — какой раздел нужно один раз добавить в его `~/.codex/config.toml`:

   ```toml
   [features]
   "rmcp_client" = true

   [mcp_servers.gitlab]
   url = "${MCP_GITLAB_URL}"

   [mcp_servers."service-catalog"]
   url = "${MCP_CATALOG_URL}"
   ```

3. Если переменные **не заданы** — оставь TODO и попроси пользователя выполнить `bash scripts/setup-mcp-endpoints.sh` (см. [docs/process/mcp-endpoints.md](../docs/process/mcp-endpoints.md) стандарта).
4. Не запрашивай URL у пользователя в чате открытым текстом и не подставляй реальные значения в файлы репозитория — точка правды остаётся `~/.archi-vibe/mcp-endpoints.env`.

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
ai/
  constraints.md
  allowed-tools.md
  self-checks.md
  output-format.md
  anti-patterns.md
  escalation-rules.md
templates/
.gitlab-ci.yml
CODEOWNERS
```
