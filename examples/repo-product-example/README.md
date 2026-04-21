# Пример продуктового репозитория

```text
README.md
docs/
  00-index.md
  project-profile.md
  deployment-profile.md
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

Дополнения по типу проекта:
- `web`: `apps/web`, `packages/ui`, `tests/e2e`
- `backend`: `services/api`, `domain`, `contracts`, `migrations`
- `web + backend`: обе группы каталогов вместе
