# MCP stack

Стек поднимает два MCP-сервера:

- `gitlab-mcp` — GitLab API через `@modelcontextprotocol/server-gitlab`, обёрнутый в HTTP transport через `supergateway`.
- `service-catalog-mcp` — внутренний MCP, который читает `docs/service-catalog-entry.yml` из проектов GitLab и строит локальный индекс.

## Запуск

```bash
cp .env.example .env
docker compose up -d --build
```

Конкретные адреса инстанса (host, порты, путь развёртывания) задаются переменными окружения в `.env` и публикуются архитектором ПО. В файлах стандарта используются плейсхолдеры `${MCP_GITLAB_URL}` и `${MCP_CATALOG_URL}` — см. [docs/process/mcp-endpoints.md](../../docs/process/mcp-endpoints.md).

Пример (только пример, не коммитить реальные адреса в шаблоны):

- GitLab MCP: `http://mcp.<company>.local:8990/mcp`
- Service Catalog MCP: `http://mcp.<company>.local:8991/mcp`
- GitLab MCP health: `…:8990/healthz`
- Service Catalog MCP health: `…:8991/healthz`

Для локальной отладки только с одной машины замените `MCP_BIND_HOST` в `.env` на `127.0.0.1`.

## Codex config example

```toml
[features]
"rmcp_client" = true

[mcp_servers.gitlab-local]
url = "${MCP_GITLAB_URL}"

[mcp_servers.service-catalog-local]
url = "${MCP_CATALOG_URL}"
```

## Service catalog

Запись этих MCP-серверов для каталога лежит в `docs/service-catalog-entry.yml`.

Индекс проектов обновляется автоматически внутри `service-catalog-mcp`:

- полный scan GitLab-групп выполняется каждые `1800` секунд;
- тот же интервал используется как TTL локального cache;
- интервал задаётся переменной `CATALOG_REFRESH_INTERVAL_SECONDS`;
- чтобы отключить фоновый scan, установите `CATALOG_REFRESH_INTERVAL_SECONDS=0`;
- ручное обновление остаётся доступно через tool `refresh_catalog`.

### Человекочитаемые проверки

`/mcp` — это JSON-RPC endpoint для агента, поэтому в браузере он не показывает обычную страницу. Для ответа, понятного человеку, используйте tools Service Catalog MCP:

- `catalog_overview` — список сервисов с назначением, ценностью, capabilities и ссылками.
- `explain_service` — карточка одного сервиса: зачем нужен, для кого, что умеет, что не входит в ответственность.
- `search_services` — поиск по названию, бизнес-ценности, сценариям, capabilities, keywords и tags.

Пример через `curl` (адрес подставляется из `${MCP_CATALOG_URL}`):

```bash
curl -N "$MCP_CATALOG_URL" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"catalog_overview","arguments":{"refresh":true}}}'
```

Карточка конкретного сервиса:

```bash
curl -N "$MCP_CATALOG_URL" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"explain_service","arguments":{"service_id":"ai-dev-mcp-servers"}}}'
```

## Секреты

`.env` не коммитится. Токен GitLab хранится только локально в `deploy/mcp/.env`.
