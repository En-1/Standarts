# Практическая инструкция по разработке с ИИ-агентами

Этот репозиторий нужен одному или двум людям, которые делают продукт с помощью LLM-агентов и хотят вести работу управляемо: без хаоса в задачах, без потери контекста и без опасных выпусков.

Основной сценарий, на который ориентирован стандарт:
- один человек делает `web` или `backend` продукт с ИИ;
- иногда подключается второй человек для проверки, согласования или выпуска;
- GitLab используется для репозитория, задач, заявок на слияние и выкладки.

## С чего начать

1. Откройте [docs/01-start-here.md](docs/01-start-here.md).
2. Если запускаете новый проект, откройте [docs/03-initialize-new-repo.md](docs/03-initialize-new-repo.md).
3. Если уже есть задача, используйте [templates/task-spec.md](templates/task-spec.md).
4. Если хотите понять весь маршрут от идеи до релиза, откройте [docs/02-visual-map.md](docs/02-visual-map.md).
5. Если нужен контроль над работой ИИ, откройте [docs/04-control-tips.md](docs/04-control-tips.md).

## Что здесь есть

- пошаговый процесс: от идеи до релиза;
- понятная структура продуктового репозитория;
- шаблоны для LLM;
- правила работы с GitLab `Issues`, `Milestones`, `Merge Request` и выкладкой;
- ограничения, самопроверки и правила остановки для ИИ-агента.

## Базовый путь работы

```mermaid
flowchart LR
    A["Идея или проблема"] --> B["Кратко описать задачу"]
    B --> C["Определить риск"]
    C --> D["Подготовить план"]
    D --> E["Сделать изменение с ИИ"]
    E --> F["Самопроверка и тесты"]
    F --> G["Merge Request"]
    G --> H["Выкладка на тест"]
    H --> I["Выкладка в прод"]
    I --> J["Проверка после релиза"]
```

## Главные документы

- [docs/01-start-here.md](docs/01-start-here.md)
- [docs/process/delivery-lifecycle.md](docs/process/delivery-lifecycle.md)
- [docs/process/repository-standard.md](docs/process/repository-standard.md)
- [docs/process/gitlab-repositories-and-deploy.md](docs/process/gitlab-repositories-and-deploy.md)
- [docs/process/gitlab-issues-milestones.md](docs/process/gitlab-issues-milestones.md)
- [docs/04-control-tips.md](docs/04-control-tips.md)

## Правила для ИИ

- [ai/constraints.md](ai/constraints.md)
- [ai/self-checks.md](ai/self-checks.md)
- [ai/allowed-tools.md](ai/allowed-tools.md)
- [ai/output-format.md](ai/output-format.md)
- [ai/anti-patterns.md](ai/anti-patterns.md)
- [ai/escalation-rules.md](ai/escalation-rules.md)

## Шаблоны

- [templates/task-spec.md](templates/task-spec.md)
- [templates/implementation-plan.md](templates/implementation-plan.md)
- [templates/review-checklist.md](templates/review-checklist.md)
- [templates/release-readiness.md](templates/release-readiness.md)
- [templates/llm-repo-init-prompt.md](templates/llm-repo-init-prompt.md)
- [templates/llm-task-prompt.md](templates/llm-task-prompt.md)
- [templates/llm-review-prompt.md](templates/llm-review-prompt.md)

## Важное правило

Токены, пароли и другие секреты нельзя хранить в файлах репозитория.
Если LLM должен помочь создать `Issue` или `Milestone`, он готовит текст или запрос, а реальное создание выполняется человеком или защищенным GitLab job.
