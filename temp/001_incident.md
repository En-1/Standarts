# Постмортем: ошибки CI/CD деплоя Portal Traide Gold

**Период инцидентов:** 2026-05-08 — 2026-05-13.
**Окно:** переход репозитория на корпоративный стандарт + первая прод-выкладка на хост `int-service-10.0.3.61` через автогенерируемый GitLab-пайплайн.
**Автор сводки:** v.belyakov + Claude Code, итеративно по ходу инцидентов.
**Назначение документа:** база для дальнейшего анализа причин (root cause analysis), выявления системных паттернов и формирования рекомендаций по предотвращению.

## Общая картина

При первом прогоне пайплайна, оформленного по корпоративному стандарту (см. `transaction-calculator` как референс), цепочка `prepare → check → test → build → deploy_prod → observe` падала **шесть раз подряд** на разных стадиях. Каждое падение давало уникальную ошибку; ни одна не повторилась. К 2026-05-13 пайплайн доходит до `deploy_prod` и должен (после merge ветки `feature/008-deploy-prod-self-cleanup`) развернуть сервис до конца.

Все инциденты возникли **до того, как Traefik увидел контейнер**. Прикладной код Next.js + Prisma ни разу не падал — только инфраструктура и конфигурация.

## Хронология инцидентов

Под каждым инцидентом: симптом из лога, корневая причина, что исправили, в каком коммите, и какой урок из него уже формализован.

### Инцидент №1 — YAML parser error на `test:script`

- **Дата:** 2026-05-08.
- **Стадия пайплайна:** **до запуска**, на этапе валидации `.gitlab-ci.yml` сервером GitLab.
- **Симптом:**
  ```
  Unable to run pipeline
  jobs:test:script config should be a string or a nested array of strings up to 10 levels deep
  ```
- **Корневая причина:** строка `- echo "TODO: добавить unit/integration тесты..."` в `script:` была plain-scalar в YAML. Внутри plain-scalar последовательность `: ` (двоеточие + пробел) зарезервирована как разделитель `key: value` для mapping. Парсер пытался прочитать `echo "TODO` как ключ и `добавить ...` как значение — результат не строка, а malformed mapping, и `script:` переставал быть валидным массивом.
- **Что не сработало:** локальная читаемость YAML обманчива — кавычки `"..."` внутри plain-scalar **не** работают как YAML-кавычки; они работают только если стоят с самого начала value.
- **Фикс:** обернуть проблемные строки в YAML single-quoted scalar `'echo "TODO: ..."'`. Single-quote в YAML делает содержимое полностью буквальным; двойные кавычки внутри сохраняются как shell-кавычки.
- **Коммит:** `6e87d51` — `fix(ci): quote echo placeholders to make YAML script lists valid` (MR в `develop`).
- **Урок:** на ревью CI-конфигов всегда смотреть, нет ли `: ` внутри plain-scalar; в IDE-плагинах для YAML обычно есть линтер, но GitLab CI Lint API эту ошибку показывает раньше — её стоит запускать локально перед push'ем для всех нетривиальных правок `.gitlab-ci.yml`.

### Инцидент №2 — `invalid tag ":sha"` (отсутствует Container Registry)

- **Дата:** 2026-05-08.
- **Стадия пайплайна:** `build` (после успешных prepare/check/test).
- **Симптом:**
  ```
  docker build --pull --target runner -t "$IMAGE_TAG" .
  ERROR: invalid tag ":6e87d517": invalid reference format
  ```
- **Корневая причина:** переменная `IMAGE_TAG: ${CI_REGISTRY_IMAGE}:${CI_COMMIT_SHORT_SHA}` зависит от предопределённой GitLab-переменной `CI_REGISTRY_IMAGE`. Она устанавливается **только если** Container Registry **включён** в проекте (Settings → General → Visibility → Container Registry). На `gitlab.karatov.co` Registry либо отключён на уровне инстанса, либо отключён в проекте. `CI_REGISTRY_IMAGE` оказался пуст, тег превратился в `:6e87d517`, docker отказался принимать его как имя образа.
- **Что не сработало:** изначальный пайплайн скопирован из `templates/service-react/gitlab-ci.yml` стандарта, который **предполагает** включённый Container Registry. В нашем инстансе это допущение не выполнялось — а пайплайн молча подставил пустую строку вместо явной ошибки.
- **Фикс v1 (`b99dcf6`):** оборачиваем `build` в защиту от отсутствия Registry — fallback на локальный тег `local/${CI_PROJECT_NAME}:${SHA}`. push/deploy job'ы получают rule `if: $CI_REGISTRY_IMAGE` — при отсутствии Registry они skip'аются.
- **Фикс v2 (`73d6514` в составе feature/006):** переход на модель `int_service`-раннера по образцу `transaction-calculator`. Registry больше не нужен принципиально: раннер одновременно собирает образ и хостит prod, образ остаётся в локальном docker daemon. Все ссылки на `CI_REGISTRY_IMAGE` удалены.
- **Урок:** прежде чем копировать пайплайн из шаблона, проверить, какие предопределённые GitLab-переменные он использует, и **отдельно подтвердить**, что на инстансе они доступны. Для self-hosted инсталляций Container Registry, GitLab Pages, Container Scanning и подобные фичи часто выключены.

### Инцидент №3 — `network gitlab-ci-net not found` (выбран не тот runner)

- **Дата:** 2026-05-08, после первой попытки запустить пайплайн с тегом раннера не указанным.
- **Стадия пайплайна:** **до запуска script**, на этапе подготовки контейнера job'а.
- **Симптом:**
  ```
  Preparing environment
  ERROR: Container "..." not found or removed. Will retry...
  ERROR: Job failed (system failure): prepare environment:
    Error response from daemon: failed to set up container networking:
    network gitlab-ci-net not found
  ```
- **Корневая причина:** при отсутствии `tags:` GitLab выбрал случайный runner `srv_ubuntu`, у которого в `/etc/gitlab-runner/config.toml` прописан `network_mode = "gitlab-ci-net"` (или эквивалент). Docker-сети с таким именем на хосте `srv_ubuntu` не существует, runner-демон не мог поднять контейнер для job'а.
- **Что не сработало:** концепт «raw runners pool» без явного выбора через `tags`. На общем GitLab может быть несколько registered runners с разными конфигурациями, и не все совместимы с любым job'ом.
- **Фикс (`73d6514` в составе feature/006):** добавлен глобальный `default.tags: [int_service]` — все job'ы привязаны к раннеру `int-service-10.0.3.61`. Это соответствует корпоративной модели (раннер `int_service` строит и хостит).
- **Урок:** в self-hosted GitLab с несколькими runners **всегда** указывать `tags:` явно. Без них pipeline идёт на любой подходящий runner, и его конфигурация (docker network, executor, путь, права) может не совпасть с тем, на что рассчитан пайплайн.

### Инцидент №4 — `413 Request Entity Too Large` на uploading artifacts

- **Дата:** 2026-05-09.
- **Стадия пайплайна:** `prepare` (после успешного `npm ci` + `npx prisma generate`).
- **Симптом:**
  ```
  Uploading artifacts...
  node_modules/: found 17504 matching artifact files and directories
  ERROR: Uploading artifacts as "archive" to coordinator...
    413 Request Entity Too Large
  FATAL: too large
  ```
- **Корневая причина:** в стадии `prepare` `node_modules/` был объявлен как artifact и заливался в GitLab координатор для передачи в `check`/`test`. На нашем стеке (Next.js 16 + Prisma + Sharp + Leaflet + React 19 + Tailwind) `node_modules` содержит ~17 тыс. файлов и весит несколько сотен мегабайт — превышает лимит координатора self-hosted GitLab (по умолчанию ~100 МБ).
- **Что не сработало:** в референсном `transaction-calculator` artifact `node_modules/` работает, потому что у них зависимостей кратно меньше. Прямое копирование шаблона без учёта своего масштаба зависимостей.
- **Фикс (`9c34aa9`):** убран `artifacts:` блок из `prepare`. `node_modules/` передаётся между job'ами через **кэш** (`cache:` директива в `.node_template`), который хранится **локально** на хосте `int_service`-раннера. Раз все job'ы идут на одном раннере, локальный кэш достаточен. Координатор больше не участвует.
- **Урок:** на больших Node-проектах не заливать `node_modules` как artifact. Использовать `cache:` (особенно эффективно, когда все job'ы на одном runner-хосте). Альтернатива — собирать всё в один Docker-образ через `build:` стадию, без передачи `node_modules` между job'ами.

### Инцидент №5 — Postgres unhealthy / пустые CI/CD переменные

- **Дата:** 2026-05-12.
- **Стадия пайплайна:** `deploy_prod` (первый успешный заход в эту стадию).
- **Симптом:**
  ```
  docker compose up -d --force-recreate --remove-orphans
  warning: The "POSTGRES_USER" variable is not set. Defaulting to a blank string.
  warning: The "POSTGRES_PASSWORD" variable is not set. ...
  warning: The "POSTGRES_DB" variable is not set. ...
  warning: The "ADMIN_PASS_B64" variable is not set. ...
  warning: The "TRAEFIK_CERT_RESOLVER" variable is not set. ...
  ... (17 warnings всего)
  Container portal-traide-gold-postgres  Error
  dependency failed to start: container portal-traide-gold-postgres is unhealthy
  ```
- **Корневая причина (двусоставная):**
  1. **CI/CD variables в проекте ни одной не было заведено.** Pipeline команда `export POSTGRES_USER POSTGRES_PASSWORD ...` — это не «получи и присвой», а «экспортируй уже существующее». Если переменная не задана в среде CI, `export VAR` — no-op, переменная остаётся `undefined`/пустой строкой.
  2. **Compose-файл подставлял `${VAR}` без `:?` или `:-` дефолта.** Получив пустые строки, compose молча передал `POSTGRES_PASSWORD=` в контейнер. Postgres-образ обязательно требует непустой `POSTGRES_PASSWORD` (или `POSTGRES_HOST_AUTH_METHOD=trust`) — отказался стартовать, healthcheck `pg_isready -U "" -d ""` не прошёл, healthcheck-зависимости (`migrate`, `web`) не запустились.
- **Что не сработало:** доверие к тому, что «секреты будут заданы перед прод-выкладкой». Не было явной валидации с понятным сообщением об ошибке — pipeline ушёл в стадию docker pull (минута ожидания) и упал глубоко в healthcheck, что путало диагностику.
- **Фикс v1 (`a1a66be` в составе feature/007):**
  - `deploy/docker-compose.yml`: захардкожены POSTGRES_USER/PASSWORD/DB (Postgres на internal docker-сети, наружу не выставлен — security theater хранить эти креды как secret в GitLab).
  - `.gitlab-ci.yml`: fail-fast guard через `${VAR:?msg}` — pipeline падает на первой секунде с понятным сообщением, если обязательная переменная не задана.
- **Фикс v2 (`63cc950` в составе feature/007):** консолидация compose-файлов (всё в `docker-compose.yml` в корне, удалены `deploy/` и `docker-compose.dev.yml`); удалены TELEGRAM_BOT_TOKEN и TELEGRAM_CHAT_ID (переход на email запланирован в `specs/005`); задокументировано, где получить YANDEX_GEOCODER_API_KEY.
- **Фикс v3 (`3d19760` в составе feature/007):** по архитектурному ревью MR #7 — `TRAEFIK_CERT_RESOLVER` оставлен опциональной переменной с дефолтом `letsencrypt` через `${VAR:-letsencrypt}` (Configuration as Code).
- **Урок:**
  1. Не выносить в CI/CD variables всё подряд — только то, что реально меняется между средами/инсталляциями. Внутренние креды compose-stack'а (БД на internal-сети) можно зашивать.
  2. Любая переменная, без которой стадия упадёт — должна быть проверена через fail-fast guard с человекочитаемым сообщением.
  3. Любая переменная с разумным дефолтом — должна иметь `${VAR:-default}` подстановку, чтобы не падать при отсутствии (и не давать confusion-warning'ам).

### Инцидент №6 — `container name already in use` (зомби от прошлого деплоя)

- **Дата:** 2026-05-13.
- **Стадия пайплайна:** `deploy_prod` (после fix-ов из инцидента №5).
- **Симптом:**
  ```
  $ docker compose up -d --force-recreate --remove-orphans
  Container portal-traide-gold-postgres  Creating
  Error response from daemon: Conflict. The container name "/portal-traide-gold-postgres"
    is already in use by container "41cf50557c60..."
  ```
- **Корневая причина:** между фиксами инцидента №5 произошла консолидация compose-файлов. Старый pipeline (до merge feature/007) делал `cd deploy && docker compose up`, и compose-проект назывался `deploy`. Новый pipeline делает `docker compose up` из корня репозитория — compose-проект называется по имени директории. Это **разные** compose-проекты с точки зрения docker compose. Контейнеры с фиксированным `container_name: ${CI_PROJECT_NAME}-postgres` остались на хосте под управлением старого compose-проекта `deploy` (упавшие, но не удалённые). Новый compose-проект пытается создать контейнер с тем же `container_name` — docker daemon видит дубликат и блокирует. `--force-recreate` тут не помогает: он сносит только **свои** контейнеры (с label `com.docker.compose.project=<новый-проект>`), а не чужие с тем же именем.
- **Что не сработало:** при рефакторинге путей compose оставили зомби-контейнеры от старого проекта. На хосте они выглядели как `Exited` контейнеры, но docker всё равно резервировал их имена.
- **Фикс (`ea3b187` в составе feature/008):** перед `docker compose up` добавлена идемпотентная команда:
  ```bash
  docker rm -f "${CI_PROJECT_NAME}" "${CI_PROJECT_NAME}-migrate" "${CI_PROJECT_NAME}-postgres" 2>/dev/null || true
  ```
  Имена жёстко известны из `container_name:` в compose. Отсутствующие контейнеры команда пропускает. Это самолечение от любых будущих ситуаций с конфликтом имён (смена директории compose, ручной `docker run`, и т.п.).
- **Урок:** при использовании `container_name:` в compose теряется автоматическая изоляция между compose-проектами по namespace. Любой рефакторинг, меняющий compose-context (директорию запуска, имя проекта), оставляет зомби. Защищаться можно либо явным cleanup перед `up`, либо отказом от `container_name:` (тогда compose сам присваивает `<project>-<service>-<idx>` и конфликтов не бывает).

## Системные паттерны

Глядя на шесть разных ошибок, видны три повторяющиеся системные причины:

### Паттерн 1 — «Шаблон сработал у соседа, значит сработает у меня»

Инциденты №2, №3, №4 — все следствие копирования шаблона `gitlab-ci.yml` без проверки контекста.

| Что отсутствовало | Симптом |
|---|---|
| Включённый Container Registry | invalid tag `:sha` |
| Указанные `tags:` для нужного runner'а | network not found |
| Малое количество зависимостей | 413 too large на artifact |

**Рекомендация:** при заведении нового CI завести в проекте `.gitlab-ci.yml` review-checklist (можно как ADR или короткий пункт в `docs/process/`):

- Проверить, что все предопределённые GitLab-переменные, которые используются (`CI_REGISTRY_IMAGE`, `CI_REGISTRY_USER`, `CI_PAGES_URL`, ...) реально установлены на текущем инстансе. Запустить тестовый `echo` job, который их печатает.
- Проверить, что выбранный runner совпадает с целевым (через `tags:` + проверка `gitlab-runner list` админом).
- Прикинуть размер артефактов и оценить, не превысят ли лимит координатора.

### Паттерн 2 — «Молчаливый дефолт скрывает ошибку»

Инциденты №2 (пустой `CI_REGISTRY_IMAGE` → невалидный тег), №5 (пустые env → постгрес без пароля) — это случаи, когда отсутствие значения тихо подставило пустую строку вместо явной ошибки. Глубокий лог разбора симптомов вместо короткого «вот эта переменная не задана».

**Рекомендация:**

- Все обязательные переменные в `deploy_prod` валидировать через `: "${VAR:?message}"` в начале script. Это уже сделано для `PUBLIC_BASE_DOMAIN` и `ADMIN_PASS_B64`.
- В compose использовать `${VAR:?error}` только для тех, что реально критичны на этапе compose-substitution (если они там окажутся пустыми и сервис ляжет). Для опциональных — `${VAR:-default}`.
- Не хранить как secret то, что не требует защиты на текущей угрозовой модели (Postgres-креды на internal-сети).

### Паттерн 3 — «Stateful host без чистки»

Инцидент №6 — следствие того, что хост раннера хранит состояние между job'ами (docker daemon с контейнерами, volumes, networks). Любой рефакторинг pipeline, меняющий способ обращения к этому состоянию (compose-проект, container_name), оставляет зомби.

**Рекомендация:**

- `int_service`-раннер по природе stateful (это feature, не bug — образы кешируются, deploy быстрый). Принять это и встроить self-cleanup в начало job'а — что и сделано в #6.
- Альтернатива (на будущее, если зомби станут проблемой): отказаться от `container_name:` и `external network web` в пользу автогенерируемых имён. Traefik работает по labels, container_name'у не критичен.
- Раз в N времени выполнять на хосте раннера `docker system prune` (с осторожностью, чтобы не снести нужное) — добавить в operations runbook.

## Сводная таблица фиксов

| № | Дата | Стадия | Симптом | Корневая причина | Фикс (коммит) | MR |
|---|---|---|---|---|---|---|
| 1 | 05-08 | YAML lint | jobs:test:script not a string | `: ` в plain scalar | `6e87d51` | в develop |
| 2 | 05-08 | build | invalid tag `:sha` | `CI_REGISTRY_IMAGE` пустой | `b99dcf6` → `73d6514` (feature/006) | в main |
| 3 | 05-08 | prepare env | network `gitlab-ci-net` not found | случайный runner без `tags:` | `73d6514` (feature/006) | в main |
| 4 | 05-09 | prepare | 413 на artifact node_modules | объём зависимостей | `9c34aa9` | в main |
| 5 | 05-12 | deploy_prod | postgres unhealthy | пустые CI variables | `a1a66be` + `63cc950` + `3d19760` (feature/007) | в main |
| 6 | 05-13 | deploy_prod | container name already in use | зомби от старого compose-проекта | `ea3b187` (feature/008) | open |

## Что осталось проверить после merge feature/008

- [ ] Pipeline на `main` доходит до `deploy_prod`, который чистит зомби и поднимает свежий стек.
- [ ] `migrate` контейнер применяет миграции Prisma (5 шт.) и завершается.
- [ ] `web` контейнер стартует, в логах виден успешный bootstrap Next.js 16.
- [ ] Traefik подхватывает контейнер по labels — `https://portal-traide-gold.<PUBLIC_BASE_DOMAIN>/gold` отвечает 200.
- [ ] `observe` стадия проходит smoke-проверку `curl`.
- [ ] На хосте раннера старые volume'ы от инцидентов №5/№6 (`deploy_pg_data`, `deploy_uploads`) убраны вручную или будут убраны через `docker volume prune` — это уже uptime cosmetics.

## Открытые вопросы / темы для следующего раунда

1. **Где взять `PUBLIC_BASE_DOMAIN` и `ADMIN_PASS_B64` для prod?** Эти две переменные сейчас единственные обязательные. Нужно подтвердить, что они заведены в GitLab CI/CD Variables с правильными значениями и галкой Protect.
2. **Health-эндпоинты `/healthz`, `/readyz`.** Сейчас Traefik не имеет надёжного индикатора готовности web — `observe` стадия делает curl `/gold`, который зависит от Postgres connection. После реализации spec 003 (REQ-8) — переключить smoke на `/healthz`.
3. **Резервное копирование `pg_data` volume.** До сих пор не настроено; при первом инциденте с данными потеряем заявки клиентов. Кандидат на отдельную фичу — `specs/00X-pg-backup`.
4. **Ротация секретов.** `ADMIN_PASS_B64` пока не имеет описанной процедуры ротации. После реализации spec 002 (audit log + rate-limit) — выработать SOP.
5. **Чистка orphan volume'ов** (`deploy_pg_data`, `deploy_uploads`, сеть `deploy_internal`) от прошлых неудачных деплоев. Не блокирует, но захламляет хост.
6. **Веточная модель `main + develop`** на деле не соблюдается: feature-ветки сливаются прямо в `main`, `develop` стоит на старом коммите. Либо задокументировать осознанный переход на trunk-based + feature, либо оживить `develop` через регулярные `main → develop` merge'и.

## Ссылки

- Истории коммитов: `git log --oneline 09f0638..main`
- Сравнение начала и текущего состояния CI: `git diff 09f0638..main -- .gitlab-ci.yml`
- Спека на скрытый вход в админку: [../../specs/002-admin-hidden-and-hardened/spec.md](../../specs/002-admin-hidden-and-hardened/spec.md)
- Спека на базовую безопасность (включая health-эндпоинты): [../../specs/003-public-security-baseline/spec.md](../../specs/003-public-security-baseline/spec.md)
- Спека на email вместо Telegram: [../../specs/005-email-feedback-channel/spec.md](../../specs/005-email-feedback-channel/spec.md)
- Профиль развёртывания: [../deployment-profile.md](../deployment-profile.md)
- Архитектурный brief: [../architecture-brief.md](../architecture-brief.md)
