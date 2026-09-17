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
| `адаптация` | копия намеренно расходится (проектная роль, проектный индекс, проектный baseline) | только наличие файла |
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

## Снимок на 2026-09-17

Первый прогон по этому реестру: **зеркало 185, точно 36, адаптация 38, дрейф 73**. Дрейф — долг
разовой реконциляции, не разрешённое состояние; разбор и очередь — в
`journal/roadmap-epic-limits.md`.

Две находки, которых до реестра не видел никто:

- у **fin-plan-loader** копии двойные: полный слепок стандарта в `.standards/` **и** отдельные
  `ai/`, `docs/process/`, `templates/`, `scripts/`, `.claude/`. Раскатка шла в `.claude/`, а
  `.standards/` оставался позади — в том числе **восемь `speckit-*` скиллов там всё ещё несут
  блок `Pre-Execution Checks`**, снятый Ш7 (`skills/DIVERGENCE.md`);
- **КалькуляторЧЗ** несёт те же восемь неочищенных скиллов уже в `.claude/skills/` — это
  известный блокированный пункт (E-13/E-14/E-15), теперь он виден прогоном, а не памятью.

## Проект: КалькуляторОПТ

корень: ../КалькуляторОПТ

| Канон | Путь в проекте | Режим |
|---|---|---|
| `agents/code-reviewer.md` | `.claude/agents/code-reviewer.md` | адаптация |
| `agents/explorer.md` | `.claude/agents/explorer.md` | адаптация |
| `hooks/guard-src.mjs` | `.claude/hooks/guard-src.mjs` | дрейф |
| `hooks/posttool-check.mjs` | `.claude/hooks/posttool-check.mjs` | точно |
| `hooks/process-set-budget.mjs` | `.claude/hooks/process-set-budget.mjs` | точно |
| `hooks/read-guard.mjs` | `.claude/hooks/read-guard.mjs` | точно |
| `hooks/secret-scan.mjs` | `.claude/hooks/secret-scan.mjs` | точно |
| `hooks/task-spec-complete.mjs` | `.claude/hooks/task-spec-complete.mjs` | точно |
| `skills/DIVERGENCE.md` | `.claude/skills/DIVERGENCE.md` | зеркало |
| `skills/gitlab-issue/SKILL.md` | `.claude/skills/gitlab-issue/SKILL.md` | адаптация |
| `skills/speckit-analyze/SKILL.md` | `.claude/skills/speckit-analyze/SKILL.md` | зеркало |
| `skills/speckit-checklist/SKILL.md` | `.claude/skills/speckit-checklist/SKILL.md` | зеркало |
| `skills/speckit-clarify/SKILL.md` | `.claude/skills/speckit-clarify/SKILL.md` | зеркало |
| `skills/speckit-constitution/SKILL.md` | `.claude/skills/speckit-constitution/SKILL.md` | зеркало |
| `skills/speckit-git-commit/SKILL.md` | `.claude/skills/speckit-git-commit/SKILL.md` | зеркало |
| `skills/speckit-git-feature/SKILL.md` | `.claude/skills/speckit-git-feature/SKILL.md` | зеркало |
| `skills/speckit-git-initialize/SKILL.md` | `.claude/skills/speckit-git-initialize/SKILL.md` | зеркало |
| `skills/speckit-git-remote/SKILL.md` | `.claude/skills/speckit-git-remote/SKILL.md` | зеркало |
| `skills/speckit-git-validate/SKILL.md` | `.claude/skills/speckit-git-validate/SKILL.md` | зеркало |
| `skills/speckit-implement/SKILL.md` | `.claude/skills/speckit-implement/SKILL.md` | зеркало |
| `skills/speckit-init-env/SKILL.md` | `.claude/skills/speckit-init-env/SKILL.md` | зеркало |
| `skills/speckit-plan/SKILL.md` | `.claude/skills/speckit-plan/SKILL.md` | зеркало |
| `skills/speckit-review/SKILL.md` | `.claude/skills/speckit-review/SKILL.md` | адаптация |
| `skills/speckit-specify/SKILL.md` | `.claude/skills/speckit-specify/SKILL.md` | зеркало |
| `skills/speckit-tasks/SKILL.md` | `.claude/skills/speckit-tasks/SKILL.md` | зеркало |
| `skills/speckit-verify/SKILL.md` | `.claude/skills/speckit-verify/SKILL.md` | адаптация |
| `ai/allowed-tools.md` | `ai/allowed-tools.md` | адаптация |
| `ai/anti-patterns.md` | `ai/anti-patterns.md` | адаптация |
| `ai/constraints.md` | `ai/constraints.md` | адаптация |
| `ai/escalation-rules.md` | `ai/escalation-rules.md` | адаптация |
| `ai/gitlab-work-items.md` | `ai/gitlab-work-items.md` | адаптация |
| `ai/output-format.md` | `ai/output-format.md` | адаптация |
| `ai/self-checks.md` | `ai/self-checks.md` | адаптация |
| `docs/00-index.md` | `docs/00-index.md` | адаптация |
| `docs/01-start-here.md` | `docs/01-start-here.md` | дрейф |
| `templates/release-readiness.md` | `docs/release-readiness.md` | адаптация |
| `docs/service-catalog-entry.yml` | `docs/service-catalog-entry.yml` | адаптация |
| `docs/process/testing-baseline.md` | `docs/testing-baseline.md` | адаптация |
| `docs/process/model-and-effort.md` | `docs/process/model-and-effort.md` | зеркало |
| `scripts/measure-cold-start.sh` | `scripts/measure-cold-start.sh` | точно |
| `scripts/measure-spec-split.py` | `scripts/measure-spec-split.py` | точно |
| `templates/adr-template.md` | `templates/adr-template.md` | зеркало |
| `templates/gate-verdict-template.md` | `templates/gate-verdict-template.md` | дрейф |
| `templates/gitlab-issue-template.md` | `templates/gitlab-issue-template.md` | зеркало |
| `templates/gitlab-milestone-template.md` | `templates/gitlab-milestone-template.md` | зеркало |
| `templates/handoff-template.md` | `templates/handoff-template.md` | дрейф |
| `templates/implementation-plan.md` | `templates/implementation-plan.md` | зеркало |
| `templates/lightweight-implementation-note.md` | `templates/lightweight-implementation-note.md` | зеркало |
| `templates/merge-request-template.md` | `templates/merge-request-template.md` | зеркало |
| `templates/planning-chat-prompt.md` | `templates/planning-chat-prompt.md` | дрейф |
| `templates/planning-handoff-template.md` | `templates/planning-handoff-template.md` | дрейф |
| `templates/release-readiness.md` | `templates/release-readiness.md` | дрейф |
| `templates/review-checklist.md` | `templates/review-checklist.md` | дрейф |
| `templates/task-spec.md` | `templates/task-spec.md` | зеркало |

## Проект: ФинПлан

корень: ../ФинПлан

| Канон | Путь в проекте | Режим |
|---|---|---|
| `agents/code-reviewer.md` | `.claude/agents/code-reviewer.md` | точно |
| `agents/explorer.md` | `.claude/agents/explorer.md` | точно |
| `agents/verifier.md` | `.claude/agents/verifier.md` | точно |
| `hooks/guard-src.mjs` | `.claude/hooks/guard-src.mjs` | точно |
| `hooks/posttool-check.mjs` | `.claude/hooks/posttool-check.mjs` | точно |
| `hooks/process-set-budget.mjs` | `.claude/hooks/process-set-budget.mjs` | точно |
| `hooks/read-guard.mjs` | `.claude/hooks/read-guard.mjs` | точно |
| `hooks/secret-scan.mjs` | `.claude/hooks/secret-scan.mjs` | точно |
| `hooks/settings.example.json` | `.claude/hooks/settings.example.json` | дрейф |
| `hooks/task-spec-complete.mjs` | `.claude/hooks/task-spec-complete.mjs` | точно |
| `skills/DIVERGENCE.md` | `.claude/skills/DIVERGENCE.md` | зеркало |
| `skills/gitlab-issue/SKILL.md` | `.claude/skills/gitlab-issue/SKILL.md` | адаптация |
| `skills/speckit-analyze/SKILL.md` | `.claude/skills/speckit-analyze/SKILL.md` | зеркало |
| `skills/speckit-checklist/SKILL.md` | `.claude/skills/speckit-checklist/SKILL.md` | зеркало |
| `skills/speckit-clarify/SKILL.md` | `.claude/skills/speckit-clarify/SKILL.md` | зеркало |
| `skills/speckit-constitution/SKILL.md` | `.claude/skills/speckit-constitution/SKILL.md` | зеркало |
| `skills/speckit-git-commit/SKILL.md` | `.claude/skills/speckit-git-commit/SKILL.md` | зеркало |
| `skills/speckit-git-feature/SKILL.md` | `.claude/skills/speckit-git-feature/SKILL.md` | зеркало |
| `skills/speckit-git-initialize/SKILL.md` | `.claude/skills/speckit-git-initialize/SKILL.md` | зеркало |
| `skills/speckit-git-remote/SKILL.md` | `.claude/skills/speckit-git-remote/SKILL.md` | зеркало |
| `skills/speckit-git-validate/SKILL.md` | `.claude/skills/speckit-git-validate/SKILL.md` | зеркало |
| `skills/speckit-implement/SKILL.md` | `.claude/skills/speckit-implement/SKILL.md` | зеркало |
| `skills/speckit-init-env/SKILL.md` | `.claude/skills/speckit-init-env/SKILL.md` | зеркало |
| `skills/speckit-plan/SKILL.md` | `.claude/skills/speckit-plan/SKILL.md` | зеркало |
| `skills/speckit-review/SKILL.md` | `.claude/skills/speckit-review/SKILL.md` | адаптация |
| `skills/speckit-specify/SKILL.md` | `.claude/skills/speckit-specify/SKILL.md` | зеркало |
| `skills/speckit-tasks/SKILL.md` | `.claude/skills/speckit-tasks/SKILL.md` | зеркало |
| `skills/speckit-verify/SKILL.md` | `.claude/skills/speckit-verify/SKILL.md` | адаптация |
| `ai/allowed-tools.md` | `ai/allowed-tools.md` | дрейф |
| `ai/anti-patterns.md` | `ai/anti-patterns.md` | зеркало |
| `ai/constraints.md` | `ai/constraints.md` | дрейф |
| `ai/escalation-rules.md` | `ai/escalation-rules.md` | зеркало |
| `ai/gitlab-work-items.md` | `ai/gitlab-work-items.md` | зеркало |
| `ai/output-format.md` | `ai/output-format.md` | зеркало |
| `ai/self-checks.md` | `ai/self-checks.md` | дрейф |
| `docs/00-glossary-ru.md` | `docs/00-glossary-ru.md` | зеркало |
| `docs/00-index.md` | `docs/00-index.md` | адаптация |
| `docs/01-start-here.md` | `docs/01-start-here.md` | зеркало |
| `docs/02-visual-map.md` | `docs/02-visual-map.md` | зеркало |
| `docs/04-control-tips.md` | `docs/04-control-tips.md` | дрейф |
| `docs/language-policy.md` | `docs/language-policy.md` | зеркало |
| `docs/service-catalog-entry.yml` | `docs/service-catalog-entry.yml` | адаптация |
| `docs/assets/service-deployment-architecture.svg` | `docs/assets/service-deployment-architecture.svg` | зеркало |
| `docs/assets/service-development-infographic.png` | `docs/assets/service-development-infographic.png` | зеркало |
| `docs/assets/service-development-infographic.svg` | `docs/assets/service-development-infographic.svg` | зеркало |
| `docs/patterns/pattern-catalog.md` | `docs/patterns/pattern-catalog.md` | зеркало |
| `docs/playbooks/release-flow.md` | `docs/playbooks/release-flow.md` | зеркало |
| `docs/process/delivery-lifecycle.md` | `docs/process/delivery-lifecycle.md` | дрейф |
| `docs/process/environments.md` | `docs/process/environments.md` | зеркало |
| `docs/process/gitlab-issues-milestones.md` | `docs/process/gitlab-issues-milestones.md` | зеркало |
| `docs/process/gitlab-repositories-and-deploy.md` | `docs/process/gitlab-repositories-and-deploy.md` | дрейф |
| `docs/process/gitlab-token-policy.md` | `docs/process/gitlab-token-policy.md` | зеркало |
| `docs/process/mcp-installation.md` | `docs/process/mcp-installation.md` | зеркало |
| `docs/process/model-and-effort.md` | `docs/process/model-and-effort.md` | зеркало |
| `docs/process/observability.md` | `docs/process/observability.md` | зеркало |
| `docs/process/operating-model.md` | `docs/process/operating-model.md` | дрейф |
| `docs/process/quality-gates.md` | `docs/process/quality-gates.md` | дрейф |
| `docs/process/repository-standard.md` | `docs/process/repository-standard.md` | дрейф |
| `docs/process/risk-classification.md` | `docs/process/risk-classification.md` | дрейф |
| `docs/process/security-baseline.md` | `docs/process/security-baseline.md` | зеркало |
| `docs/process/service-deployment-standard.md` | `docs/process/service-deployment-standard.md` | зеркало |
| `docs/process/service-discovery.md` | `docs/process/service-discovery.md` | дрейф |
| `docs/process/skills-map.md` | `docs/process/skills-map.md` | дрейф |
| `docs/process/testing-baseline.md` | `docs/process/testing-baseline.md` | адаптация |
| `docs/roles/architect-observability-mcp.md` | `docs/roles/architect-observability-mcp.md` | зеркало |
| `scripts/measure-cold-start.sh` | `scripts/measure-cold-start.sh` | точно |
| `scripts/measure-spec-split.py` | `scripts/measure-spec-split.py` | точно |
| `templates/adr-template.md` | `templates/adr-template.md` | зеркало |
| `templates/agent-workflow.template.md` | `templates/agent-workflow.template.md` | дрейф |
| `templates/gate-verdict-template.md` | `templates/gate-verdict-template.md` | дрейф |
| `templates/gitlab-issue-template.md` | `templates/gitlab-issue-template.md` | зеркало |
| `templates/gitlab-milestone-template.md` | `templates/gitlab-milestone-template.md` | зеркало |
| `templates/handoff-template.md` | `templates/handoff-template.md` | дрейф |
| `templates/implementation-plan.md` | `templates/implementation-plan.md` | зеркало |
| `templates/lightweight-implementation-note.md` | `templates/lightweight-implementation-note.md` | зеркало |
| `templates/llm-review-prompt.md` | `templates/llm-review-prompt.md` | зеркало |
| `templates/llm-task-prompt.md` | `templates/llm-task-prompt.md` | зеркало |
| `templates/merge-request-template.md` | `templates/merge-request-template.md` | зеркало |
| `templates/planning-chat-prompt.md` | `templates/planning-chat-prompt.md` | дрейф |
| `templates/planning-handoff-template.md` | `templates/planning-handoff-template.md` | дрейф |
| `templates/project-readiness.md` | `templates/project-readiness.md` | зеркало |
| `templates/release-readiness.md` | `templates/release-readiness.md` | зеркало |
| `templates/review-checklist.md` | `templates/review-checklist.md` | зеркало |
| `templates/task-spec.md` | `templates/task-spec.md` | дрейф |

## Проект: fin-plan-loader

корень: ../fin-plan-loader

| Канон | Путь в проекте | Режим |
|---|---|---|
| `agents/code-reviewer.md` | `.claude/agents/code-reviewer.md` | точно |
| `agents/explorer.md` | `.claude/agents/explorer.md` | точно |
| `agents/verifier.md` | `.claude/agents/verifier.md` | точно |
| `hooks/guard-src.mjs` | `.claude/hooks/guard-src.mjs` | точно |
| `hooks/posttool-check.mjs` | `.claude/hooks/posttool-check.mjs` | точно |
| `hooks/process-set-budget.mjs` | `.claude/hooks/process-set-budget.mjs` | точно |
| `hooks/read-guard.mjs` | `.claude/hooks/read-guard.mjs` | точно |
| `hooks/secret-scan.mjs` | `.claude/hooks/secret-scan.mjs` | точно |
| `hooks/task-spec-complete.mjs` | `.claude/hooks/task-spec-complete.mjs` | точно |
| `skills/DIVERGENCE.md` | `.claude/skills/DIVERGENCE.md` | зеркало |
| `skills/gitlab-issue/SKILL.md` | `.claude/skills/gitlab-issue/SKILL.md` | адаптация |
| `skills/speckit-analyze/SKILL.md` | `.claude/skills/speckit-analyze/SKILL.md` | зеркало |
| `skills/speckit-checklist/SKILL.md` | `.claude/skills/speckit-checklist/SKILL.md` | зеркало |
| `skills/speckit-clarify/SKILL.md` | `.claude/skills/speckit-clarify/SKILL.md` | зеркало |
| `skills/speckit-constitution/SKILL.md` | `.claude/skills/speckit-constitution/SKILL.md` | зеркало |
| `skills/speckit-git-commit/SKILL.md` | `.claude/skills/speckit-git-commit/SKILL.md` | зеркало |
| `skills/speckit-git-feature/SKILL.md` | `.claude/skills/speckit-git-feature/SKILL.md` | зеркало |
| `skills/speckit-git-initialize/SKILL.md` | `.claude/skills/speckit-git-initialize/SKILL.md` | зеркало |
| `skills/speckit-git-remote/SKILL.md` | `.claude/skills/speckit-git-remote/SKILL.md` | зеркало |
| `skills/speckit-git-validate/SKILL.md` | `.claude/skills/speckit-git-validate/SKILL.md` | зеркало |
| `skills/speckit-implement/SKILL.md` | `.claude/skills/speckit-implement/SKILL.md` | зеркало |
| `skills/speckit-init-env/SKILL.md` | `.claude/skills/speckit-init-env/SKILL.md` | зеркало |
| `skills/speckit-plan/SKILL.md` | `.claude/skills/speckit-plan/SKILL.md` | зеркало |
| `skills/speckit-review/SKILL.md` | `.claude/skills/speckit-review/SKILL.md` | адаптация |
| `skills/speckit-specify/SKILL.md` | `.claude/skills/speckit-specify/SKILL.md` | зеркало |
| `skills/speckit-tasks/SKILL.md` | `.claude/skills/speckit-tasks/SKILL.md` | зеркало |
| `skills/speckit-verify/SKILL.md` | `.claude/skills/speckit-verify/SKILL.md` | адаптация |
| `agents/code-reviewer.md` | `.standards/agents/code-reviewer.md` | дрейф |
| `agents/explorer.md` | `.standards/agents/explorer.md` | точно |
| `agents/verifier.md` | `.standards/agents/verifier.md` | дрейф |
| `ai/allowed-tools.md` | `.standards/ai/allowed-tools.md` | зеркало |
| `ai/anti-patterns.md` | `.standards/ai/anti-patterns.md` | зеркало |
| `ai/constraints.md` | `.standards/ai/constraints.md` | зеркало |
| `ai/escalation-rules.md` | `.standards/ai/escalation-rules.md` | зеркало |
| `ai/gitlab-work-items.md` | `.standards/ai/gitlab-work-items.md` | зеркало |
| `ai/output-format.md` | `.standards/ai/output-format.md` | зеркало |
| `ai/self-checks.md` | `.standards/ai/self-checks.md` | зеркало |
| `deploy/mcp/service-catalog-mcp/service_catalog_mcp.py` | `.standards/deploy/mcp/service-catalog-mcp/service_catalog_mcp.py` | зеркало |
| `docs/00-glossary-ru.md` | `.standards/docs/00-glossary-ru.md` | зеркало |
| `docs/00-index.md` | `.standards/docs/00-index.md` | дрейф |
| `docs/01-start-here.md` | `.standards/docs/01-start-here.md` | зеркало |
| `docs/02-visual-map.md` | `.standards/docs/02-visual-map.md` | зеркало |
| `docs/03-initialize-new-repo.md` | `.standards/docs/03-initialize-new-repo.md` | дрейф |
| `docs/04-control-tips.md` | `.standards/docs/04-control-tips.md` | дрейф |
| `docs/language-policy.md` | `.standards/docs/language-policy.md` | зеркало |
| `docs/service-catalog-entry.yml` | `.standards/docs/service-catalog-entry.yml` | зеркало |
| `docs/assets/service-deployment-architecture.svg` | `.standards/docs/assets/service-deployment-architecture.svg` | зеркало |
| `docs/assets/service-development-infographic.png` | `.standards/docs/assets/service-development-infographic.png` | зеркало |
| `docs/assets/service-development-infographic.svg` | `.standards/docs/assets/service-development-infographic.svg` | зеркало |
| `docs/patterns/pattern-catalog.md` | `.standards/docs/patterns/pattern-catalog.md` | зеркало |
| `docs/playbooks/release-flow.md` | `.standards/docs/playbooks/release-flow.md` | зеркало |
| `docs/process/delivery-lifecycle.md` | `.standards/docs/process/delivery-lifecycle.md` | дрейф |
| `docs/process/environments.md` | `.standards/docs/process/environments.md` | зеркало |
| `docs/process/gitlab-issues-milestones.md` | `.standards/docs/process/gitlab-issues-milestones.md` | зеркало |
| `docs/process/gitlab-repositories-and-deploy.md` | `.standards/docs/process/gitlab-repositories-and-deploy.md` | дрейф |
| `docs/process/gitlab-token-policy.md` | `.standards/docs/process/gitlab-token-policy.md` | зеркало |
| `docs/process/mcp-installation.md` | `.standards/docs/process/mcp-installation.md` | зеркало |
| `docs/process/observability.md` | `.standards/docs/process/observability.md` | зеркало |
| `docs/process/operating-model.md` | `.standards/docs/process/operating-model.md` | дрейф |
| `docs/process/quality-gates.md` | `.standards/docs/process/quality-gates.md` | дрейф |
| `docs/process/repository-standard.md` | `.standards/docs/process/repository-standard.md` | дрейф |
| `docs/process/risk-classification.md` | `.standards/docs/process/risk-classification.md` | дрейф |
| `docs/process/security-baseline.md` | `.standards/docs/process/security-baseline.md` | зеркало |
| `docs/process/service-deployment-standard.md` | `.standards/docs/process/service-deployment-standard.md` | зеркало |
| `docs/process/service-discovery.md` | `.standards/docs/process/service-discovery.md` | зеркало |
| `docs/process/skills-map.md` | `.standards/docs/process/skills-map.md` | дрейф |
| `docs/process/testing-baseline.md` | `.standards/docs/process/testing-baseline.md` | адаптация |
| `docs/roles/architect-observability-mcp.md` | `.standards/docs/roles/architect-observability-mcp.md` | зеркало |
| `hooks/guard-src.mjs` | `.standards/hooks/guard-src.mjs` | точно |
| `hooks/posttool-check.mjs` | `.standards/hooks/posttool-check.mjs` | точно |
| `hooks/secret-scan.mjs` | `.standards/hooks/secret-scan.mjs` | точно |
| `hooks/settings.example.json` | `.standards/hooks/settings.example.json` | дрейф |
| `skills/gitlab-issue/SKILL.md` | `.standards/skills/gitlab-issue/SKILL.md` | адаптация |
| `skills/speckit-analyze/SKILL.md` | `.standards/skills/speckit-analyze/SKILL.md` | дрейф |
| `skills/speckit-checklist/SKILL.md` | `.standards/skills/speckit-checklist/SKILL.md` | дрейф |
| `skills/speckit-clarify/SKILL.md` | `.standards/skills/speckit-clarify/SKILL.md` | дрейф |
| `skills/speckit-constitution/SKILL.md` | `.standards/skills/speckit-constitution/SKILL.md` | дрейф |
| `skills/speckit-git-commit/SKILL.md` | `.standards/skills/speckit-git-commit/SKILL.md` | зеркало |
| `skills/speckit-git-feature/SKILL.md` | `.standards/skills/speckit-git-feature/SKILL.md` | зеркало |
| `skills/speckit-git-initialize/SKILL.md` | `.standards/skills/speckit-git-initialize/SKILL.md` | зеркало |
| `skills/speckit-git-remote/SKILL.md` | `.standards/skills/speckit-git-remote/SKILL.md` | зеркало |
| `skills/speckit-git-validate/SKILL.md` | `.standards/skills/speckit-git-validate/SKILL.md` | зеркало |
| `skills/speckit-implement/SKILL.md` | `.standards/skills/speckit-implement/SKILL.md` | дрейф |
| `skills/speckit-plan/SKILL.md` | `.standards/skills/speckit-plan/SKILL.md` | дрейф |
| `skills/speckit-review/SKILL.md` | `.standards/skills/speckit-review/SKILL.md` | адаптация |
| `skills/speckit-specify/SKILL.md` | `.standards/skills/speckit-specify/SKILL.md` | дрейф |
| `skills/speckit-tasks/SKILL.md` | `.standards/skills/speckit-tasks/SKILL.md` | дрейф |
| `skills/speckit-verify/SKILL.md` | `.standards/skills/speckit-verify/SKILL.md` | адаптация |
| `templates/CODEOWNERS.template` | `.standards/templates/CODEOWNERS.template` | зеркало |
| `templates/adr-template.md` | `.standards/templates/adr-template.md` | зеркало |
| `templates/agent-workflow.template.md` | `.standards/templates/agent-workflow.template.md` | дрейф |
| `templates/architecture-brief-template.md` | `.standards/templates/architecture-brief-template.md` | зеркало |
| `templates/deployment-profile-template.md` | `.standards/templates/deployment-profile-template.md` | зеркало |
| `templates/docker-compose.dev.template.yml` | `.standards/templates/docker-compose.dev.template.yml` | зеркало |
| `templates/env.example.template` | `.standards/templates/env.example.template` | зеркало |
| `templates/gitlab-ci.template.yml` | `.standards/templates/gitlab-ci.template.yml` | зеркало |
| `templates/gitlab-issue-template.md` | `.standards/templates/gitlab-issue-template.md` | зеркало |
| `templates/gitlab-milestone-template.md` | `.standards/templates/gitlab-milestone-template.md` | зеркало |
| `templates/gitlab-work-items.template.yml` | `.standards/templates/gitlab-work-items.template.yml` | зеркало |
| `templates/implementation-plan.md` | `.standards/templates/implementation-plan.md` | зеркало |
| `templates/lightweight-implementation-note.md` | `.standards/templates/lightweight-implementation-note.md` | зеркало |
| `templates/llm-remediate-standard-prompt.md` | `.standards/templates/llm-remediate-standard-prompt.md` | зеркало |
| `templates/llm-repo-init-prompt-claude.md` | `.standards/templates/llm-repo-init-prompt-claude.md` | зеркало |
| `templates/llm-repo-init-prompt-codex.md` | `.standards/templates/llm-repo-init-prompt-codex.md` | зеркало |
| `templates/llm-repo-init-prompt.md` | `.standards/templates/llm-repo-init-prompt.md` | зеркало |
| `templates/llm-review-prompt.md` | `.standards/templates/llm-review-prompt.md` | зеркало |
| `templates/llm-task-prompt.md` | `.standards/templates/llm-task-prompt.md` | зеркало |
| `templates/merge-request-template.md` | `.standards/templates/merge-request-template.md` | зеркало |
| `templates/project-profile-template.md` | `.standards/templates/project-profile-template.md` | зеркало |
| `templates/project-readiness.md` | `.standards/templates/project-readiness.md` | зеркало |
| `templates/release-readiness.md` | `.standards/templates/release-readiness.md` | зеркало |
| `templates/review-checklist.md` | `.standards/templates/review-checklist.md` | зеркало |
| `templates/service-catalog-entry.template.yml` | `.standards/templates/service-catalog-entry.template.yml` | зеркало |
| `templates/task-spec.md` | `.standards/templates/task-spec.md` | дрейф |
| `templates/service-next/apps/web/src/app/healthz/route.ts` | `.standards/templates/service-next/apps/web/src/app/healthz/route.ts` | зеркало |
| `ai/allowed-tools.md` | `ai/allowed-tools.md` | зеркало |
| `ai/anti-patterns.md` | `ai/anti-patterns.md` | зеркало |
| `ai/constraints.md` | `ai/constraints.md` | зеркало |
| `ai/escalation-rules.md` | `ai/escalation-rules.md` | зеркало |
| `ai/gitlab-work-items.md` | `ai/gitlab-work-items.md` | зеркало |
| `ai/output-format.md` | `ai/output-format.md` | зеркало |
| `ai/self-checks.md` | `ai/self-checks.md` | зеркало |
| `docs/00-index.md` | `docs/00-index.md` | адаптация |
| `docs/service-catalog-entry.yml` | `docs/service-catalog-entry.yml` | адаптация |
| `docs/process/model-and-effort.md` | `docs/process/model-and-effort.md` | зеркало |
| `docs/process/risk-classification.md` | `docs/process/risk-classification.md` | дрейф |
| `docs/process/testing-baseline.md` | `docs/process/testing-baseline.md` | адаптация |
| `scripts/measure-cold-start.sh` | `scripts/measure-cold-start.sh` | дрейф |
| `scripts/measure-spec-split.py` | `scripts/measure-spec-split.py` | точно |
| `templates/adr-template.md` | `templates/adr-template.md` | зеркало |
| `templates/gate-verdict-template.md` | `templates/gate-verdict-template.md` | дрейф |
| `templates/gitlab-issue-template.md` | `templates/gitlab-issue-template.md` | зеркало |
| `templates/handoff-template.md` | `templates/handoff-template.md` | дрейф |
| `templates/implementation-plan.md` | `templates/implementation-plan.md` | зеркало |
| `templates/merge-request-template.md` | `templates/merge-request-template.md` | зеркало |
| `templates/planning-chat-prompt.md` | `templates/planning-chat-prompt.md` | дрейф |
| `templates/planning-handoff-template.md` | `templates/planning-handoff-template.md` | дрейф |
| `templates/project-readiness.md` | `templates/project-readiness.md` | дрейф |
| `templates/release-readiness.md` | `templates/release-readiness.md` | зеркало |
| `templates/review-checklist.md` | `templates/review-checklist.md` | зеркало |
| `templates/task-spec.md` | `templates/task-spec.md` | дрейф |

## Проект: КалькуляторЧЗ

корень: ../КалькуляторЧЗ

| Канон | Путь в проекте | Режим |
|---|---|---|
| `agents/code-reviewer.md` | `.claude/agents/code-reviewer.md` | дрейф |
| `agents/explorer.md` | `.claude/agents/explorer.md` | точно |
| `agents/verifier.md` | `.claude/agents/verifier.md` | дрейф |
| `hooks/guard-src.mjs` | `.claude/hooks/guard-src.mjs` | точно |
| `hooks/posttool-check.mjs` | `.claude/hooks/posttool-check.mjs` | точно |
| `hooks/secret-scan.mjs` | `.claude/hooks/secret-scan.mjs` | точно |
| `skills/gitlab-issue/SKILL.md` | `.claude/skills/gitlab-issue/SKILL.md` | адаптация |
| `skills/speckit-analyze/SKILL.md` | `.claude/skills/speckit-analyze/SKILL.md` | дрейф |
| `skills/speckit-checklist/SKILL.md` | `.claude/skills/speckit-checklist/SKILL.md` | дрейф |
| `skills/speckit-clarify/SKILL.md` | `.claude/skills/speckit-clarify/SKILL.md` | дрейф |
| `skills/speckit-constitution/SKILL.md` | `.claude/skills/speckit-constitution/SKILL.md` | дрейф |
| `skills/speckit-git-commit/SKILL.md` | `.claude/skills/speckit-git-commit/SKILL.md` | зеркало |
| `skills/speckit-git-feature/SKILL.md` | `.claude/skills/speckit-git-feature/SKILL.md` | зеркало |
| `skills/speckit-git-initialize/SKILL.md` | `.claude/skills/speckit-git-initialize/SKILL.md` | зеркало |
| `skills/speckit-git-remote/SKILL.md` | `.claude/skills/speckit-git-remote/SKILL.md` | зеркало |
| `skills/speckit-git-validate/SKILL.md` | `.claude/skills/speckit-git-validate/SKILL.md` | зеркало |
| `skills/speckit-implement/SKILL.md` | `.claude/skills/speckit-implement/SKILL.md` | дрейф |
| `skills/speckit-plan/SKILL.md` | `.claude/skills/speckit-plan/SKILL.md` | дрейф |
| `skills/speckit-review/SKILL.md` | `.claude/skills/speckit-review/SKILL.md` | адаптация |
| `skills/speckit-specify/SKILL.md` | `.claude/skills/speckit-specify/SKILL.md` | дрейф |
| `skills/speckit-tasks/SKILL.md` | `.claude/skills/speckit-tasks/SKILL.md` | дрейф |
| `skills/speckit-verify/SKILL.md` | `.claude/skills/speckit-verify/SKILL.md` | адаптация |
| `ai/allowed-tools.md` | `ai/allowed-tools.md` | зеркало |
| `ai/anti-patterns.md` | `ai/anti-patterns.md` | зеркало |
| `ai/constraints.md` | `ai/constraints.md` | зеркало |
| `ai/escalation-rules.md` | `ai/escalation-rules.md` | зеркало |
| `ai/gitlab-work-items.md` | `ai/gitlab-work-items.md` | зеркало |
| `ai/output-format.md` | `ai/output-format.md` | зеркало |
| `ai/self-checks.md` | `ai/self-checks.md` | зеркало |
| `docs/00-index.md` | `docs/00-index.md` | адаптация |
| `docs/01-start-here.md` | `docs/01-start-here.md` | зеркало |
| `docs/service-catalog-entry.yml` | `docs/service-catalog-entry.yml` | адаптация |
| `docs/process/environments.md` | `docs/process/environments.md` | зеркало |
| `docs/process/gitlab-repositories-and-deploy.md` | `docs/process/gitlab-repositories-and-deploy.md` | дрейф |
| `docs/process/quality-gates.md` | `docs/process/quality-gates.md` | дрейф |
| `docs/process/risk-classification.md` | `docs/process/risk-classification.md` | дрейф |
| `docs/process/security-baseline.md` | `docs/process/security-baseline.md` | зеркало |
| `docs/process/service-discovery.md` | `docs/process/service-discovery.md` | зеркало |
| `docs/process/testing-baseline.md` | `docs/process/testing-baseline.md` | адаптация |
| `templates/adr-template.md` | `templates/adr-template.md` | зеркало |
| `templates/agent-workflow.template.md` | `templates/agent-workflow.template.md` | дрейф |
| `templates/architecture-brief-template.md` | `templates/architecture-brief-template.md` | зеркало |
| `templates/gitlab-issue-template.md` | `templates/gitlab-issue-template.md` | зеркало |
| `templates/gitlab-milestone-template.md` | `templates/gitlab-milestone-template.md` | зеркало |
| `templates/implementation-plan.md` | `templates/implementation-plan.md` | зеркало |
| `templates/lightweight-implementation-note.md` | `templates/lightweight-implementation-note.md` | зеркало |
| `templates/llm-review-prompt.md` | `templates/llm-review-prompt.md` | зеркало |
| `templates/llm-task-prompt.md` | `templates/llm-task-prompt.md` | зеркало |
| `templates/merge-request-template.md` | `templates/merge-request-template.md` | зеркало |
| `templates/project-readiness.md` | `templates/project-readiness.md` | зеркало |
| `templates/release-readiness.md` | `templates/release-readiness.md` | зеркало |
| `templates/review-checklist.md` | `templates/review-checklist.md` | зеркало |
| `templates/task-spec.md` | `templates/task-spec.md` | дрейф |