#!/usr/bin/env node
// Самотест read-guard.mjs: кормит хук JSON на stdin, проверяет код выхода и (где важно) stderr.
// Печатает число пройденных проверок — оно идёт в отчёт и в вердикт гейта.
import { spawnSync } from 'node:child_process';
import { mkdtempSync, writeFileSync, rmSync, statSync, utimesSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { tmpdir } from 'node:os';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const HOOK = join(HERE, 'read-guard.mjs');

const work = mkdtempSync(join(tmpdir(), 'read-guard-test-'));
const sessionId = `test-${process.pid}-${Date.now()}`;

const smallFile = join(work, 'small.md');
writeFileSync(smallFile, 'line1\nline2\nline3\n');

const bigLines = Array.from({ length: 700 }, (_, i) => `line ${i + 1}`).join('\n') + '\n';
const bigFile = join(work, 'big.md');
writeFileSync(bigFile, bigLines);

let passed = 0;
let failed = 0;

function run(input) {
  const res = spawnSync(process.execPath, [HOOK], { input: JSON.stringify(input), encoding: 'utf8' });
  return { code: res.status, stderr: res.stderr || '' };
}

function check(name, condition, detail) {
  if (condition) { passed += 1; console.log(`OK   ${name}`); }
  else { failed += 1; console.log(`FAIL ${name}${detail ? ' — ' + detail : ''}`); }
}

// 1. Повторный Read неизменённого файла -> отказ.
{
  const req = { session_id: sessionId, cwd: work, tool_name: 'Read', tool_input: { file_path: smallFile } };
  const first = run(req);
  check('первый Read малого файла -> пропуск (0)', first.code === 0, `code=${first.code}`);
  const second = run(req);
  check('повторный Read неизменённого файла -> отказ (2)', second.code === 2, `code=${second.code}`);
  check('отказ называет ход', /ход[уa]?\s+\d+/i.test(second.stderr), second.stderr);
}

// 2. Тот же файл после изменения mtime -> пропуск.
{
  const req = { session_id: sessionId, cwd: work, tool_name: 'Read', tool_input: { file_path: smallFile } };
  const now = new Date();
  utimesSync(smallFile, now, new Date(now.getTime() + 5000));
  const res = run(req);
  check('Read того же файла после изменения mtime -> пропуск (0)', res.code === 0, `code=${res.code}`);
}

// 3. Read с offset/limit -> пропуск (не блокируется порогом/дедупом на первом вызове).
{
  const req = { session_id: sessionId, cwd: work, tool_name: 'Read', tool_input: { file_path: bigFile, offset: 1, limit: 50 } };
  const res = run(req);
  check('Read с offset/limit -> пропуск (0)', res.code === 0, `code=${res.code}`);
}

// 4. cat большого файла -> отказ по порогу.
{
  const fresh = `${sessionId}-cat`;
  const req = { session_id: fresh, cwd: work, tool_name: 'Bash', tool_input: { command: `cat ${bigFile}` } };
  const res = run(req);
  check('cat файла > RANGE_LIMIT строк -> отказ по порогу (2)', res.code === 2, `code=${res.code}`);
  check('отказ называет число строк', /\d+\s+строк/.test(res.stderr), res.stderr);
}

// 5. head -50 -> пропуск (ограничена диапазоном, порог не применяется).
{
  const fresh = `${sessionId}-head`;
  const req = { session_id: fresh, cwd: work, tool_name: 'Bash', tool_input: { command: `head -50 ${bigFile}` } };
  const res = run(req);
  check('head -50 большого файла -> пропуск (0)', res.code === 0, `code=${res.code}`);
}

// 5б. Составная команда: `cat big.txt && cat small.txt` -> отказ по порогу первого сегмента,
// а не пропуск из-за того, что последний токен строки — короткий файл.
{
  const fresh = `${sessionId}-composite`;
  const req = { session_id: fresh, cwd: work, tool_name: 'Bash', tool_input: { command: `cat ${bigFile} && cat ${smallFile}` } };
  const res = run(req);
  check('cat большого && cat малого -> отказ по порогу первого сегмента (2)', res.code === 2, `code=${res.code}`);
}

// 5в. Конвейер: вывод сегмента уходит в пайп и в контекст модели не попадает — виден только
// вывод последней ступени. `cat big.txt | head -5` обязан пройти: отказ здесь был бы ложным
// срабатыванием на 10% всех Bash-команд архива (841 из 8 423).
{
  const fresh = `${sessionId}-pipe`;
  const req = { session_id: fresh, cwd: work, tool_name: 'Bash', tool_input: { command: `cat ${bigFile} | head -5` } };
  const res = run(req);
  check('cat большого | head -5 -> пропуск (0), конвейер ограничивает вывод', res.code === 0, `code=${res.code}`);
}

// 5г. Последняя ступень конвейера в контекст ПОПАДАЕТ и проверяется на общих основаниях.
{
  const fresh = `${sessionId}-pipe-tail`;
  const req = { session_id: fresh, cwd: work, tool_name: 'Bash', tool_input: { command: `echo x | cat ${bigFile}` } };
  const res = run(req);
  check('echo | cat большого -> отказ (2), последняя ступень не ограничена', res.code === 2, `code=${res.code}`);
}

// 6. git status дважды -> пропуск оба раза (git никогда не дедуплицируется).
{
  const fresh = `${sessionId}-git`;
  const req = { session_id: fresh, cwd: work, tool_name: 'Bash', tool_input: { command: 'git status' } };
  const first = run(req);
  const second = run(req);
  check('git status первый раз -> пропуск (0)', first.code === 0, `code=${first.code}`);
  check('git status повторно -> пропуск (0), не дедуплицируется', second.code === 0, `code=${second.code}`);
}

// 7. Нет session_id -> дедупликация выключена, повтор пропускается.
{
  const req = { cwd: work, tool_name: 'Read', tool_input: { file_path: smallFile } };
  const first = run(req);
  const second = run(req);
  check('без session_id: первый Read -> пропуск (0)', first.code === 0, `code=${first.code}`);
  check('без session_id: повторный Read -> пропуск (0), дедуп выключен', second.code === 0, `code=${second.code}`);
}

// 8. Битый JSON на stdin -> exit 0 (fail-open).
{
  const res = spawnSync(process.execPath, [HOOK], { input: '{ не json', encoding: 'utf8' });
  check('битый JSON на stdin -> exit 0', res.status === 0, `code=${res.status}`);
}

rmSync(work, { recursive: true, force: true });

console.log(`\nИтог: ${passed} пройдено, ${failed} провалено (всего ${passed + failed}).`);
process.exit(failed ? 1 : 0);
