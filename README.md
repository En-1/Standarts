# Система разработки с ИИ-агентами

Этот репозиторий фиксирует управляемый процесс разработки и выпуска приложений с упором на ИИ-агентов.

Если в документах встречаются непонятные англоязычные термины, сначала смотрите [глоссарий](/D:/archi_vibe/docs/00-glossary-ru.md).

## Цель

Построить воспроизводимую систему разработки и выпуска, в которой:
- бизнес-цели формализуются до начала реализации;
- ИИ-агенты работают в четких ролях и границах;
- архитектурные решения фиксируются как артефакты;
- качество, безопасность и выпуск управляются через явные quality gates;
- деплой и наблюдаемость закладываются как часть процесса, а не как постфактум.

## Роли

- `Руководитель разработки`: определяет приоритеты, утверждает рискованные изменения, отвечает за общую модель работы.
- `Architect Agent`: формирует архитектурные решения, границы систем, паттерны и стандарты.
- `Senior Dev Agent`: декомпозирует задачу, реализует изменения, пишет тесты и готовит change set.
- `Review/QA Agent`: проверяет корректность, безопасность, готовность к выпуску и наблюдаемость.
- `DevOps Lead`: отвечает за автоматические проверки и выпуск, платформенные ограничения, контроль цепочки поставки, поэтапный выпуск и откат.
- `Tech Writer`: отвечает за шаблоны артефактов, журнал решений, рабочие инструкции, заметки к выпуску и согласованность документации.

## Базовый цикл

`Идея -> Описание задачи -> Архитектурное решение/проектирование -> План реализации -> Сборка -> Проверка -> Тестирование -> Выпуск -> Наблюдение -> Выводы`

Простыми словами:
- появилась идея или задача;
- мы описали, что именно нужно сделать;
- зафиксировали важные технические решения;
- составили план работ;
- реализовали изменение;
- проверили качество и безопасность;
- выпустили в рабочую среду;
- посмотрели, все ли работает как надо;
- зафиксировали выводы на будущее.

Каждый этап должен иметь:
- входной артефакт;
- владельца;
- критерий перехода;
- явный выходной результат.

## Структура

- [docs/00-index.md](/D:/archi_vibe/docs/00-index.md)
- [docs/process/operating-model.md](/D:/archi_vibe/docs/process/operating-model.md)
- [docs/process/delivery-lifecycle.md](/D:/archi_vibe/docs/process/delivery-lifecycle.md)
- [docs/process/governance.md](/D:/archi_vibe/docs/process/governance.md)
- [docs/process/quality-gates.md](/D:/archi_vibe/docs/process/quality-gates.md)
- [docs/process/security-baseline.md](/D:/archi_vibe/docs/process/security-baseline.md)
- [docs/process/spec-kit-adoption.md](/D:/archi_vibe/docs/process/spec-kit-adoption.md)
- [docs/process/gitlab-repositories-and-deploy.md](/D:/archi_vibe/docs/process/gitlab-repositories-and-deploy.md)
- [docs/process/gitlab-issues-milestones.md](/D:/archi_vibe/docs/process/gitlab-issues-milestones.md)
- [docs/process/risk-classification.md](/D:/archi_vibe/docs/process/risk-classification.md)
- [docs/process/repository-standard.md](/D:/archi_vibe/docs/process/repository-standard.md)
- [docs/language-policy.md](/D:/archi_vibe/docs/language-policy.md)
- [docs/roadmap/README.md](/D:/archi_vibe/docs/roadmap/README.md)
- [docs/roles/agent-roles.md](/D:/archi_vibe/docs/roles/agent-roles.md)
- [docs/roles/work-management-agent.md](/D:/archi_vibe/docs/roles/work-management-agent.md)
- [docs/patterns/pattern-catalog.md](/D:/archi_vibe/docs/patterns/pattern-catalog.md)
- [docs/playbooks/release-flow.md](/D:/archi_vibe/docs/playbooks/release-flow.md)
- [docs/discussions/2026-04-21-spec-kit-discussion-log.md](/D:/archi_vibe/docs/discussions/2026-04-21-spec-kit-discussion-log.md)
- [docs/discussions/2026-04-21-gitlab-issues-milestones-discussion-log.md](/D:/archi_vibe/docs/discussions/2026-04-21-gitlab-issues-milestones-discussion-log.md)
- [docs/memory/engineering-memory.md](/D:/archi_vibe/docs/memory/engineering-memory.md)
- [ai/self-checks.md](/D:/archi_vibe/ai/self-checks.md)
- [ai/gitlab-work-items.md](/D:/archi_vibe/ai/gitlab-work-items.md)
- [examples/repo-product-example/README.md](/D:/archi_vibe/examples/repo-product-example/README.md)
- [templates/task-spec.md](/D:/archi_vibe/templates/task-spec.md)
- [templates/adr-template.md](/D:/archi_vibe/templates/adr-template.md)
- [templates/implementation-plan.md](/D:/archi_vibe/templates/implementation-plan.md)
- [templates/review-checklist.md](/D:/archi_vibe/templates/review-checklist.md)
- [templates/release-readiness.md](/D:/archi_vibe/templates/release-readiness.md)
- [templates/gitlab-ci.template.yml](/D:/archi_vibe/templates/gitlab-ci.template.yml)
- [templates/gitlab-issue-template.md](/D:/archi_vibe/templates/gitlab-issue-template.md)
- [templates/gitlab-milestone-template.md](/D:/archi_vibe/templates/gitlab-milestone-template.md)
- [templates/merge-request-template.md](/D:/archi_vibe/templates/merge-request-template.md)

## Принципы

- `Сначала описание, потом код`: сначала цель, ограничения и критерии готовности, потом код.
- `ADR-driven`: ключевые решения оформляются короткими ADR.
- `Вертикальные срезы`: изменения поставляются малыми сквозными инкрементами.
- `Агенты с границами`: у каждого агента есть роль, зона ответственности и ограничения.
- `Правила в исполнимом виде`: обязательные проверки и правила выпуска должны быть автоматизируемыми.
- `Человек участвует в важных шагах`: человек обязателен на этапах высокого риска.
