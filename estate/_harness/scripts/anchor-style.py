#!/usr/bin/env python3
"""anchor-style.py — rewrite section links (`file.md#fragment`) between GitHub and Obsidian styles.

GitHub and VS Code resolve a fragment only as a GitHub slug (`#42-durable-evidence-gate`);
Obsidian resolves it only as the heading text (`#4.2%20Durable%20Evidence%20Gate`). An estate
keeps one style, recorded by the installer in `git config harness.linkstyle` (#406): Obsidian
style by default, because the fragment is then the heading as written; the public source keeps
GitHub slugs. --to converts to a style; --to with --check says whether the files are in it.

Usage:
  anchor-style.py --to obsidian|github [--check] [--history] PATH...

PATH is a Markdown file or a directory (searched recursively for *.md, skipping code checkouts
under GitHub/, Audits/, Retrospectives/, Logs/, Dump/ and _retired/). Each relative link
with a fragment is matched to a heading of its target file by heading text, then GitHub slug,
then — for renumbered sections — the slug without its leading section number, if that is
unique. Matched fragments are rewritten in the requested style; unmatched ones are left as
they are and listed. Exit 0 when every fragment resolved, 1 when any did not, 2 on bad
arguments.

--check writes nothing and is the test for a style (#406): it also exits 1 when any link would
be rewritten, and names each such file on an OTHER-STYLE line with its count, so an estate that
has become mixed is found in one pass.

Older Session Log entries are left alone by default (#397): in a file with a "## Session Log"
section, every entry but the newest is copied as it is and not reported, so a ticket file can be
passed whole. --history includes them (#406): converting a section link in an older entry is a
repair of its form, which the caller records with a repair entry (CONSTITUTION §6). Never pass
other dated or append-only records (audits, retrospectives) in bulk: the script edits what it is
given. A single link check-work-map.py reports in one is repaired on its own, in its address only
(CONSTITUTION §6.1, Section links; #437).

Obsidian decodes a link the way decodeURI does, so an encoded reserved character (%2C for a
comma, %3A for a colon, %26, %3F ...) never matches the heading again. An Obsidian fragment
therefore keeps those characters raw and encodes only spaces and the like (#397). Characters
outside ASCII are kept raw too, as ticket-files.py's encode keeps them in a path (#406). The two
differ on one character on purpose: a "?" is kept raw here, because it is legal inside a
fragment and decodeURI would leave %3F encoded, and is encoded there, because in a path it
would start a query.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path
from urllib.parse import unquote

LINK_RE = re.compile(r"(?<!!)(\[[^\]]*\]\()(<?)([^)\s>#]*)#([^)\s>]+)(>?\))")
FENCE_RE = re.compile(r"^\s*(```|~~~)")
# A closing run of "#" is stripped only after a space, as CommonMark reads it and check-work-map.py
# does, so "## C#" is the heading "C#" (#437). Stripping every trailing "#" turned a correct #C%23
# link into #C, which the map check then reported as a link in the other style.
HEADING_RE = re.compile(r"^#{1,6}\s+(.*?)(?:\s+#+)?\s*$")
# Folders a directory argument never descends into: bulk and generated files, the code checkouts
# an estate keeps under GitHub/, and the dated reports that are never rewritten (#406). A file
# named on the command line is always read, whatever folder it sits in.
SKIP_DIRS = {".git", "Logs", "Dump", "_retired", ".ipynb_checkpoints", "node_modules",
             "GitHub", "Audits", "Retrospectives"}


def github_slug(text: str) -> str:
    # Same rule as audit-inventory.py: inline-code text is kept, other punctuation dropped.
    return re.sub(r"[^a-z0-9 _-]", "", text.replace("`", "").strip().lower()).replace(" ", "-")


# Kept raw in an Obsidian fragment: unreserved characters, plus the reserved ones decodeURI leaves
# encoded, since Obsidian would then look for a heading spelt with the escape in it.
OBSIDIAN_SAFE = "-._~!$&'*+,;=:@/?"


def obsidian_fragment(text: str) -> str:
    # ASCII letters, digits and OBSIDIAN_SAFE stay; every other ASCII character (a space, a
    # bracket, a backtick) is percent-encoded; a character outside ASCII is kept as written.
    return "".join(c if (c.isascii() and c.isalnum()) or c in OBSIDIAN_SAFE or ord(c) > 127
                   else "".join(f"%{b:02X}" for b in c.encode("utf-8")) for c in text)


# A Session Log entry heading, in the strict form or an older one that opens with a date.
ENTRY_RE = re.compile(r"^## \d{8}")


def history_lines(lines: list[str]) -> range:
    """The line numbers (0-based) of every Session Log entry except the newest: history that is
    never rewritten. Empty when the file has no Session Log or fewer than two entries."""
    log = next((i for i, line in enumerate(lines) if re.match(r"^##\s+Session Log\s*#*\s*$", line)), None)
    if log is None:
        return range(0)
    entries = [i for i in range(log + 1, len(lines)) if ENTRY_RE.match(lines[i])]
    return range(entries[0], entries[-1]) if len(entries) > 1 else range(0)


def headings_of(path: Path, cache: dict[Path, list[str]]) -> list[str]:
    if path not in cache:
        found, fenced = [], False
        for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
            if FENCE_RE.match(line):
                fenced = not fenced
            elif not fenced and (m := HEADING_RE.match(line)):
                found.append(m.group(1))
        cache[path] = found
    return cache[path]


def resolve(fragment: str, headings: list[str]) -> str | None:
    """Return the heading a fragment points at, or None when it is absent or ambiguous."""
    wanted = unquote(fragment)
    for h in headings:
        if h.strip().lower() == wanted.strip().lower():
            return h
    for h in headings:
        if github_slug(h) == wanted.lower():
            return h
    # A renumbered section: compare slugs with the leading section number removed.
    bare = re.sub(r"^\d+-", "", github_slug(wanted))
    hits = [h for h in headings if re.sub(r"^\d+-", "", github_slug(h)) == bare]
    return hits[0] if len(hits) == 1 else None


def convert(path: Path, style: str, cache: dict, write: bool, with_history: bool = False) -> tuple[int, list[str]]:
    changed, unresolved, fenced, out = 0, [], False, []
    # newline="" on both the read and the write keeps each line's own ending byte for byte. The
    # default translation read CRLF as LF and, on Windows, wrote every LF back as CRLF, so a single
    # conversion rewrote the line endings of the whole document.
    with path.open(encoding="utf-8", newline="") as handle:
        text = handle.read()
    # with_history (--history) reads the older Session Log entries like any other line.
    history = range(0) if with_history else history_lines(text.splitlines())
    for number, line in enumerate(text.splitlines(keepends=True), start=1):
        if number - 1 in history:
            out.append(line)
            continue
        if FENCE_RE.match(line):
            fenced = not fenced
        if fenced or FENCE_RE.match(line):
            out.append(line)
            continue
        # Inline code spans are left untouched: a link written inside one is an example, not a link.
        # A code span inside a link's LABEL ([`x`](file.md#y)) is not that: the link is real, and
        # splitting the line on code spans hid it, so such links were never converted (#437). A
        # match is skipped only when its "](" falls inside a code span.
        spans = [(s.start(), s.end()) for s in re.finditer(r"`[^`]*`", line)]
        parts = [line]
        for i, part in enumerate(parts):

            def rewrite(m: re.Match) -> str:
                nonlocal changed
                opener = m.start(1) + len(m.group(1)) - 2
                if any(start <= opener < end for start, end in spans):
                    return m.group(0)
                head, lt, target, fragment, tail = m.groups()
                if re.match(r"^[a-z][a-z0-9+.-]*:", target, re.I) or fragment.startswith("^") \
                        or re.fullmatch(r"L\d+(-L\d+)?", fragment):
                    return m.group(0)
                dest = path if not target else (path.parent / unquote(target)).resolve()
                if dest.suffix.lower() != ".md" or not dest.is_file():
                    return m.group(0)
                heading = resolve(fragment, headings_of(dest, cache))
                if heading is None:
                    unresolved.append(f"{path}:{number}: #{fragment}")
                    return m.group(0)
                new = obsidian_fragment(heading) if style == "obsidian" else github_slug(heading)
                if new != fragment:
                    changed += 1
                return f"{head}{lt}{target}#{new}{tail}"

            parts[i] = LINK_RE.sub(rewrite, part)
        out.append("".join(parts))
    if write and changed:
        path.write_text("".join(out), encoding="utf-8", newline="")
    return changed, unresolved


def markdown_files(paths: list[str]) -> list[Path]:
    files = []
    for p in map(Path, paths):
        if p.is_dir():
            # Judged on the path BELOW the folder given, so a folder that itself sits under a
            # skipped name (a checkout under GitHub/) is still read when it is asked for.
            files += [f for f in sorted(p.rglob("*.md")) if not SKIP_DIRS & set(f.relative_to(p).parts)]
        elif p.suffix.lower() == ".md" and p.is_file():
            files.append(p)
        else:
            print(f"anchor-style: not a Markdown file or directory: {p}", file=sys.stderr)
            sys.exit(2)
    return files


def main() -> int:
    parser = argparse.ArgumentParser(description="Rewrite section links between GitHub and Obsidian styles.")
    parser.add_argument("--to", choices=["obsidian", "github"], required=True)
    parser.add_argument("--check", action="store_true",
                        help="write nothing; exit 1 when any link is unresolved or in the other style")
    parser.add_argument("--history", action="store_true",
                        help="include older Session Log entries (a repair of form; record it with a repair entry)")
    parser.add_argument("paths", nargs="+")
    args = parser.parse_args()
    cache: dict[Path, list[str]] = {}
    total, files_changed, unresolved, other = 0, 0, [], []
    for f in markdown_files(args.paths):
        n, bad = convert(f.resolve(), args.to, cache, write=not args.check, with_history=args.history)
        total += n
        files_changed += bool(n)
        unresolved += bad
        if n:
            other.append(f"{f}: {n} link(s)")
    verb = "would convert" if args.check else "converted"
    print(f"anchor-style: {verb} {total} link(s) in {files_changed} file(s) to {args.to} style.")
    # Under --check a link that would be rewritten is a file not yet in the asked style: name it
    # and fail, so "is this estate all one style" has a yes-or-no answer.
    if args.check:
        for item in other:
            print(f"OTHER-STYLE {item}")
    for item in unresolved:
        print(f"UNRESOLVED {item}")
    return 1 if unresolved or (args.check and total) else 0


if __name__ == "__main__":
    sys.exit(main())
