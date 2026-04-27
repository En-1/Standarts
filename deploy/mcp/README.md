# Local MCP stack

Локальный стек поднимает два MCP:

- `gitlab-mcp` — GitLab API через `@modelcontextprotocol/server-gitlab`, обёрнутый в HTTP transport через `supergateway`.
- `service-catalog-mcp` — внутренний MCP, который читает `docs/service-catalog-entry.yml` из проектов GitLab и строит локальный индекс.

## Быстрый запуск

```bash
cp .env.example .env
docker compose up -d --build
```

Локальные endpoints:

- GitLab MCP: `http://127.0.0.1:8080/mcp`
- Service Catalog MCP: `http://127.0.0.1:8081/mcp`
- healthcheck GitLab gateway: `http://127.0.0.1:8080/healthz`
- healthcheck Service Catalog gateway: `http://127.0.0.1:8081/healthz`

## Codex config example

```toml
[features]
"rmcp_client" = true

[mcp_servers.gitlab-local]
url = "http://127.0.0.1:8080/mcp"

[mcp_servers.service-catalog-local]
url = "http://127.0.0.1:8081/mcp"
```

## Секреты

`.env` не коммитится. Токен GitLab хранится только локально в `deploy/mcp/.env`.
