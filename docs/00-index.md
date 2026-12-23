# Каталог документов

Главная точка входа — [README.md](../README.md). Короткая навигация по сценариям — [01-start-here.md](01-start-here.md).

## Быстрый старт

- [README.md](../README.md) — общая схема и путь от идеи до релиза.
- [01-start-here.md](01-start-here.md) — сценарии, минимальный маршрут, матрица артефактов.
- [02-visual-map.md](02-visual-map.md) — одна схема со ссылками на файлы шагов.

## Когда я веду задачу

- [task-spec](../templates/task-spec.md) — описание задачи.
- [implementation plan](../templates/implementation-plan.md) — план для среднего и высокого риска.
- [lightweight implementation note](../templates/lightweight-implementation-note.md) — короткая заметка по реализации.
- [review checklist](../templates/review-checklist.md) — чек-лист проверки.
- [release readiness](../templates/release-readiness.md) — готовность к релизу.
- [merge request template](../templates/merge-request-template.md) — шаблон MR.
- [gate verdict](../templates/gate-verdict-template.md) — формат вердикта гейта (`docs/gates/*.md`).
- [handoff / заморозка](../templates/handoff-template.md) — артефакт передачи между окнами (`docs/handoff/*.md`).
- [стартовый промпт фазы](../templates/phase-opening-prompt.md) — вход следующего окна при плановом разрезе (`docs/handoff/<NNN>-opening.md`); пишется тем же коммитом, что и заморозка.
- [planning handoff](../templates/planning-handoff-template.md) — записка передачи планирующего контура (`docs/process/planning-handoff.md`); ведётся непрерывно.
- [planning chat prompt](../templates/planning-chat-prompt.md) — стартовый промпт планирующего чата и правила его ротации.
- [risk-classification.md](process/risk-classification.md) — риск, что требуется на каждом уровне, маршрут задачи, модель и уровень размышлений (goose), маршрут делегата и умолчания родительских сессий (Hermes).
- [model-and-effort.md](process/model-and-effort.md) — почему модели такие, кто и когда переключает, цена переключения, что наследуют субагенты; Hermes — базовый режим `default` и маршруты `model_map`.
- [standard-copies.md](process/standard-copies.md) — реестр копий стандарта в проектах и режимы сверки; правка канона не закрыта, пока не раскатана по этому реестру (`scripts/check-standard-copies.py`).
- [delivery-lifecycle.md](process/delivery-lifecycle.md) — доставка по шагам и объём артефактов по риску.
- [quality-gates.md](process/quality-gates.md) — какие гейты нужны, конечный цикл прогонов, вердикт как файл.
- [discrepancy-triage.md](process/discrepancy-triage.md) — разбор расхождения с владельцем, исправление в том же окне, реестр допущений расчёта ([шаблон](../templates/calc-assumptions-template.md), [стартовый промпт](../templates/discrepancy-triage-prompt.md)).
- [testing-baseline.md](process/testing-baseline.md) — команды тестов/`typecheck:strict`, golden-master, покрытие по риску.

## Когда я запускаю новый репозиторий

- [03-initialize-new-repo.md](03-initialize-new-repo.md) — пошаговая инструкция.
- [repository-standard.md](process/repository-standard.md) — стандарт структуры.
- [service-deployment-standard.md](process/service-deployment-standard.md) — Docker Compose + Traefik стандарт для малых сервисов.
- [environments.md](process/environments.md) — среды dev/test/prod и Docker.
- [llm-repo-init-prompt.md](../templates/llm-repo-init-prompt.md) — универсальный промпт для LLM.
- [llm-repo-init-prompt-goose.md](../templates/llm-repo-init-prompt-goose.md) — дополнение для goose (первичная платформа).
- [llm-repo-init-prompt-codex.md](../templates/llm-repo-init-prompt-codex.md) — дополнение для Codex.
- [llm-repo-init-prompt-hermes.md](../templates/llm-repo-init-prompt-hermes.md) — дополнение для Hermes (параллельная платформа): `AGENTS.md` без `.hermes.md`, слой `.hermes/skills/`, гейты `inline`, контейнерная станция.
- [docker-compose.dev.template.yml](../templates/docker-compose.dev.template.yml) — dev-стек (по умолчанию только app, БД опционально).
- [env.example.template](../templates/env.example.template) — шаблон переменных окружения.
- [service-catalog-entry.template.yml](../templates/service-catalog-entry.template.yml) — шаблон проектного файла `docs/service-catalog-entry.yml`.

## Когда я работаю с ИИ

- [04-control-tips.md](04-control-tips.md) — как контролировать ИИ; там же ориентиры, когда просить чат ротироваться.
- [agent-workflow.template.md](../templates/agent-workflow.template.md) — работа в одном окне: поток фичи, закрытый мандат, входной набор и бюджет холодного старта.
- [measure-cold-start.sh](../scripts/measure-cold-start.sh) — замер бюджета холодного старта проекта: `sh scripts/measure-cold-start.sh` из корня.
- [skills-map.md](process/skills-map.md) — какие скиллы подключать и когда; платформенная привязка — [agent-platforms.md](process/agent-platforms.md).
- [agent-platforms.md](process/agent-platforms.md) — матрица «концепция канона → goose / Codex / Hermes»; правило нейтральных имён: гейт `verify`, а не `/speckit-verify`; платформенные детали — в аддендумах; там же — параллельная работа goose + Hermes (одна ветка — один агент, передача чистым коммитом, делегирование из планирующего чата).
- [clasp-workflow.md](process/clasp-workflow.md) — GAS-профиль: автономный staging и E2E через `clasp`; `getActive()` контейнерного проекта ≠ null → обёртки только `openById`; кириллица в обёртках (WriteAllText/BOM).
- [../.agents/skills/README.md](../.agents/skills/README.md) — обязательные скиллы goose: готовый набор для копирования в новый проект.
- [constraints.md](../ai/constraints.md) — ограничения для агента.
- [allowed-tools.md](../ai/allowed-tools.md) — разрешённые инструменты.
- [self-checks.md](../ai/self-checks.md) — самопроверка перед сдачей.
- [output-format.md](../ai/output-format.md) — формат результата.
- [anti-patterns.md](../ai/anti-patterns.md) — чего избегать.
- [escalation-rules.md](../ai/escalation-rules.md) — когда остановиться и позвать человека.
- [llm-task-prompt.md](../templates/llm-task-prompt.md) — промпт на задачу.
- [llm-review-prompt.md](../templates/llm-review-prompt.md) — промпт на проверку.

## Когда я работаю с GitLab

- [gitlab-repositories-and-deploy.md](process/gitlab-repositories-and-deploy.md) — два контура (форк + upstream), выкладка.
- [service-deployment-standard.md](process/service-deployment-standard.md) — Container Registry, SSH deploy на production Docker host из `main` через manual job.
- [gitlab-token-policy.md](process/gitlab-token-policy.md) — политика GitLab-токена для ИИ-агента.
- [gitlab-issues-milestones.md](process/gitlab-issues-milestones.md) — задачи и этапы.
- [gitlab-work-items.md](../ai/gitlab-work-items.md) — работа с issues через ИИ.
- [playbooks/release-flow.md](playbooks/release-flow.md) — ход релиза.
- [gitlab-ci.template.yml](../templates/gitlab-ci.template.yml) — шаблон пайплайна.
- [CODEOWNERS.template](../templates/CODEOWNERS.template) — шаблон владельцев кода.

## Для архитектора

- [architect-observability-mcp.md](roles/architect-observability-mcp.md) — MCP для наблюдаемости: архитектурная схема и docker-compose примеры.

## Справочники

- [development-principles.md](process/development-principles.md) — свод принципов процесса и разработки (обзор + ссылки).
- [operating-model.md](process/operating-model.md) — разделение ответственности человек / ИИ / CI.
- [observability.md](process/observability.md) — наблюдаемость сервисов: сигналы, SLO, алерты.
- [service-discovery.md](process/service-discovery.md) — поиск существующих сервисов и переиспользование вместо дублирования.
- [mcp-installation.md](process/mcp-installation.md) — развёртывание GitLab MCP и Service Catalog MCP на сервере компании.
- [security-baseline.md](process/security-baseline.md) — базовые требования безопасности (первоисточник).
- [workstation-rebuild-goose.md](process/workstation-rebuild-goose.md) — восстановление рабочей станции под goose: ENV-набор GOOSE_*, конфиг/промпты/секреты, бэкап.
- [workstation-rebuild-hermes.md](process/workstation-rebuild-hermes.md) — настройка и восстановление станции Hermes в Linux-контейнере: параметры `config.yaml`, утверждённая сетка маршрутов `model_map` и пресет, предохранители делегатов, доверие скиллов, копия `SOUL.md`, ограничения aiHost, стартовые промпты.
- [../.hermes/README.md](../.hermes/README.md) — карта Hermes-слоя канона: станционный `SOUL.md`, скиллы гейтов `speckit-verify`/`speckit-review` и цикл гейтов `speckit-gate-loop`, установка в проект и на станцию, правило паритета с `.goose/recipes/`.
- [compaction.md](../templates/compaction.md) — канонический шаблон авто-компакции goose (мандат/границы/вердикты в сводке).
- [service-development-infographic.png](assets/service-development-infographic.png) — бизнес-инфографика пути нового сервиса.
- [service-deployment-architecture.svg](assets/service-deployment-architecture.svg) — техническая схема production-деплоя.
- [patterns/pattern-catalog.md](patterns/pattern-catalog.md) — каталог шаблонов решений.
- [00-glossary-ru.md](00-glossary-ru.md) — короткий словарь терминов.
- [language-policy.md](language-policy.md) — правила по языку документов.

## Примеры

- [examples/repo-product-example/README.md](../examples/repo-product-example/README.md)
- [examples/repo-spec-workspace-example/README.md](../examples/repo-spec-workspace-example/README.md)
