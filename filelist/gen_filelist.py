#!/usr/bin/env python3
"""Generate project-root soc.f from RTL sources (Python 3, stdlib only)."""

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RTL_DIR = ROOT / "rtl"
INCLUDE_DIR = ROOT / "include"
OUTPUT = ROOT / "filelist/soc.f"

# Common HDL source extensions. Headers (.vh/.svh) are not standalone units.
RTL_EXTENSIONS = {".v", ".sv", ".vhd", ".vhdl", ".vp", ".vlog", ".verilog"}
SKIP_DIRS = {".git", ".svn", "__pycache__"}


def filelist_path(path):
    """Return a project-relative path using forward slashes, even on Windows."""
    value = "./" + path.relative_to(ROOT).as_posix()
    return '"' + value + '"' if any(c.isspace() for c in value) else value


def source_order(path):
    """Conventional package names first, regular RTL next, SoC top last."""
    name = path.stem.lower()
    if name.endswith(("_pkg", "_package")) or name in {"pkg", "package"}:
        priority = 0
    elif name == "soc_top":
        priority = 2
    else:
        priority = 1
    return priority, path.relative_to(ROOT).as_posix()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true",
                        help="Check whether soc.f is up to date without writing it.")
    parser.add_argument("--ext", action="append", default=[],
                        help="Add a source extension, for example --ext .vhp.")
    parser.add_argument("--first", action="append", default=[],
                        metavar="RTL_PATH",
                        help="Compile a source first (root-relative; repeat in dependency order).")
    parser.add_argument("--incdir", action="append", default=[],
                        metavar="DIR",
                        help="Add a root-relative include-search directory.")
    args = parser.parse_args()

    for directory in (RTL_DIR, INCLUDE_DIR):
        if not directory.is_dir():
            parser.error(f"Required directory not found: {directory}")

    extensions = RTL_EXTENSIONS | {
        "." + item.lower().lstrip(".") for item in args.ext
    }
    sources = sorted(
        (p for p in RTL_DIR.rglob("*")
         if p.is_file()
         and p.suffix.lower() in extensions
         and not any(part.startswith(".") or part in SKIP_DIRS
                     for part in p.relative_to(RTL_DIR).parts)),
        key=source_order,
    )
    if not sources:
        parser.error("No RTL sources found; existing soc.f was not changed.")

    first = []
    for filename in args.first:
        path = (ROOT / filename).resolve()
        if path not in sources:
            parser.error(f"--first source is not in the scanned RTL set: {filename}")
        if path not in first:
            first.append(path)
    sources = first + [p for p in sources if p not in first]

    incdirs = [INCLUDE_DIR]
    for item in args.incdir:
        path = (ROOT / item).resolve()
        if not path.is_relative_to(ROOT) or not path.is_dir():
            parser.error(f"--incdir must be an existing directory inside the project: {item}")
        if path not in incdirs:
            incdirs.append(path)

    lines = ["+incdir+" + filelist_path(p) for p in incdirs]
    lines += [filelist_path(p) for p in sources]
    content = "\n".join(lines) + "\n"
    previous = OUTPUT.read_text(encoding="utf-8") if OUTPUT.is_file() else None

    if args.check:
        if previous != content:
            print("soc.f is missing or out of date.", file=sys.stderr)
            return 1
        print(f"soc.f is up to date ({len(sources)} RTL sources).")
        return 0

    if previous != content:
        temporary = OUTPUT.with_suffix(".f.tmp")
        temporary.write_text(content, encoding="utf-8", newline="\n")
        temporary.replace(OUTPUT)
        print(f"Generated {OUTPUT} ({len(sources)} RTL sources).")
    else:
        print(f"Unchanged: {OUTPUT} ({len(sources)} RTL sources).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
