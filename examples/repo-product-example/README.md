# Пример продуктового репозитория

```text
README.md
docs/
  00-index.md
  glossary-ru.md
  language-policy.md
  project-profile.md
  deployment-profile.md
  roadmap/
    README.md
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
  <change-id>/
    spec.md
    plan.md
    tasks.md
    checks.md
templates/
  task-spec.md
  adr-template.md
  implementation-plan.md
  review-checklist.md
  release-readiness.md
.gitlab-ci.yml
CODEOWNERS
```

Профильные надстройки:
- web: `apps/web`, `packages/ui`, `tests/e2e`, `public`
- mobile: `apps/mobile`, `android`, `ios`, `fastlane`
- backend: `services`, `domain`, `api`, `contracts`, `migrations`
- integration: `integrations`, `connectors`, `schemas`, `sandbox`, `fixtures`, `replay`
