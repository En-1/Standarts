# С чего начать

Этот документ помогает быстро выбрать следующий шаг без лишнего чтения.

## Если вы запускаете новый проект

1. Откройте [03-initialize-new-repo.md](03-initialize-new-repo.md).
2. Возьмите [templates/llm-repo-init-prompt.md](../templates/llm-repo-init-prompt.md).
3. Дайте его LLM-разработчику.
4. После результата проверьте структуру репозитория по [process/repository-standard.md](process/repository-standard.md).

## Если у вас новая задача

1. Заполните [templates/task-spec.md](../templates/task-spec.md).
2. Определите риск по [process/risk-classification.md](process/risk-classification.md).
3. Если риск средний или высокий, заполните еще [templates/implementation-plan.md](../templates/implementation-plan.md).
4. Перед передачей в работу сверяйтесь с [ai/self-checks.md](../ai/self-checks.md).

## Если LLM уже пишет код

1. Проверьте ограничения в [ai/constraints.md](../ai/constraints.md).
2. Проверьте разрешенные инструменты в [ai/allowed-tools.md](../ai/allowed-tools.md).
3. Задайте результат по [ai/output-format.md](../ai/output-format.md).
4. Держите рядом [04-control-tips.md](04-control-tips.md).

## Если нужно понять, как выкладывать

1. Откройте [process/gitlab-repositories-and-deploy.md](process/gitlab-repositories-and-deploy.md).
2. Потом откройте [playbooks/release-flow.md](playbooks/release-flow.md).
3. Перед выкладкой используйте [templates/release-readiness.md](../templates/release-readiness.md).

## Если хотите увидеть весь путь сразу

- [02-visual-map.md](02-visual-map.md)
- [process/delivery-lifecycle.md](process/delivery-lifecycle.md)

## Минимальный набор документов для работы

- `README.md`
- `docs/00-index.md`
- `docs/project-profile.md`
- `docs/deployment-profile.md`
- `templates/task-spec.md`
- `ai/constraints.md`
- `ai/self-checks.md`
- `.gitlab-ci.yml`
- `CODEOWNERS`
