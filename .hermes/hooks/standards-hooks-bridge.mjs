#!/usr/bin/env node
// Мост: Hermes shell_hook `pre_tool_call` → канонические PreToolUse-скрипты плагина standards-hooks
// (`secret-scan.mjs`, `guard-src.mjs`) того проекта, в который идёт правка.
//
// Контракт Hermes (agent/shell_hooks.py): stdin — JSON {hook_event_name, tool_name, tool_input, cwd, …};
// блокировка — stdout JSON {"action":"block","message"} и/или exit 2; всё прочее — fail-open.
//
// Правила:
//   - нерелевантные (read-only) инструменты — exit 0 без чтения файлов;
//   - проект определяется по пути цели (tool_input.path / working_dir / cwd): вверх до каталога,
//     где есть .agents/plugins/standards-hooks/scripts/; нет такого — exit 0 (чужой репозиторий);
//   - скрипты запускаются в формате goose PreToolUse ({working_dir, tool_input}); exit 2 → блок,
//     любая другая ошибка скрипта → allow (fail-open, как и в hooks.json: on_failure: allow);
//   - терминал проверяется только на секреты (по тексту команды); пути из shell-команды не
//     извлекаются — guard-src для shell не действует (ограничение, как и на goose);
//   - без npm-зависимостей; каталог скриптов можно перекрыть env STANDARDS_HOOKS_DIR.
import { readFileSync, existsSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const WRITE_TOOLS = new Set(['write_file', 'patch', 'edit', 'write']);
const SHELL_TOOLS = new Set(['terminal', 'shell']);
const DEFAULT_SCRIPTS = resolve(dirname(fileURLToPath(import.meta.url)), '..', '.agents', 'plugins', 'standards-hooks', 'scripts');

function allow() { process.exit(0); }

function findProject(start) {
  let dir = start ? resolve(start) : null;
  if (dir && !existsSync(dir)) dir = dirname(dir); // файл ещё не создан — берём каталог
  while (dir) {
    if (existsSync(join(dir, '.agents', 'plugins', 'standards-hooks', 'scripts'))) return dir;
    const parent = dirname(dir);
    if (parent === dir) return null;
    dir = parent;
  }
  return null;
}

function run(script, payload) {
  const r = spawnSync(process.execPath, [script], { input: JSON.stringify(payload), encoding: 'utf8', timeout: 9000 });
  if (r.error || r.status !== 2) return null; // fail-open: всё, кроме явного отказа скрипта, — allow
  return (r.stderr || r.stdout || '').trim();
}

function block(messages) {
  const text = messages.filter(Boolean).join('\n');
  if (text) process.stdout.write(JSON.stringify({ action: 'block', message: text }) + '\n');
  process.exit(2);
}

let data;
try { data = JSON.parse(readFileSync(0, 'utf8') || '{}'); } catch { allow(); }
const tool = String(data.tool_name || '');
const ti = (data.tool_input && typeof data.tool_input === 'object') ? data.tool_input : {};

const isWrite = WRITE_TOOLS.has(tool);
const isShell = SHELL_TOOLS.has(tool);
if (!isWrite && !isShell) allow(); // read-only инструмент — быстрый пропуск

const target = isShell
  ? (ti.working_dir || data.cwd || process.cwd())
  : (ti.path || ti.file_path || data.cwd || process.cwd());
const project = findProject(target);
if (!project) allow(); // в этом репозитории нет канонических хуков

const scriptsDir = process.env.STANDARDS_HOOKS_DIR || join(project, '.agents', 'plugins', 'standards-hooks', 'scripts');
const secretScan = join(scriptsDir, 'secret-scan.mjs');
const guardSrc = join(scriptsDir, 'guard-src.mjs');

const base = { working_dir: project, cwd: project };
const messages = [];
if (existsSync(secretScan)) {
  const content = isShell ? String(ti.command ?? '') : String(ti.content ?? ti.new_string ?? '');
  messages.push(run(secretScan, { ...base, tool_name: tool, tool_input: { ...ti, content } }));
}
if (isWrite && existsSync(guardSrc)) {
  messages.push(run(guardSrc, { ...base, tool_name: tool, tool_input: ti }));
}
if (messages.some(Boolean)) block(messages);
allow();
