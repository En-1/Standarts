# MCP stack

Стек поднимает два MCP-сервера:

- `gitlab-mcp` — GitLab API через `@modelcontextprotocol/server-gitlab`, обёрнутый в HTTP transport через `supergateway`.
- `service-catalog-mcp` — внутренний MCP, который читает `docs/service-catalog-entry.yml` из проектов GitLab и строит локальный индекс.

## Запуск

```bash
cp .env.example .env
docker compose up -d --build
```

Текущий серверный контур развёрнут на `10.0.3.71`:

- GitLab MCP: `http://10.0.3.71:8990/mcp`
- Service Catalog MCP: `http://10.0.3.71:8991/mcp`
- GitLab MCP health: `http://10.0.3.71:8990/healthz`
- Service Catalog MCP health: `http://10.0.3.71:8991/healthz`

На сервере файлы размещены в `/home/user/archi-vibe-mcp`.

Для локальной отладки только с этой машины можно заменить `MCP_BIND_HOST` в `.env` на `127.0.0.1`.

## Codex config example

```toml
[features]
"rmcp_client" = true

[mcp_servers.gitlab-local]
url = "http://10.0.3.71:8990/mcp"

[mcp_servers.service-catalog-local]
url = "http://10.0.3.71:8991/mcp"
```

## Service catalog

Запись этих MCP-серверов для каталога лежит в `docs/service-catalog-entry.yml`.

## Секреты

`.env` не коммитится. Токен GitLab хранится только локально в `deploy/mcp/.env`.
