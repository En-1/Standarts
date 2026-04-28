# Стандарт развёртывания малых сервисов

Документ фиксирует внутренний стандарт для сервисов, которые разрабатываются по SDD, хранятся в GitLab, собираются в Docker-образы и разворачиваются на production-сервер через `docker compose`.

Стандарт применим к небольшим сервисам: React SPA, Python API на FastAPI/Flask, интеграционные сервисы и фоновые обработчики. Для систем с отдельными требованиями к отказоустойчивости, масштабированию или regulated data архитектор утверждает отдельный профиль развёртывания.

## Термины RFC 2119

- **MUST / ОБЯЗАТЕЛЬНО** — требование обязательно для merge в `prod` и первого production-деплоя.
- **SHOULD / РЕКОМЕНДУЕТСЯ** — требование должно выполняться по умолчанию; отклонение фиксируется в `docs/deployment-profile.md`.
- **MAY / ДОПУСКАЕТСЯ** — разрешённый вариант, если он не нарушает обязательные требования.

## 1. Структура стандарта

1. Область применения и термины.
2. Целевая архитектура production-сервера.
3. Конвенции GitLab-репозитория и имени сервиса.
4. Требования к Dockerfile и runtime-контейнеру.
5. Требования к `docker-compose.yml`.
6. Требования к Traefik routing и TLS.
7. CI/CD pipeline для ветки `prod`.
8. Веточная модель и правила merge.
9. Секреты, переменные и доступы.
10. Наблюдаемость и эксплуатационные сигналы.
11. Онбординг нового сервиса.
12. Чек-лист code review.
13. Definition of Done для merge в `prod`.
14. Эталонные шаблоны файлов.

## 2. Целевая архитектура

![Архитектура развёртывания сервисов](../assets/service-deployment-architecture.svg)

Production-контур строится вокруг одного Docker-хоста:

- На production-сервере **MUST** быть установлен Docker Engine и Docker Compose plugin.
- На production-сервере **MUST** быть один входной reverse proxy — Traefik.
- Traefik **MUST** слушать `80` и `443` на хосте.
- Traefik и все прикладные сервисы **MUST** быть подключены к внешней docker-сети `web`.
- Прикладные сервисы **MUST NOT** публиковать порты на хост через `ports`.
- Прикладные сервисы **MUST** открывать внутренний порт только через `expose`.
- Маршрутизация **MUST** выполняться по hostname через Traefik labels.
- TLS **MUST** выпускаться и продлеваться централизованно через Traefik и Let's Encrypt.
- Wildcard-сертификат для `*.company.local` **SHOULD** быть единым для домена сервисов.
- Portainer **MAY** использоваться как UI для просмотра стэков, контейнеров и логов.

## 3. Конвенции репозитория и сервиса

- Имя GitLab-репозитория **MUST** совпадать с техническим именем сервиса.
- Техническое имя сервиса **MUST** совпадать с production-поддоменом.
- Каждый production-сервис **MUST** жить в отдельном GitLab-репозитории.
- Новый сервис **MUST** создаваться из template-репозитория или вручную приводиться к его структуре.
- В репозитории **MUST** быть `docs/service-catalog-entry.yml`.
- `docs/service-catalog-entry.yml` **MUST** описывать не только технические capabilities, но и бизнес-цель, ценность, аудиторию, сценарии использования и границы ответственности.
- В репозитории **MUST** быть `docs/deployment-profile.md` с production-hostname, owner, ресурсными лимитами, переменными, зависимостями и rollback-процедурой.

Пример конвенции:

| GitLab repo | Service name | Hostname |
|---|---|---|
| `orders-api` | `orders-api` | `orders-api.company.local` |
| `crm-spa` | `crm-spa` | `crm-spa.company.local` |

## 4. Требования к Dockerfile

- Dockerfile **MUST** быть multi-stage.
- Runtime-образ **MUST** содержать только необходимые файлы и runtime-зависимости.
- Dockerfile **MUST** задавать `HEALTHCHECK`.
- Healthcheck **MUST** проверять локальный HTTP endpoint контейнера.
- Контейнер **MUST** запускаться не от root, если базовый образ и приложение это позволяют.
- Сервис **SHOULD** отдавать `/healthz` и `/readyz`.
- Сервис **SHOULD** отдавать `/metrics` в Prometheus-формате.
- Образ **MUST NOT** содержать секреты, `.env`, SSH-ключи, GitLab tokens и приватные сертификаты.

## 5. Требования к docker-compose.yml

- Compose-файл **MUST** использовать image из GitLab Container Registry: `${CI_REGISTRY_IMAGE}:${CI_COMMIT_SHORT_SHA}`.
- Compose-файл **MUST** быть параметризован CI-переменными: `CI_REGISTRY_IMAGE`, `CI_COMMIT_SHORT_SHA`, `CI_PROJECT_NAME`.
- Сервис **MUST** иметь `restart: unless-stopped`.
- Сервис **MUST** подключаться к внешней сети `web`.
- Сервис **MUST NOT** содержать `ports`.
- Сервис **MUST** содержать `expose` с внутренним портом приложения.
- Сервис **MUST** задавать ресурсные ограничения `mem_limit` и `cpus`.
- Traefik labels **MUST** находиться в compose-файле сервиса.
- Секретные значения **MUST NOT** задаваться прямо в compose-файле; используются CI variables, `.env` на сервере или утверждённый secret manager.

## 6. Traefik routing и TLS

- Label `traefik.enable=true` **MUST** быть задан явно.
- Label `traefik.docker.network=web` **MUST** быть задан явно.
- Router rule **MUST** использовать hostname по конвенции: `Host(`${CI_PROJECT_NAME}.${PUBLIC_BASE_DOMAIN}`)`.
- Router **MUST** использовать entrypoint `websecure`.
- TLS **MUST** быть включён через `traefik.http.routers.<service>.tls=true`.
- Cert resolver **SHOULD** задаваться переменной `${TRAEFIK_CERT_RESOLVER}`.
- Redirect HTTP → HTTPS **SHOULD** настраиваться централизованно в Traefik, а не в каждом сервисе.

## 7. CI/CD pipeline

Pipeline для production **MUST** запускаться на push или merge в protected ветку `prod`.

Минимальный pipeline:

1. **build**:
   - установить зависимости;
   - выполнить линтер;
   - выполнить тесты;
   - выполнить `docker build`;
   - сохранить собранный image как artifact или использовать общий registry flow.
2. **push**:
   - залогиниться в GitLab Container Registry;
   - отправить image с тегами `${CI_COMMIT_SHORT_SHA}` и `latest`.
3. **deploy**:
   - подключиться по SSH к production-серверу;
   - создать директорию сервиса;
   - передать `docker-compose.yml`;
   - выполнить `docker compose pull`;
   - выполнить `docker compose up -d`;
   - вывести `docker compose ps` и последние логи.

Деплой-ключи, production-host и параметры домена **MUST** храниться в group-level CI variables как masked/protected.

Обязательные CI variables:

| Variable | Назначение |
|---|---|
| `PROD_HOST` | production-сервер |
| `PROD_USER` | пользователь SSH для деплоя |
| `PROD_SSH_PRIVATE_KEY` | приватный ключ деплоя |
| `PROD_DEPLOY_PATH` | базовая директория compose-файлов на сервере |
| `PUBLIC_BASE_DOMAIN` | базовый домен сервисов |
| `TRAEFIK_CERT_RESOLVER` | cert resolver Traefik |

## 8. Веточная модель

- `prod` **MUST** быть protected-веткой.
- Merge в `prod` **MUST** проходить только через MR.
- MR в `prod` **MUST** иметь обязательное review.
- `feature/*` **SHOULD** использоваться для рабочих веток.
- `staging` **MAY** использоваться для предпрод-проверки.
- Модель `feature/* → main → prod` **MAY** использоваться, если `main` является интеграционной веткой и это зафиксировано в `docs/project-profile.md`.
- Прямой push в `prod` **MUST NOT** быть разрешён.

## 9. Секреты и доступы

- Секреты **MUST NOT** храниться в репозитории открытым текстом.
- Секреты **MUST** храниться в group/project CI variables, SOPS или Vault.
- Production SSH key **MUST** быть protected и доступен только protected pipeline.
- Production deploy user **SHOULD** иметь минимальные права, достаточные для `docker compose pull/up/logs` в директории сервисов.
- Ротация ключей **SHOULD** быть описана в `docs/deployment-profile.md`.

## 10. Наблюдаемость

- Сервис **MUST** писать логи в `stdout/stderr`.
- Сервис **SHOULD** писать структурированные JSON-логи с полями `service`, `env`, `trace_id`, `level`, `msg`.
- Сервис **SHOULD** отдавать `/metrics` для Prometheus.
- Production-сервер **SHOULD** использовать Loki + Promtail + Grafana для логов.
- Production-сервер **SHOULD** использовать Prometheus для метрик Traefik и сервисов.
- Для каждого сервиса **SHOULD** быть ссылка на dashboard или инструкция проверки в `docs/deployment-profile.md`.
- Observability MCP **SHOULD** предоставлять read-only доступ к статусам, логам, метрикам и алертам для архитектора и ИИ-агента.
- GitLab MCP и Service Catalog MCP **SHOULD** использоваться для связи репозитория, MR, CI/CD, `docs/service-catalog-entry.yml` и бизнес-контекста сервиса.
- MCP-серверы **MUST NOT** разворачиваться внутри каждого сервиса; их настройка находится в зоне ответственности корпоративного архитектора ПО.

## 11. Сопутствующий стек

- **Portainer** — просмотр контейнеров, стэков и логов.
- **Loki + Promtail + Grafana** — централизованные логи и визуализация.
- **Prometheus** — метрики Traefik и сервисов.
- **SOPS или Vault** — управление секретами.
- **Renovate Bot** — обновление зависимостей и базовых образов через MR.

Эти компоненты **SHOULD** обслуживаться как общая инфраструктура, а не дублироваться внутри каждого сервиса.

## 12. Чек-лист code review

Используется в MR перед merge в `prod`.

### Репозиторий

- [ ] Имя репозитория совпадает с именем сервиса и поддоменом.
- [ ] Есть `README.md` с назначением сервиса и инструкцией локального запуска.
- [ ] Есть `docs/service-catalog-entry.yml`, заполненный технически и бизнесово.
- [ ] Есть `docs/deployment-profile.md`.
- [ ] Есть `CODEOWNERS`.

### Dockerfile

- [ ] Dockerfile multi-stage.
- [ ] Runtime-образ не содержит dev-зависимости и секреты.
- [ ] Есть `HEALTHCHECK`.
- [ ] Контейнер запускается не от root или зафиксировано обоснованное исключение.
- [ ] Указан корректный runtime-порт.

### Compose

- [ ] Используется `${CI_REGISTRY_IMAGE}:${CI_COMMIT_SHORT_SHA}`.
- [ ] Нет `ports`.
- [ ] Есть `expose`.
- [ ] Есть `restart: unless-stopped`.
- [ ] Есть `mem_limit` и `cpus`.
- [ ] Подключена внешняя сеть `web`.
- [ ] Есть Traefik labels для hostname, TLS и service port.

### CI/CD

- [ ] Pipeline запускается для protected ветки `prod`.
- [ ] Линтеры и тесты выполняются до push image.
- [ ] Image публикуется с тегами `${CI_COMMIT_SHORT_SHA}` и `latest`.
- [ ] Деплой выполняется по SSH через protected variables.
- [ ] В логах deploy job видны `docker compose pull`, `docker compose up -d`, `docker compose ps`.

### Наблюдаемость и эксплуатация

- [ ] `/healthz` отвечает штатно.
- [ ] `/readyz` проверяет критичные зависимости или зафиксировано исключение.
- [ ] Логи пишутся в stdout/stderr.
- [ ] Ссылка на dashboard или процедура проверки указана в `deployment-profile`.
- [ ] Описан rollback.

## 13. Онбординг нового сервиса

1. Согласовать техническое имя сервиса: `repo = service = subdomain`.
2. Создать GitLab-репозиторий из template-репозитория.
3. Проверить protected ветку `prod` и правила MR.
4. Заполнить `README.md`: назначение, локальный запуск, владелец.
5. Заполнить `docs/service-catalog-entry.yml`: бизнес-цель, ценность, аудитория, capabilities, endpoints, dependencies.
6. Заполнить `docs/deployment-profile.md`: hostname, ресурсы, переменные, секреты, rollback, наблюдаемость.
7. Выбрать профиль сервиса: React SPA, Python API или другой.
8. Скопировать эталонные файлы из `templates/service-react` или `templates/service-python`.
9. Настроить `Dockerfile`, порт приложения и health endpoint.
10. Настроить `docker-compose.yml`: image, expose, labels, ресурсы, сеть `web`.
11. Настроить `.gitlab-ci.yml` и group-level CI variables.
12. Создать feature-ветку и первый MR.
13. Дождаться успешного pipeline: lint, test, docker build, image push.
14. Выполнить merge в protected `prod` после review.
15. Проверить deploy job, Traefik route, `/healthz`, логи и dashboard.
16. Зафиксировать первый production URL в `README.md` и `docs/service-catalog-entry.yml`.

## 14. Definition of Done для merge в prod

MR допускается к merge в `prod`, если выполнены условия:

- [ ] Бизнес-назначение изменения понятно из MR.
- [ ] Есть связанная задача или решение владельца продукта.
- [ ] Code review выполнен владельцем или назначенным reviewer.
- [ ] CI зелёный: lint, tests, docker build.
- [ ] Dockerfile и compose соответствуют этому стандарту.
- [ ] Секреты не попали в репозиторий.
- [ ] `docs/service-catalog-entry.yml` актуален, если изменились capabilities, endpoints, dependencies или бизнес-назначение.
- [ ] `docs/deployment-profile.md` актуален, если изменились ресурсы, hostname, переменные, секреты или rollback.
- [ ] Rollback понятен и выполним.
- [ ] После deploy известно, какие URL, healthcheck, логи и метрики проверять.

## 15. Эталонные файлы

React SPA:

- [Dockerfile](../../templates/service-react/Dockerfile)
- [docker-compose.yml](../../templates/service-react/docker-compose.yml)
- [.gitlab-ci.yml](../../templates/service-react/gitlab-ci.yml)

Python API:

- [Dockerfile](../../templates/service-python/Dockerfile)
- [docker-compose.yml](../../templates/service-python/docker-compose.yml)
- [.gitlab-ci.yml](../../templates/service-python/gitlab-ci.yml)
