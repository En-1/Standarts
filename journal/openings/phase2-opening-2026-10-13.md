# Заморозка Ф1 и опенинг-промпт Ф2: энфорсмент — окно 3 миграции (2026-10-13)

> Писан при закрытии окна Ф1 (фиче-чат «Канон под goose», мандат от мета-чата).
> Решения — `canon-change-2026-10-13.md`. Опенинг Ф1 — `phase1-opening-2026-10-13.md`.

## Добавление мета-чата (2026-10-13 13:50, после заморозки Ф1)

Закрыто до старта Ф2:

- **WIP «поправки владельца»** принят в канон (`e99bc1e`: discrepancy-triage §3 + строка
  risk-classification) с перештамповкой трёх остаточных Sonnet/Opus → GLM-5.3; stash@{0}
  уронен. `.gitignore`: +`.mcp.json`, +`.goose/` (`d4611ba`).
- **Диагноз MCP (по живой сессии мета-чата)**: расширение `mssql` (readerai3@POWERBIDB,
  master, SQL Server 2019) подключено через конфиг Desktop и **работает** (тест пройден).
  **`.mcp.json` goose не читает** — это формат Claude Code: записи `gitlab`,
  `service-catalog`, `mssql_src` из него в сессии отсутствуют. Регистрация серверов —
  штатно как extensions (Desktop → Settings → Extensions, remote/streamable HTTP). В п.3
  мандата Ф2 к GitLab и Service Catalog добавить `mssql_src` (fin_plan_ro@app_fin_plan_db,
  10.0.3.74); кастомные headers (X-SQL-*) у remote extensions не документированы —
  проверить по докам/зондом, при отсутствии — stdio-прокси или токен в URL (решение Ф2).
- **Провайдер** (вопрос 1): станция на `zai` (settings.json → recentModels). Переключение
  на `zai_coding_plan` — за владельцем: Desktop → Settings → Models → Z.AI Coding Plan →
  ввести ключ Coding Plan → выбрать glm-5.3 (или env `GOOSE_PROVIDER=zai_coding_plan`,
  `GOOSE_MODEL=glm-5.3`, `ZAI_CODING_PLAN_API_KEY` из защищённого источника). Ключ в чат
  не передавать. Битую запись `mcpservers` (вопрос 2) удалить при переключении.
- **Меню /model для GLM-5.3** (вопрос 3) — проверить при старте Ф2.
- **`.goose/`** (вопрос 4) — закрыт через .gitignore (`d4611ba`).
- **SQL-пароли открытым текстом** в `.mcp.json`: файл выведен из-под git; канон-цель —
  креды на стороне сервера/прокси (за владельцем, к Ф2/Ф5).

## Заморозка Ф1

**БАЗА:** `5cbc335` (main на старте окна). **Ветка:** `goose-migration` (merge и push — за
владельцем). **Диапазон инкремента:** `f2f94ef..HEAD` — 6 коммитов.

Сделано (пункт мандата → коммит):

1. **agent-platforms.md** — платформенная матрица «концепция → goose / Codex / Claude Code»,
   правило нейтральных имён (гейт `verify`, а не `/speckit-verify`), платформенные детали — в
   аддендумах; строка в `docs/00-index.md`.
2. **llm-repo-init-prompt-goose.md** — аддендум инициализации по образцу codex: `AGENTS.md` +
   `.goosehints`, `.agents/{skills,agents,plugins}/`, плагин хуков, MCP-расширения (GitLab
   `10.0.3.71:8990/mcp`, Service Catalog `:8991/mcp`), провайдер `zai_coding_plan`
   (`glm-5.3` / `glm-5.3-flash`); goose врезан в базовый `llm-repo-init-prompt.md`.
3. **model-and-effort.md** — семейства GLM-5.3 / GLM-5.3-Flash; уровень размышлений вместо
   эффорта (свойство сессии, на старте с моделью; `/model` в сессии, `model:` у агента);
   таблица соответствия «было (Claude) → стало (goose)»; экономика — квота Coding Plan вместо
   5-часового лимита; прежние замеры помечены «замер на Claude (Sonnet/Opus 5.5)».
4. **Вычистка эффорта и слэш-имён** — risk-classification (колонка «модель / уровень
   размышлений», ячейки GLM-5.3 · low/medium/high), task-spec, phase-opening-prompt,
   planning-chat-prompt; гейты в gitlab-repositories-and-deploy — нейтральные
   (`analyze`/`verify`/`review`); skills-map — имена скиллов без слэшей, пути `.agents/*`;
   agents/README — права нейтрально (Tool Permissions), модели glm.
5. **llm-remediate-standard-prompt.md** → `journal/` (исторический, с пометкой).
   **Кодировки:** `standard-copies.md` и `meta-chat-handoff.md` проверены побайтово — уже
   валидный UTF-8 без BOM, mojibake-паттернов и U+FFFD; конвертация не потребовалась
   (риск-память R9 устарела, снята).
6. **Зонд уровней размышлений** — закреплён в model-and-effort.md: шкала goose
   `off/low/medium/high/max`; селекторы в доках описаны для Muse Spark (меню «Select thinking
   effort» + глобальный `GOOSE_THINKING_EFFORT`) и Gemini 3 (`GEMINI3_THINKING_LEVEL`);
   **для GLM-5.3 селектора в доках нет** — уровень задаётся глобально `GOOSE_THINKING_EFFORT`
   (на станции стоит `high`); живое меню `/model` для GLM-5.3 не проверено (TUI) — остаточная
   неопределённость передана в Ф2.

Осталось (осознанно вне мандата Ф1, не блокирует Ф2):

- слэш-имена и `CLAUDE.md` в документах вне мандата: `02-visual-map.md`,
  `03-initialize-new-repo.md`, `mcp-installation.md`, `service-discovery.md`,
  `testing-baseline.md`, `development-principles.md`, `quality-gates.md` (ядро — не трогали по
  границе), слэш-шаги в README/AGENTS-разделах базового `llm-repo-init-prompt.md`; вычищать
  волной при бэкпорте Ф5 или отдельным канон-чейнджем;
- Claude-артефакты (`workstation-backup.md`, `backup-claude-workstation.ps1`,
  `hooks/settings.example.json`, `measure-*`, `llm-repo-init-prompt-claude.md`) — удаление на
  Ф5 после раскатки;
- `docs/process/standard-copies.md` не переразмечался под `.agents/*` — реестр копий и раскатка
  это предмет Ф5 (на Ф1–Ф3 агентные файлы в копиях помечаются «адаптация@SHA»).

Открытые вопросы (владельцу / в Ф2):

1. **Провайдер на рабочей станции — `zai`** (`ZAI_BASE_URL=…/api/anthropic`), а решение —
   `zai_coding_plan`. Переключить до Ф2 (config.yaml: `GOOSE_PROVIDER=zai_coding_plan`,
   `GOOSE_MODEL=glm-5.3`, ключ Coding Plan; убрать `ZAI_BASE_URL`).
2. **Битая запись `mcpservers`** в config.yaml (`uri: MSSQL-MCP` — placeholder, расширение
   падает на старте) и **SQL-пароли открытым текстом** в config.yaml — решить владельцу.
3. Живое меню `/model` для GLM-5.3 (есть ли селектор уровня) — глянуть в TUI при настройке Ф2.
4. `.goose/` (локальная память окна) не в `.gitignore` — добавить или игнорировать локально.

WIP мета-чата (фича «поправки владельца»: `discrepancy-triage.md` §3, строка в
`risk-classification.md`) на время окна был засташен и возвращён в рабочее дерево —
не закоммичен на ветке, принадлежит своему окну.

---

## Опенинг-промпт Ф2 (для нового окна)

### Настройка окна

- Провайдер: **Z.AI Coding Plan**, модель **GLM-5.3**, уровень размышлений — **высокий**
  (настройка энфорсмента и прав — акты суждения по деталям платформы; окно короткое).
- Модель на старте; внутри окна не меняется. Режим: autonomous. Push в origin запрещён.
- Расширения: developer, memory, todo — больше не включать (<25 инструментов).
- До старта: владелец переводит станцию на `zai_coding_plan` (см. открытый вопрос 1 заморозки).

### Текст для вставки в первое сообщение окна Ф2

```text
Ты — фиче-чат задачи «Ф2: энфорсмент под goose», мандат выдан мета-чатом
(канон-чейндж 2026-10-13). Рабочий каталог — репозиторий standarts.
Ветка goose-migration (продолжение), без merge, без push.

Вход (прочитай до работы, не пересказывай):
1. journal/openings/canon-change-2026-10-13.md — решения 1–5, фазы Ф0–Ф5, риски R1–R9.
2. journal/openings/phase2-opening-2026-10-13.md — заморозка Ф1 (сделано/осталось/вопросы).
3. Память: migration-roadmap, goose-concept-map, migration-risks.
4. docs/process/agent-platforms.md — платформенная матрица (хуки, права, MCP).
   hooks/README.md, agents/README.md, docs/process/mcp-installation.md.

Мандат Ф2 (критерий выхода: хуки работают на пилоте План2027, ложные
срабатывания замерены; выход — вердикт-файл):
1. Плагин standards-hooks в каноне: .agents/plugins/standards-hooks/
   (plugin.json + hooks/hooks.json + scripts/) — порт 6 хуков: guard-src, secret-scan,
   read-guard (самый глубокий — семантика чтения), process-set-budget,
   task-spec-complete, posttool-check. События PreToolUse/PostToolUse/SessionStart/
   SessionEnd, matcher-regex, timeout; fail-open сохранить (on_failure: allow),
   критичные блоки — обосновать каждое. Скрипты исполняются через sh -c: проверить
   Git Bash в PATH на Windows (риск R7) на живом прогоне.
2. Права инструментов: verifier/code-reviewer — без правки (Tool Permissions /
   расширения субагента); держать <25 включённых инструментов.
3. MCP как remote extensions: GitLab (10.0.3.71:8990/mcp) и Service Catalog
   (8991/mcp) — streamable HTTP handshake проверить (риск R9); конфиг — на уровне
   станции, не в репо; заодно закрыть открытые вопросы 1–3 из заморозки Ф1
   (провайдер zai_coding_plan; битый mcpservers; меню /model для GLM-5.3).
4. Замер ложных срабатываний хуков на пилоте (План2027) — записать в вердикт.

Границы: не трогай предметы Ф3–Ф5 (скиллы/рецепты в .agents/skills, реестр копий,
раскатка, удаление Claude-артефактов); не меняй агент-агностичное ядро (delivery,
gates, deploy, GitLab, security, testing) — только подключение энфорсмента;
язык артефактов — русский, канонические имена — английские.

Экономия: точечное чтение; при контексте ~60% — заморозка и ротация, мандат не дробится.

Закрытие окна: коммиты по пунктам мандата; статус Ф2 — в память (migration-roadmap);
заморозка + опенинг-промпт Ф3 тем же коммитом; финальный ответ: сделано / осталось /
открытые вопросы.
```
