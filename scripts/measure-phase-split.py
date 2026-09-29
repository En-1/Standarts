#!/usr/bin/env python3
"""Делит стоимость окна по фазам SDD и моделирует разрезы (ротацию окна).

    python scripts/measure-phase-split.py <.jsonl> [...]

Для каждого транскрипта: СЧЁТ (как в measure-window-cost.py), доля счёта, потраченная
ДО входа в каждую фазу, и контекст в этой точке. Затем модель: окно режется перед
/speckit-implement, перед /speckit-verify или в обеих точках; новое окно стартует
с BASE токенов (холодный старт + дочитка артефактов), дальше растёт на те же
приросты, что и в оригинале. Печатается доля от фактического счёта.

Модель грубая: не учитывает, что новое окно перечитает что-то сверх BASE,
и что без разреза часть чтений была бы не нужна. Это оценка порядка, не прогноз.
"""
import json, sys, os

BASE = 166_000
PHASES = ["specify", "plan", "tasks", "implement", "verify", "review"]

def load(path):
    turns, hits = [], {}
    for line in open(path, encoding="utf-8", errors="replace"):
        try:
            rec = json.loads(line)
        except ValueError:
            continue
        msg = rec.get("message") or {}
        u = msg.get("usage")
        if rec.get("type") == "assistant" and u:
            ctx = (u.get("input_tokens", 0) + u.get("cache_creation_input_tokens", 0)
                   + u.get("cache_read_input_tokens", 0))
            turns.append((ctx, u.get("output_tokens", 0)))
        text = json.dumps(msg.get("content"), ensure_ascii=False)
        for ph in PHASES:
            k = "speckit-" + ph
            if ph not in hits and ('"skill": "' + k in text or "<command-name>/" + k in text):
                hits[ph] = len(turns)
    return turns, hits

def cost(turns, cuts):
    total, off = 0, 0
    for i, (ctx, out) in enumerate(turns):
        if i in cuts:
            off = ctx - BASE
        total += max(ctx - off, BASE) if off else ctx
        total += out
    return total

def main(paths):
    for p in paths:
        turns, hits = load(p)
        full = cost(turns, set())
        if not full:
            continue
        line = f"{os.path.basename(p)[:8]}  счёт {full / 1e6:.0f} млн, ходов {len(turns)}"
        for ph in PHASES:
            if ph in hits:
                i = hits[ph]
                spent = sum(c + o for c, o in turns[:i]) / full
                ctx = turns[i - 1][0] if i else 0
                line += f" | {ph} @{spent:.0%} ctx {ctx // 1000}k"
        print(line)
        cuts = {n: hits[n] for n in ("implement", "verify") if n in hits}
        if cuts:
            parts = [f"разрез@{n} {cost(turns, {i}) / full:.0%}" for n, i in cuts.items()]
            if len(cuts) == 2:
                parts.append(f"оба {cost(turns, set(cuts.values())) / full:.0%}")
            print("          модель: " + " · ".join(parts))

if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
