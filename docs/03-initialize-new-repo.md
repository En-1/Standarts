# Как инициализировать новый репозиторий

Этот сценарий рассчитан на одного человека или маленькую пару, которая запускает новый `web` или `backend` проект с помощью ИИ.

## Что подготовить заранее

- название проекта;
- короткое описание продукта;
- тип проекта: `web`, `backend`, `web + backend`, `mobile`, `integration`;
- где будет тестовый стенд;
- кто имеет право запускать прод-выкладку;
- нужна ли отдельная ветка `develop`.

## Пошагово

1. Создайте пустой репозиторий в GitLab.
2. Добавьте в него базовую структуру по [process/repository-standard.md](process/repository-standard.md).
3. Подключите шаблоны:
   - [templates/gitlab-ci.template.yml](../templates/gitlab-ci.template.yml)
   - [templates/CODEOWNERS.template](../templates/CODEOWNERS.template)
   - [templates/merge-request-template.md](../templates/merge-request-template.md)
4. Создайте обязательные документы:
   - `README.md`
   - `docs/00-index.md`
   - `docs/project-profile.md`
   - `docs/deployment-profile.md`
   - `ai/constraints.md`
   - `ai/self-checks.md`
5. Передайте LLM шаблон [templates/llm-repo-init-prompt.md](../templates/llm-repo-init-prompt.md).
6. После генерации проверьте:
   - ссылки открываются;
   - структура соответствует стандарту;
   - в репозитории нет токенов и секретов;
   - README читается без дополнительного контекста о проекте.

## Минимальная контрольная проверка

- [ ] В README понятно, что это за проект.
- [ ] Есть карта документов.
- [ ] Есть профиль проекта и профиль выкладки.
- [ ] Есть правила для LLM.
- [ ] Есть шаблоны для задач и релизов.
- [ ] Есть `.gitlab-ci.yml` и `CODEOWNERS`.
- [ ] Нет токенов и паролей в файлах репозитория.
