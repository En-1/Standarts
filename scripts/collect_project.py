#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
collect_project.py

Собирает текстовые документы и исходный код проекта в один компактный текстовый файл
(передача контекста проекта внешней LLM, у которой нет доступа к репозиторию).

Автоматически отсекает вендорные шаблоны spec-kit, рантайм хуков, лок-файлы,
тяжелые массивы данных (CSV/TSV), бандлы, временные каталоги, журнал процессов
(journal/), процессную историю окон (мандаты task-specs, опенинги, эскалации,
точечные заморозки) и тяжёлые SDD-артефакты фич (в specs/ возвращаются только
spec.md — границы и требования, план/таски/research отсекаются).

Порядок: сначала документы (в начале — .md), затем программный продукт (код, конфиги, SQL).

Использование (из корня проекта):
    python scripts/collect_project.py                 # корень репо -> tmp/project_dump.txt
    python scripts/collect_project.py --root .        # то же, явно
    python scripts/collect_project.py --out dump.txt  # своё имя выходного файла
    python scripts/collect_project.py --exclude .git venv    # добавить исключения

Выходной файл по умолчанию кладётся в tmp/ (gitignored) и сам в дамп не попадает.
"""

from __future__ import annotations

import argparse
import codecs
import fnmatch
import os
import sys
from datetime import datetime
from pathlib import Path
from typing import Iterable, List, Tuple

# ---------- Классификация файлов ----------

# Расширения документов (идут первыми).
# Исключены .csv, .tsv, .log — чтобы сырые данные и дампы не раздували контекст.
DOC_EXTS = {
    ".md", ".markdown", ".rst", ".txt", ".adoc", ".asciidoc",
    ".org", ".tex",
}

# Расширения программного продукта (идут после документов)
CODE_EXTS = {
    # Python
    ".py", ".pyi", ".ipynb",
    # Web / JS / TS / Google Apps Script
    ".js", ".jsx", ".ts", ".tsx", ".vue", ".svelte", ".html", ".htm",
    ".css", ".scss", ".sass", ".less", ".gs",
    # Backend / общее
    ".java", ".kt", ".kts", ".scala", ".go", ".rs", ".rb", ".php",
    ".c", ".h", ".cpp", ".hpp", ".cc", ".cs", ".swift", ".m", ".mm",
    # Данные / конфиги
    ".sql", ".yaml", ".yml", ".toml", ".ini", ".cfg", ".conf",
    ".json", ".xml", ".env", ".properties", ".gradle", ".tf", ".proto",
    # Скрипты
    ".sh", ".bash", ".zsh", ".ps1", ".bat", ".cmd",
    # Прочее
    ".dockerfile", ".makefile", ".mk", ".gitignore", ".editorconfig",
}

# Файлы без расширения, которые считаем кодом/конфигами
SPECIAL_CODE_NAMES = {
    "Dockerfile", "Makefile", "Jenkinsfile", "Vagrantfile",
    "Procfile", "Rakefile", "Gemfile", ".gitignore", ".dockerignore",
    ".editorconfig", ".env", "requirements.txt",
}

# Папки, которые полностью отсекаются при обходе дерева
DEFAULT_EXCLUDE_DIRS = {
    ".git", ".hg", ".svn", ".idea", ".vscode", ".vs",
    "__pycache__", ".pytest_cache", ".mypy_cache", ".ruff_cache",
    "venv", ".venv", "env", ".env", "ENV",
    "node_modules", "dist", "build", "target", "out", "bin", "obj",
    ".next", ".nuxt", ".cache", ".tox", ".eggs",
    "tmp", "temp", ".goose", "coverage",
}

# Шаблоны путей и файлов для исключения (относительно корня проекта)
DEFAULT_EXCLUDE_PATTERNS = [
    # 1. Вендорные скиллы и шаблоны spec-kit (съедают до 100k токенов)
    ".agents/skills/speckit-*",
    "*/.agents/skills/speckit-*",
    ".specify/*",
    "*/.specify/*",
    # 2. Рантайм плагинов и перехватчиков (код хуков)
    ".agents/plugins/*",
    "*/.agents/plugins/*",
    # 3. Исторические каталоги-дубликаты (Claude Code)
    "agents/*",
    "hooks/*",
    "skills/*",
    # 3а. Журнал процессов (история чатов/заморозок/инцидентов) — не норматив,
    #     внешней LLM не нужен, съедает до трети объёма
    "journal/*",
    "*/journal/*",
    # 3б. Операционный реестр копий стандарта (зеркала/дрейф) — данные раскатки
    "docs/process/standard-copies.md",
    "*/docs/process/standard-copies.md",
    # 3в. Процессная история окон: мандаты закрытых фич, опенинги, эскалации,
    #     точечные заморозки (живой мандат фиче-чат читает сам, не внешняя LLM)
    "docs/task-specs/*",
    "*/docs/task-specs/*",
    "docs/openings/*",
    "*/docs/openings/*",
    "docs/escalation/*",
    "*/docs/escalation/*",
    "docs/handoff-*.md",
    "*/docs/handoff-*.md",
    # 3г. SDD-артефакты фич (план/таски/research/отчёты) — процессная история;
    #     границы фич возвращаются keep-паттерном specs/*/spec.md
    "specs/*",
    "*/specs/*",
    # 4. Лок-файлы пакетных менеджеров
    "package-lock.json",
    "yarn.lock",
    "pnpm-lock.yaml",
    "poetry.lock",
    "Pipfile.lock",
    "Cargo.lock",
    "composer.lock",
    # 5. Сырые данные, таблицы и логи
    "*.csv",
    "*.tsv",
    "*.log",
    # 6. Бандлы, карты кода и ассеты
    "*.min.js",
    "*.min.css",
    "*.map",
    "*.svg",
    # 7. Прежние дампы этого скрипта, чтобы не утягивать их в новый дамп
    "project_dump*.txt",
    "*_dump.txt",
]

# Из исключённого возвращается в дамп (проверяется ДО exclude).
# Суть фичи (границы, REQ) — полезный контекст; план/таски/research —
# процессная история, отсекается.
DEFAULT_KEEP_PATTERNS = [
    "specs/*/spec.md",
    "*/specs/*/spec.md",
]

# Файлы, которые не выводятся в дамп (по имени)
SKIP_FILENAMES = {
    "collect_project.py",
    "collect_project2.py",
    "project_dump.txt",
}

# Предельный размер одного файла (в байтах)
MAX_FILE_SIZE = 5 * 1024 * 1024  # 5 МБ

# Размер чанка для проверки «текстовости»
PROBE_SIZE = 64 * 1024  # 64 КБ

# Дефолтный выходной файл (в gitignored tmp/, относительно корня проекта)
DEFAULT_OUT = "tmp/project_dump.txt"


# ---------- Логика фильтрации и проверки ----------


def is_doc(path: Path) -> bool:
    return path.suffix.lower() in DOC_EXTS


def is_code(path: Path) -> bool:
    if path.suffix.lower() in CODE_EXTS:
        return True
    if path.name in SPECIAL_CODE_NAMES:
        return True
    if path.suffix == "":
        try:
            with path.open("rb") as f:
                first = f.readline(200)
            if first.startswith(b"#!"):
                return True
        except OSError:
            pass
    return False


def is_text(path: Path) -> bool:
    try:
        with path.open("rb") as f:
            chunk = f.read(PROBE_SIZE)
    except OSError:
        return False
    if not chunk:
        return True

    if chunk[:2] in (b"\xff\xfe", b"\xfe\xff") or chunk[:3] == b"\xef\xbb\xbf":
        return True

    if b"\x00" in chunk:
        return False

    decoder = codecs.getincrementaldecoder("utf-8")()
    try:
        decoder.decode(chunk, final=False)
        return True
    except UnicodeDecodeError:
        try:
            chunk.decode("cp1251")
            return True
        except UnicodeDecodeError:
            return False


def read_text_smart(path: Path) -> str:
    raw = path.read_bytes()
    if raw[:2] in (b"\xff\xfe", b"\xfe\xff"):
        return raw.decode("utf-16", errors="replace")
    if raw[:3] == b"\xef\xbb\xbf":
        return raw[3:].decode("utf-8", errors="replace")
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError:
        pass
    try:
        return raw.decode("cp1251")
    except UnicodeDecodeError:
        pass
    return raw.decode("latin-1", errors="replace")


def matches_any_pattern(rel_posix: str, filename: str, patterns: Iterable[str]) -> bool:
    for pat in patterns:
        if fnmatch.fnmatch(rel_posix, pat) or fnmatch.fnmatch(filename, pat):
            return True
    return False


def dir_may_contain_keeps(dir_rel: str, keep_patterns: Iterable[str]) -> bool:
    """True, если внутри каталога могут лежать keep-файлы (по префиксу keep-паттерна
    по сегментам пути). Такие каталоги обход не отрезает, чтобы keep успел сработать."""
    dparts = dir_rel.split("/") if dir_rel != "." else []
    for pat in keep_patterns:
        pparts = pat.split("/")
        if len(pparts) <= len(dparts):
            continue
        if all(dp == pp or pp == "*" or fnmatch.fnmatch(dp, pp)
               for dp, pp in zip(dparts, pparts)):
            return True
    return False


def iter_files(root: Path, exclude_dirs: set[str], exclude_patterns: list[str]) -> List[Path]:
    result: List[Path] = []
    for dirpath, dirnames, filenames in os.walk(root):
        rel_dir = Path(dirpath).relative_to(root).as_posix()

        # Отсекаем папки на месте
        filtered_dirs = []
        for d in dirnames:
            dir_rel_path = f"{rel_dir}/{d}" if rel_dir != "." else d
            if d in exclude_dirs or d.endswith(".egg-info"):
                continue
            if matches_any_pattern(dir_rel_path, d, exclude_patterns) and not dir_may_contain_keeps(dir_rel_path, DEFAULT_KEEP_PATTERNS):
                continue
            filtered_dirs.append(d)
        dirnames[:] = filtered_dirs

        # Отбираем файлы
        for name in filenames:
            file_path = Path(dirpath) / name
            rel_file_path = file_path.relative_to(root).as_posix()

            if matches_any_pattern(rel_file_path, name, DEFAULT_KEEP_PATTERNS):
                result.append(file_path)
                continue
            if matches_any_pattern(rel_file_path, name, exclude_patterns):
                continue
            result.append(file_path)

    return result


def classify(files: List[Path]) -> Tuple[List[Path], List[Path], List[Path]]:
    docs: List[Path] = []
    code: List[Path] = []
    skipped: List[Path] = []

    for f in files:
        if not f.is_file():
            continue

        if f.name in SKIP_FILENAMES:
            skipped.append(f)
            continue

        try:
            size = f.stat().st_size
        except OSError:
            skipped.append(f)
            continue

        if size > MAX_FILE_SIZE:
            skipped.append(f)
            continue

        if is_doc(f):
            docs.append(f)
            continue

        if is_code(f):
            code.append(f)
            continue

        if is_text(f):
            code.append(f)
        else:
            skipped.append(f)

    docs.sort(key=lambda p: (p.suffix.lower() != ".md", str(p).lower()))
    code.sort(key=lambda p: str(p).lower())
    return docs, code, skipped


def write_header(out, title: str) -> None:
    out.write("=" * 48 + "\n")
    out.write(f"  {title}\n")
    out.write("=" * 48 + "\n\n")


def write_file(out, path: Path, root: Path) -> None:
    try:
        rel = path.relative_to(root)
    except ValueError:
        rel = path
    out.write("\n" + "-" * 48 + "\n")
    out.write(f"### FILE: {rel}\n")
    out.write("-" * 48 + "\n")
    try:
        content = read_text_smart(path)
    except Exception as e:  # noqa: BLE001
        out.write(f"<< ОШИБКА ЧТЕНИЯ: {e} >>\n")
        return
    out.write(content.rstrip("\n"))
    out.write("\n")


def build_dump(root: Path, out_path: Path, exclude_dirs: set[str], exclude_patterns: list[str]) -> None:
    skip_abs = {
        Path(__file__).resolve(),
        out_path.resolve(),
    }

    files = iter_files(root, exclude_dirs, exclude_patterns)
    files = [f for f in files if f.resolve() not in skip_abs]

    docs, code, skipped = classify(files)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    with out_path.open("w", encoding="utf-8") as out:
        write_header(out, "PROJECT DUMP")
        out.write(f"Корень проекта : {root.resolve()}\n")
        out.write(f"Дата сборки    : {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n")
        out.write(f"Документов     : {len(docs)}\n")
        out.write(f"Файлов кода    : {len(code)}\n")
        out.write(f"Пропущено      : {len(skipped)}\n")

        # -------- ЧАСТЬ 1. ДОКУМЕНТЫ --------
        write_header(out, "ЧАСТЬ 1. ДОКУМЕНТЫ")
        if not docs:
            out.write("<< документы не найдены >>\n")
        for f in docs:
            write_file(out, f, root)

        # -------- ЧАСТЬ 2. ПРОГРАММНЫЙ ПРОДУКТ --------
        write_header(out, "ЧАСТЬ 2. ПРОГРАММНЫЙ ПРОДУКТ")
        if not code:
            out.write("<< файлы кода не найдены >>\n")
        for f in code:
            write_file(out, f, root)

        # -------- Приложение: пропущенные --------
        out.write("\n" + "=" * 48 + "\n")
        out.write("  ПРИЛОЖЕНИЕ. ПРОПУЩЕННЫЕ ФАЙЛЫ (бинарные, крупные, служебные)\n")
        out.write("=" * 48 + "\n")
        if not skipped:
            out.write("<< нет >>\n")
        else:
            for f in sorted(skipped, key=lambda p: str(p).lower()):
                try:
                    rel = f.relative_to(root)
                except ValueError:
                    rel = f
                out.write(f"  - {rel}\n")

    print(f"[OK] Готово: {out_path}")
    print(f"     документов : {len(docs)}")
    print(f"     кода       : {len(code)}")
    print(f"     пропущено  : {len(skipped)}")


def parse_args(argv: List[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Собирает текстовые документы и скрипты проекта в один компактный файл "
                    "(для передачи контекста внешней LLM)."
    )
    parser.add_argument("--root", default=".", help="Корень проекта (по умолчанию текущая папка)")
    parser.add_argument("--out", default=DEFAULT_OUT, help=f"Имя выходного файла (по умолчанию {DEFAULT_OUT})")
    parser.add_argument(
        "--exclude", nargs="*", default=[],
        help="Дополнительные папки или паттерны для исключения"
    )
    return parser.parse_args(argv)


def main(argv: List[str] | None = None) -> int:
    args = parse_args(argv if argv is not None else sys.argv[1:])
    root = Path(args.root).resolve()
    if not root.is_dir():
        print(f"[ERR] Не найдена папка: {root}", file=sys.stderr)
        return 2

    exclude_dirs = set(DEFAULT_EXCLUDE_DIRS)
    exclude_patterns = list(DEFAULT_EXCLUDE_PATTERNS)

    for item in args.exclude:
        if "/" in item or "*" in item:
            exclude_patterns.append(item)
        else:
            exclude_dirs.add(item)

    out_path = Path(args.out)
    if not out_path.is_absolute():
        out_path = root / out_path

    build_dump(root, out_path, exclude_dirs, exclude_patterns)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
