# Принципы ведения процесса и разработки

Свод правил, по которым ведём проекты с ИИ-агентами (обкатано на реальных проектах).

> **Это карта, а не норма.** Каждый пункт — одна-две строки сути и ссылка на нормативный источник.
> Нормативного текста здесь нет: если правило написано только тут, это дефект — правило переезжает
> в свой документ, а сюда остаётся строка. Правка правила должна затрагивать **один** файл.
>
> **Нормативные дома:** окна, мандат, гигиена контекста —
> [../../templates/agent-workflow.template.md](../../templates/agent-workflow.template.md) ·
> гейты (набор, цикл, вердикт) — [quality-gates.md](quality-gates.md) ·
> риск, маршрут, модель и эффорт — [risk-classification.md](risk-classification.md) ·
> контуры git и разрешения — [gitlab-repositories-and-deploy.md](gitlab-repositories-and-deploy.md).
>
> Проекты **ссылаются** на нормативные документы, а не копируют их.

## 1. Два контура (форк + upstream)
Работа в `main` личного форка (`origin`), частые коммиты. В общий upstream — при обновлении версии, через
MR, после гейтов. Форк не деплоит (`.fork_guard`). → [gitlab-repositories-and-deploy.md](gitlab-repositories-and-deploy.md).

## 2. Spec-Driven Development
Любая задача: `specify → clarify → plan → tasks → implement`; без spec/plan кодинга нет. spec-kit пиновать.
→ [skills-map.md](skills-map.md), запуск — [../03-initialize-new-repo.md](../03-initialize-new-repo.md).

## 3. Топология чатов
Три роли: **планирующий** (декомпозиция и роадмап), **фиче-чат** (одна фича end-to-end), **процессный**
(процессы, новые проекты, промпты). Чаты не делят память, поэтому состояние живёт в артефактах, а каждое
окно обязано закончиться артефактом.
→ [../../templates/agent-workflow.template.md](../../templates/agent-workflow.template.md),
[planning-handoff-template.md](../../templates/planning-handoff-template.md).

## 4. Роадмап как источник плана
Крупная задача → `docs/roadmap.md` (эпик → фичи, риск, статус, порядок, маршрут, состав пачки,
модель/эффорт). **Роадмап — документ планирующего чата; фиче-чат его не читает**: нужный контекст эпика
планирующий чат вносит в `task-spec` при постановке. При декомпозиции он обязан прочитать
`docs/backlog.md` и сказать, что взято, что осталось и почему.
→ [risk-classification.md](risk-classification.md) (маршрут и состав пачки),
[../../templates/agent-workflow.template.md](../../templates/agent-workflow.template.md) (входной набор).

## 5. Церемония по риску
Объём процесса — под риск: `[=]` поведение сохраняется, `[Δ]` меняет поведение, деньги или расчёт.
Уровень предлагает оркестратор, утверждает человек.
→ [risk-classification.md](risk-classification.md).

## 6. Модель и эффорт по риску (экономия)
Дорогая модель — только там, где решения и числа. Таблица соответствия «маршрут → модель/эффорт» —
[risk-classification.md](risk-classification.md); пиновка моделей агентам —
[../../agents/README.md](../../agents/README.md).

## 7. Заморозка поведения перед рефактором
В brownfield/расчётных проектах golden-master заводится **до** поведение-изменяющих правок. Числа ==
источник, бит-в-бит. → [testing-baseline.md](testing-baseline.md).

## 8. CI-гейты — сразу блокирующие
`check`/`test` блокирующие, без `allow_failure`-ramp; на гринфилде — `rules: exists` (зелёно до
`/speckit-plan`). → [testing-baseline.md](testing-baseline.md).

## 9. Хуки-энфорсмент
`guard-src` (правки `src/` только под активной задачей), `secret-scan` (нет секретов в репо), опционально
`posttool-check` (авто-проверки после появления тестов). → [../../hooks/README.md](../../hooks/README.md).

## 10. Секреты и MCP
Секреты — только env / CI variables, никогда в репо и не в чат. `.mcp.json` с кредами — в `.gitignore`
(предсуществующий файл `secret-scan` не ловит). MCP-конфиг задаёт архитектор.

## 11. Переиспользование и границы
Общий master-data / capability — отдельный сервис/проект, регистрируется в service-catalog (не дублировать;
БД/схема — контракт между проектами). → [service-discovery.md](service-discovery.md).

## 12. Бэкпорт и непрерывность
Доказавшие себя улучшения — в форк стандарта. Прерывания дёшевы: durable-состояние (стандарт/доки/память/
git), чаты ротируются. Ответственность человек/ИИ — [operating-model.md](operating-model.md).

## 13. Конечный цикл гейтов и закрытый мандат
Гейт — приёмка готового, а не поиск дефектов: цикл конечен, вердикт — закоммиченный файл, мандат окна
закрыт, найденное сверх уходит в бэклог.
→ [quality-gates.md](quality-gates.md) (цикл и вердикт),
[../../templates/agent-workflow.template.md](../../templates/agent-workflow.template.md) (мандат и бэклог).
