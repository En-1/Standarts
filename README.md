# Разработка с ИИ-агентами: практический стандарт

Репозиторий задаёт простую схему работы для одного-двух человек, которые делают продукт с LLM и хранят код в GitLab. Цель — вести работу управляемо: без хаоса в задачах, потери контекста и опасных релизов.

## Быстрый старт: подготовить новый проект в VSCode

Этот сценарий подходит, когда вы открыли пустой проект в VSCode и хотите, чтобы ИИ сразу подготовил рабочие файлы по этому стандарту.

1. Откройте в VSCode пустую папку будущего проекта.
2. Откройте чат с ИИ-агентом.
3. Передайте агенту URL этого репозитория:

```text
http://gitlab.karatov.co/ai_dev/standarts.git
```

4. Вставьте промпт ниже, заменив значения в квадратных скобках на свои:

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
4. Создай базовые документы в docs: индекс, профиль проекта, профиль выкладки, профиль наблюдаемости.
5. Создай правила для ИИ в ai: ограничения, разрешенные инструменты, самопроверку, формат ответа, анти-паттерны и правила эскалации.
6. Добавь шаблоны для задач, плана реализации, проверки и релиза.
7. Подготовь .gitlab-ci.yml и CODEOWNERS на основе шаблонов стандарта.
8. Скопируй обязательные скиллы из `skills/` в `.claude/skills/` проекта и перечисли, какие из них обязательны всегда.
9. Не добавляй токены, пароли, ключи и фиктивные секреты.
10. Если данных не хватает, оставь понятные TODO и перечисли их в конце ответа.

В конце ответа дай:
- что создано;
- какие файлы нужно заполнить человеку;
- какие проверки ты выполнил;
- какие риски или недостающие данные остались.
```

5. После ответа ИИ проверьте, что в проекте появились как минимум эти файлы:

```text
README.md
docs/00-index.md
docs/project-profile.md
docs/deployment-profile.md
docs/observability-profile.md
ai/constraints.md
ai/allowed-tools.md
ai/self-checks.md
ai/output-format.md
ai/anti-patterns.md
ai/escalation-rules.md
templates/task-spec.md
templates/implementation-plan.md
templates/review-checklist.md
templates/release-readiness.md
.gitlab-ci.yml
CODEOWNERS
.claude/skills/
```

Если агент не может прочитать GitLab URL напрямую, выполните в терминале VSCode:

```bash
git clone --depth 1 http://gitlab.karatov.co/ai_dev/standarts.git .standards
```

И повторите тот же промпт, заменив первую строку на:

```text
Подготовь файлы для реализации нового проекта по стандарту из локальной папки .standards.
```

## Путь от идеи до релиза

```mermaid
flowchart LR
    A["1. Задача<br/>(task-spec)"] --> B{"2. Риск?"}
    B -->|Низкий| C["3. Короткий<br/>промпт для ИИ"]
    B -->|Средний или<br/>высокий| D["3. План<br/>реализации"]
    C --> E["4. Изменение<br/>с ИИ"]
    D --> E
    E --> F["5. Самопроверка<br/>и Merge Request"]
    F --> G["6. Тест -> прод"]
    G --> H["7. Проверка<br/>после релиза"]
```

Верхняя ветка — короткий маршрут для простых задач: нужны `task-spec` и самопроверка. Нижняя — полный маршрут для задач, где цена ошибки выше.

## Что делать прямо сейчас

| Ситуация | Куда открывать |
|---|---|
| Нужна единая точка входа | [docs/01-start-here.md](docs/01-start-here.md) |
| Вижу весь процесс на одной схеме | [docs/02-visual-map.md](docs/02-visual-map.md) |
| Начинаю новую задачу | [templates/task-spec.md](templates/task-spec.md) |
| Запускаю новый репозиторий | [docs/03-initialize-new-repo.md](docs/03-initialize-new-repo.md) |
| Хочу лучше управлять ИИ | [docs/04-control-tips.md](docs/04-control-tips.md) |

## Быстрая инициализация проекта

Восемь шагов, чтобы запустить новый репозиторий и сразу начать работу.

1. Создать репозиторий в GitLab и склонировать его локально.
2. Инициализировать spec-kit:
   ```bash
   uvx --from git+https://github.com/github/spec-kit.git specify init .
   ```
3. Добавить `CLAUDE.md` в корень: цели проекта, стек, границы, ссылки на `docs/` и `ai/`.
4. Скопировать базовый набор из этого репозитория: `docs/`, `ai/`, `templates/`.
5. Подключить обязательные скиллы: скопировать содержимое `skills/` в `.claude/skills/` проекта и свериться с [skills/README.md](skills/README.md).
   ```bash
   cp -r skills/* <new-project>/.claude/skills/
   ```
6. Положить в корень CI-конфиг и владельцев: [.gitlab-ci.yml](templates/gitlab-ci.template.yml), [CODEOWNERS](templates/CODEOWNERS.template).
7. Настроить Docker-среду: `Dockerfile`, [docker-compose.dev.yml](templates/docker-compose.dev.template.yml), [.env.example](templates/env.example.template). На машине — только Docker, Git и IDE; PostgreSQL и ClickHouse поднимаются в контейнерах.
8. Заполнить профили и правила процесса: [project-profile](templates/project-profile-template.md), [deployment-profile](templates/deployment-profile-template.md), [observability-profile](templates/observability-profile-template.md), [GitLab: репозитории и выкладка](docs/process/gitlab-repositories-and-deploy.md).

Подробности и контрольный список — в [docs/03-initialize-new-repo.md](docs/03-initialize-new-repo.md).

## Как прописать скиллы в проекте

Обязательный набор лежит в [skills/README.md](skills/README.md). Короткое правило такое:

1. Сначала выполните `specify init .` для базового spec-kit потока.
2. Затем скопируйте обязательные скиллы из `skills/` в `.claude/skills/` целевого проекта.
3. Для стековых скиллов подключайте только то, что реально выбрано в `research.md` и зафиксировано в [docs/process/skills-map.md](docs/process/skills-map.md).
4. Список активных стековых скиллов отражайте в `project-profile.md`, чтобы новый человек видел фактический набор расширений.

## Минимальный маршрут для простой задачи

1. Описать задачу в [task-spec](templates/task-spec.md).
2. Пометить риск как низкий.
3. Передать задачу ИИ одним промптом ([шаблон](templates/llm-task-prompt.md)).
4. Проверить результат по [самопроверке](ai/self-checks.md).
5. Оформить Merge Request ([шаблон](templates/merge-request-template.md)), дождаться зелёного CI и выложить.

Для среднего и высокого риска к этому добавляются план, чек-лист и готовность к релизу — см. [полный маршрут](docs/process/delivery-lifecycle.md).

## Полные правила и справочники

**Процесс**
- [Как работаем одному или вдвоём](docs/process/operating-model.md)
- [Полный маршрут от идеи до релиза](docs/process/delivery-lifecycle.md)
- [Риск и выбор маршрута](docs/process/risk-classification.md)
- [Обязательные проверки](docs/process/quality-gates.md)
- [Стандарт репозитория](docs/process/repository-standard.md)
- [Среды: dev, test, prod](docs/process/environments.md)
- [Наблюдаемость сервисов](docs/process/observability.md)
- [Раздел архитектора: MCP для наблюдаемости](docs/roles/architect-observability-mcp.md)
- [Поиск существующих сервисов](docs/process/service-discovery.md)
- [Установка MCP на сервере компании](docs/process/mcp-installation.md)
- [Карта скиллов для ИИ](docs/process/skills-map.md)
- [GitLab: репозитории и выкладка](docs/process/gitlab-repositories-and-deploy.md)

**Правила для ИИ**
[Ограничения](ai/constraints.md) · [Разрешённые инструменты](ai/allowed-tools.md) · [Самопроверка](ai/self-checks.md) · [Формат ответа](ai/output-format.md) · [Антипаттерны](ai/anti-patterns.md) · [Когда остановиться](ai/escalation-rules.md)

**Шаблоны**
[task-spec](templates/task-spec.md) · [implementation plan](templates/implementation-plan.md) · [review checklist](templates/review-checklist.md) · [release readiness](templates/release-readiness.md) · [merge request](templates/merge-request-template.md)

**Промпты для LLM**
[инициализация репо](templates/llm-repo-init-prompt.md) · [задача](templates/llm-task-prompt.md) · [проверка](templates/llm-review-prompt.md)

**Обязательные скиллы**
Набор из 14 скиллов, который копируется в каждый проект — [skills/README.md](skills/README.md).

Полный каталог — в [docs/00-index.md](docs/00-index.md).

## Главное правило безопасности

Токены, пароли и другие секреты не хранятся в файлах репозитория. Если LLM нужно создать `Issue` или `Milestone`, он готовит текст или запрос, а реальное действие выполняет человек или защищённая CI-job.
