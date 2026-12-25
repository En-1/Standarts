# Настройка и восстановление станции Hermes

Станция Hermes — удалённый Linux-контейнер (хостинг aiHost). Документ фиксирует: что лежит где, какие
ключи `config.yaml` держат станцию в рабочем состоянии, что владелец настраивает сам, а что — только
администраторы aiHost, и как проверить станцию после пересборки. Утверждённая сетка маршрутов и
умолчания родительских сессий — [model-and-effort.md](model-and-effort.md) (раздел «Hermes: базовый
режим `default` и маршруты `model_map`»); здесь — только станционные пути и значения. Восстановление
goose-станции — [workstation-rebuild-goose.md](workstation-rebuild-goose.md).

Факты проверены на станции 21–22.12.2026: плагин `advanced-delegation` 1.2.1, `gateway_mode: inline`,
пресет `standards-glm54`.

## Где что лежит

`HERMES_HOME` = `/opt/data`.

| Что | Путь | Пояснение |
|---|---|---|
| Конфиг станции | `/opt/data/config.yaml` | провайдер, модель, делегирование, доверие скиллов, MCP; секретов не содержит |
| Секреты | `/opt/data/.env` | права 600; в `config.yaml` — только `${VAR}` / `key_env` |
| Станционная идентичность | `/opt/data/SOUL.md` | копия `.hermes/SOUL.md` канона (не симлинк), см. ниже |
| Скиллы профиля | `/opt/data/skills/` | в т. ч. `standards-canon-meta-chat` с `markdown-checks.py` |
| Плагины | `/opt/data/plugins/` | read-only маунт от aiHost |
| Состояние | `/opt/data/state.db`, `kanban.db`, `sessions/`, `logs/` | метрики — `session_model_usage` в `state.db` |
| Рабочее пространство | `/opt/data/workspace/` | `projects/`, `_exchange/{in,out}`, `_env` (700), `_data`, `_scratch` |
| SSH | `/opt/data/.ssh/` (700) | ключ, `known_hosts`; `core.sshCommand` задан в глобальном git config |

GitLab доступен только по SSH (HTTPS 443 закрыт). Демона Docker в контейнере нет — `docker compose`
не работает; тесты — в venv проекта на хосте контейнера (`python3` + pip, `node` + npm), без глобальных
установок; `pwsh` нет — `run-gate.ps1` на этой станции не применяется.

## Ключевые параметры `config.yaml`

| Ключ | Значение | Зачем |
|---|---|---|
| `auxiliary.background_review.enabled` | `false` | фоновый куратор выключен: он писал факты проекта в `MEMORY.md` (проба И0, P0b) |
| `delegation.gateway_mode` | `inline` | делегат возвращается в ходе владельца; читается **на старте сессии** — заданный посреди сессии не действует |
| `delegation.backend` | `model_map` | маршруты делегатов (блок ниже) |
| `delegation.max_iterations` | `80` | глобальный лимит на делегата; лёгким маршрутам (`fast`, `coder-light`) меньший лимит задают в мандате |
| `delegation.child_timeout_seconds` | `600` | кап бездействия делегата |
| `delegation.max_summary_chars` | `6000` | длинный результат — файлом в `~/.hermes/cache/delegation/`; полный отчёт делегат пишет файлом сам |
| `model.context_length` | `1000000` | окно главной сессии; видит его только агент — для отображения и вспомогательных клиентов то же значение дублируется в `model_overrides` (Грабли хоста) |
| `model.provider` / `model.default` | `custom:aigw` / `glm-5.4@Finotdel2_GLM` | `model.default` обязан быть реальным ID шлюза, иначе headless CLI падает с 403 |
| `skills.trusted_project_dirs` | `/opt/data/workspace/projects/<имя>` для каждого проекта + `/opt/data/workspace/projects/standards`; на 25.12 — `standards`, `fin-plan-loading`, `finplan` (доверен 25.12) и `_scratch/probe-repo` | без корня проекта в списке проектные скиллы не грузятся. Проект одновременно заводится в Projects Desktop (`desktop_project create <имя> <путь>` → `projects.db`), как `standards` и `fin-plan-loading`; доверение проверяется только в новой сессии, открытой в корне проекта |
| `skills.external_dirs` | `/opt/aihost-skills` | внешний каталог aiHost; пустым не является — при пересборке сверить с тем, что реально смонтировано |
| `approvals.mode` | `off` | автономные inline-делегаты и хуки не должны упираться в интерактивное подтверждение; станция headless — запросить нечего и некому (с 21.12) |
| `platform_toolsets.cli` | включает `terminal` | локальный гейтвей и Desktop берут список платформы `cli` (он же продублирован в `tui`); `terminal` добавлен 24.12 — до этого оболочка была только через `code_execution` (`execute_code`), тогда как канон и матчер хука рассчитаны на `terminal`; вступает после перезапуска гейтвея |
| `plugins.enabled` | `advanced-delegation` | единственный включённый плагин |

`agent.reasoning_effort` в конфиге не задан — уровень главной сессии берётся из профиля/выбора при
старте; умолчания — в `model-and-effort.md`.

**Лимит в мандате — по классу делегата.** Разведка и диагностика (`fast`, триаж) — **≤ 25 вызовов** с
обязательным возвратом файла-отчёта на исчерпании («записать, что есть, и вернуться»): открытый мандат
«найди причину» без конечника сжёг 43 вызова и 15 минут, не написав отчёта (23.12). `coder-deep` и гейты
`review` до 25 не урезаются — им нужен полный лимит `80`. `compression.progress_notices` — `true`:
ход сжатия виден в чате (в конфиге с 24.12).

### Блок `delegation.backends.model_map`

Четыре маршрута (сетка утверждена по калибровке Т0–Т4), без `default`:

| Маршрут | `model` | `reasoning_effort` |
|---|---|---|
| `fast` | `glm-5.3-flash@Finotdel2_GLM` | `medium` |
| `coder-light` | `glm-5.4@Finotdel2_GLM` | `low` |
| `coder-deep` | `glm-5.4@Finotdel2_GLM` | `high` |
| `review` | `glm-5.4@Finotdel2_GLM` | `high` |

У всех `provider: custom:aigw`. `glm-5.3-flashx` в сетку не включать — модель отсутствует в подписке
шлюза (HTTP 429).

Правила:

- Маршруты меняются **только правкой этого блока в `config.yaml`**: `hermes delegation config` умеет лишь
  `--show`; новые маршруты видны живой сессии без рестарта. Перед правкой — бэкап конфига.
- После правки — сохранить пресет: `hermes delegation preset save <имя>` (действующий —
  `standards-glm54`, виден в `hermes delegation preset list`). Пресет восстанавливает весь набор при
  пересборке станции.
- `gateway_mode` и `backend` действуют для новых сессий: после восстановления конфига открыть новую.

## Ограничения aiHost: что сам, что через администраторов

| Что | Кто | Почему |
|---|---|---|
| `/opt/data/config.yaml`, `.env`, `SOUL.md`, `skills/`, `cron/`, рабочее пространство, git/SSH | владелец (через агент станции) | домашний каталог доступен на запись |
| `/opt/data/plugins/` — установка, обновление, удаление плагинов (`advanced-delegation` и др.) | **администраторы aiHost** | каталог смонтирован read-only; у агента нет прав на запись — проба И0, P1 |
| `security-guidance` и прочие платформенные плагины, меняющие поведение модели | **администраторы aiHost** | тот же read-only каталог; запрос — только при необходимости, с обоснованием |
| `/opt/aihost-skills` (внешний каталог скиллов) | aiHost | чужой маунт; содержимое не редактировать |
| Системные пакеты образа (`apt`: unixODBC, ODBC-драйверы, `bzip2`) | **администраторы aiHost — общий образ не меняют** (решение 25.12) | у агента нет `root`/`sudo`; обход для unixODBC — пользовательский префикс micromamba в `_env/` («Грабли хоста») |

Следствие: без плагина `advanced-delegation` станция падает в режим `default` (делегаты наследуют модель
и уровень сессии) — тогда сессия с гейтами идёт на `high` ([model-and-effort.md](model-and-effort.md)).

## Временные файлы и `_scratch`

- Диф-файлы гейтов (`git diff <SHA>..<SHA>` за диапазон заморозки) и вывод наблюдательных скриптов —
  в `/opt/data/workspace/_scratch/gates/`; очищаются **после коммита вердикта** (скиллы `speckit-verify`,
  `speckit-review`).
- Всё, что лежит в `_scratch`, живёт до ближайшей 24-часовой очистки: **постоянные утилиты там не
  хранить**. `markdown-checks.py` и `registry-blast-radius.py` живут в
  `/opt/data/skills/software-development/standards-canon-meta-chat/scripts/`; новые утилиты — в скилл
  профиля (`skill_manage`, `write_file`), а не в `_scratch`.
- Бэкапы `config.yaml` перед правками — тоже временные: после проверки конфига список маршрутов
  зафиксирован пресетом, бэкап можно удалить.

## Установка `SOUL.md` и проверка станции

`SOUL.md` на станцию — **явным копированием** из канона (не симлинком: станция не привязана к активной
ветке репозитория). Копировать после merge изменений канона в `main`; правки — только через канон.

```sh
cp /opt/data/workspace/projects/standards/.hermes/SOUL.md /opt/data/SOUL.md
cmp /opt/data/SOUL.md /opt/data/workspace/projects/standards/.hermes/SOUL.md && echo SAME
```

Проверка после настройки или пересборки (все команды — на станции):

```sh
hermes delegation config --show      # Mode: Model routes, пресет standards-glm54, 4 маршрута с моделями и уровнями
hermes delegation preset list        # standards-glm54 (active)
grep -L '^model:' .agents/agents/*.md   # в проекте: пусто (модели субагентов goose объявлены)
```

Затем в **новой** сессии, открытой в корне проекта: список скиллов сессии содержит `speckit-*` с пометкой
`[project]` — это и есть проверка `skills.trusted_project_dirs` (каталог и корень сессии фиксируются на
старте: доверение или новую сессию — до проверки). CLI `hermes skills list` показывает **только станционные
скиллы профиля** (`builtin` / `local` / `external`), проектных `.hermes/skills/` в нём нет — по нему
доверие не сверяют (проверено 23.12 из корня канона с корнем в списке доверия). Далее — read-only
делегат `fast` возвращается в том же ходе (не в фон) — признак `gateway_mode: inline`. Если подкоманды
`hermes delegation …` нет — плагин не загрузился, станция в режиме `default`.

## Хуки: мост к каноническим `standards-hooks` (включение — отдельным шагом)

Блокирующие хуки goose (`guard-src`, `secret-scan`) на станции подключаются мостом канона
`.hermes/hooks/standards-hooks-bridge.mjs` — одной записью на все проекты (проект мост определяет по
пути цели; в репозитории без `.agents/plugins/standards-hooks/scripts/` — `exit 0`). Контракт
`shell_hooks`: stdin JSON `{tool_name, tool_input, cwd, …}`, блокировка — stdout `{"action":"block",
"message"}` и `exit 2`, иное — fail-open.

Блок для `config.yaml` — **включён 23.12** (бэкап перед правкой: `_scratch/config.yaml.bak-2026-12-23-pre-hooks`,
600; согласие пары `(event, command)` — одноразовое, записано в `shell-hooks-allowlist.json` корня
`HERMES_HOME`, `hermes hooks doctor` — healthy):

```yaml
hooks:
  pre_tool_call:
    - matcher: "^(write_file|patch|terminal)$"
      command: node /opt/data/workspace/projects/standards/.hermes/hooks/standards-hooks-bridge.mjs
      timeout: 15
      fail_closed: false
```

Проверка без правки конфига — вручную и через CLI Hermes (CLI читает `config.yaml`, поэтому работает
только после включения блока):

```sh
# ручной прогон: чистая правка → exit 0; секрет в content → exit 2 + {"action":"block"}
echo '{"hook_event_name":"pre_tool_call","tool_name":"write_file","tool_input":{"path":"/opt/data/workspace/projects/standards/docs/x.md","content":"ok"}}' \
  | node /opt/data/workspace/projects/standards/.hermes/hooks/standards-hooks-bridge.mjs; echo "exit=$?"
hermes hooks list                                  # запись pre_tool_call видна
hermes hooks doctor                                # exec, allowlist, mtime, синтетический прогон
hermes hooks test pre_tool_call --for-tool write_file --payload-file payload.json
```

Грабля `hooks test`: `--payload-file` мерджится в синтетический payload **до** сериализации, а
производственная сериализация берёт аргументы инструмента из ключа `args` — payload с ключом
`tool_input` уходит в `extra`, хук видит пустой ввод и «разрешает» (зеленый на красном). Красный кейс
для CLI — `{"args": {"path": …, "content": "<синтетический секрет>"}}`.

Каждая пара `(event, command)` требует одноразового согласия — по точной строке команды; файл
разрешений — `shell-hooks-allowlist.json` в корне `HERMES_HOME` (не в `.hermes/`). В TTY-сессии —
запрос на первом вызове; в Desktop/шлюзе запроса нет: согласие даётся запуском с `--accept-hooks`,
`HERMES_ACCEPT_HOOKS=1` или `hooks_auto_accept: true`. «Хук не срабатывает» — почти всегда отсутствие
согласия: смотреть `hermes hooks doctor` (покажет allowlist, mtime и синтетический прогон).
**Mtime-drift после checkout/merge канона:** `git checkout` / `merge` пересоздаёт файл моста с новым
mtime, и `hermes hooks doctor` сигналит «script modified since approval» даже при неизменном содержимом
(наблюдено 23.12 при merge `hermes-migration`). Лечение: сверить blob (`git rev-parse <ветка>:<путь моста>`
равен blob согласованной версии), затем `hermes hooks revoke <команда>` и заново подтвердить согласие —
запись в `shell-hooks-allowlist.json` обновится с новым mtime.

Красный/зелёный прогон моста перед включением (кейсы и ожидаемые коды):

| Кейс | Ожидание |
|---|---|
| `write_file` в `docs/`, чистый текст | `exit 0` |
| `write_file` / `patch` с паролем, токеном или кредами в URL | `exit 2`, сообщение «похоже на секрет» |
| `patch` в `src/` без `.specify/feature.json` и `.specify/task-spec.active` | `exit 2`, сообщение «spec-driven» |
| та же правка при активном task-spec | `exit 0` |
| read-only инструмент (`read_file`, `search_files`), битый/пустой stdin | `exit 0`, без запуска скриптов |
| репозиторий без `.agents/plugins/standards-hooks/` | `exit 0` |
| `terminal` с секретом в команде / чистая команда | `exit 2` / `exit 0` |

## Стартовые промпты новых сессий

Полные шаблоны — [../../templates/process-chat-prompt.md](../../templates/process-chat-prompt.md) (мета-чат)
и [../../templates/planning-chat-prompt.md](../../templates/planning-chat-prompt.md) (планирующий чат);
ниже — короткая станционная обвязка к ним. Модель и уровень сессии — на старте, по умолчаниям из
[model-and-effort.md](model-and-effort.md); посреди сессии не менять.

**Мета-чат** (открыть в `projects/standards`):

```
Это мета-чат по стандартам (projects/standards). Роль и правила — templates/process-chat-prompt.md;
очередь и ограничения — journal/meta-chat-handoff.md, план Hermes — journal/hermes-migration-plan-2026-12-18.md.
Станция: делегаты — маршруты model_map (fast / coder-light / coder-deep / review), гейты и пишущие
делегаты — inline. Один предмет — один коммит; commit + push в origin по норме SOUL.md.
Начни с git status -sb и краткого состояния очереди, дальше — по моему заданию.
```

**Планирующий чат** (открыть в `projects/<проект>`):

```
Это планирующий чат по <проект>. Роль и правила — templates/planning-chat-prompt.md стандарта;
состояние — docs/planning-handoff.md проекта. Приоритетный режим — делегирование: разведка — fast,
локальные правки — coder-light, многофайловое — coder-deep; гейты verify/review — делегатом review,
строго inline. Одно окно — одна ветка; commit + push в origin по норме SOUL.md.
Начни с git status -sb и последней записи planning-handoff.
```

## Грабли хоста

- **`env -u PYTHONPATH .venv/bin/python`** — python проектного `.venv` наследует `PYTHONPATH` окружения
  станции (Hermes, Python 3.14) и падает на чужих пакетах; запуск тестов проекта — всегда со снятой
  переменной. То же для `pytest`, `pip`.
- **`/tmp` агенту недоступен на запись** (каталог принадлежит root; `touch /tmp/_probe` → Permission
  denied, 23.12). Временные файлы — только в `_scratch`: `TMPDIR` станции указывает на
  `/opt/data/cache/scratch` (очистка через 24 ч простоя), файлы гейтов — `/opt/data/workspace/_scratch/`
  (раздел выше). Путь `/tmp/…` в команде или мандате делегата — ошибка, заменяется путём в `_scratch`.
- **Окно контекста: пин `model.context_length` видит только агент.** Отображение, `/model` и
  вспомогательные клиенты (сжатие, лимиты) резолвят окно без этого пина и берут табличное умолчание
  семейства (`glm` → 204 800) — индикатор показывает 204,8 тыс. при реальном окне 1 000 000. Значение
  закрепляется дважды: `model.context_length` и `model_overrides` на **трёх ключах провайдера**
  (`aigw`, `custom`, `"custom:aigw"` → `context_window: 1 000 000`). Проверка — в свежем процессе
  `get_model_context_length(..., config_context_length=None)` = 1 000 000; вступает после перезапуска
  гейтвея (активные сессии обрываются — между окнами).
- **Хелперы — один раз, вывод — в файл.** Логин/curl и другие повторяющиеся команды — скриптом в
  `_scratch`, вызов короткой строкой: фрагмент авторизации, вставленный в каждый вызов, оплачивается
  каждым шагом окна. Выдача инструментов больше 25 строк — файлом, в чат — выжимка ≤ 25 строк.
- **ODBC-стек без root — префикс micromamba в `_env/`.** `pyodbc` из pip собирается, но падает на
  `libodbc.so.2`: unixODBC в образе нет, образ не меняют. Бинарник — `_env/bin/micromamba` (2.10;
  архив от `micro.mamba.pm/api/micromamba/linux-64/latest` распаковывать python-модулем `tarfile` —
  `bzip2` в образе нет), `MAMBA_ROOT_PREFIX=/opt/data/workspace/_env/micromamba-root`. Окружение
  ФинПлана (25.12): `micromamba create -p _env/finplan-odbc -c conda-forge python=3.13 unixodbc pyodbc`,
  затем `pip install` зависимостей проекта **без строки `pyodbc`** — пин `>=5.1,<6` закрыт сборкой
  conda-forge 5.5.0, `pip` её не перезаписывает. В проекте `.venv` — симлинк на префикс; шаблон
  `.venv/` в `.gitignore` симлинк не покрывает, поэтому `.venv` внесён в `.git/info/exclude`.
- **Драйвер MS ODBC 18 — в userspace.** Образ — Debian 13, в `packages.microsoft.com/debian/13/prod`
  лежит `msodbcsql18_18.7.1.1-1_amd64.deb`; `dpkg-deb -x` без root в `_env/msodbcsql18` (библиотека —
  `opt/microsoft/msodbcsql18/lib64/libmsodbcsql-18.7.so.1.1`), недостающих `.so` нет: `libodbcinst` берётся
  из префикса, `libkrb5` — из образа. `LD_LIBRARY_PATH` не нужен (rpath префикса). Файл драйверов —
  `_env/odbc/odbcinst.ini`; `etc/` префикса unixODBC не читает (собран с `/etc/odbcinst.ini`, а `/etc`
  без root недоступен), поэтому `ODBCSYSINI` задаёт `zz-odbc-sysini.pth` в `site-packages` префикса —
  на старте интерпретатора, обёртки не нужны. Запуск — `env -u PYTHONPATH .venv/bin/pytest …`.
- **Учётные данные ФинПлана — `_env/finplan.env` (600).** Сгенерирован скриптом из `config.yaml`
  (`mcp_servers.mssql_src` → `MSSQL_*`, `mcp_servers.mssql` → `FINPLAN_REGISTER_*`), без ручной
  пересылки; в проекте `.env` — симлинк на него (`conftest` зовёт `load_dotenv()`). У логина BI база по
  умолчанию `master` — `MSSQL_DATABASE` обязателен. Подключение — `Encrypt=yes` под TDS 8, штатным
  `src.db.connection`. Канон живьём на станции (25.12): `pytest -m "not data_dependent" -n auto` —
  **1248 passed за 1 ч 19 мин** (канон 1247/1/0: единственный skip — `test_ci_config.py:248`, на
  Linux он проходит); самый долгий тест — 20 мин (`test_two_periods_run_without_code_changes`), лимит
  CI на job — 1 ч 30 мин. `data_dependent` запускается тем же способом. Учётная запись без
  `VIEW SERVER STATE` — чужие сессии и ожидания на сервере не видны.
- Демон Docker в контейнере недоступен — `docker compose` не работает; `pwsh` нет.

## Бэкап и восстановление

- **Версионируется (вне репозитория):** `config.yaml` без секретов, список маршрутов (пресет
  `standards-glm54`), `trusted_project_dirs`, allowlist хуков.
- **Отдельно, под 600:** `.env`, `.ssh/`.
- **Не версионируется:** `state.db`, `kanban.db`, `sessions/`, `logs/`, `_scratch`.

Регламент: образ и плагины (aiHost) → каркас `workspace/` → SSH и git → `config.yaml` и секреты → клоны
проектов по путям `trusted_project_dirs` → волна реестра
([standard-copies.md](standard-copies.md)) → `SOUL.md` копией и `cmp` → проверки выше в новой сессии.
