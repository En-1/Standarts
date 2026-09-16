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
#   Дополнительно кладёт в snapshot/ то, чего в документах нет и что можно снять
#   МЕХАНИЧЕСКИ, без пересказа: дерево файлов, инвентарь тестов, контракты, а
#   также готовый дамп схемы БД, если он заранее положен в проект (см. ниже).
#   Контракты — только по ОТКРЫТЫМ фичам (переопределяется CONTRACTS=, см. ниже);
#   контракты закрытых фич давали 268K из 332K пакета и внешней модели не нужны.
# Профиль text — работа над формулировками процессных документов.
#
# НЕ выгружается никогда: journal/ (инфраструктура, адреса, разборы инцидентов),
#   .claude/ и .specify/, specs/*/golden-master (фикстуры, мегабайты),
#   .env и любые файлы с секретами, транскрипты сессий.
#
# Схема БД — скрипт сам к MCP не ходит (это sh, не агент). Если у проекта есть
#   доступ к БД через MCP mssql (list_tables, describe_table), выгрузить схему
#   вручную ДО запуска скрипта и положить дамп в docs/db-schema-dump.md проекта
#   (текст: список таблиц и колонок, без данных и без секретов). Скрипт его
#   подхватит сам. Дампа нет — в MANIFEST так и запишется, без тихого пропуска.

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

DB_STATUS=""
CONTRACTS_STATUS=""

snapshot() {  # snapshot: дерево файлов, инвентарь тестов, контракты, дамп БД (только recon)
  mkdir -p "$OUT/snapshot"

  # 1. Дерево файлов — только отслеживаемые git (node_modules/.git/.venv уже вне
  #    индекса), минус golden-master и фикстуры-снапшоты (могут весить мегабайты).
  ( cd "$PROJECT" && git -c core.quotepath=false ls-files 2>/dev/null ) \
    | grep -v -i 'golden-master' \
    | grep -v -E '(^|/)(__snapshots__|node_modules|\.venv)(/|$)' \
    | sort \
    | while read -r f; do
        sz="$(wc -c < "$PROJECT/$f" 2>/dev/null | tr -d ' ')"
        echo "$f — ${sz:-0} байт"
      done > "$OUT/snapshot/file-tree.txt"

  # 2. Инвентарь тестов — файлы тестов + имена тест-функций, механически (grep).
  #    Без попытки объяснить, что тест проверяет.
  : > "$OUT/snapshot/test-inventory.txt"
  ( cd "$PROJECT" && git -c core.quotepath=false ls-files 2>/dev/null ) \
    | grep -v -E '(^|/)__snapshots__(/|$)' \
    | grep -E '(^|/)(test_[^/]+\.py|[^/]+_test\.py|[^/]+\.(test|spec)\.(tsx?|jsx?))$' \
    | sort \
    | while read -r f; do
        echo "## $f" >> "$OUT/snapshot/test-inventory.txt"
        grep -nE '\b(it|test)\(|def test_[A-Za-z0-9_]*' "$PROJECT/$f" 2>/dev/null \
          >> "$OUT/snapshot/test-inventory.txt"
        echo >> "$OUT/snapshot/test-inventory.txt"
      done

  # 3. Контракты — НЕ все, а только по открытым фичам. Замер 2026-09-15: пакет
  #    332K против 168K документов, из них 268K — контракты 13 ЗАКРЫТЫХ фич.
  #    Внешняя модель разбирает открытый вопрос, а не историю проекта.
  #    Отбор механический: номер текущей фичи из .specify/feature.json плюс номера,
  #    упомянутые как specs/NNN-… в разделах роадмапа, чей заголовок содержит
  #    «Открыт». Переопределение: CONTRACTS=all (все) | CONTRACTS=001,005 (список).
  want="${CONTRACTS:-auto}"
  nums=""
  if [ "$want" = "auto" ]; then
    cur="$(grep -o 'specs/[0-9][0-9][0-9]' "$PROJECT/.specify/feature.json" 2>/dev/null | sed 's|specs/||')"
    opn="$(awk '/^##+ /{o=($0 ~ /Открыт/)} o' "$PROJECT/docs/roadmap.md" 2>/dev/null | grep -o 'specs/[0-9][0-9][0-9]' | sed 's|specs/||')"
    nums="$(printf '%s\n%s\n' "$cur" "$opn" | grep -v '^$' | sort -u)"
  elif [ "$want" != "all" ]; then
    nums="$(echo "$want" | tr ',' ' ')"
  fi

  taken=""; dropped=""; dropped_bytes=0
  for c in "$PROJECT"/specs/*/contracts; do
    [ -d "$c" ] || continue
    feature="$(basename "$(dirname "$c")")"
    num="$(echo "$feature" | cut -c1-3)"
    keep=0
    if [ "$want" = "all" ]; then
      keep=1
    else
      for n in $nums; do
        if [ "$n" = "$num" ]; then keep=1; fi
      done
    fi
    if [ "$keep" = "1" ]; then
      mkdir -p "$OUT/snapshot/contracts/$feature"
      cp -r "$c"/. "$OUT/snapshot/contracts/$feature/" 2>/dev/null || true
      taken="$taken $feature"
    else
      sz="$(find "$c" -type f -exec wc -c {} + 2>/dev/null | awk '$NF!="total"{s+=$1} END{print s+0}')"
      dropped_bytes=$(( dropped_bytes + ${sz:-0} ))
      dropped="$dropped $feature"
    fi
  done
  basis="открытые фичи (текущая из \`.specify/feature.json\` + упомянутые в разделах роадмапа «Открыт…»)"
  if [ "$want" = "all" ]; then
    basis="все (\`CONTRACTS=all\`)"
  elif [ "$want" != "auto" ]; then
    basis="список \`CONTRACTS=$want\`"
  fi
  CONTRACTS_STATUS="отбор — $basis. Взяты:${taken:- нет} · не вошли:${dropped:- нет}"
  if [ -n "$dropped" ]; then
    CONTRACTS_STATUS="$CONTRACTS_STATUS — $dropped_bytes символов. Нужен контракт закрытой фичи — \`CONTRACTS=NNN\` или \`CONTRACTS=all\`"
  fi

  # 4. Схема БД — только готовый дамп; скрипт к MCP не ходит (см. комментарий вверху).
  DB_DUMP="$PROJECT/docs/db-schema-dump.md"
  if [ -e "$DB_DUMP" ]; then
    cp "$DB_DUMP" "$OUT/snapshot/db-schema.md"
    DB_STATUS="снимок БД включён (\`docs/db-schema-dump.md\` проекта)"
  else
    DB_STATUS="схема БД в пакет не вошла — \`docs/db-schema-dump.md\` в проекте не найден"
  fi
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
    snapshot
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

# Склейка пакета в один файл. Папку умеют принять не все интерфейсы (AI Studio — только файлы),
# а пересборка списком руками невоспроизводима и теряет пути: MANIFEST ссылается на
# `project/docs/roadmap.md`, а плоская загрузка оставляет модели одни базовые имена.
# Разделитель намеренно НЕ markdown-заголовок: файлы сами состоят из заголовков, и '##' не дал бы
# однозначной границы. Имя несёт проект и SHA — иначе через неделю не отличить, на каком состоянии
# строился ответ внешней модели.
MARK_PREFIX='<<<<< ФАЙЛ:'
BUNDLE_NAME="bundle-$(basename "$PROJECT")-$SHA_PRJ.md"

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
  if [ -n "$DB_STATUS" ]; then
    echo "**Схема БД:** $DB_STATUS."
    echo
  fi
  if [ -n "$CONTRACTS_STATUS" ]; then
    echo "**Контракты:** $CONTRACTS_STATUS."
    echo
  fi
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
  echo
  echo "## Тот же пакет одним файлом"
  echo
  echo "Рядом лежит \`$BUNDLE_NAME\` — те же файлы подряд, каждый после строки"
  echo "\`$MARK_PREFIX <путь> | <размер>\`. Он для интерфейсов, куда папку загрузить нельзя"
  echo "(AI Studio и подобные): один файл вместо двух десятков, пути остаются видимыми,"
  echo "расширения (\`.yml\`, \`.txt\`) не упираются в ограничения загрузчика. Содержимое то же —"
  echo "выбор между папкой и склейкой только по удобству загрузки."
} > "$OUT/MANIFEST.md"

BUNDLE="$OUT/$BUNDLE_NAME"
# MANIFEST исключён: он идёт в шапку склейки отдельно, в общем цикле дал бы вторую копию.
FILES="$(cd "$OUT" && find . -type f ! -name 'bundle-*.md' ! -name MANIFEST.md | sort)"

# Честность вместо тихой склейки: если разделитель встретится в содержимом, границы файлов станут
# неоднозначными. Тогда говорим об этом в выводе, а не заминаем. Ищем только в НАЧАЛЕ строки:
# упоминание разделителя внутри строки (описание формата в самом MANIFEST, пример в отступе)
# границей не становится и ложной тревоги давать не должно.
CLASH="$(cd "$OUT" && printf '%s\n' "$FILES" | while read -r f; do
  [ -n "$f" ] || continue
  if grep -q "^$MARK_PREFIX" "$f" 2>/dev/null; then echo "  ${f#./}"; fi
done)"

{
  echo "# Пакет для внешней LLM одним файлом — $(basename "$PROJECT"), проект \`$SHA_PRJ\`, стандарт \`$SHA_STD\`"
  echo
  echo "Склейка пакета, собранного \`scripts/export-external-context.sh\`. Сначала MANIFEST (состав,"
  echo "пиновка, чего в пакете нет), затем все файлы подряд. Каждый файл начинается строкой"
  echo
  echo "    $MARK_PREFIX <путь внутри пакета> | <размер> символов"
  echo
  echo "и идёт до следующей такой строки. Путь — настоящий путь файла в пакете: на него и ссылаться."
  echo
  echo "---"
  echo
  cat "$OUT/MANIFEST.md"
  ( cd "$OUT" && printf '%s\n' "$FILES" | while read -r f; do
      [ -n "$f" ] || continue
      echo
      echo "$MARK_PREFIX ${f#./} | $(wc -c < "$f" | tr -d ' ') символов"
      echo
      cat "$f"
      echo
    done )
} > "$BUNDLE"

echo "Пакет собран: $OUT"
echo "  профиль $PROFILE · проект $SHA_PRJ · стандарт $SHA_STD"
echo "  одним файлом: $BUNDLE_NAME ($(wc -c < "$BUNDLE" | tr -d ' ') символов)"
if [ -n "$CLASH" ]; then
  echo "  ВНИМАНИЕ: разделитель склейки встречается внутри файлов — границы неоднозначны:"
  echo "$CLASH"
fi
find "$OUT" -type f | wc -l | sed 's/^/  файлов: /'
du -sh "$OUT" 2>/dev/null | sed 's/^/  размер: /' || true
[ -n "$DIRTY_PRJ" ] && echo "  ВНИМАНИЕ: дерево проекта грязное — SHA в манифесте не описывает пакет полностью"
exit 0
