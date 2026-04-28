# Разработка с ИИ-агентами: практический стандарт

Репозиторий задаёт минимальный стандарт для проектов, которые разрабатываются с LLM-агентами и живут в GitLab: структура файлов, правила для ИИ, шаблоны задач, MR, релиза, MCP и каталога сервисов.

Оригинальный репозиторий стандарта:

```text
http://gitlab.karatov.co/ai_dev/standarts.git
```

## Общая схема процесса

Бизнес-схема полного пути сервиса:

![Как создаётся и запускается новый сервис](docs/assets/service-development-infographic.png)

Ключевое распределение ответственности:

- **Сотрудник / заказчик** формулирует цель сервиса, готовит рабочую среду, создаёт репозиторий из template, описывает сервис и открывает MR.
- **Отдел разработки** согласует заявку, определяет ответственного разработчика и production-площадку для размещения сервиса.
- **Reviewer / CODEOWNER** проверяет MR, риски, соответствие стандарту и Definition of Done.
- **GitLab CI/CD** выполняет проверки, собирает Docker-образ, публикует его в Container Registry и запускает deploy job.
- **Production + Traefik** запускают сервис через Docker Compose в сети `web` и публикуют HTTPS-доступ по hostname.
- **Корпоративный архитектор ПО** отвечает за настройки MCP-серверов, включая GitLab MCP, Service Catalog MCP и MCP-наблюдаемость.

Минимальное ПО на рабочем компьютере:

- **Git** — клонирование репозитория, ветки, коммиты и push в GitLab.
- **Docker** или корпоративная контейнерная среда — запуск контейнеризированных зависимостей проекта при необходимости.
- **VSCode** — основная среда работы с проектом и файлами стандарта.
- **Claude Code** или **Codex** — один из поддерживаемых ИИ-агентов для подготовки структуры, задач, MR и проверок. Это разные продукты с разными форматами конфигурации; стандарт даёт агент-специфичные шаблоны (см. `templates/llm-repo-init-prompt-claude.md` и `templates/llm-repo-init-prompt-codex.md`).
- **Терминал**: PowerShell, Windows Terminal, bash или другой shell для команд проекта.
- **Доступ к GitLab** — пользователь, токен или SSH-ключ с минимально необходимыми правами.

Настройки MCP-серверов регулируются корпоративным архитектором ПО и применяются только из утверждённой конфигурации рабочей среды.

## Быстрый старт: подготовить новый проект в VSCode

1. Откройте в VSCode пустую папку будущего проекта.
2. Откройте чат с ИИ-агентом.
3. Вставьте промпт ниже и замените значения в квадратных скобках.

```text
Подготовь файлы для реализации нового проекта по стандарту из репозитория:
http://gitlab.karatov.co/ai_dev/standarts.git

Контекст проекта:
- Название: [название проекта]
- Тип: [web | backend | web+backend | mobile | integration]
- Цель: [1-3 предложения о том, что должен делать продукт]
- Нужна ветка develop: [да | нет]
- Тестовый стенд: [да | нет | будет позже]
- Кто запускает прод-выкладку: [человек или роль]

Что сделать:
1. Прочитай стандарт из указанного репозитория.
2. Создай в текущем проекте минимальную рабочую структуру файлов.
3. Подготовь README проекта понятным языком.
4. Создай базовые документы в docs: индекс, профиль проекта, профиль выкладки и `docs/service-catalog-entry.yml`.
   Файл каталога обязателен: заполни не только технические capabilities, endpoints и tags, но и бизнес-цели, ценность, аудиторию, сценарии использования и границы ответственности сервиса.
5. Создай правила для ИИ в ai: ограничения, разрешенные инструменты, самопроверку, формат ответа, анти-паттерны и правила эскалации.
6. Добавь шаблоны для задач, плана реализации, проверки и релиза.
7. Подготовь .gitlab-ci.yml и CODEOWNERS на основе шаблонов стандарта.
8. Скопируй обязательные скиллы из skills/ в .claude/skills/ проекта.
9. Не изменяй настройки MCP самостоятельно. Если в рабочей среде уже настроены MCP-серверы, используй утверждённую конфигурацию корпоративного архитектора ПО:
   - GitLab MCP: `${MCP_GITLAB_URL}`
   - Service Catalog MCP: `${MCP_CATALOG_URL}`

   Где взять значения и как применять — см. [docs/process/mcp-endpoints.md](docs/process/mcp-endpoints.md).
10. Не добавляй токены, пароли, ключи и фиктивные секреты.
11. Если данных не хватает, оставь понятные TODO и перечисли их в конце ответа.

В конце ответа дай:
- что создано;
- какие файлы нужно заполнить человеку;
- какие проверки ты выполнил;
- какие риски или недостающие данные остались.
```

Если агент не может прочитать GitLab URL напрямую:

```bash
git clone --depth 1 http://gitlab.karatov.co/ai_dev/standarts.git .standards
```

И замените первую строку промпта на:

```text
Подготовь файлы для реализации нового проекта по стандарту из локальной папки .standards.
```

## Содержание

### Запуск нового проекта

- [Инициализация нового репозитория](docs/03-initialize-new-repo.md)
- [Стандарт структуры репозитория](docs/process/repository-standard.md)
- [Стандарт развёртывания малых сервисов](docs/process/service-deployment-standard.md)
- [Промпт для LLM-инициализации (универсальный)](templates/llm-repo-init-prompt.md)
- [— дополнение для Claude Code](templates/llm-repo-init-prompt-claude.md)
- [— дополнение для Codex](templates/llm-repo-init-prompt-codex.md)
- [Шаблон записи каталога сервисов](templates/service-catalog-entry.template.yml)
- [Docker Compose MCP-серверов для архитектора ПО](deploy/mcp/README.md)

### Работа по задачам

- [Стартовая навигация](docs/01-start-here.md)
- [Карта процесса](docs/02-visual-map.md)
- [Жизненный цикл задачи](docs/process/delivery-lifecycle.md)
- [Классификация риска](docs/process/risk-classification.md)
- [Обязательные проверки](docs/process/quality-gates.md)

### GitLab, каталог сервисов и MCP-регламенты

- [GitLab: репозитории и выкладка](docs/process/gitlab-repositories-and-deploy.md)
- [Docker Compose + Traefik: production-деплой сервисов](docs/process/service-deployment-standard.md)
- [GitLab: issues и milestones](docs/process/gitlab-issues-milestones.md)
- [Service discovery](docs/process/service-discovery.md) — в разработке
- [Регламент установки GitLab MCP и Service Catalog MCP](docs/process/mcp-installation.md)
- [Адреса MCP-серверов: где взять и как применять](docs/process/mcp-endpoints.md) — единая точка правды `~/.archi-vibe/mcp-endpoints.env`, скрипты [bash](scripts/setup-mcp-endpoints.sh) / [PowerShell](scripts/setup-mcp-endpoints.ps1).
- [Политика GitLab-токена для ИИ-агента](docs/process/gitlab-token-policy.md)
- [Текущая запись этого репозитория в каталоге](docs/service-catalog-entry.yml)

### Наблюдаемость и архитектура — в разработке

- [Наблюдаемость сервисов](docs/process/observability.md)
- [MCP для наблюдаемости: раздел архитектора](docs/roles/architect-observability-mcp.md)
- [Среды dev/test/prod](docs/process/environments.md)
- [Базовая безопасность](docs/process/security-baseline.md)

### Правила для ИИ

- [Ограничения](ai/constraints.md)
- [Разрешённые инструменты](ai/allowed-tools.md)
- [Самопроверка](ai/self-checks.md)
- [Формат ответа](ai/output-format.md)
- [Антипаттерны](ai/anti-patterns.md)
- [Эскалация](ai/escalation-rules.md)
- [Карта скиллов](docs/process/skills-map.md)
- [Обязательные скиллы](skills/README.md)

### Шаблоны

- [Task spec](templates/task-spec.md)
- [Implementation plan](templates/implementation-plan.md)
- [Review checklist](templates/review-checklist.md)
- [Release readiness](templates/release-readiness.md)
- [Merge request](templates/merge-request-template.md)
- [Project profile](templates/project-profile-template.md)
- [Deployment profile](templates/deployment-profile-template.md)
- [React service templates](templates/service-react/)
- [Python service templates](templates/service-python/)

Полный каталог документов — [docs/00-index.md](docs/00-index.md).

## Главное правило безопасности

Токены, пароли и другие секреты не хранятся в файлах репозитория. Настройки MCP находятся в зоне ответственности корпоративного архитектора ПО и не коммитятся в проект.
