#!/bin/sh
# Замер бюджета холодного старта проекта.
#
# Запускать из корня проекта:  sh scripts/measure-cold-start.sh
#
# Потолки — templates/agent-workflow.template.md, «Входной набор и бюджет холодного старта».
# Замер существует потому, что без числа потолок отрастает обратно за пару эпиков.

set -u

LIMIT_PROCESS=35000    # CLAUDE.md + входной ярус ai/ (не весь ai/)
LIMIT_ROADMAP=40000    # docs/roadmap.md
LIMIT_TASKSPEC=20000   # каждый task-spec
LIMIT_COLDSTART=40000  # входной набор фиче-чата целиком

fail=0

size() { [ -f "$1" ] && wc -c < "$1" | tr -d ' ' || echo 0; }

sum_glob() {
  total=0
  for f in "$@"; do
    [ -f "$f" ] || continue
    total=$((total + $(size "$f")))
  done
  echo "$total"
}

verdict() { # значение потолок метка
  if [ "$1" -gt "$2" ]; then
    printf '  %-46s %8d  ПРЕВЫШЕН (потолок %d)\n' "$3" "$1" "$2"
    fail=1
  else
    printf '  %-46s %8d  ок (потолок %d)\n' "$3" "$1" "$2"
  fi
}

echo "Бюджет холодного старта — $(basename "$(pwd)")"
echo

# --- процессный набор ---
claude=$(size CLAUDE.md)
[ "$claude" -eq 0 ] && claude=$(size AGENTS.md)
ai=$(sum_glob ai/*.md)
ai_entry=$(sum_glob ai/constraints.md ai/allowed-tools.md ai/anti-patterns.md ai/escalation-rules.md ai/output-format.md)
echo "Процессный набор"
printf '  %-46s %8d\n' "CLAUDE.md (или AGENTS.md)" "$claude"
printf '  %-46s %8d\n' "ai/*.md — всего (на входе не всё)" "$ai"
verdict $((claude + ai_entry)) "$LIMIT_PROCESS" "итого процессный набор НА ВХОДЕ"
echo

# --- входной ярус ai/ ---
ai_entry=$(sum_glob ai/constraints.md ai/allowed-tools.md ai/anti-patterns.md \
                    ai/escalation-rules.md ai/output-format.md)
echo "Входной ярус ai/ (без self-checks и gitlab-work-items)"
printf '  %-46s %8d\n' "пять файлов на входе" "$ai_entry"
echo

# --- роадмап ---
roadmap=$(size docs/roadmap.md)
echo "Роадмап (читает планирующий чат; фиче-чат его НЕ читает)"
verdict "$roadmap" "$LIMIT_ROADMAP" "docs/roadmap.md"
echo

# --- task-spec ---
echo "Task-spec"
biggest=0
found=0
seen=""
for f in docs/task-spec*.md docs/*task-spec*.md; do
  [ -f "$f" ] || continue
  case " $seen " in *" $f "*) continue ;; esac
  seen="$seen $f"
  found=1
  s=$(size "$f")
  [ "$s" -gt "$biggest" ] && biggest=$s
  if [ "$s" -gt "$LIMIT_TASKSPEC" ]; then
    printf '  %-46s %8d  ПРЕВЫШЕН
' "$(basename "$f")" "$s"
    fail=1
  fi
done
if [ "$found" -eq 0 ]; then
  echo "  (не найдено)"
else
  printf '  %-46s %8d  (потолок %d)
' "самый крупный" "$biggest" "$LIMIT_TASKSPEC"
fi
echo

# --- specs/ — справочно, потолок не назначен ---
spec_max=0
for f in specs/*/spec.md; do
  [ -f "$f" ] || continue
  s=$(size "$f")
  [ "$s" -gt "$spec_max" ] && spec_max=$s
done
if [ "$spec_max" -gt 0 ]; then
  echo "SDD-спецификации specs/*/spec.md — СПРАВОЧНО, потолок не назначен"
  printf '  %-46s %8d
' "самая крупная" "$spec_max"
  echo "  (входят во входной набор на SDD-маршруте; вопрос об их бюджете открыт)"
  echo
fi

# --- итог входа фиче-чата ---
# типовой task-spec берём как медиану-заменитель: самый крупный слишком пессимистичен,
# поэтому считаем по 12k — наблюдённому типовому размеру
cold=$((claude + ai_entry + 12000))
echo "Холодный старт фиче-чата (CLAUDE.md + входной ярус ai/ + типовой task-spec 12k)"
verdict "$cold" "$LIMIT_COLDSTART" "итого на входе"
echo

if [ "$fail" -eq 0 ]; then
  echo "Все потолки соблюдены."
else
  echo "Есть превышения. Что делать — templates/agent-workflow.template.md, таблица потолков."
fi
exit "$fail"
