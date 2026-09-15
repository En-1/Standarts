#!/bin/sh
# Собирает пакет документов для внешней LLM (разведка вариантов, предварительная архитектура).
#
#   sh scripts/export-external-context.sh recon <путь-к-проекту> [куда]
#   sh scripts/export-external-context.sh text  <путь-к-проекту> [куда]
#
# Пакет собирается СКРИПТОМ, а не руками: набор, собранный руками, через месяц
# нельзя повторить, и никто не скажет, на какой версии документов строился вывод.
#
# Профиль recon — предметная разведка: чем заменить сервис, какая архитектура,
#   как порезать эпик на фичи. Процессных правил берём минимум: маршруты по риску
#   нужны для черновика декомпозиции, остальное внешней модели не пригодится.
# Профиль text — работа над формулировками процессных документов.
#
# НЕ выгружается никогда: journal/ (инфраструктура, адреса, разборы инцидентов),
#   .claude/ и .specify/, specs/*/golden-master (фикстуры, мегабайты),
#   .env и любые файлы с секретами, транскрипты сессий.

set -e

PROFILE="${1:-recon}"
PROJECT="${2:-}"
OUT="${3:-./external-context}"
STD="$(cd "$(dirname "$0")/.." && pwd)"

if [ -z "$PROJECT" ] || [ ! -d "$PROJECT" ]; then
  echo "Укажите путь к проекту: sh scripts/export-external-context.sh <recon|text> <путь> [куда]" >&2
  exit 1
fi
PROJECT="$(cd "$PROJECT" && pwd)"

rm -rf "$OUT"
mkdir -p "$OUT"

copy() {  # copy <источник> <подпапка в пакете>
  [ -e "$1" ] || return 0
  mkdir -p "$OUT/$2"
  cp -r "$1" "$OUT/$2/" 2>/dev/null || true
}

case "$PROFILE" in
  recon)
    copy "$PROJECT/CLAUDE.md"                          project
    copy "$PROJECT/docs/project-profile.md"            project
    copy "$PROJECT/docs/architecture-brief.md"         project
    copy "$PROJECT/docs/deployment-profile.md"         project
    copy "$PROJECT/docs/service-catalog-entry.yml"     project
    copy "$PROJECT/docs/skeleton-map.md"               project
    copy "$PROJECT/docs/roadmap.md"                    project
    copy "$PROJECT/docs/backlog.md"                    project
    copy "$PROJECT/docs/00-index.md"                   project
    copy "$PROJECT/docs/adr"                           project
    copy "$PROJECT/.specify/memory/constitution.md"    project
    copy "$STD/docs/process/risk-classification.md"    standard
    ;;
  text)
    copy "$STD/docs/process"                           standard
    copy "$STD/templates"                              standard
    copy "$STD/agents/README.md"                       standard
    copy "$PROJECT/CLAUDE.md"                          project
    ;;
  *)
    echo "Неизвестный профиль: $PROFILE (ожидается recon или text)" >&2
    exit 1
    ;;
esac

# Пиновка: вывод внешней модели обязан называть SHA, на котором он построен.
SHA_STD="$(git -C "$STD" rev-parse --short HEAD 2>/dev/null || echo '?')"
SHA_PRJ="$(git -C "$PROJECT" rev-parse --short HEAD 2>/dev/null || echo '?')"
DIRTY_PRJ="$(git -C "$PROJECT" status --porcelain 2>/dev/null | head -1)"

{
  echo "# MANIFEST пакета для внешней LLM"
  echo
  echo "| Поле | Значение |"
  echo "|---|---|"
  echo "| Профиль | \`$PROFILE\` |"
  echo "| Проект | \`$(basename "$PROJECT")\` |"
  echo "| SHA проекта | \`$SHA_PRJ\`$([ -n "$DIRTY_PRJ" ] && echo ' — **дерево грязное, в пакете незакоммиченное состояние**') |"
  echo "| SHA стандарта | \`$SHA_STD\` |"
  echo "| Собран | $(date '+%Y-%m-%d %H:%M') |"
  echo
  echo "**Статус содержимого: СНИМОК.** Файлы описывают состояние на указанные SHA и"
  echo "могли устареть к моменту чтения. Любой вывод, построенный на них, — черновик;"
  echo "сверку с кодом делает окно Claude, которому этот код всё равно читать."
  echo
  echo "## Состав"
  echo
  ( cd "$OUT" && find . -type f ! -name MANIFEST.md | sort | while read -r f; do
      echo "- \`${f#./}\` — $(wc -c < "$f" | tr -d ' ') символов"
    done )
  echo
  echo "## Чего в пакете нет намеренно"
  echo
  echo "\`journal/\` · \`.claude/\` · \`.specify/\` (кроме конституции) · \`specs/*/golden-master\` ·"
  echo "исходный код · транскрипты сессий · любые файлы с секретами."
} > "$OUT/MANIFEST.md"

echo "Пакет собран: $OUT"
echo "  профиль $PROFILE · проект $SHA_PRJ · стандарт $SHA_STD"
find "$OUT" -type f | wc -l | sed 's/^/  файлов: /'
du -sh "$OUT" 2>/dev/null | sed 's/^/  размер: /' || true
[ -n "$DIRTY_PRJ" ] && echo "  ВНИМАНИЕ: дерево проекта грязное — SHA в манифесте не описывает пакет полностью"
exit 0
