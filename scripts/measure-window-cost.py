#!/usr/bin/env python3
"""Считает стоимость окна по транскрипту Claude Code.

    python scripts/measure-window-cost.py <каталог или .jsonl> [...]

Печатает на сессию: модель, ходов ассистента, СЧЁТ (сумма всех входных и выходных
токенов по ходам — именно он растёт квадратично по числу ходов), МАКСИМУМ КОНТЕКСТА
(самый большой вход за ход) и долю вывода.

Почему счёт считается так: каждый ход оплачивает весь контекст заново
(input + cache_creation + cache_read), поэтому сумма по ходам и есть то, что
выедает лимит. Кеш удешевляет ход, но из счёта не исчезает.
"""
import json, sys, os, glob

def sessions(paths):
    for p in paths:
        if os.path.isdir(p):
            yield from sorted(glob.glob(os.path.join(p, "*.jsonl")))
        else:
            yield p

def measure(path):
    total = max_ctx = turns = out = 0
    models = {}
    first = last = None
    for line in open(path, encoding="utf-8", errors="replace"):
        line = line.strip()
        if not line:
            continue
        try:
            rec = json.loads(line)
        except ValueError:
            continue
        ts = rec.get("timestamp")
        if ts:
            first = first or ts
            last = ts
        msg = rec.get("message") or {}
        u = msg.get("usage")
        if not isinstance(u, dict):
            continue
        ctx = (u.get("input_tokens") or 0) + (u.get("cache_creation_input_tokens") or 0) \
            + (u.get("cache_read_input_tokens") or 0)
        o = u.get("output_tokens") or 0
        total += ctx + o
        out += o
        max_ctx = max(max_ctx, ctx)
        turns += 1
        m = msg.get("model")
        if m:
            models[m] = models.get(m, 0) + 1
    return dict(path=path, total=total, max_ctx=max_ctx, turns=turns, out=out,
                models=models, first=first, last=last)

def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__); return 1
    rows = [measure(p) for p in sessions(args)]
    rows = [r for r in rows if r["turns"]]
    rows.sort(key=lambda r: r["total"], reverse=True)
    print(f"{'сессия':22} {'начало':16} {'ходов':>6} {'СЧЁТ,млн':>9} {'макс.ctx':>10} {'вывод':>7}  модели")
    for r in rows:
        name = os.path.basename(r["path"])[:20]
        d = (r["first"] or "")[:16].replace("T", " ")
        share = (r["out"] / r["total"] * 100) if r["total"] else 0
        mods = ",".join(sorted(m.split("-")[1] if "-" in m else m for m in r["models"]))
        print(f"{name:22} {d:16} {r['turns']:6} {r['total']/1e6:9.1f} {r['max_ctx']:10,} {share:6.1f}%  {mods}")
    if rows:
        s = sum(r["total"] for r in rows)
        print(f"\nвсего сессий: {len(rows)} · суммарный счёт: {s/1e6:.1f} млн токенов")
    return 0

if __name__ == "__main__":
    sys.exit(main())
