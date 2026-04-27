# Local MCP stack

Локальный стек поднимает два MCP-сервера:

- `gitlab-mcp` — GitLab API через `@modelcontextprotocol/server-gitlab`, обёрнутый в HTTP transport через `supergateway`.
- `service-catalog-mcp` — внутренний MCP, который читает `docs/service-catalog-entry.yml` из проектов GitLab и строит локальный индекс.

## Запуск

```bash
cp .env.example .env
docker compose up -d --build
```

По умолчанию серверы публикуются на хосте `192.168.0.81`:

- GitLab MCP: `http://192.168.0.81:8080/mcp`
- Service Catalog MCP: `http://192.168.0.81:8081/mcp`
- GitLab MCP health: `http://192.168.0.81:8080/healthz`
- Service Catalog MCP health: `http://192.168.0.81:8081/healthz`

Для локальной отладки только с этой машины можно заменить `MCP_BIND_HOST` в `.env` на `127.0.0.1`.

## Codex config example

```toml
[features]
"rmcp_client" = true

[mcp_servers.gitlab-local]
url = "http://192.168.0.81:8080/mcp"

[mcp_servers.service-catalog-local]
url = "http://192.168.0.81:8081/mcp"
```

## Service catalog

Запись этих MCP-серверов для каталога лежит в `docs/service-catalog-entry.yml`.

## Секреты

`.env` не коммитится. Токен GitLab хранится только локально в `deploy/mcp/.env`.
