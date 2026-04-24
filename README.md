# Разработка с ИИ-агентами: практический стандарт

Репозиторий задаёт простую схему работы для одного-двух человек, которые делают продукт с LLM и хранят код в GitLab. Цель — вести работу управляемо: без хаоса в задачах, потери контекста и опасных релизов.

## Путь от идеи до релиза

```mermaid
flowchart LR
    A["1. Задача<br/>(task-spec)"] --> B{"2. Риск?"}
    B -->|Низкий| C["3. Короткий<br/>промпт для ИИ"]
    B -->|Средний или<br/>высокий| D["3. План<br/>реализации"]
    C --> E["4. Изменение<br/>с ИИ"]
    D --> E
    E --> F["5. Самопроверка<br/>и Merge Request"]
    F --> G["6. Тест → прод"]
    G --> H["7. Проверка<br/>после релиза"]
```

Верхняя ветка — короткий маршрут для простых задач: нужно два артефакта — `task-spec` и самопроверка. Нижняя — полный маршрут для задач, где цена ошибки выше.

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

1. **Создать репозиторий в GitLab** и склонировать его локально.
2. **Инициализировать spec-kit** — CLI для spec-driven разработки:
   ```bash
   uvx --from git+https://github.com/github/spec-kit.git specify init .
   ```
3. **Добавить `CLAUDE.md`** в корень — краткие правила проекта для ИИ: цели, стек, границы, ссылки на `docs/` и `ai/`.
4. **Скопировать базовый набор** из этого репозитория-стандарта: `docs/`, `ai/`, `templates/`. Быстрый путь — передать LLM промпт [llm-repo-init-prompt.md](templates/llm-repo-init-prompt.md).
5. **Положить в корень CI-конфиг и владельцев**: [.gitlab-ci.yml](templates/gitlab-ci.template.yml), [CODEOWNERS](templates/CODEOWNERS.template).
6. **Настроить Docker-среду**: добавить `Dockerfile`, [docker-compose.dev.yml](templates/docker-compose.dev.template.yml) и [.env.example](templates/env.example.template). На машине — только Docker, Git и IDE; PostgreSQL и ClickHouse поднимаются в контейнерах. Правила — в [environments.md](docs/process/environments.md).
7. **Заполнить профили**: [project-profile](templates/project-profile-template.md), [deployment-profile](templates/deployment-profile-template.md). Прод-БД определяется индивидуально для каждого проекта.
8. **Вести разработку по модели `main` + `develop`**: feature-ветки идут в `develop` и автодеплоятся на тест; из `develop` релиз мержится в `main`; прод обновляется только вручную. Полная схема — в [docs/process/gitlab-repositories-and-deploy.md](docs/process/gitlab-repositories-and-deploy.md).

Подробности и контрольный список — в [docs/03-initialize-new-repo.md](docs/03-initialize-new-repo.md).

## Минимальный маршрут для простой задачи

Пять шагов, укладываются в одну рабочую сессию.

1. Описать задачу в [task-spec](templates/task-spec.md) — 4–6 строк.
2. Пометить риск как низкий (см. [классификацию](docs/process/risk-classification.md)). Если сомневаетесь — это уже не низкий.
3. Передать задачу ИИ одним промптом ([шаблон](templates/llm-task-prompt.md)).
4. Проверить результат по [самопроверке](ai/self-checks.md).
5. Оформить Merge Request ([шаблон](templates/merge-request-template.md)), дождаться зелёного CI, выложить.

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
