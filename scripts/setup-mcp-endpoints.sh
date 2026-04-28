#!/usr/bin/env bash
# setup-mcp-endpoints.sh — первичная настройка адресов MCP на машине разработчика.
#
# Создаёт ~/.archi-vibe/mcp-endpoints.env с правами 600.
# Файл — единая точка правды для адресов GitLab MCP и Service Catalog MCP.
# Подробности — docs/process/mcp-endpoints.md.
#
# Использование:
#   bash scripts/setup-mcp-endpoints.sh
#   bash scripts/setup-mcp-endpoints.sh --gitlab URL --catalog URL
#   bash scripts/setup-mcp-endpoints.sh --gitlab URL --catalog URL --force

set -euo pipefail

GITLAB_URL=""
CATALOG_URL=""
GITLAB_HEALTH_URL=""
CATALOG_HEALTH_URL=""
FORCE=0

usage() {
    cat <<EOF
Usage: $0 [options]

Options:
  --gitlab URL          URL GitLab MCP (например http://mcp.acme.local:8990/mcp)
  --catalog URL         URL Service Catalog MCP (например http://mcp.acme.local:8991/mcp)
  --gitlab-health URL   URL /healthz GitLab MCP (по умолчанию выводится из --gitlab)
  --catalog-health URL  URL /healthz Service Catalog MCP (по умолчанию из --catalog)
  --force               Перезаписать существующий файл без подтверждения
  -h, --help            Показать эту справку

Если флаги не указаны, скрипт спросит значения интерактивно.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --gitlab) GITLAB_URL="$2"; shift 2 ;;
        --catalog) CATALOG_URL="$2"; shift 2 ;;
        --gitlab-health) GITLAB_HEALTH_URL="$2"; shift 2 ;;
        --catalog-health) CATALOG_HEALTH_URL="$2"; shift 2 ;;
        --force) FORCE=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Неизвестный аргумент: $1" >&2; usage; exit 1 ;;
    esac
done

DEST_DIR="$HOME/.archi-vibe"
DEST_FILE="$DEST_DIR/mcp-endpoints.env"

prompt_url() {
    local label="$1"
    local default="$2"
    local result=""
    if [[ -t 0 ]]; then
        if [[ -n "$default" ]]; then
            read -r -p "$label [$default]: " result
            result="${result:-$default}"
        else
            read -r -p "$label: " result
        fi
    else
        result="$default"
    fi
    echo "$result"
}

# Если значения не переданы аргументами — спросить интерактивно
if [[ -z "$GITLAB_URL" ]]; then
    GITLAB_URL="$(prompt_url 'URL GitLab MCP' 'http://mcp.<company>.local:8990/mcp')"
fi
if [[ -z "$CATALOG_URL" ]]; then
    CATALOG_URL="$(prompt_url 'URL Service Catalog MCP' 'http://mcp.<company>.local:8991/mcp')"
fi

# Health-URL по умолчанию — заменить /mcp на /healthz
[[ -z "$GITLAB_HEALTH_URL" ]] && GITLAB_HEALTH_URL="${GITLAB_URL%/mcp}/healthz"
[[ -z "$CATALOG_HEALTH_URL" ]] && CATALOG_HEALTH_URL="${CATALOG_URL%/mcp}/healthz"

# Проверка перезаписи
if [[ -e "$DEST_FILE" && "$FORCE" -ne 1 ]]; then
    if [[ -t 0 ]]; then
        read -r -p "$DEST_FILE уже существует. Перезаписать? [y/N]: " ans
        case "$ans" in
            y|Y|yes|YES) ;;
            *) echo "Отменено."; exit 0 ;;
        esac
    else
        echo "Файл $DEST_FILE существует. Используйте --force для перезаписи." >&2
        exit 1
    fi
fi

mkdir -p "$DEST_DIR"
chmod 700 "$DEST_DIR"

cat > "$DEST_FILE" <<EOF
# ~/.archi-vibe/mcp-endpoints.env — адреса MCP-стека для этого пользователя.
# Сгенерировано scripts/setup-mcp-endpoints.sh.
# Подробности — docs/process/mcp-endpoints.md.

export MCP_GITLAB_URL="$GITLAB_URL"
export MCP_CATALOG_URL="$CATALOG_URL"
export MCP_GITLAB_HEALTH_URL="$GITLAB_HEALTH_URL"
export MCP_CATALOG_HEALTH_URL="$CATALOG_HEALTH_URL"
EOF

chmod 600 "$DEST_FILE"

echo
echo "Записано в $DEST_FILE:"
echo "  MCP_GITLAB_URL=$GITLAB_URL"
echo "  MCP_CATALOG_URL=$CATALOG_URL"
echo
echo "Чтобы значения применились в текущем shell:"
echo "  source $DEST_FILE"
echo
echo "Чтобы они подгружались автоматически, добавьте в ~/.bashrc или ~/.zshrc:"
echo "  [ -f \"\$HOME/.archi-vibe/mcp-endpoints.env\" ] && source \"\$HOME/.archi-vibe/mcp-endpoints.env\""
echo
echo "Проверка доступности MCP:"
echo "  curl -s -o /dev/null -w '%{http_code}\\n' \"\$MCP_GITLAB_HEALTH_URL\""
