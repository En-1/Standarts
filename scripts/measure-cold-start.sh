#!/bin/sh
# Замер бюджета холодного старта проекта.
#
# Запускать из корня проекта:  sh scripts/measure-cold-start.sh
#
# Потолки — templates/agent-workflow.template.md, «Входной набор и бюджет холодного старта».
# Замер существует потому, что без числа потолок отрастает обратно за пару эпиков.

set -u

LIMIT_PROCESS=30000    # CLAUDE.md + входной ярус ai/; = LIMIT_COLDSTART минус типовой task-spec
LIMIT_ROADMAP=40000    # docs/roadmap.md
LIMIT_TASKSPEC=20000   # каждый task-spec
LIMIT_COLDSTART=55000  # входной набор фиче-чата целиком (решение владельца 2026-09-04)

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

# --- SDD: бюджет ПРОДОЛЖАЮЩЕГО окна ---
# Первое окно SDD-фичи артефакты пишет, а не читает, — его вход самый дешёвый.
# Вход ПРОДОЛЖЕНИЯ = процессный набор + заморозка (~3k) + ГОЛОВА spec.md.
# tasks.md на входе не читается: прогресс несёт заморозка.
sdd_budget=$((LIMIT_COLDSTART - claude - ai_entry - 3000))
if [ -d specs ]; then
  echo "SDD: бюджет продолжающего окна = $sdd_budget символов (потолок головы spec.md — 20000)"
  echo "  (каталог specs/NNN-*/ целиком во входной набор НЕ входит; tasks.md — по надобности)"
  if [ "$sdd_budget" -lt 20000 ]; then
    echo "  ВНИМАНИЕ: бюджет меньше потолка головы — сначала усадить процессный набор"
    fail=1
  fi
  if command -v python >/dev/null 2>&1 && [ -f scripts/measure-spec-split.py ]; then
    python scripts/measure-spec-split.py specs | sed 's/^/  /'
  else
    echo "  деление на голову и журнал — scripts/measure-spec-split.py"
    for f in specs/*/spec.md; do
      [ -f "$f" ] || continue
      printf '  %-46s %8d  (всего; голова считается отдельно)
'         "$(dirname "$f" | sed 's|specs/||')/spec.md" "$(size "$f")"
    done
  fi
  echo
fi

# --- записка передачи планирующего чата ---
# Правило: ведётся НЕПРЕРЫВНО, одна-две строки после каждого значимого решения, тем же
# коммитом. Файл, созданный и заброшенный, хуже отсутствующего: он выглядит актуальным.
hp=""
for c in docs/process/planning-handoff.md docs/planning-handoff.md; do
  [ -f "$c" ] && hp="$c" && break
done
if [ -z "$hp" ]; then
  echo "Записка передачи планирующего чата: НЕ НАЙДЕНА"
  echo "  ожидается docs/process/planning-handoff.md — см. стандарт, planning-handoff-template.md"
  fail=1
elif command -v git >/dev/null 2>&1 && [ -d .git ]; then
  last=$(git log -1 --format=%H -- "$hp" 2>/dev/null)
  if [ -n "$last" ]; then
    behind=$(git rev-list --count "$last"..HEAD 2>/dev/null || echo 0)
    if [ "$behind" -gt 10 ]; then
      echo "Записка передачи: ОТСТАЛА на $behind коммитов ($hp)"
      echo "  ведётся непрерывно, а не пишется при ротации: заброшенный файл выглядит актуальным"
      fail=1
    else
      echo "Записка передачи: свежая, отставание $behind коммитов ($hp)"
    fi
  fi
fi
echo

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
