# Платформы агентов: матрица концепций

Канон стандарта описывает **процесс**, а не конкретную платформу агента. Этот документ —
единственное место, где платформы сопоставляются: какое нейтральное имя канона во что
превращается у каждой платформы. Смена платформы меняет эту матрицу и аддендумы
инициализации, но не тексты процессов.

> **Статусы платформ** (решение 2026-10-13, [journal/openings/canon-change-2026-10-13.md](../../journal/openings/canon-change-2026-10-13.md)):
> **goose — первичная** платформа (модели GLM-5.3 / GLM-5.3-Flash от Z.ai, корпоративный
> аккаунт Z.AI); **Codex — вторичная**; **Claude Code — удалена** (Ф5, 2026-10-30: артефакты
> и аддендум инициализации удалены из канона, упоминания перештампованы на нейтральные имена). Факты по goose
> верифицированы по goose-docs.ai 2026-10-13 (goose 1.53.0).

## Правило нейтральных имён

1. **Канон пишет нейтральные имена.** Гейт называется «гейт `verify`», а не
   `/speckit-verify`; команда фазы — «скилл `specify`», а не `/speckit-specify`;
   исполнитель — «субагент», а не «агент Claude Code». Слэш-префикс — синтаксис вызова
   конкретной платформы и в текстах процессов не пишется.
2. **Платформенные детали — в аддендумах.** Пути каталогов, команды, конфиги, фронтматтер
   живут в этом файле и в аддендумах инициализации
   ([llm-repo-init-prompt-goose.md](../../templates/llm-repo-init-prompt-goose.md),
   [llm-repo-init-prompt-codex.md](../../templates/llm-repo-init-prompt-codex.md)),
   а не в процессных документах.
3. **Имена скиллов — канонические имена файлов.** Скилл называется `speckit-verify` и в
   goose, и в реестре копий; «гейт verify» — нейтральное имя акта проверки, который этот
   скилл исполняет. Два имени не конфликтуют: первое — артефакт, второе — понятие процесса.
4. **Замеры привязываются к платформе.** Числа, снятые на Claude (Sonnet/Opus 5.5),
   помечаются «замер на Claude (Sonnet/Opus 5.5)» и не переносятся на GLM без нового
   замера ([model-and-effort.md](model-and-effort.md)).

## Матрица концепций

| Концепция канона | goose (первичная) | Codex (вторичная) |
|---|---|---|
| Инструкции проекта | `AGENTS.md` + `.goosehints` (дефолт `CONTEXT_FILE_NAMES`; вложенные `.goosehints` подгружаются по мере доступа) | `AGENTS.md` |
| Каталог скиллов | `.agents/skills/` (`SKILL.md`, фронтматтер `name`+`description`; загрузка по имени; goose также обнаруживает `.claude/skills/`) | каталога нет — ссылки на документы стандарта из `AGENTS.md` |
| Параметризованные команды | recipes: `parameters` (`key`/`input_type`/`requirement`) + `settings` (модель, расширения); `$ARGUMENTS` нет | — |
| Субагенты | `.agents/agents/*.md` (фронтматтер `name`/`description`/`model`); ключ `tools:` не поддерживается — права через Tool Permissions и состав расширений субагента; делегирование = изолированная сессия со своей моделью; работают только в autonomous-режиме | — |
| Хуки-энфорсмент | плагин `.agents/plugins/<имя>/`: `plugin.json` + `hooks/hooks.json` + скрипты; события PreToolUse/PostToolUse/SessionStart/SessionEnd; `matcher` — regex; `on_failure` allow/block; исполнение `sh -c` (Windows — Git Bash в PATH) | — |
| Усилие размышлений | уровень размышлений (thinking): `off`/`low`/`medium`/`high`/`max`; свойство сессии, задаётся на старте с моделью (`GOOSE_THINKING_EFFORT`; `/model` в сессии; `model:` у агента) | — |
| Модели | GLM-5.3 / GLM-5.3-Flash; провайдер `zai` (Anthropic-совместимый endpoint, корпоративный аккаунт Z.AI; уровень размышлений `GOOSE_THINKING_EFFORT`) | модели OpenAI |
| MCP-инструменты | extensions: remote streamable HTTP в конфиге goose (GitLab `http://10.0.3.71:8990/mcp`, Service Catalog `http://10.0.3.71:8991/mcp`) | `~/.codex/config.toml` (`rmcp_client`) |
| Экономика | квота корпоративного аккаунта Z.AI | своя подписка |
| Транскрипты и замеры | `goose session export` | — |
| Компакция окна | авто при `min(80% окна, 225k токенов)`; `GOOSE_AUTO_COMPACT_THRESHOLD` / `GOOSE_AUTO_COMPACT_TOKEN_LIMIT`; канонический шаблон — [templates/compaction.md](../../templates/compaction.md), станционная установка — [workstation-rebuild-goose.md](workstation-rebuild-goose.md) | — |

## Ограничения платформ, о которых канон обязан помнить

- **Блокирующие решения у хуков — только `PreToolUse` и `Stop`.** `PostToolUse`,
  `SessionStart`, `SessionEnd` — наблюдательные: скрипт запускается, его вывод идёт в журнал,
  но модели не возвращается (канал «exit 2 + stderr» из Claude Code там не работает).
  Замечания наблюдательных хуков (`task-spec-complete`, `process-set-budget`, `posttool-check`)
  доходят до модели через гейты, которые зовут те же скрипты.
- **Per-агентных прав инструментов нет** (фронтматтер агента — только `name`/`description`/
  `model`): Tool Permissions — станционные, состав расширений субагента режет на уровне
  расширений. «Без правки» у проверяющих ролей собирается из компенсаций — `agents/README.md`.
- **Субагенты goose отключены** в режимах manual/smart/chat-only — окна, где нужны
  гейты и делегирование, работают в autonomous. Контроль — хуки, права инструментов и
  гейты-рецепты, а не режим сессии.
- **Ограничение производительности**: держать <25 включённых расширений/инструментов.
- **Windows**: хуки исполняются через `sh -c` — нужен Git Bash в PATH (проверено Ф2:
  на станции 2026-10-13 Git Bash установлен, но `Git\bin` не был в PATH — хуки молча
  не исполняются). Контроль: маячок `session-start` виден в UI, но в контекст МОДЕЛИ
  не инжектится (проверено 2026-10-30) — живость хуков доказывать ИСПОЛНЕНИЕМ: блок
  secret-scan на пробной записи секрета или побочный эффект (кэш read-guard), не
  «я вижу маячок в контексте».
- **`GOOSE_SHELL`** (env-переменная; goose-docs.ai, environment-variables: overrides the
  shell for Developer extension shell commands; дефолт Windows — `cmd`) — целевой shell
  для команд агентов: на станциях с PS7 ставится `pwsh` (2026-10-24, прецедент-станция
  пилота) — новые окна пишут команды в синтаксисе pwsh. МЕХАНИЗМ — пользовательская
  env-переменная (`setx GOOSE_SHELL pwsh` + рестарт Desktop): ключ верхнего уровня в
  config.yaml до Developer-extension НЕ доходит (проверено живьём 2026-10-24: первое
  новое окно после рестарта осталось на cmd при ключе в config); в workstation-rebuild
  GOOSE_* задавать env-переменными, если работа через config не проверена для ключа.
  Сессия, возобновлённая после рестарта Desktop (env уже загружена), переезжает на
  новый шелл — проверено 2026-10-27: окно, созданное на cmd, после рестарта
  Desktop продолжилось на pwsh 7.6.8. Детектор шелла окна: `ver` и `%VAR%`
  работают = cmd.
- **Windows-инструменты** (аудит пилота 2026-10-22, 7.3% tool-ответов — ошибки):
  `edit` — однострочные якоря (многострочные падают на CRLF); `cmd.exe` обрезает
  многострочные команды по первой строке → `powershell -File`; unix-утилиты и WSL
  отсутствуют → `findstr`/`Select-String`; поведение — [../04-control-tips.md](../04-control-tips.md) §9.
- **`analyze` (tree-sitter) поддерживает не все языки** — GAS `.gs` даёт «unsupported
  language»; профиль GAS — навигация поиском строк (clasp-workflow).
- **`settings.max_turns` рецепта приоритетнее `GOOSE_SUBAGENT_MAX_TURNS`** — лимит
  действий субагента для гейтов задаётся в рецепте (у гейтов канона: 80).
- **`retry:` рецептов — семантика чека успеха ПОСЛЕ прогона** (не выполнен критерий →
  перезапуск с обнулением истории); обрыв хода посреди выполнения она не ловит —
  сетевую устойчивость headless-прогонов даёт обвязка запуска (`scripts/run-gate.ps1`).
- Правила выбора модели и уровня размышлений, цена смены, наследование субагентами —
  [model-and-effort.md](model-and-effort.md); карта скиллов — [skills-map.md](skills-map.md);
  состав субагентов — [../../.agents/agents/README.md](../../.agents/agents/README.md).

## Уход платформы (исполнено для Claude Code — Ф5, 2026-10-30)

При выводе платформы из канона: колонка матрицы удаляется, аддендум инициализации
удаляется, упоминания в текстах заменяются на нейтральные имена. Для Claude Code исполнено
решением 3 канон-чейнджа 2026-10-13: удалены `workstation-backup.md` (заменён
[workstation-rebuild-goose.md](workstation-rebuild-goose.md)),
`scripts/backup-claude-workstation.ps1`, `hooks/settings.example.json`,
`measure-window-cost.py`/`measure-phase-split.py` (замеры — экспорт сессий goose),
`llm-repo-init-prompt-claude.md`, а также исторические каталоги `hooks/`, `agents/`,
`skills/` (канон — `.agents/*` + `.goose/recipes/`; README перенесены в `.agents/skills/`
и `.agents/agents/`).
