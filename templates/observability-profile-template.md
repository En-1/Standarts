# Профиль наблюдаемости

Документ фиксирует, какие сигналы отдаёт конкретный проект и где человек или ИИ-агент смотрит состояние сервиса. Общие правила — в `docs/process/observability.md`.

## Сервис

- Название:
- Окружения: `dev` / `test` / `prod`
- Владелец:

## Health endpoints

| Endpoint | Назначение | Что проверяет |
|---|---|---|
| `/healthz` | Liveness | Процесс запущен и отвечает |
| `/readyz` | Readiness | Сервис готов принимать трафик |
| `/version` | Версия | Commit SHA, tag, build time |

## Метрики

- Endpoint: `/metrics`
- Формат: Prometheus exposition
- Основные метрики:
  - request rate:
  - error rate:
  - latency p95/p99:
  - saturation:
  - domain/business metrics:

## Логи

- Формат: JSON в `stdout`/`stderr`
- Обязательные поля: `ts`, `level`, `service`, `env`, `trace_id`, `request_id`, `msg`
- Куда собираются:
- Где искать:

## Трейсы

- OpenTelemetry включён: да / нет
- OTLP endpoint:
- Где смотреть trace:
- Правило propagation: W3C trace-context

## Дашборды

- Основной дашборд:
- Дашборд релизной проверки:
- Панели, которые нужно смотреть после деплоя:

## Алерты

| Название | Severity | Условие | Канал | Runbook |
|---|---|---|---|---|
| service-down | page / warning | | | |
| high-error-rate | page / warning | | | |
| latency-breach | warning | | | |

## SLO

| Объект | Цель | Период | Источник данных |
|---|---|---|---|
|  |  |  |  |

## MCP наблюдаемости

- MCP server: `observability`
- URL:
- Доступ: read-only
- Разрешённые операции для агента:
  - `query_metrics`
  - `query_logs`
  - `get_trace`
  - `list_alerts`
  - `get_dashboard_link`

## Проверка перед релизом

- [ ] `/healthz` и `/readyz` отвечают на `test`.
- [ ] `/metrics` отдаёт данные.
- [ ] В логах есть `service`, `env`, `trace_id`.
- [ ] Trace виден для тестового запроса.
- [ ] Дашборд показывает новую версию.
- [ ] Нет новых алертов уровня `page` или `warning`.
