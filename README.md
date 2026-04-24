# Практическая инструкция по разработке с ИИ-агентами

Этот репозиторий нужен одному или двум людям, которые делают продукт с помощью LLM-агентов и хотят вести работу управляемо: без хаоса в задачах, без потери контекста и без опасных выпусков.

## Быстрый старт: подготовить новый проект в VSCode

Этот сценарий для ситуации, когда вы открыли пустой проект в VSCode и хотите, чтобы ИИ сразу подготовил рабочие файлы проекта по этому стандарту.

1. Откройте в VSCode пустую папку будущего проекта.
2. Откройте чат с ИИ-агентом в VSCode.
3. Передайте агенту URL этого репозитория со стандартом:

```text
http://gitlab.karatov.co/ai_dev/standarts.git
```

4. Вставьте промт ниже. Замените значения в квадратных скобках на свои.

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
4. Создай базовые документы в docs: индекс, профиль проекта, профиль выкладки.
5. Создай правила для ИИ в ai: ограничения, разрешенные инструменты, самопроверку, формат ответа, анти-паттерны и правила эскалации.
6. Добавь шаблоны для задач, плана реализации, проверки и релиза.
7. Подготовь .gitlab-ci.yml и CODEOWNERS на основе шаблонов стандарта.
8. Не добавляй токены, пароли, ключи и фиктивные секреты.
9. Если данных не хватает, оставь понятные TODO и перечисли их в конце ответа.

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
```

Если агент не может прочитать GitLab URL напрямую, выполните в терминале VSCode:

```bash
git clone --depth 1 http://gitlab.karatov.co/ai_dev/standarts.git .standards
```

И повторите тот же промт, заменив первую строку на:

```text
Подготовь файлы для реализации нового проекта по стандарту из локальной папки .standards.
```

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
