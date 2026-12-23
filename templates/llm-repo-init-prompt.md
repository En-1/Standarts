# Шаблон промта для инициализации нового репозитория

Универсальная часть промта — общая для всех ИИ-агентов. Агент-специфичные дополнения (про скиллы, конфиг MCP, формат хранения правил) — в отдельных файлах:

- goose → [llm-repo-init-prompt-goose.md](llm-repo-init-prompt-goose.md)
  - обёртка-мандат для инициационного окна в goose (роль/шаги/порядок «init → закрыть → планирующий чат»): [project-init-opening-goose.md](project-init-opening-goose.md)
- Codex → [llm-repo-init-prompt-codex.md](llm-repo-init-prompt-codex.md)
- Hermes → [llm-repo-init-prompt-hermes.md](llm-repo-init-prompt-hermes.md)

Скопируйте универсальную часть ниже + блок «Специфика агента» из соответствующего файла, заполните поля в квадратных скобках и передайте LLM.

---

Ты работаешь как [goose | Codex | Hermes] и должен подготовить новый репозиторий проекта по стандарту.

## Контекст

- Название проекта: [название]
- Тип проекта: [web | backend | web+backend | mobile | integration]
- Краткая цель проекта: [1-3 предложения]
- Агент: [goose | Codex | Hermes]
- GitLab repository URL: [HTTPS или SSH URL пустого репозитория]
- Модель работы: два контура (личный форк origin + upstream); ветка develop не используется
- Нужны ли БД в локальной среде: [нет | postgres | clickhouse | postgres+clickhouse | другое — указать]
- Контур развёртывания: [внутренний | внешний]
  - внутренний — co-located runner: GitLab Runner с тегом `int_service` и production-сервер находятся на одном хосте; Container Registry, SSH и DinD не используются; базовый шаблон — `templates/service-int-runner/gitlab-ci.yml`.
  - внешний — registry + SSH: деплой на отдельный публично доступный хост; используются `templates/service-python/`, `templates/service-react/` или `templates/service-next/`.

  Поле обязательное. Если значение не задано, остановись и явно запроси выбор у пользователя — не угадывай.

## Что нужно сделать

1. **Инициализация репозитория и ветвление.**
   - Если git ещё не инициализирован — выполни `git init -b main`. Если уже инициализирован — убедись, что текущая ветка называется `main` (или переименуй).
   - Добавь или обнови `origin` на указанный repository URL.
   - Все артефакты этой инициализации (см. пункты ниже) создавай **в одном коммите** на `main` с сообщением `chore: initial repository scaffold`.
   - Модель работы — **два контура**: `origin` = личный форк (рабочий), `upstream` = общий боевой репозиторий. Настрой оба remote (`git remote add upstream <URL общего репо>`); при инициализации нового общего репозитория форк заводится позже, но модель фиксируется сразу. Работа идёт в `main` (форка).
   - Модель двух контуров зафиксируй в `README.md` (раздел «Модель работы») и в `AGENTS.md` (+ `.goosehints` для goose): работаем в `main` форка; значимое уезжает в upstream **при обновлении версии** через MR (`origin/main → upstream/main`), после гейтов; в upstream `main` — только через MR, прямых коммитов нет; прод-деплой из upstream вручную; CI форка не деплоит (`.fork_guard`). Подробности — `docs/process/gitlab-repositories-and-deploy.md`.
   - **Не выполняй `git push`** без отдельной команды пользователя. В сводке результата приведи готовую команду для пуша (`git push -u origin main`) и опиши, как установить защиту `main` в upstream через GitLab UI (или API), но не запускай их. Если пользователь позже явно попросит создать коммит, отправить в `origin` и открыть MR в upstream — после успешного push обязательно напиши: «Создайте запрос на слияние (форк → upstream) и дождитесь проверки архитектора».
2. Создай структуру репозитория по стандарту (см. `docs/process/repository-standard.md` стандарта — единственный источник). Дополнительные обязательные правила раскладки:
   - весь прикладной исходный код **должен** лежать под каталогом `src/`. Для монорепо это распространяется на каждый под-проект: `apps/<имя>/src/`, `services/<имя>/src/`.
   - в корне репозитория не должно быть `.py`/`.ts`/`.tsx`/`.js`/`.jsx`/`.go` и других исходных файлов кроме конфигурационных (`pyproject.toml`, `package.json`, `tsconfig.json`, `go.mod` и т.п.).
   - тесты — в отдельном каталоге `tests/` (или `<под-проект>/tests/` для монорепо), а не вперемешку с исходниками.
   - Dockerfile собирает образ из `src/` (например, `COPY src/ ./src/`); если текущий шаблон копирует из корня — поправь под `src/`.
3. Напиши `README.md` строго по структуре ниже. Это **единственная точка входа для разработчика**: после клонирования он должен по README настроить проект, понять, как вести работу, и как сдать MR. Никакой «общий рассказ о проекте» вне этих разделов — лишний.

   Обязательные разделы README в указанном порядке:

   1. **Что это за проект** — 1-2 предложения, цель и контекст.
   2. **Стек и требования к окружению разработчика** — Docker, Docker Compose, нужные версии (рантайм языка перечисляй только если он реально нужен на хосте — в норме всё через контейнер).
   3. **Быстрый старт (настройка проекта для разработки).** Конкретные команды от клонирования до запущенного локального сервиса:
      ```bash
      git clone <repo>
      cd <repo>
      git remote add upstream <URL>      # боевой контур; работаем в main форка
      cp .env.example .env
      docker compose -f docker-compose.dev.yml up -d
      # как открыть приложение / endpoint / UI
      # как запустить тесты внутри контейнера
      ```
   4. **Как вести разработку — формат «Спецификация → План → Разработка».** Этот пункт обязателен и идёт жёстким порядком; без spec и plan кодинг не начинается. Опиши маршрут как пронумерованную цепочку:
      1. Синхронизировать форк: `git fetch upstream && git merge upstream/main`; работать в `main` форка (feature-ветка внутри форка — опционально).
      2. **Спецификация:** запусти скилл `speckit-specify «...»` — модель создаст `specs/NNN-*/spec.md`.
      3. Скилл `speckit-clarify` — закрой до 5 уточняющих вопросов; ответы дописываются в spec.
      4. **План:** скилл `speckit-plan` — создаст `plan.md` и `research.md`. В `research.md` обязательна Phase 0 — результат поиска по Service Catalog MCP / GitLab MCP на дублирование `capabilities` (см. `docs/process/service-discovery.md`).
      5. Скилл `speckit-tasks` — разбиение плана на задачи.
      6. **Разработка:** скилл `speckit-implement` — реализация по задачам. Исходники — только в `src/` (см. `docs/process/repository-standard.md`).
      7. Скилл `speckit-git-commit` — коммит с трассировкой `REQ → код → тест`.
      Если агент — Codex (без скиллов), описанные шаги выполняются по `templates/llm-task-prompt.md` и `templates/task-spec.md` в той же последовательности.
   5. **Как отправить MR.** Куда мерджить (`origin/main → upstream/main` при обновлении версии), какой шаблон взять (`templates/merge-request-template.md`), какой чек-лист пройти (`templates/review-checklist.md`); готовность всего проекта — `templates/project-readiness.md`. После push в `origin` модель должна явно напомнить: «Создайте запрос на слияние (форк → upstream) и дождитесь проверки архитектора». MR-пайплайн деплоит кандидата на тестовый стенд; прод-деплой из upstream `main` — отдельный ручной шаг.
   6. **Модель работы (два контура).** Краткое описание: `origin` = личный форк (работаем в `main`), `upstream` = общий боевой; значимое → upstream через MR при обновлении версии; upstream `main` защищён. Полная схема — `docs/process/gitlab-repositories-and-deploy.md`.
   7. **Где что лежит** — карта верхнего уровня: `docs/` (что читать), `ai/` (правила для модели), `templates/` (шаблоны), `src/` (исходники), `tests/` (тесты), `.agents/skills/` (goose и Hermes; у Hermes — ещё `.hermes/skills/`) или `AGENTS.md` (инструкции агента), `specs/` (создаётся автоматически при `/speckit-specify`).
   8. **Главное правило безопасности.** Секреты не коммитятся, прод-выкладку запускать самостоятельно нельзя — только через защищённый manual job из `main`.
4. Создай главный файл инструкций для выбранного агента (`AGENTS.md` + `.goosehints` для goose, `AGENTS.md` для Codex и Hermes; для Hermes файл `.hermes.md` не создавай — он перекрывает `AGENTS.md`). Файл **жёстко** фиксирует SDD-маршрут: модель не имеет права начинать кодинг без spec и plan. Обязательные разделы файла в указанном порядке:

   1. **Что за проект** — 1-2 предложения.
   2. **Маршрут разработки — Спецификация → План → Разработка (обязателен для любой новой задачи).**
      1. Скилл `speckit-specify «...»` — `specs/NNN-*/spec.md` (для Codex — заполни `templates/task-spec.md` руками).
      2. Скилл `speckit-clarify` — до 5 ключевых вопросов; ответы дописываются в spec.
      3. Скилл `speckit-plan` — `plan.md` + `research.md`. В `research.md` Phase 0 обязательна: результат `search_by_capability` в Service Catalog MCP и `search_in_repositories` в GitLab MCP по дублированию (см. `docs/process/service-discovery.md`).
      4. Скилл `speckit-tasks` — разбиение плана на задачи.
      5. Скилл `speckit-implement` — реализация в `src/`.
      6. Скилл `speckit-git-commit`; при обновлении версии — MR `origin/main → upstream/main` с заполненным `templates/merge-request-template.md`.
   3. **Запрет на кодинг без spec и plan.** Если пользователь просит «сделай X» без spec/plan — модель обязана сначала запустить `speckit-specify`, объяснив, что иначе нарушает SDD-маршрут. Исключение — точечная правка опечатки или конфигурационного значения с уровнем риска «низкий», но и она требует ссылки на `task-spec`.
   4. **Модель работы (два контура).** Работаем в `main` форка (`origin`); значимое → upstream через MR при обновлении версии; upstream `main` защищён, прод-деплой из upstream `main` ручным job-ом; CI форка не деплоит (`.fork_guard`).
   5. **Обязательные ссылки:** `docs/01-start-here.md`, `ai/constraints.md`, `ai/self-checks.md`, `templates/task-spec.md`, `templates/llm-task-prompt.md`, `templates/review-checklist.md`, `templates/project-readiness.md`, `docs/process/service-discovery.md`.
   6. **Правила безопасности.** Секреты не хранить в репозитории; прод-выкладку самостоятельно не запускать; не модифицировать настройки MCP — конфигурацию задаёт корпоративный архитектор ПО.
   7. **Установленные скиллы.** Перечисли что и зачем (для goose — что лежит в `.agents/skills/`; для Codex — на какие документы стандарта опирается агент; для Hermes — `.agents/skills/` и `.hermes/skills/`).

   Файл должен быть коротким и структурированным — это быстрый контекст агента, а не дублирование документации. Содержательные правила живут в `ai/` и `docs/`; `CLAUDE.md`/`AGENTS.md` ссылается на них. Ограничения для Hermes: ≤ 20 000 символов (`wc -m` — переносимый пол; свыше Hermes грузит «голова и хвост», середина теряется); без скрытых HTML-комментариев, примеров команд чтения секретных файлов и английской фразы-отмены ранее данных указаний даже в запрете — сканер Hermes блокирует по ней файл целиком (русская формулировка допустима).
5. Создай каталог `docs` с базовыми документами: индекс, профиль проекта, профиль выкладки, запись каталога, архитектурный brief. Архитектурный brief создай по [templates/architecture-brief-template.md](architecture-brief-template.md) — это короткая обзорная карточка для архитектурного контроля (границы, входящие/исходящие интеграции, данные, security classification). Дублировать сюда содержимое profile-файлов не нужно — brief фокусируется именно на архитектурном надзоре.
6. Создай каталог `ai` с ограничениями, самопроверкой и форматом ответа (можно скопировать из стандарта, если правила универсальны).
7. Добавь шаблоны задач, плана, MR и релиза.
8. Установи скиллы под выбранного агента:
   - для goose скопируй обязательный набор скиллов в `.agents/skills/`, субагентов в `.agents/agents/`, плагин хуков в `.agents/plugins/`, гейт-рецепты в `.goose/recipes/` — по аддендуму [llm-repo-init-prompt-goose.md](llm-repo-init-prompt-goose.md) — и перечисли их в результате;
   - для Hermes скопируй тот же общий слой (`.agents/skills/`, `.agents/agents/`, `.agents/plugins/`) и гейт-скиллы в `.hermes/skills/` — по аддендуму [llm-repo-init-prompt-hermes.md](llm-repo-init-prompt-hermes.md) — и перечисли их в результате;
   - для Codex зафиксируй правила работы и карту скиллов в `AGENTS.md`, а если в проекте есть локальный каталог скиллов Codex, подключи его по принятой в проекте схеме.
9. Подготовь `.gitlab-ci.yml` и `CODEOWNERS` по шаблонам стандарта. Модель — два контура (форк + upstream, см. `docs/process/gitlab-repositories-and-deploy.md`); в CI обязателен `.fork_guard`, чтобы форк не собирал общий образ и не деплоил. Production-деплой — отдельный manual job только из upstream `main`. **Гринфилд:** пока стек не выбран (`speckit-plan`), гейты `check`/`test` не должны падать — гейтируй их `rules: exists` на `scripts/ci/*.sh` (зелёно, пока скрипта нет; блокирующими станут, когда `/speckit-plan` их создаст; см. `docs/process/testing-baseline.md`, раздел «Гринфилд»). В зависимости от значения поля «Контур развёртывания» из контекста:
    - **внутренний:** используй `templates/service-int-runner/gitlab-ci.yml` и `templates/service-int-runner/docker-compose.yml` как основу. Не добавляй `docker:27-dind`, `push` job, registry login и ссылки на `CI_REGISTRY_IMAGE`: в этом контуре образ собирается и запускается в локальном Docker daemon хоста раннера. Проверь, что все job'ы наследуют `tags: [int_service]`, а обязательные переменные (`PUBLIC_BASE_DOMAIN` и секреты проекта из `docs/deployment-profile.md`) проверяются fail-fast до `docker compose up`.
    - **внешний:** используй `templates/service-python/`, `templates/service-react/` или `templates/service-next/` как есть: Docker build через DinD, runtime smoke test, push в GitLab Container Registry, deploy по SSH. Не добавляй `tags: [int_service]`, если нет отдельного требования.
    - Для Next.js обязательно используй standalone runtime на `8080`: `ENV NODE_ENV=production HOSTNAME=0.0.0.0 PORT=8080`, `EXPOSE 8080`, `HEALTHCHECK` на `http://127.0.0.1:8080/healthz`, `CMD ["node", "apps/web/server.js"]`. Добавь настоящий route handler `apps/web/src/app/healthz/route.ts`; rewrite не считается health endpoint.
    - Не запускай миграции, seed или import в `CMD` основного app-контейнера. Если проекту нужны миграции — вынеси их в отдельный init job/container.
10. Не добавляй токены, пароли, ключи и фиктивные секреты в репозиторий.
11. Если данных не хватает, явно пометь TODO и перечисли их в конце ответа.
12. Обязательно создай и заполни `docs/service-catalog-entry.yml` по шаблону: технические поля (`capabilities`, `keywords`, `tags`, `dependencies`, `repository`, endpoints) и бизнес-смысл (`description`, `business_value`, `audience`, `use_cases`, `functional_scope`, `out_of_scope`, `owner`, ссылки на spec/контракт). Не оставляй эти поля пустыми без явного TODO.
13. Не изменяй настройки MCP самостоятельно. Если MCP-серверы уже настроены, используй утверждённую конфигурацию корпоративного архитектора ПО:
    - GitLab MCP: `http://10.0.3.71:8990/mcp`
    - Service Catalog MCP: `http://10.0.3.71:8991/mcp`
14. До этапа ревью всё должно запускаться локально в Docker у пользователя:
    - `Dockerfile` — сборка сервиса под выбранный стек.
    - `docker-compose.dev.yml` — сервис приложения и только те БД/зависимости, которые указаны в контексте выше или в `project-profile.md`. По умолчанию compose не содержит БД.
    - `.env.example` — без реальных значений.
    - команды локального запуска/проверки — в README или файле инструкций агента.
15. Локальные команды (тесты, линтеры, сборка) запускаются предпочтительно внутри контейнера (`docker compose run --rm app …`), но запуск на хосте допустим, если зависимости описаны в манифесте проекта (`requirements.txt`, `package.json`, `go.mod` и т.п.) и команда не требует глобальной установки пакетов. Запрещено: `npm install -g`, `pip install` без venv, `apt install`, `brew install`, `choco install` и аналоги.
16. На этапе ревью подготовь или донастрой скрипты для деплоя: CI job, compose-файл для целевой среды, переменные окружения без секретов и TODO по данным, которые должен предоставить человек или ИИ Архитектор.
17. CI для web-приложений обязан проверять реальный runtime-контейнер: `docker build --target runtime`, `docker run`, ожидание Docker health `healthy`, проверка `/healthz` через published smoke-port. После deploy job не должен останавливаться на `docker compose ps`: дождись Docker health основного контейнера и выведи состояние Traefik router через API, если он доступен.

## Обязательная структура

```text
README.md
AGENTS.md (+ .goosehints для goose; для Hermes — без .hermes.md, ≤ 20 000 символов)
docs/
  00-index.md
  project-profile.md
  deployment-profile.md
  service-catalog-entry.yml
  architecture-brief.md
ai/
  constraints.md
  allowed-tools.md
  self-checks.md
  output-format.md
  anti-patterns.md
  escalation-rules.md
src/                # весь прикладной исходный код; для монорепо — apps/<имя>/src/, services/<имя>/src/
tests/              # модульные и интеграционные тесты, отдельно от src/
.agents/            # goose и Hermes: skills/, agents/, plugins/ (аддендумы llm-repo-init-prompt-goose.md, llm-repo-init-prompt-hermes.md)
.hermes/            # Hermes: skills/ — гейт-скиллы speckit-verify, speckit-review

templates/
Dockerfile
docker-compose.dev.yml
.gitlab-ci.yml
CODEOWNERS
```

## Формат результата

В конце дай:
- короткое резюме;
- какой контур развёртывания (внутренний / внешний) был выбран и какие следствия видны в `.gitlab-ci.yml`: для внутреннего — `templates/service-int-runner`, `tags: [int_service]`, без registry/DinD/SSH; для внешнего — registry + SSH шаблон;
- какие remote настроены (`origin` = форк, `upstream` = общий боевой) и какие команды должен выполнить пользователь, чтобы запушить `main` и установить защиту `main` в upstream (`git push -u origin main`, ссылка/инструкция на установку protection rules в GitLab UI);
- какие команды пользователь должен запустить для первой задачи, чтобы войти в SDD-маршрут (например, скиллы `speckit-constitution` → `speckit-specify «...»` в goose; для Codex — открыть `templates/llm-task-prompt.md` и `templates/task-spec.md`);
- список созданных файлов;
- список того, что нужно заполнить человеку вручную;
- список рисков или недостающих данных;
- какие проверки ты выполнил.
