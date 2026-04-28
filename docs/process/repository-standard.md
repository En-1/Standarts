# Стандарт продуктового репозитория

Этот каркас нужен, чтобы и человек, и LLM одинаково понимали, где что лежит.

## Базовая структура

```text
README.md
docs/
  00-index.md
  project-profile.md
  deployment-profile.md
  service-catalog-entry.yml
  runbooks/
ai/
  constraints.md
  allowed-tools.md
  self-checks.md
  output-format.md
  anti-patterns.md
  escalation-rules.md
specs/
templates/
.gitlab-ci.yml
CODEOWNERS
```

## Для web + backend проекта

Рекомендуемая структура:

```text
apps/
  web/
services/
  api/
packages/
  ui/
  shared/
tests/
  e2e/
  integration/
docs/
```

## Для backend-only проекта

```text
services/
  api/
domain/
contracts/
migrations/
tests/
docs/
```

## Что должно быть обязательно

- `README.md`
- `docs/project-profile.md`
- `docs/deployment-profile.md`
- `docs/service-catalog-entry.yml`

`docs/service-catalog-entry.yml` обязателен для любого проекта. Он должен быть заполнен как карточка сервиса для человека и агента: технические capabilities, dependencies, endpoints и tags дополняются бизнес-целями, ценностью, аудиторией, сценариями использования, функциональным охватом и явными границами ответственности.
- `ai/*`
- `templates/*`
- `.gitlab-ci.yml`
- `CODEOWNERS`

Для React SPA и Python API, которые разворачиваются на production Docker host через Traefik, дополнительно применяйте [service-deployment-standard.md](service-deployment-standard.md) и эталонные шаблоны:

- `templates/service-react/`
- `templates/service-python/`

## Что не стоит делать

- смешивать документы процесса и случайные заметки в корне;
- держать правила для ИИ только в чате;
- хранить токены и пароли в репозитории;
- делать такую структуру, которую нельзя объяснить новому человеку за 5 минут.
