# Опенинг-промпт Ф1: канон под goose — окно 2 миграции (2026-10-13)

> Вход для нового окна goose. Писан при закрытии окна 1 мета-чата; решения — в
> `canon-change-2026-10-13.md` (приняты 1–5).

## Настройка окна

- Провайдер: **Z.AI Coding Plan**, модель **GLM-5.3**, уровень размышлений — **высокий**
  (окно канонных правок = акты суждения; окно короткое, даунгрейд не окупится).
- Модель выбирается на старте; внутри окна не меняется.
- Режим: autonomous (push в origin запрещён мандатом).
- Расширения: developer, memory, todo — больше не включать (<25 инструментов).

## Текст для вставки в первое сообщение нового окна

```text
Ты — фиче-чат задачи «Ф1: канон под goose» в проекте standarts; мандат выдан
мета-чатом (канон-чейндж 2026-10-13).
Рабочий каталог — репозиторий standarts. Фаза Ф1: канон узнаёт goose.

Вход (прочитай до работы, не пересказывай):
1. journal/openings/canon-change-2026-10-13.md — решения 1–5, фазы Ф0–Ф5, риски.
2. Память: категории migration-decisions, migration-roadmap, goose-concept-map, migration-risks.
3. Правимые документы: docs/process/model-and-effort.md, skills-map.md,
   risk-classification.md, agents/README.md; из templates/ — task-spec.md,
   phase-opening-prompt.md, planning-chat-prompt.md и llm-repo-init-prompt-codex.md
   (образец аддендума).

Мандат Ф1 (ветка goose-migration от main; без merge, без push):
1. docs/process/agent-platforms.md (новый): платформенная матрица «концепция →
   Claude Code / goose / Codex» + правило: канон пишет нейтральные имена (гейт verify,
   а не /speckit-verify), агентные детали — в аддендумах.
2. templates/llm-repo-init-prompt-goose.md (новый): по образцу codex-аддендума —
   AGENTS.md + .goosehints, .agents/{skills,agents,plugins}/, плагин хуков,
   MCP-расширения (GitLab 10.0.3.71:8990/mcp, Service Catalog :8991/mcp),
   провайдер zai_coding_plan (glm-5.3 / glm-5.3-flash).
3. docs/process/model-and-effort.md: семейства GLM-5.3 / GLM-5.3-Flash; уровень
   размышлений вместо эффорта (свойство сессии, задаётся на старте с моделью);
   переключение в goose — /model в сессии и model: у агента; прежние замеры пометить
   «замер на Claude (Sonnet/Opus 5.5)»; экономика — квота Coding Plan вместо
   5-часового лимита.
4. Вычистка эффорта и слэш-имён: risk-classification.md (колонка «модель/эффорт» →
   «модель/уровень размышлений»), templates/task-spec.md,
   templates/phase-opening-prompt.md, templates/planning-chat-prompt.md; имена гейтов
   в gitlab-repositories-and-deploy.md → нейтральные.
5. llm-remediate-standard-prompt.md → journal/ (исторический); нормализация кодировок
   CP1251 → UTF-8: docs/process/standard-copies.md, journal/meta-chat-handoff.md.
6. Зонд: какие уровни размышлений GLM-5.3 показывает goose при выборе модели —
   закрепить фактические названия в model-and-effort.md.

Границы: не трогай предметы Ф2–Ф5 (плагин хуков, права инструментов, MCP-конфигурация,
скиллы/рецепты, реестр копий, пилот План2027); не меняй агент-агностичное ядро
(delivery, gates, deploy, GitLab, security, testing); все правки — на ветке
goose-migration. Язык артефактов — русский, канонические имена — английские
(language-policy.md).

Экономия: точечное чтение (файлы целиком — только правимые); при контексте ~60% —
заморозка и ротация, мандат не дробится.

Закрытие окна: коммиты по пунктам мандата; статус Ф1 — в память (migration-roadmap);
заморозка + опенинг-промпт Ф2 тем же коммитом; финальный ответ: сделано / осталось /
открытые вопросы.
```
