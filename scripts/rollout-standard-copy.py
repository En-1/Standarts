#!/usr/bin/env python3
"""Раскатка канона в копии проектов по реестру `docs/process/standard-copies.md`.

Делает ровно три вещи и ничего больше:
  1. кладёт содержимое канона в путь копии;
  2. переписывает относительные ссылки на абсолютный URL стандарта — но ТОЛЬКО там, где
     проект не содержит этого файла у себя (иначе относительная ссылка рабочая, и трогать её
     незачем; так ФинПлан со своим полным слепком сохраняет относительные ссылки);
  3. ставит врезку «КОПИЯ СТАНДАРТА» после заголовка H1 (режим `зеркало`; для `точно` — нет,
     это исполняемый код).

Аргументы — пути копий из реестра (`проект:путь`), либо `--mode дрейф` для всех строк дрейфа.
Без `--apply` только показывает, что сделает.
"""
import os
import sys
import importlib.util

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
_spec = importlib.util.spec_from_file_location(
    "chk", os.path.join(HERE, "scripts", "check-standard-copies.py"))
chk = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(chk)

BANNER = ("> **КОПИЯ СТАНДАРТА.** Канон — `standarts/%s`; при расхождении\n"
          "> главнее канон. Обновляет мета-чат при раскатке, руками этот файл не правим.")


def absolutize(text, canon_rel, project_root):
    """Относительные ссылки → абсолютный URL стандарта там, где файла нет у проекта."""
    import re
    base = os.path.dirname(canon_rel).replace(os.sep, "/")

    def repl(m):
        target = m.group(1)
        if "://" in target or target.startswith(("#", "mailto:")):
            return m.group(0)
        path, anchor = (target.split("#", 1) + [""])[:2]
        resolved = os.path.normpath(os.path.join(base, path)).replace(os.sep, "/")
        if os.path.exists(os.path.join(project_root, resolved)):
            return m.group(0)
        url = chk.STD_URL_PREFIX + resolved + (("#" + anchor) if anchor else "")
        return "](" + url + ")"

    return re.sub(r"\]\(([^)\s]+)\)", repl, text)


def with_banner(text, canon_rel):
    lines = text.split("\n")
    banner = (BANNER % canon_rel).split("\n")
    for i, line in enumerate(lines):
        if line.startswith("# "):
            return "\n".join(lines[:i + 1] + [""] + banner + lines[i + 1:])
    return "\n".join(banner + [""] + lines)


def main():
    apply = "--apply" in sys.argv
    want = [a for a in sys.argv[1:] if not a.startswith("--")]
    if apply and not want and "--all" not in sys.argv:
        sys.exit("пустой want = ВСЕ строки реестра; подтверди флагом --all "
                 "(урок волны 2026-10-30)")
    rows = chk.expand(chk.parse_registry(
        os.path.join(HERE, "docs", "process", "standard-copies.md")))
    done = 0
    for project, root, canon, inproj, mode in rows:
        if mode not in ("зеркало", "точно", "дрейф"):
            continue
        if want and ("%s:%s" % (project, inproj)) not in want:
            continue
        canon_text = chk.read_norm(os.path.join(HERE, canon))
        if canon_text is None:
            print("нет канона:", canon)
            continue
        project_root = os.path.join(HERE, root)
        out = canon_text
        if mode != "точно" and canon.endswith(".md"):
            out = absolutize(out, canon, project_root)
            out = with_banner(out, canon)
        dest = os.path.join(project_root, inproj)
        if not apply:
            print("[показ] %s :: %s" % (project, inproj))
            continue
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        with open(dest, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(out if out.endswith("\n") else out + "\n")
        print("раскатано %s :: %s" % (project, inproj))
        done += 1
    print("итого:", done)


if __name__ == "__main__":
    sys.exit(main())
