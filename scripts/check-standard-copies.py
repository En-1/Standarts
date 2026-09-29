#!/usr/bin/env python3
"""Сверка копий стандарта в проектах с каноном.

Источник истины о том, ЧТО куда скопировано, — реестр `docs/process/standard-copies.md`.
Скрипт его разбирает и проверяет только те строки, режим которых подразумевает сверку.

Режимы (колонка «Режим» в реестре):
  зеркало   — содержимое равно канону с точностью до врезки «КОПИЯ СТАНДАРТА» в начале файла
  точно     — байт-в-байт (с нормализацией переводов строк): хуки, скрипты, код
  дрейф     — то же зеркало, но расхождение уже зафиксировано и ждёт реконциляции: печатается
              отдельным списком долга и НЕ роняет прогон. Совпало — скрипт просит перевести
              строку в «зеркало», иначе долг молча зарастёт обратно
  адаптация — копия намеренно расходится; содержимое не сверяется. Если канон менялся в git
              позже, чем копия в своём проекте, строка печатается списком «проверь руками»:
              нормы канона в адаптацию переносятся только вручную (прогон не роняет).
              «адаптация@<SHA>» — копия сверена руками с каноном на коммите <SHA> стандарта;
              тогда строка печатается, только если канон менялся ПОСЛЕ этого коммита.
              Так снимается ложное «отстала», когда копия старше канона по происхождению
  нет       — файла в проекте намеренно нет; проверяется, что его действительно нет

Путь канона, оканчивающийся на «/», означает каталог: правило разворачивается на все файлы
каталога рекурсивно. Исключения задаются отдельной строкой реестра с более точным путём —
она перекрывает правило каталога.

Запуск из корня стандарта:
    python scripts/check-standard-copies.py            # сверить всё
    python scripts/check-standard-copies.py ФинПлан    # только один проект
Код возврата 1 — НОВОЕ расхождение (режимы «зеркало»/«точно»). Долг «дрейф» код не меняет.
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REGISTRY = os.path.join(HERE, "docs", "process", "standard-copies.md")
BANNER_MARK = "КОПИЯ СТАНДАРТА"
CHECKED = ("зеркало", "точно", "дрейф")
KNOWN = CHECKED + ("адаптация", "нет")


def read_norm(path):
    """Содержимое файла с нормализованными переводами строк, или None если файла нет."""
    try:
        with open(path, "rb") as fh:
            raw = fh.read()
    except OSError:
        return None
    return raw.replace(b"\r\n", b"\n").decode("utf-8", "replace")


def strip_banner(text):
    """Снять врезку «КОПИЯ СТАНДАРТА» — блок цитаты, идущий сразу после заголовка H1."""
    lines = text.split("\n")
    out, i = [], 0
    while i < len(lines):
        line = lines[i]
        if line.startswith(">") and BANNER_MARK in line:
            while i < len(lines) and lines[i].startswith(">"):
                i += 1
            while i < len(lines) and lines[i].strip() == "":
                i += 1
            continue
        out.append(line)
        i += 1
    return "\n".join(out)


STD_URL_PREFIX = "http://gitlab.karatov.co/eslavyaninov/standarts/-/blob/main/"


def normalize_links(text, owner_rel):
    """Свести две записи ОДНОЙ И ТОЙ ЖЕ ссылки к общему виду.

    У КалькуляторОПТ и fin-plan-loader рядом нет файлов стандарта, поэтому раскатка переписывает
    относительные ссылки канона на абсолютные URL репозитория стандарта. Содержание при этом то же,
    и без этой нормализации дрейф воспроизводился бы сам на каждой раскатке.

    Правило узкое: сравнивается один и тот же путь в двух записях, а не «любая ссылка с любой».
    Относительная ссылка резолвится от каталога СВОЕГО файла (канон и копия могут лежать на разной
    глубине), абсолютный URL стандарта — снятием префикса. Всё прочее (чужие хосты, якоря, почта)
    остаётся как есть.
    """
    base = os.path.dirname(owner_rel).replace(os.sep, "/")

    def repl(m):
        target = m.group(1)
        if target.startswith(STD_URL_PREFIX):
            path = target[len(STD_URL_PREFIX):]
        elif "://" in target or target.startswith(("#", "mailto:")):
            return m.group(0)
        else:
            anchor = ""
            if "#" in target:
                target, anchor = target.split("#", 1)
                anchor = "#" + anchor
            path = os.path.normpath(os.path.join(base, target)).replace(os.sep, "/")
            path += anchor
        return "](" + path.lstrip("./") + ")"

    return re.sub(r"\]\(([^)\s]+)\)", repl, text)


def last_commit_time(path):
    """Время последнего коммита файла в его репозитории; None — не под git."""
    try:
        out = subprocess.run(["git", "log", "-1", "--format=%ct", "--", os.path.basename(path)],
                             cwd=os.path.dirname(path), capture_output=True, text=True).stdout
        return int(out.strip()) if out.strip() else None
    except (OSError, ValueError):
        return None


def canon_changed_since(sha, canon):
    """Коммиты стандарта после <sha>, трогавшие канон; None — SHA не найден."""
    r = subprocess.run(["git", "log", "--format=%h", sha + "..HEAD", "--", canon],
                       cwd=HERE, capture_output=True, text=True)
    return None if r.returncode else r.stdout.split()


def parse_registry(path):
    """[(проект, корень проекта, путь канона, путь в проекте, режим)] из таблиц реестра."""
    text = read_norm(path)
    if text is None:
        sys.exit("реестр не найден: " + path)
    rows, project, root = [], None, None
    for line in text.split("\n"):
        m = re.match(r"^##\s+Проект:\s+(\S+)", line)
        if m:
            project, root = m.group(1), None
            continue
        m = re.match(r"^корень:\s+(\S+)", line)
        if m:
            root = m.group(1)
            continue
        if not line.startswith("|") or project is None:
            continue
        cells = [c.strip().strip("`") for c in line.strip().strip("|").split("|")]
        if len(cells) < 3 or cells[0] in ("Канон", "") or set(cells[0]) <= set("-: "):
            continue
        canon, inproj, mode = cells[0], cells[1], cells[2]
        if mode.split("@")[0] not in KNOWN or ("@" in mode and not mode.startswith("адаптация@")):
            sys.exit("неизвестный режим «%s» в строке: %s" % (mode, line))
        if root is None:
            sys.exit("у проекта %s не задан «корень:»" % project)
        rows.append((project, root, canon, inproj, mode))
    return rows


def expand(rows):
    """Развернуть правила-каталоги в конкретные файлы; точные строки перекрывают каталог."""
    exact = {(p, c) for p, _r, c, _i, _m in rows if not c.endswith("/")}
    out = []
    for project, root, canon, inproj, mode in rows:
        if not canon.endswith("/"):
            out.append((project, root, canon, inproj, mode))
            continue
        base = os.path.join(HERE, canon.rstrip("/"))
        for dirpath, dirnames, filenames in os.walk(base):
            dirnames[:] = [d for d in dirnames if d != "__pycache__"]
            for name in sorted(filenames):
                abs_c = os.path.join(dirpath, name)
                rel = os.path.relpath(abs_c, HERE).replace(os.sep, "/")
                if (project, rel) in exact:
                    continue
                tail = os.path.relpath(abs_c, base).replace(os.sep, "/")
                out.append((project, root, rel, inproj.rstrip("/") + "/" + tail, mode))
    return out


def main():
    only = sys.argv[1] if len(sys.argv) > 1 else None
    rows = expand(parse_registry(REGISTRY))
    problems, debt, stale, review = [], [], [], []
    checked = 0
    for project, root, canon, inproj, mode in rows:
        if only and project != only:
            continue
        canon_path = os.path.join(HERE, canon)
        proj_path = os.path.join(HERE, root, inproj)
        if mode == "нет":
            if os.path.exists(proj_path):
                problems.append((project, inproj, "числится как «нет», но файл существует"))
            continue
        canon_text = read_norm(canon_path)
        if canon_text is None:
            problems.append((project, inproj, "нет файла канона: " + canon))
            continue
        proj_text = read_norm(proj_path)
        if proj_text is None:
            problems.append((project, inproj, "копии нет на диске"))
            continue
        if mode.startswith("адаптация@"):
            sha = mode.split("@", 1)[1]
            since = canon_changed_since(sha, canon)
            if since is None:
                problems.append((project, inproj, "SHA сверки %s не найден в стандарте" % sha))
            elif since:
                review.append((project, inproj, "канон менялся после сверки %s: %s"
                               % (sha, " ".join(since))))
            continue
        if mode == "адаптация":
            c_time, p_time = last_commit_time(canon_path), last_commit_time(proj_path)
            if c_time and p_time and c_time > p_time:
                review.append((project, inproj, "канон %s новее копии" % canon))
            continue
        checked += 1
        left = canon_text
        right = proj_text if mode == "точно" else strip_banner(proj_text)
        if mode != "точно" and canon.endswith(".md"):
            left = normalize_links(left, canon)
            right = normalize_links(right, inproj)
        same = left.rstrip("\n") == right.rstrip("\n")
        if mode == "дрейф":
            if same:
                stale.append((project, inproj,
                              "совпало с каноном — переведи строку в «зеркало»"))
            else:
                debt.append((project, inproj, "известный дрейф от " + canon))
        elif not same:
            problems.append((project, inproj, "расходится с каноном " + canon))

    def show(title, items):
        print("%s: %d" % (title, len(items)))
        for project, inproj, why in items:
            print("  %-16s %-55s %s" % (project, inproj, why))

    print("сверено файлов: %d" % checked)
    show("известный дрейф (долг, прогон не роняет)", debt)
    if stale:
        show("устаревшие строки реестра", stale)
    show("адаптации отстали от канона (проверь руками, прогон не роняет)", review)
    show("НОВЫЕ расхождения", problems)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
