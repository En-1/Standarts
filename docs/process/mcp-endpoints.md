# Адреса MCP-серверов: где взять и как применять

В стандарте используются два корпоративных MCP-сервера:

- **GitLab MCP** — поиск по репозиториям, файлам, issues, MR;
- **Service Catalog MCP** — поиск по индексу `docs/service-catalog-entry.yml` всех проектов.

Их адреса задаёт **корпоративный архитектор ПО** при развёртывании MCP-стека (см. [mcp-installation.md](mcp-installation.md)). В файлах стандарта вместо конкретных адресов используются плейсхолдеры:

- `${MCP_GITLAB_URL}` — адрес GitLab MCP, например `http://mcp.<company>.local:8990/mcp`;
- `${MCP_CATALOG_URL}` — адрес Service Catalog MCP, например `http://mcp.<company>.local:8991/mcp`.

Дополнительно могут быть полезны:

- `${MCP_GITLAB_HEALTH_URL}` — `…/healthz` GitLab MCP;
- `${MCP_CATALOG_HEALTH_URL}` — `…/healthz` Service Catalog MCP.

## Где брать значения

1. **У архитектора ПО** — основной источник. После развёртывания MCP-стека архитектор публикует адреса в корпоративной wiki/чате.
2. **В вашей рабочей конфигурации** — если на машине уже настроены MCP-серверы (через `claude_code_config.json`, `codex/config.toml` или через `mcp.json` в `.claude/`), значения уже там. См. вашу личную конфигурацию.
3. **В deploy-репозитории MCP** ([deploy/mcp/.env.example](../../deploy/mcp/.env.example)) — пример переменных окружения и портов для развёртывания. Реальные адреса production-инстансов туда не коммитятся.

## Как применять в проекте

### Вариант A: через переменные окружения

Удобно для CI и для агентов, которые читают окружение (Codex, скрипты).

```bash
# .env.local или ~/.profile (НЕ коммитится)
export MCP_GITLAB_URL="http://mcp.<company>.local:8990/mcp"
export MCP_CATALOG_URL="http://mcp.<company>.local:8991/mcp"
```

В документации и промптах подставляется как `${MCP_GITLAB_URL}` / `${MCP_CATALOG_URL}` — агент или сценарий разворачивает их при чтении.

### Вариант B: через конфиг агента

**Claude Code** — в `.claude/mcp.json` или в `claude_code_config.json` пользователя:

```json
{
  "mcpServers": {
    "gitlab": { "url": "http://mcp.<company>.local:8990/mcp" },
    "service-catalog": { "url": "http://mcp.<company>.local:8991/mcp" }
  }
}
```

**Codex** — в `~/.codex/config.toml`:

```toml
[mcp_servers.gitlab]
url = "http://mcp.<company>.local:8990/mcp"

[mcp_servers."service-catalog"]
url = "http://mcp.<company>.local:8991/mcp"
```

### Что НЕ нужно делать

- Не коммитить конкретные внутренние URL и IP в шаблоны и промпты репозитория-стандарта.
- Не вставлять токены и пароли в URL.
- Не дублировать значения — поддерживать одну точку правды (либо env, либо конфиг агента).

## Если MCP недоступен

См. раздел «Если MCP недоступен» в [service-discovery.md](service-discovery.md). Краткое: агент выполняет ручной поиск по GitLab (через UI или клонирование), фиксирует это в MR и не блокирует задачу.
