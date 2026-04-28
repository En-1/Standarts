# Адреса MCP-серверов: где взять и как применять

В стандарте используются два корпоративных MCP-сервера:

- **GitLab MCP** — поиск по репозиториям, файлам, issues, MR;
- **Service Catalog MCP** — поиск по индексу `docs/service-catalog-entry.yml` всех проектов.

Их адреса задаёт **корпоративный архитектор ПО** при развёртывании MCP-стека (см. [mcp-installation.md](mcp-installation.md)). В файлах стандарта вместо конкретных адресов используются плейсхолдеры:

| Плейсхолдер | Что означает | Пример |
|---|---|---|
| `${MCP_GITLAB_URL}` | URL GitLab MCP `…/mcp` | `http://mcp.<company>.local:8990/mcp` |
| `${MCP_CATALOG_URL}` | URL Service Catalog MCP `…/mcp` | `http://mcp.<company>.local:8991/mcp` |
| `${MCP_GITLAB_HEALTH_URL}` | `/healthz` GitLab MCP | `http://mcp.<company>.local:8990/healthz` |
| `${MCP_CATALOG_HEALTH_URL}` | `/healthz` Service Catalog MCP | `http://mcp.<company>.local:8991/healthz` |

## Точка правды: один env-файл на машине разработчика

Реальные адреса хранятся в **одном** файле на машине разработчика — не в репозитории проекта и не в репозитории стандарта.

| ОС | Путь |
|---|---|
| Linux / macOS / WSL / Git Bash | `~/.archi-vibe/mcp-endpoints.env` |
| Windows native (PowerShell, cmd) | `%USERPROFILE%\.archi-vibe\mcp-endpoints.env` |

Шаблон файла — [templates/mcp-endpoints.env.example](../../templates/mcp-endpoints.env.example). Содержимое:

```bash
# ~/.archi-vibe/mcp-endpoints.env
# Реальные адреса MCP-стека вашего контура. Получить у архитектора ПО.
# Файл НЕ коммитится в репозитории.
export MCP_GITLAB_URL="http://mcp.<company>.local:8990/mcp"
export MCP_CATALOG_URL="http://mcp.<company>.local:8991/mcp"
export MCP_GITLAB_HEALTH_URL="http://mcp.<company>.local:8990/healthz"
export MCP_CATALOG_HEALTH_URL="http://mcp.<company>.local:8991/healthz"
```

Права на файл: `chmod 600` (на Windows — ограничить доступ ACL только текущему пользователю).

## Подключение env-файла к shell

После создания файла его нужно загружать при старте shell. Один раз добавляется в профиль:

**Bash / Zsh / Git Bash:**

```bash
# в ~/.bashrc или ~/.zshrc
[ -f "$HOME/.archi-vibe/mcp-endpoints.env" ] && source "$HOME/.archi-vibe/mcp-endpoints.env"
```

**PowerShell (Windows):**

```powershell
# в $PROFILE
$envFile = "$env:USERPROFILE\.archi-vibe\mcp-endpoints.env"
if (Test-Path $envFile) {
    Get-Content $envFile | ForEach-Object {
        if ($_ -match '^\s*export\s+([^=]+)="([^"]*)"') {
            [Environment]::SetEnvironmentVariable($matches[1], $matches[2], 'Process')
        }
    }
}
```

Проверить:

```bash
echo "$MCP_GITLAB_URL"
curl -s -o /dev/null -w "%{http_code}\n" "$MCP_GITLAB_HEALTH_URL"
```

## Как значения попадают в MCP-клиент

Конфиг MCP-клиента (`Claude Code` или `Codex`) **читает из env-переменных**, чтобы не дублировать значения. Это важно: одно изменение в env-файле — и клиент сразу подхватывает новый адрес после перезапуска.

### Claude Code

Файл `claude_code_config.json` пользователя или `.claude/mcp.json` в проекте:

```jsonc
{
  "mcpServers": {
    "gitlab": {
      "transport": "sse",
      "url": "${MCP_GITLAB_URL}"
    },
    "service-catalog": {
      "transport": "sse",
      "url": "${MCP_CATALOG_URL}"
    }
  }
}
```

Claude Code раскрывает `${VAR}` при чтении конфига.

### Codex

Файл `~/.codex/config.toml`:

```toml
[features]
"rmcp_client" = true

[mcp_servers.gitlab]
url = "${MCP_GITLAB_URL}"

[mcp_servers."service-catalog"]
url = "${MCP_CATALOG_URL}"
```

Codex также раскрывает env-переменные. Если конкретная версия Codex этого не делает, временно подставьте значения и пометьте файл как локальный (не коммитить).

## Скрипт-помощник для первичной настройки

Для быстрой настройки на новой машине лежит скрипт [scripts/setup-mcp-endpoints.sh](../../scripts/setup-mcp-endpoints.sh):

```bash
# Запросит значения и создаст ~/.archi-vibe/mcp-endpoints.env с правами 600
bash scripts/setup-mcp-endpoints.sh

# Или передать URL аргументами:
bash scripts/setup-mcp-endpoints.sh \
  --gitlab "http://mcp.acme.local:8990/mcp" \
  --catalog "http://mcp.acme.local:8991/mcp"
```

После этого перезапустите shell (или `source ~/.archi-vibe/mcp-endpoints.env`), и значения становятся доступны Claude Code, Codex, скриптам и `gitlab-issue` skill.

Для PowerShell — [scripts/setup-mcp-endpoints.ps1](../../scripts/setup-mcp-endpoints.ps1).

## Что НЕ нужно делать

- Не коммитить реальные URL в шаблоны и промпты репозитория-стандарта или проектов.
- Не вставлять токены и пароли в URL.
- Не держать одно значение в двух местах: точка правды — `~/.archi-vibe/mcp-endpoints.env`. Конфиг MCP-клиента ссылается на эти переменные через `${MCP_GITLAB_URL}`, а не дублирует их.
- Не использовать конкретный IP/host в документации — только плейсхолдер.

## Что делать ИИ-агенту при инициализации проекта

1. Проверить, заданы ли `MCP_GITLAB_URL` и `MCP_CATALOG_URL` в окружении.
2. Если заданы — прописать их в `.claude/mcp.json` или `~/.codex/config.toml` через плейсхолдеры (`"url": "${MCP_GITLAB_URL}"`), **не подставляя** реальные значения в файл.
3. Если не заданы — оставить TODO в результате, попросить пользователя запустить `scripts/setup-mcp-endpoints.sh` или сослаться на этот документ.
4. Никогда не запрашивать у пользователя URL в открытом виде в чате, если можно прочитать из окружения.

## Если MCP недоступен

См. раздел «Если MCP недоступен» в [service-discovery.md](service-discovery.md). Краткое: агент выполняет ручной поиск по GitLab (через UI или клонирование), фиксирует это в MR и не блокирует задачу.
