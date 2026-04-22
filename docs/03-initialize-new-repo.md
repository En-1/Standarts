# Инициализация нового репозитория

Сценарий для одного человека или пары, которые запускают новый `web` или `backend` проект с помощью ИИ.

## Что подготовить заранее

- название проекта;
- короткое описание продукта;
- тип: `web`, `backend`, `web + backend`, `mobile`, `integration`;
- где тестовый стенд;
- кто имеет право запускать прод-выкладку;
- нужна ли отдельная ветка `develop` (по умолчанию — нет, работаем по GitHub Flow).

## Быстрый путь (7 шагов)

### 1. Создать репозиторий в GitLab

Пустой проект, настроенная ветка `main` как защищённая.

```bash
git clone http://<your-gitlab>/<group>/<project>.git
cd <project>
```

### 2. Инициализировать spec-kit

Spec-kit — это CLI для spec-driven разработки. Несмотря на название, он не привязан к GitHub и нормально работает с GitLab.

```bash
uvx --from git+https://github.com/github/spec-kit.git specify init .
```

Spec-kit создаст структуру для спецификаций и промптов. Это хорошо сочетается с нашими `docs/` и `templates/`.

### 3. Создать `CLAUDE.md` в корне

Файл с правилами проекта для ИИ-агента. Минимум:

- кратко — что это за проект;
- стек и основные ограничения;
- обязательные документы: ссылки на `docs/01-start-here.md`, `ai/constraints.md`, `ai/self-checks.md`;
- правило «не хранить секреты» и «не запускать прод-выкладку самостоятельно»;
- ссылка на шаблон задачи — `templates/task-spec.md`.

`CLAUDE.md` — это быстрый контекст, который читается агентом при старте. Держите его коротким.

### 4. Перенести базовый набор из стандарта

Скопируйте из этого репозитория:

- `docs/` — процесс, маршруты, точки контроля;
- `ai/` — правила, самопроверка, ограничения;
- `templates/` — шаблоны задач, планов, MR, релиза.

Либо передайте LLM промпт [llm-repo-init-prompt.md](../templates/llm-repo-init-prompt.md) — он соберёт структуру автоматически.

### 5. Добавить CI и владельцев кода

- [.gitlab-ci.yml](../templates/gitlab-ci.template.yml) — базовый пайплайн с разделением test → prod и ручным подтверждением прод-выкладки.
- [CODEOWNERS](../templates/CODEOWNERS.template) — правила владения кодом.

### 6. Заполнить профили проекта

Два коротких документа:

- `docs/project-profile.md` — из [project-profile-template](../templates/project-profile-template.md).
- `docs/deployment-profile.md` — из [deployment-profile-template](../templates/deployment-profile-template.md).

### 7. Начать работу по модели main + develop

Две постоянные ветки: `main` равна проду, `develop` — интеграция. Feature-ветки идут от `develop` и мержатся в неё; из `develop` релиз катится в `main`, откуда прод деплоится вручную.

```
feature/* ──► develop ──► main ──(ручной деплой)──► production
                │
                └──► автодеплой на тест
```

Ключевые правила:

- `main` всегда равен проду; никаких прямых коммитов, только MR из `develop` или `hotfix/*`;
- `develop` — сюда попадают все feature-ветки; после merge — автодеплой на тест;
- feature-ветки короткие: часы или дни, не недели;
- прод-деплой только руками — защищённым `manual job` в GitLab CI;
- hotfix делается от `main` и после merge возвращается в `develop`.

Полная схема с пайплайном и правилами — в [docs/process/gitlab-repositories-and-deploy.md](process/gitlab-repositories-and-deploy.md).

## Минимальная контрольная проверка

- [ ] В README понятно, что это за проект.
- [ ] Есть карта документов (`docs/00-index.md`).
- [ ] Есть `CLAUDE.md` с правилами для ИИ.
- [ ] Есть профиль проекта и профиль выкладки.
- [ ] Есть шаблоны `task-spec`, `implementation-plan`, `merge-request`.
- [ ] Есть `.gitlab-ci.yml` и `CODEOWNERS`.
- [ ] Нет токенов и паролей в файлах репозитория.
- [ ] `main` защищена; прод-выкладка требует ручного подтверждения.
