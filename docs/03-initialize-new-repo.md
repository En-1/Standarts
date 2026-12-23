# Инициализация нового репозитория

Сценарий для одного человека или пары, которые запускают новый `web` или `backend` проект с помощью ИИ.

## Что подготовить заранее

- название проекта;
- короткое описание продукта;
- тип: `web`, `backend`, `web + backend`, `mobile`, `integration`;
- где тестовый стенд;
- кто имеет право запускать прод-выкладку;
- модель работы — два контура: личный форк (рабочий) + upstream (боевой, значимое по обновлению версии); отдельная ветка `develop` не используется.

## Памятка: первичная настройка git на машине

Делается один раз на машине разработчика, не зависит от проекта.

```bash
# Имя и почта — попадут в каждый коммит
git config --global user.name "Имя Фамилия"
git config --global user.email "you@company.com"

# Ветка по умолчанию для новых репозиториев
git config --global init.defaultBranch main

# Поведение pull — явный merge-коммит, без rebase по умолчанию
git config --global pull.rebase false

# Переводы строк:
# Windows
git config --global core.autocrlf true
# Linux / macOS
git config --global core.autocrlf input

# Запомнить учётные данные HTTPS (или используйте SSH-ключ)
git config --global credential.helper store
```

Проверить:

```bash
git config --global --list
```

Для GitLab настройте один из вариантов аутентификации:

- **SSH-ключ** — `ssh-keygen -t ed25519 -C "you@company.com"`, содержимое `~/.ssh/id_ed25519.pub` добавьте в GitLab → Preferences → SSH Keys.
- **HTTPS + personal access token** — создайте токен в GitLab → Preferences → Access Tokens, используйте его как пароль при первом `git push`.

Секреты и токены не попадают в файлы репозитория.

## Быстрый путь (8 шагов)

### 1. Создать репозиторий в GitLab

Пустой проект, настроенная ветка `main` как защищённая.

```bash
git clone http://<your-gitlab>/<group>/<project>.git
cd <project>
```

### 2. Инициализировать spec-kit и ядровые скиллы

Spec-kit — это CLI для spec-driven разработки. Несмотря на название, он не привязан к GitHub и нормально работает с GitLab.

```bash
uvx --from git+https://github.com/github/spec-kit.git@292eaa6c specify init .
```

Версия пинуется коммитом `292eaa6c` (spec-kit 0.12.10.dev0) — для воспроизводимого ре-инита используйте тот же коммит. Без пина `uvx` возьмёт свежий `main` spec-kit, который может дрейфовать и ломать совместимость скиллов.

Вместе со spec-kit разворачивается ядро скиллов — инструменты для опроса разработчика, фиксации цели и выбора стека:

- `speckit-constitution` — принципы проекта;
- `speckit-specify` → `speckit-clarify` → `speckit-plan` — цепочка «опрос → спека → стек»;
- `speckit-tasks`, `speckit-checklist`, `speckit-analyze`, `speckit-implement` — разбиение на задачи и исполнение;
- git-обвязка: `speckit-git-initialize`, `speckit-git-feature`, `speckit-git-commit`, `speckit-git-validate`, `speckit-git-remote`.

Дополнительно подключите мост к GitLab и, при необходимости, стековые скиллы:

- `gitlab-issue` — вместо штатного GitHub-экспорта задач;
- специализированные скиллы по стеку (`cc-skills-golang`, `go-microservice-scaffold`, `db-migrations`, `grpc-proto`, `kafka-patterns`, `mantinedev`, `cc-1c-skills` и другие) — подключаются после того, как `speckit-plan` зафиксировал выбор стека в `research.md`.

Полная карта скиллов и правила подключения — в [skills-map.md](process/skills-map.md).

Скопируйте агентный слой goose в проект (скиллы, субагенты, плагин хуков, гейт-рецепты):

```bash
cp -r .agents/skills/*    <new-project>/.agents/skills/
cp -r .agents/agents/*    <new-project>/.agents/agents/
cp -r .agents/plugins/*   <new-project>/.agents/plugins/
cp -r .goose/recipes/*    <new-project>/.goose/recipes/
```

Для Hermes — только гейт-скиллы слоя `.hermes/` (общие `.agents/skills/`, `.agents/agents/` и плагин он читает
напрямую; при работе только на Hermes строка с `.goose/recipes/` не нужна):

```bash
cp -r .hermes/skills/*    <new-project>/.hermes/skills/
hermes skills trust       <new-project>      # без доверия корню проектные скиллы не видны
```

Состав скиллов — [../.agents/skills/README.md](../.agents/skills/README.md); субагентов —
[../.agents/agents/README.md](../.agents/agents/README.md); хуков —
[../.agents/plugins/standards-hooks/README.md](../.agents/plugins/standards-hooks/README.md);
слой Hermes — [../.hermes/README.md](../.hermes/README.md).
Слой активируется в новой сессии goose (для Hermes — после доверия корню); раскатка обновлений — реестром
[standard-copies.md](process/standard-copies.md).

После `specify init` сразу запустите онбординг-цепочку:

```
speckit-constitution  → цели, принципы, границы
speckit-specify «…»    → первая фича в specs/NNN-*/spec.md
speckit-clarify        → до 5 точечных вопросов, ответы зашиваются в spec
speckit-plan           → research.md с обоснованным выбором стека
```

После этого стек зафиксирован — можно подключать специализированные скиллы.

### 3. Создать `AGENTS.md` + `.goosehints` в корне

Файл с правилами проекта для ИИ-агента. Минимум:

- кратко — что это за проект;
- стек и основные ограничения;
- обязательные документы: ссылки на `docs/01-start-here.md`, `ai/constraints.md`, `ai/self-checks.md`;
- правило «не хранить секреты» и «не запускать прод-выкладку самостоятельно»;
- ссылка на шаблон задачи — `templates/task-spec.md`.

`AGENTS.md` + `.goosehints` — быстрый контекст, который goose читает при старте (`.goosehints` — короткие подсказки, `AGENTS.md` — маршруты и правила). Держите их короткими.

`AGENTS.md` — платформенно-нейтральный: его читают и goose, и Hermes (специфика — матрица
[agent-platforms.md](process/agent-platforms.md)). Ограничения, общие для обеих платформ: ≤ 20 000 символов
(`wc -m`) — переносимый пол (у Hermes лимит динамический, свыше файл грузится «голова и хвост»); без
скрытых HTML-комментариев, примеров команд чтения секретных файлов и английской фразы-отмены ранее данных
указаний даже в запрете — сканер Hermes блокирует по ней файл целиком (русская формулировка допустима).
Для Hermes файл `.hermes.md` не заводится — его наличие перекрывает `AGENTS.md`. Проверка при инициализации:
`wc -m AGENTS.md`.

### 4. Перенести базовый набор из стандарта

Скопируйте из этого репозитория:

- `docs/` — процесс, маршруты, точки контроля;
- `ai/` — правила, самопроверка, ограничения;
- `templates/` — шаблоны задач, планов, MR, релиза.

Либо передайте LLM промпт [llm-repo-init-prompt.md](../templates/llm-repo-init-prompt.md) — он соберёт структуру автоматически.

### 5. Добавить CI и владельцев кода

- [.gitlab-ci.yml](../templates/gitlab-ci.template.yml) — базовый пайплайн с разделением test → prod и ручным подтверждением прод-выкладки.
- [CODEOWNERS](../templates/CODEOWNERS.template) — правила владения кодом.

### 6. Настроить воспроизводимую среду

Цель: чтобы любая команда сборки, тестов и линтинга воспроизводилась в CI и на машине другого разработчика. Достигается через манифест проекта (`Dockerfile`, `requirements.txt`, `package.json`, `go.mod`) и/или изоляцию (Docker-контейнер, venv, nvm, asdf).

На машине разработчика глобально устанавливаются только Git, Docker, IDE. Остальное живёт в манифесте проекта.

Добавьте в репозиторий:

- `Dockerfile` — сборка самого сервиса (под стек проекта);
- `docker-compose.dev.yml` — локальный dev-стек, см. [шаблон](../templates/docker-compose.dev.template.yml). По умолчанию — только сервис приложения. БД (PostgreSQL, ClickHouse, Redis и т.п.) добавляются как отдельные сервисы в compose, **только если они нужны проекту** и зафиксированы в `project-profile.md`;
- `.env.example` — см. [шаблон](../templates/env.example.template). Сам `.env` не коммитится.

Локальный запуск:

```bash
cp .env.example .env
docker compose -f docker-compose.dev.yml up -d
```

Прод-БД определяется индивидуально и фиксируется в `deployment-profile.md`.

Полные правила по средам — в [environments.md](process/environments.md).

### 7. Заполнить профили и зарегистрировать сервис в каталоге

Два профиля и запись каталога:

- `docs/project-profile.md` — из [project-profile-template](../templates/project-profile-template.md). Обязательно заполните блоки «Предоставляемые возможности» и «Потребляемые возможности» — они питают каталог сервисов.
- `docs/deployment-profile.md` — из [deployment-profile-template](../templates/deployment-profile-template.md). Здесь фиксируется прод-БД и порядок выкладки для этого проекта.

Зарегистрируйте проект в каталоге сервисов — создайте в своём репозитории файл `docs/service-catalog-entry.yml` по шаблону [service-catalog-entry.template.yml](../templates/service-catalog-entry.template.yml). Это обязательный файл для любого проекта: он должен описывать не только технические capabilities, endpoints, tags и зависимости, но и бизнес-цели, ценность для продукта, целевую аудиторию, сценарии использования, функциональный охват и явные границы ответственности сервиса. Отдельного репозитория-каталога нет: Service Catalog MCP на сервере компании сам обойдёт GitLab и подхватит запись. Правила — в [service-discovery.md](process/service-discovery.md), установка MCP — в [mcp-installation.md](process/mcp-installation.md).

Настройки MCP-серверов не задаются в проектном репозитории. Они регулируются корпоративным архитектором ПО и применяются из утверждённой конфигурации рабочей среды:

- GitLab MCP: `http://10.0.3.71:8990/mcp`
- Service Catalog MCP: `http://10.0.3.71:8991/mcp`

### 8. Начать работу по модели двух контуров

Личный форк (`origin`) — рабочий контур; общий upstream — боевой. Работаем в `main` форка; значимое уезжает в upstream при обновлении версии через MR, после гейтов; прод деплоится из upstream вручную.

```
форк origin/main ──(MR при обновлении версии)──► upstream/main ──(ручной деплой)──► production
                        (после гейтов + тестов)        └──► test: автодеплой из MR-пайплайна
```

Ключевые правила:

- работаем в `main` форка; `git push` уходит в форк; CI форка не деплоит (`.fork_guard`);
- в upstream `main` — только через MR из форка, при обновлении версии; прямых коммитов нет;
- перед MR — гейт `speckit-analyze` и те, что нужны по предмету изменения (`speckit-verify` при смене чисел, `speckit-review` при правках кода) + прогон проверок; вердикты — закоммиченными файлами в `docs/gates/` (см. [process/quality-gates.md](process/quality-gates.md));
- прод-деплой только руками — защищённым `manual job` из upstream `main`;
- синхронизация форка: `git fetch upstream && git merge upstream/main`.

Полная схема с пайплайном и правилами — в [docs/process/gitlab-repositories-and-deploy.md](process/gitlab-repositories-and-deploy.md).

## Минимальная контрольная проверка

- [ ] В README понятно, что это за проект.
- [ ] Есть карта документов (`docs/00-index.md`).
- [ ] Есть `AGENTS.md` (+ `.goosehints` для goose; без `.hermes.md` для Hermes) с правилами для ИИ; `wc -m AGENTS.md` ≤ 20 000.
- [ ] Для Hermes: скопированы `.hermes/skills/`, корень проекта доверен (`skills.trusted_project_dirs`); в новой сессии от корня проекта видны `speckit-verify`, `speckit-review`, `speckit-gate-loop` (`hermes skills list` показывает только станционные скиллы — станционный документ).
- [ ] Есть профиль проекта и профиль выкладки.
- [ ] Есть заполненный `docs/service-catalog-entry.yml` с техническими полями и бизнес-смыслом: `business_value`, `audience`, `use_cases`, `functional_scope`, `out_of_scope`.
- [ ] Есть шаблоны `task-spec`, `implementation-plan`, `merge-request`.
- [ ] Есть `.gitlab-ci.yml` и `CODEOWNERS`.
- [ ] Нет токенов и паролей в файлах репозитория.
- [ ] `main` защищена; прод-выкладка требует ручного подтверждения.
