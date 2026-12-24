# Реестр копий стандарта в проектах

**Зачем.** Чаты проектов читают не канон, а копии в своих репозиториях. Пока списка копий не было,
правка канона считалась закрытой в момент правки канона — и трижды за 2026-09-16 расхождение
обнаруживал не мета-чат, а чат, который упёрся в противоречие (`quality-gates.md` у ФинПлана,
`risk-classification.md` и `task-spec.md` у ФинПлана и loader, `task-spec.md` у калькулятора —
последний противоречил собственному хуку проекта). Реестр закрывает именно это: он говорит, **куда
раскатывать**, а скрипт говорит, **раскатано ли**.

Реестр — источник истины о составе копий. Сверка — `python scripts/check-standard-copies.py`
(можно с именем одного проекта). Скрипт разбирает таблицы ниже, поэтому формат строк менять нельзя:
`| канон | путь в проекте | режим |`.

## Режимы

| Режим | Что значит | Что проверяет скрипт |
|---|---|---|
| `зеркало` | копия канона; допускается врезка «КОПИЯ СТАНДАРТА» в начале файла, остальное совпадает | совпадение с точностью до врезки |
| `точно` | байт-в-байт (с нормализацией переводов строк) — хуки, скрипты, исполняемый код | полное совпадение |
| `дрейф` | то же зеркало, но расхождение **уже зафиксировано** и ждёт реконциляции | печатает долгом, прогон не роняет; если файл совпал — просит перевести строку в `зеркало` |
| `адаптация` | копия намеренно расходится (проектная роль, проектный индекс, проектный baseline) | наличие; если канон менялся в git позже копии — список «проверь руками» |
| `адаптация@<SHA>` | то же, но копия сверена руками с каноном на коммите `<SHA>` стандарта | наличие; список «проверь руками» — только если канон менялся после `<SHA>` |
| `нет` | файла в проекте намеренно нет | что его действительно нет |

Путь канона с `/` на конце — правило на каталог рекурсивно; строка с точным путём перекрывает
правило каталога.

## Врезка «КОПИЯ СТАНДАРТА»

Зеркальная копия несёт сразу после заголовка H1:

```
> **КОПИЯ СТАНДАРТА.** Канон — `standarts/<путь>`; при расхождении
> главнее канон. Обновляет мета-чат при раскатке, руками этот файл не правим.
```

Скрипт снимает этот блок перед сравнением. Врезка появилась 2026-09-16 на
`docs/process/model-and-effort.md` и на дату реестра стоит только там — остальные зеркала её ещё
не несут; это часть долга, а не отдельная работа.

## Правило раскатки

**Правка канона не закрыта, пока не раскатана.** Мета-чат, меняя нормативный файл, тем же заходом
переносит правку во все строки реестра с режимом `зеркало`/`точно` и прогоняет скрипт. Прогон с
новыми расхождениями — та же остановка, что красный прогон тестов.

## Ссылки — системная причина дрейфа (находка триажа 2026-09-17)

Триаж 50 расхождений показал, что массовая причина — **не содержание, а ссылки**. У КалькуляторОПТ и
fin-plan-loader рядом нет файлов стандарта, поэтому при раскатке относительные ссылки канона
(`](../docs/process/risk-classification.md)`) переписываются на абсолютные
(`](http://gitlab.karatov.co/eslavyaninov/standarts/-/blob/main/docs/process/risk-classification.md)`)
или на свои пути (`](../CLAUDE.md)`). Содержание при этом то же.

Отсюда два следствия, которые надо учесть ДО раскатки волны:

1. **Режим `зеркало` для таких файлов недостижим механически:** сколько ни копируй канон, ссылки
   разойдутся снова на следующем же заходе. Дрейф будет воспроизводиться сам.
2. **Волна — не «скопировать канон поверх», а «скопировать и применить ссылочное соглашение
   проекта».** Иначе после раскатки прогон снова покажет те же файлы, и раскатку нельзя будет
   объявить закрытой.

Правильное лечение — узкая нормализация в скрипте: считать равными относительную ссылку канона и
абсолютный URL того же файла в репозитории стандарта. Правило точное, не грубое: сравнивается не
«любая ссылка с любой», а один и тот же путь в двух записях. Работа следующего окна.

## Снимок на 2026-09-17

Первый прогон по этому реестру: зеркало 185, точно 36, адаптация 38, **дрейф 73**. После удаления
`.standards/` у fin-plan-loader тем же днём: **зеркало 128, точно 32, адаптация 34, дрейф 50**.
Дрейф — долг разовой реконциляции, не разрешённое состояние; разбор и очередь — в
`journal/roadmap-epic-limits.md`.

**Волна раскатана в тот же день.** Активный дрейф — **0**: 26 отставших копий приведены к канону
(ФинПлан, КалькуляторОПТ, fin-plan-loader), 9 файлов признаны настоящими адаптациями. Осталось 16 —
КалькуляторЧЗ: проект блокирован эскалациями E-13/E-14/E-15 и в GitLab не существует, раскатка в
него была бы тратой; при разблокировке всё берётся из стандарта. Счётчик растёт на каждой правке
канона, затрагивающей его зеркала: `docs/process/service-discovery.md` переведён в `дрейф`
2026-09-24 по этой же причине — это ожидаемое поведение блокировки, а не новый долг.
**Проект закрыт 2026-09-29** по решению владельца: раздел удалён из реестра (58 строк, 16 позиций
дрейфа), папка перенесена в `Projects/!arch/КалькуляторЧЗ`. При возобновлении — развернуть заново из
стандарта, а не раскатывать в старую копию.

## Волна goose-агентного слоя (Ф5, 2026-10-30)

Миграция Claude Code → goose (канон-чейндж 2026-10-13): агентный слой проектов переведён с
`.claude/{agents,hooks,skills}` на `.agents/{agents,plugins,skills}` + `.goose/recipes`
(гейт-рецепты verify/review). Строки режима «зеркало» скиллов в `goose`-мире стали «точно»:
у SKILL.md нет H1, врезка «КОПИЯ СТАНДАРТА» не ставится. Проектные адаптации агентов перенесены
в `goose`-формат (фронтматтер `name`/`description`/`model`, без `tools:`/`effort:`) и помечены
`адаптация@91a2e28`. Исторические каталоги канона `hooks/`, `agents/`, `skills/` удалены (Ф5).

Что решено по спорным файлам:

- опенинг-промпты планирующего чата (`templates/planning-chat-prompt.md` у ФинПлана и loader) —
  **адаптация навсегда**: промпт перечисляет файлы своего репозитория, зеркалить его нельзя
  по устройству;
- `.claude/hooks/guard-src.mjs` у КалькуляторОПТ — **унифицирован** с каноном. Перед заменой рабочего
  гейта на `src/` обе версии прогнаны на пяти пробах (правка `src/` без задачи → блок; с
  `.specify/feature.json` → пропуск; файл вне `src/` → пропуск; мусор на входе → fail-open; путь с
  обратными слэшами → блок) — поведение совпало во всех пяти;
- `docs/process/risk-classification.md` у loader нёс **свою** систему маркеров `[=]`/`[Δ]`. Решение
  владельца — отдельной классификации не держать, модели брать из согласованных таблиц. Файл стал
  зеркалом канона, а словарь маркеров вынесен в `docs/process/risk-markers.md`: маркеры используются
  в 20+ документах проекта (конституция, роадмап, все `task-spec`), и снос описания оставил бы их
  висячими;
- проектный раздел `quality-gates.md` у ФинПлана («шесть прогонов этапа 2.5») вынесен в
  `docs/gate-lessons.md`, сам файл стал зеркалом. У КалькуляторОПТ файла по-прежнему нет — цикл
  гейтов живёт в его `CLAUDE.md`.

Две находки, которых до реестра не видел никто:

- у **fin-plan-loader** копии были двойные: полный слепок стандарта в `.standards/` **и** отдельные
  `ai/`, `docs/process/`, `templates/`, `scripts/`, `.claude/`. Раскатка шла в `.claude/`, а
  `.standards/` оставался позади — в том числе восемь `speckit-*` скиллов там несли блок
  `Pre-Execution Checks`, снятый Ш7 (`skills/DIVERGENCE.md`). Каталог был в `.gitignore`, не под
  гитом и **не имел ни одной ссылки из репозитория**: прочитать его намеренно было нельзя, случайно
  — можно, и тогда чат получал устаревшие правила. **Удалён 2026-09-17** по решению владельца:
  149 файлов, 1,5 МБ, 88 строк реестра и 23 из 73 позиций дрейфа.
  Восстанавливается копированием из `standarts`;
- **КалькуляторЧЗ** несёт те же восемь неочищенных скиллов уже в `.claude/skills/` — это
  известный блокированный пункт (E-13/E-14/E-15), теперь он виден прогоном, а не памятью.
  Снят 2026-09-29 вместе с проектом.

## Волна Hermes-слоя (И5, 2026-12)

Миграция на платформу Hermes параллельно с goose (план `journal/hermes-migration-plan-2026-12-18.md`, §10):
в проект идёт **только** `.hermes/skills/` — гейт-скиллы `speckit-verify`, `speckit-review` и цикл
`speckit-gate-loop` (режим «точно»: у SKILL.md нет H1, врезка не ставится — как у `.agents/skills/`).
`.hermes/SOUL.md` и `.hermes/README.md` станционные и справочные — в проекты не копируются, строк не имеют.

**Состояние: строки реестра заведены 23.12 на ветке `hermes-migration` (канон), раскатки ещё не было** —
до волны И5 (с Windows-станции, после merge в `main`) прогон по этим строкам показывает «копии нет на диске»
у КалькуляторОПТ, ФинПлана, fin-plan-loader и План2027 — это ожидаемый долг волны, а не новое расхождение.
Условие видимости в проекте — корень проекта в `skills.trusted_project_dirs` станции
([workstation-rebuild-hermes.md](workstation-rebuild-hermes.md)).

## Проект: КалькуляторОПТ

корень: ../КалькуляторОПТ

| Канон | Путь в проекте | Режим |
|---|---|---|
| `ai/allowed-tools.md` | `ai/allowed-tools.md` | адаптация |
| `ai/anti-patterns.md` | `ai/anti-patterns.md` | адаптация |
| `ai/constraints.md` | `ai/constraints.md` | адаптация |
| `ai/escalation-rules.md` | `ai/escalation-rules.md` | адаптация |
| `ai/gitlab-work-items.md` | `ai/gitlab-work-items.md` | адаптация |
| `ai/output-format.md` | `ai/output-format.md` | адаптация@ab4ee19 |
| `ai/self-checks.md` | `ai/self-checks.md` | адаптация |
| `docs/00-index.md` | `docs/00-index.md` | адаптация@a2b3d6d |
| `docs/01-start-here.md` | `docs/01-start-here.md` | зеркало |
| `templates/release-readiness.md` | `docs/release-readiness.md` | адаптация |
| `docs/service-catalog-entry.yml` | `docs/service-catalog-entry.yml` | адаптация |
| `docs/process/testing-baseline.md` | `docs/testing-baseline.md` | адаптация@a2b3d6d |
| `docs/process/model-and-effort.md` | `docs/process/model-and-effort.md` | зеркало |
| `scripts/measure-cold-start.sh` | `scripts/measure-cold-start.sh` | точно |
| `scripts/measure-spec-split.py` | `scripts/measure-spec-split.py` | точно |
| `templates/adr-template.md` | `templates/adr-template.md` | зеркало |
| `templates/gate-verdict-template.md` | `templates/gate-verdict-template.md` | зеркало |
| `templates/gitlab-issue-template.md` | `templates/gitlab-issue-template.md` | зеркало |
| `templates/gitlab-milestone-template.md` | `templates/gitlab-milestone-template.md` | зеркало |
| `templates/handoff-template.md` | `templates/handoff-template.md` | зеркало |
| `templates/phase-opening-prompt.md` | `templates/phase-opening-prompt.md` | зеркало |
| `templates/implementation-plan.md` | `templates/implementation-plan.md` | зеркало |
| `templates/lightweight-implementation-note.md` | `templates/lightweight-implementation-note.md` | зеркало |
| `templates/merge-request-template.md` | `templates/merge-request-template.md` | зеркало |
| `templates/planning-chat-prompt.md` | `templates/planning-chat-prompt.md` | зеркало |
| `templates/planning-handoff-template.md` | `templates/planning-handoff-template.md` | зеркало |
| `templates/release-readiness.md` | `templates/release-readiness.md` | зеркало |
| `templates/review-checklist.md` | `templates/review-checklist.md` | зеркало |
| `templates/task-spec.md` | `templates/task-spec.md` | зеркало |
| `docs/process/discrepancy-triage.md` | `docs/process/discrepancy-triage.md` | зеркало |
| `templates/calc-assumptions-template.md` | `templates/calc-assumptions-template.md` | зеркало |
| `templates/discrepancy-triage-prompt.md` | `templates/discrepancy-triage-prompt.md` | зеркало |
| `.agents/agents/` | `.agents/agents/` | точно |
| `.agents/agents/code-reviewer.md` | `.agents/agents/code-reviewer.md` | адаптация@91a2e28 |
| `.agents/agents/explorer.md` | `.agents/agents/explorer.md` | адаптация@91a2e28 |
| `.agents/plugins/standards-hooks/` | `.agents/plugins/standards-hooks/` | точно |
| `.agents/skills/` | `.agents/skills/` | точно |
| `.goose/recipes/` | `.goose/recipes/` | точно |
| `.hermes/skills/` | `.hermes/skills/` | точно |

## Проект: ФинПлан

корень: ../ФинПлан

| Канон | Путь в проекте | Режим |
|---|---|---|
| `ai/allowed-tools.md` | `ai/allowed-tools.md` | адаптация |
| `ai/anti-patterns.md` | `ai/anti-patterns.md` | зеркало |
| `ai/constraints.md` | `ai/constraints.md` | адаптация |
| `ai/escalation-rules.md` | `ai/escalation-rules.md` | зеркало |
| `ai/gitlab-work-items.md` | `ai/gitlab-work-items.md` | зеркало |
| `ai/output-format.md` | `ai/output-format.md` | зеркало |
| `ai/self-checks.md` | `ai/self-checks.md` | адаптация |
| `docs/00-glossary-ru.md` | `docs/00-glossary-ru.md` | зеркало |
| `docs/00-index.md` | `docs/00-index.md` | адаптация@29dcc6c |
| `docs/01-start-here.md` | `docs/01-start-here.md` | зеркало |
| `docs/02-visual-map.md` | `docs/02-visual-map.md` | адаптация@29dcc6c |
| `docs/04-control-tips.md` | `docs/04-control-tips.md` | зеркало |
| `docs/language-policy.md` | `docs/language-policy.md` | зеркало |
| `docs/service-catalog-entry.yml` | `docs/service-catalog-entry.yml` | адаптация |
| `docs/assets/service-deployment-architecture.svg` | `docs/assets/service-deployment-architecture.svg` | зеркало |
| `docs/assets/service-development-infographic.png` | `docs/assets/service-development-infographic.png` | зеркало |
| `docs/assets/service-development-infographic.svg` | `docs/assets/service-development-infographic.svg` | зеркало |
| `docs/patterns/pattern-catalog.md` | `docs/patterns/pattern-catalog.md` | зеркало |
| `docs/playbooks/release-flow.md` | `docs/playbooks/release-flow.md` | зеркало |
| `docs/process/delivery-lifecycle.md` | `docs/process/delivery-lifecycle.md` | зеркало |
| `docs/process/environments.md` | `docs/process/environments.md` | зеркало |
| `docs/process/gitlab-issues-milestones.md` | `docs/process/gitlab-issues-milestones.md` | зеркало |
| `docs/process/gitlab-repositories-and-deploy.md` | `docs/process/gitlab-repositories-and-deploy.md` | адаптация@29dcc6c |
| `docs/process/gitlab-token-policy.md` | `docs/process/gitlab-token-policy.md` | зеркало |
| `docs/process/mcp-installation.md` | `docs/process/mcp-installation.md` | зеркало |
| `docs/process/model-and-effort.md` | `docs/process/model-and-effort.md` | зеркало |
| `docs/process/observability.md` | `docs/process/observability.md` | зеркало |
| `docs/process/operating-model.md` | `docs/process/operating-model.md` | зеркало |
| `docs/process/quality-gates.md` | `docs/process/quality-gates.md` | зеркало |
| `docs/process/repository-standard.md` | `docs/process/repository-standard.md` | зеркало |
| `docs/process/risk-classification.md` | `docs/process/risk-classification.md` | зеркало |
| `docs/process/security-baseline.md` | `docs/process/security-baseline.md` | зеркало |
| `docs/process/service-deployment-standard.md` | `docs/process/service-deployment-standard.md` | зеркало |
| `docs/process/service-discovery.md` | `docs/process/service-discovery.md` | адаптация@a2b3d6d |
| `docs/process/skills-map.md` | `docs/process/skills-map.md` | зеркало |
| `docs/process/testing-baseline.md` | `docs/process/testing-baseline.md` | адаптация@a2b3d6d |
| `docs/roles/architect-observability-mcp.md` | `docs/roles/architect-observability-mcp.md` | зеркало |
| `scripts/measure-cold-start.sh` | `scripts/measure-cold-start.sh` | точно |
| `scripts/measure-spec-split.py` | `scripts/measure-spec-split.py` | точно |
| `templates/adr-template.md` | `templates/adr-template.md` | зеркало |
| `templates/agent-workflow.template.md` | `templates/agent-workflow.template.md` | зеркало |
| `templates/gate-verdict-template.md` | `templates/gate-verdict-template.md` | зеркало |
| `templates/gitlab-issue-template.md` | `templates/gitlab-issue-template.md` | зеркало |
| `templates/gitlab-milestone-template.md` | `templates/gitlab-milestone-template.md` | зеркало |
| `templates/handoff-template.md` | `templates/handoff-template.md` | зеркало |
| `templates/phase-opening-prompt.md` | `templates/phase-opening-prompt.md` | зеркало |
| `templates/implementation-plan.md` | `templates/implementation-plan.md` | зеркало |
| `templates/lightweight-implementation-note.md` | `templates/lightweight-implementation-note.md` | зеркало |
| `templates/llm-review-prompt.md` | `templates/llm-review-prompt.md` | зеркало |
| `templates/llm-task-prompt.md` | `templates/llm-task-prompt.md` | зеркало |
| `templates/merge-request-template.md` | `templates/merge-request-template.md` | зеркало |
| `templates/planning-chat-prompt.md` | `templates/planning-chat-prompt.md` | адаптация@29dcc6c |
| `templates/planning-handoff-template.md` | `templates/planning-handoff-template.md` | зеркало |
| `templates/project-readiness.md` | `templates/project-readiness.md` | зеркало |
| `templates/release-readiness.md` | `templates/release-readiness.md` | зеркало |
| `templates/review-checklist.md` | `templates/review-checklist.md` | зеркало |
| `templates/task-spec.md` | `templates/task-spec.md` | зеркало |
| `docs/process/discrepancy-triage.md` | `docs/process/discrepancy-triage.md` | зеркало |
| `templates/calc-assumptions-template.md` | `templates/calc-assumptions-template.md` | зеркало |
| `templates/discrepancy-triage-prompt.md` | `templates/discrepancy-triage-prompt.md` | зеркало |
| `.agents/agents/` | `.agents/agents/` | точно |
| `.agents/plugins/standards-hooks/` | `.agents/plugins/standards-hooks/` | точно |
| `.agents/skills/` | `.agents/skills/` | точно |
| `.goose/recipes/` | `.goose/recipes/` | точно |
| `.hermes/skills/` | `.hermes/skills/` | точно |

## Проект: fin-plan-loader

корень: ../fin-plan-loader

| Канон | Путь в проекте | Режим |
|---|---|---|
| `ai/allowed-tools.md` | `ai/allowed-tools.md` | зеркало |
| `ai/anti-patterns.md` | `ai/anti-patterns.md` | зеркало |
| `ai/constraints.md` | `ai/constraints.md` | зеркало |
| `ai/escalation-rules.md` | `ai/escalation-rules.md` | зеркало |
| `ai/gitlab-work-items.md` | `ai/gitlab-work-items.md` | зеркало |
| `ai/output-format.md` | `ai/output-format.md` | зеркало |
| `ai/self-checks.md` | `ai/self-checks.md` | зеркало |
| `docs/00-index.md` | `docs/00-index.md` | адаптация@a2b3d6d |
| `docs/service-catalog-entry.yml` | `docs/service-catalog-entry.yml` | адаптация |
| `docs/process/model-and-effort.md` | `docs/process/model-and-effort.md` | зеркало |
| `docs/process/risk-classification.md` | `docs/process/risk-classification.md` | зеркало |
| `docs/process/testing-baseline.md` | `docs/process/testing-baseline.md` | адаптация@a2b3d6d |
| `scripts/measure-cold-start.sh` | `scripts/measure-cold-start.sh` | адаптация |
| `scripts/measure-spec-split.py` | `scripts/measure-spec-split.py` | точно |
| `templates/adr-template.md` | `templates/adr-template.md` | зеркало |
| `templates/gate-verdict-template.md` | `templates/gate-verdict-template.md` | зеркало |
| `templates/gitlab-issue-template.md` | `templates/gitlab-issue-template.md` | зеркало |
| `templates/handoff-template.md` | `templates/handoff-template.md` | зеркало |
| `templates/phase-opening-prompt.md` | `templates/phase-opening-prompt.md` | зеркало |
| `templates/implementation-plan.md` | `templates/implementation-plan.md` | зеркало |
| `templates/merge-request-template.md` | `templates/merge-request-template.md` | зеркало |
| `templates/planning-chat-prompt.md` | `templates/planning-chat-prompt.md` | зеркало |
| `templates/planning-handoff-template.md` | `templates/planning-handoff-template.md` | зеркало |
| `templates/project-readiness.md` | `templates/project-readiness.md` | зеркало |
| `templates/release-readiness.md` | `templates/release-readiness.md` | зеркало |
| `templates/review-checklist.md` | `templates/review-checklist.md` | зеркало |
| `templates/task-spec.md` | `templates/task-spec.md` | адаптация@a2b3d6d |
| `docs/process/discrepancy-triage.md` | `docs/process/discrepancy-triage.md` | зеркало |
| `templates/calc-assumptions-template.md` | `templates/calc-assumptions-template.md` | зеркало |
| `templates/discrepancy-triage-prompt.md` | `templates/discrepancy-triage-prompt.md` | зеркало |
| `.agents/agents/` | `.agents/agents/` | точно |
| `.agents/plugins/standards-hooks/` | `.agents/plugins/standards-hooks/` | точно |
| `.agents/skills/` | `.agents/skills/` | точно |
| `.goose/recipes/` | `.goose/recipes/` | точно |
| `.hermes/skills/` | `.hermes/skills/` | точно |

## Проект: План2027 (пилот goose, агентный слой с Ф2/Ф3)

корень: ../План2027

Агентный слой стоит с Ф2/Ф3 (локальные коммиты пилота); строками реестра — с Ф5 (волна
goose-агентного слоя, 2026-10-30). Проектная конфигурация `.agents/posttool-check.json` —
не канон, в реестре не значится; локальная память `.goose/memory/` — не канон.

| Канон | Путь в проекте | Режим |
|---|---|---|
| `.agents/agents/` | `.agents/agents/` | точно |
| `.agents/plugins/standards-hooks/` | `.agents/plugins/standards-hooks/` | точно |
| `.agents/plugins/standards-hooks/scripts/guard-src.mjs` | `.agents/plugins/standards-hooks/scripts/guard-src.mjs` | адаптация@91a2e28 |
| `.agents/skills/` | `.agents/skills/` | точно |
| `.goose/recipes/` | `.goose/recipes/` | точно |
| `.hermes/skills/` | `.hermes/skills/` | точно |

Адаптация guard-src: GAS-профиль — исходники `.gs` в корне (нет `src/`), GUARDED_RE расширен
до `/(^|\/)src\/|\.gs$/`. Сверена руками с каноном на 91a2e28 (Ф5).

## Проект: GoldSprav (light-копия, разведка)

корень: ../GoldSprav

Light-старт (решение владельца 2026-10-27, «вариант C»): без SDD/гейтов/агентного слоя; root-коммит
`70e93f0`. Дисциплина чатов (cwd проекта, зонды `tmp/util` с `[util]`, правило непрерывности
памяти, pwsh) и доступ к БД — в `AGENTS.md` проекта. **Триггер полного стандарта** — первый
воспроизводимый артефакт (скрипт/отчёт/сервис): мета-чат запускает init из канона и переводит
проект на полный профиль (таблица выше появится вместе со слоем).

| Канон | Путь в проекте | Режим |
|---|---|---|
| `.agents/` | `.agents/` | нет |
| `.goose/recipes/` | `.goose/recipes/` | нет |
| `.hermes/skills/` | `.hermes/skills/` | нет |
