# Профиль развёртывания

Документ фиксирует, как именно выкладывается конкретный проект. Стандартные правила по средам — в [docs/process/environments.md](../docs/process/environments.md).

## Среды проекта

| Среда | Где размещена | Как запускается |
|---|---|---|
| `dev` | | `docker compose -f docker-compose.dev.yml up` |
| `test` | | |
| `prod` | | |

## База данных в `prod`

_Определяется индивидуально для этого проекта._

- Тип БД: _managed PostgreSQL / managed ClickHouse / отдельный сервер / комбинация_
- Хостинг / провайдер:
- Версия:
- Резервное копирование: _частота, место хранения, срок хранения_
- Доступ: _кто имеет доступ, через какие сети, с каких машин_
- Миграции: _как и кем применяются_

## Кто выполняет выкладку

- на `test`:
- на `prod`:

## Контур CI/CD

- Контур развёртывания: _внутренний co-located runner / внешний registry + SSH_
- GitLab Runner:
  - тег: _например, `int_service` для внутреннего контура_
  - executor:
  - docker socket доступен: _да / нет_
- Container Registry используется: _да / нет_
- SSH-деплой используется: _да / нет_

### Обязательные CI/CD variables

_Значения секретов не фиксируются в репозитории. Здесь перечисляется только имя переменной, среда и назначение._

| Variable | Среда | Обязательно | Назначение | Где задаётся |
|---|---|---|---|---|
| `PUBLIC_BASE_DOMAIN` | prod | да | базовый домен Traefik | GitLab CI/CD Variables |
| `TRAEFIK_CERT_RESOLVER` | prod | нет | cert resolver Traefik, default `letsencrypt` | GitLab CI/CD Variables |
| `PROD_HOST` | prod | только внешний контур | production host для SSH | GitLab CI/CD Variables |
| `PROD_USER` | prod | только внешний контур | SSH user для деплоя | GitLab CI/CD Variables |
| `PROD_SSH_PRIVATE_KEY` | prod | только внешний контур | приватный ключ деплоя, masked/protected | GitLab CI/CD Variables |
| `PROD_DEPLOY_PATH` | prod | только внешний контур | директория compose-файлов на сервере | GitLab CI/CD Variables |

## Кто подтверждает прод-выпуск

-

## Базовый порядок выпуска

1.
2.
3.

## План отката

-

## Наблюдаемость

_Правила и стандарты — в [docs/process/observability.md](../docs/process/observability.md). Здесь фиксируются конкретные ссылки и значения для этого проекта._

- Дашборд (общий шаблон + расширения):
- Источник метрик (`/metrics`):
- Формат логов и куда пишутся:
- Трейсинг (OTLP endpoint):
- Error tracker:
- Health-эндпоинты (`/healthz`, `/readyz`, `/version`):
- Runtime smoke в CI:
  - Docker target: `runtime`
  - Внутренний порт контейнера: _8080 / 8000 / 80 / другое_
  - `/healthz` проверяется внутри runtime-контейнера: _да / нет + причина_
  - Docker health ожидается до `healthy`: _да / нет + причина_
- Post-deploy checks:
  - Docker health основного контейнера ожидается до `healthy`: _да / нет + причина_
  - Traefik router проверяется через API: _да / нет + URL/причина_

## Алерты

| Название | Severity (`page` / `warning` / `info`) | Условие | Куда идёт | Runbook |
|---|---|---|---|---|
|  |  |  |  |  |

## SLO

| Объект измерения | Цель | Период | Owner | Запрос источника |
|---|---|---|---|---|
|  |  |  |  |  |

## Мониторинг и метрики после выпуска

- ключевые метрики:
- допустимый уровень ошибок:
- дашборд для проверки:
- критерии отката:

## Секреты

- где хранятся:
- кто имеет доступ:
- как ротируются:
