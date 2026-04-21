# Стандарт продуктового репозитория

## Назначение

Зафиксировать обязательный каркас продуктового репозитория, чтобы у людей и LLM-агентов был одинаковый порядок чтения, работы и проверки.

## Владелец

`DevOps Lead` совместно с `Tech Writer`

## Статус

Действует

## Область действия

Все продуктовые репозитории, создаваемые по корпоративному стандарту.

## Входы

- тип приложения;
- шаблон репозитория;
- требования GitLab;
- правила для LLM-агентов.

## Выходы

- единая структура каталогов;
- обязательные документы;
- профильные надстройки по типам приложений.

## Базовый каркас

```text
README.md
docs/
  00-index.md
  glossary-ru.md
  language-policy.md
  project-profile.md
  deployment-profile.md
  roadmap/
  decisions/
  memory/
  discussions/
  runbooks/
ai/
  self-checks.md
  constraints.md
  allowed-tools.md
  output-format.md
  anti-patterns.md
  escalation-rules.md
specs/
templates/
.gitlab-ci.yml
CODEOWNERS
```

## Профильные надстройки

### Web

```text
apps/web/
packages/ui/
tests/e2e/
public/
docs/web-profile.md
```

### Mobile

```text
apps/mobile/
android/
ios/
fastlane/
release-notes/
docs/mobile-profile.md
```

### Backend

```text
services/
domain/
api/
contracts/
migrations/
docs/backend-profile.md
```

### Integration

```text
integrations/
connectors/
schemas/
sandbox/
fixtures/
replay/
docs/integration-profile.md
```

## Правила

- Новый репозиторий создается только по шаблону.
- `project-profile.md` определяет, какие профильные каталоги обязательны.
- Профиль приложения расширяет общий стандарт, но не отменяет его.
- Любое отклонение от каркаса должно быть зафиксировано отдельным решением.
