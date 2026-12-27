#!/usr/bin/env python3
"""find-records.py: ranked word search over an estate's Markdown records, best match first.

    python3 _harness/scripts/find-records.py "<the question>" "<the same thing in other words>"

Each quoted argument is one wording of the same question. It prints the ten records that match best:
the file and line to open, the record's title, and the words around the match. `recall` starts here
when a request names no ticket, pipeline, repo or exact term (#447).

WHY NOT rg ALONE. A wide `rg` cut off by `head` keeps the first lines in folder order, not the best
ones, so the right line often never appears. This ranks every section of every record instead. It
matches words, not meaning: when none of the ten answers, ask again in other words, or use `rg`.

WHAT IT READS. The Markdown files under Tickets/ and the General folders that git does not ignore,
Session Logs included. The year-9999 example ticket is skipped, as the other scripts skip it.

NOTHING IS STORED. The index is built in memory on every call and is gone when the call ends, so it
can never be out of date and nothing is written in the estate (#76). Standard library only.

Exit status: 0, matches or none; 2 when it was called wrongly or cannot run here.
"""

from __future__ import annotations

import argparse
import re
import sqlite3
import subprocess
import sys
from pathlib import Path

RESULTS = 10

# Words that say nothing about the subject. Left in, "how do we" would match every record.
COMMON = set(
    "the a an and or of in on at for with my me i we our you your it its this that these those is are "
    "was were be been do did does how what when where which who why from by as to had has have not no "
    "can could should would so up out one he him his she her they".split()
)


def fail(message: str) -> int:
    """Say why the search cannot run and what to use instead, without a traceback."""
    print(f"find-records: {message} Search with rg instead.", file=sys.stderr)
    return 2


def record_names(root: Path) -> list[str]:
    """Every Markdown record git knows or would add, so a note written a moment ago is found and an
    ignored log is not. git prints the paths; Python's own walk would have to copy .gitignore's rules."""
    listed = subprocess.run(
        ["git", "-C", str(root), "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", "*.md"],
        capture_output=True, check=True,
    ).stdout.decode("utf-8", "replace")
    # A set, because a file in a merge conflict is listed more than once.
    return sorted({name for name in listed.split("\0") if re.match(r"Tickets/(?!9999)|General ", name)})


def build_index(root: Path) -> tuple[sqlite3.Connection, dict[str, str]]:
    """Put each section of each record in a full-text table held in memory; also return the titles."""
    index = sqlite3.connect(":memory:")
    # porter: "backfilled" also finds "backfill". remove_diacritics: "cafe" also finds "café".
    index.execute(
        "create virtual table section using fts5(path unindexed, line unindexed, title, heading, body, "
        'tokenize="porter unicode61 remove_diacritics 2")'
    )
    titles = {}
    for name in record_names(root):
        try:
            text = (root / name).read_text("utf-8", "replace")
        except OSError:  # deleted since the last commit, so there is nothing to find in it
            continue
        found = re.search(r"^# (.+)$", text, re.M)
        titles[name] = found[1].strip() if found else Path(name).stem
        line = 1
        # A section is a heading and what follows it. One Session Log entry is one section, so a
        # long ticket is judged by its best entry and not by its length.
        for part in re.split(r"(?m)^(?=#{2,4} )", text):
            first = part.split("\n", 1)[0]
            heading = first.lstrip("# ").strip() if first.startswith("##") else ""
            index.execute("insert into section values(?,?,?,?,?)", (name, line, titles[name], heading, part))
            line += part.count("\n")
    return index, titles


def search(index: sqlite3.Connection, wordings: list[str]) -> list[tuple[str, int, str, str]]:
    """Rank the records over all the wordings; return (path, line, heading, words around the match)."""
    score: dict[str, float] = {}
    best: dict[str, tuple[str, int, str, str]] = {}
    for wording in wordings:
        words = {w for w in re.findall(r"\w+", wording.lower()) if len(w) > 1 and w not in COMMON}
        if not words:
            continue
        # A wording counts for as much as it says: four words or more are a full vote, one word is a
        # quarter of one. Without this, single words drown the results of the whole question.
        weight = min(1.0, len(words) / 4)
        query = " OR ".join(f'"{word}"' for word in sorted(words))
        ranked: list[str] = []
        for path, line, heading, around in index.execute(
            # A match in the title or heading counts for more than one in the text.
            "select path, line, heading, snippet(section, 4, '', '', ' … ', 28) from section "
            "where section match ? order by bm25(section, 0, 0, 6, 4, 1) limit 200", (query,)
        ):
            # A ticket and its other files are one result, or one ticket could fill the list.
            ticket = re.match(r"Tickets/[^/]+/", path)
            record = ticket[0] if ticket else path
            if record not in ranked:
                ranked.append(record)
                best.setdefault(record, (path, line, heading, " ".join(around.split())))
        # Add up places, not raw scores: scores from two wordings are not on the same scale. A record
        # several wordings find rises above one that a single wording finds.
        for place, record in enumerate(ranked[:40]):
            score[record] = score.get(record, 0.0) + weight / (10 + place)
    order = sorted(score, key=lambda record: (-score[record], record))
    return [best[record] for record in order[:RESULTS]]


def main() -> int:
    # Windows consoles default to a code page that cannot print every record's characters.
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="backslashreplace", newline="\n")
    parser = argparse.ArgumentParser(description="Ranked word search over the estate's Markdown records.")
    parser.add_argument("wording", nargs="+", help="the question, quoted; more arguments are the same question in other words")
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2],
                        help="estate root (default: this script's estate)")
    options = parser.parse_args()
    try:
        index, titles = build_index(options.root)
    except sqlite3.OperationalError as problem:  # a Python built without SQLite's full-text module
        return fail(f"this Python's SQLite cannot do full-text search ({problem}).")
    except (OSError, subprocess.CalledProcessError):
        return fail(f"git could not list the files of {options.root}.")
    results = search(index, options.wording)
    if not results:
        print("No record holds any of these words. Try other words, or search with rg.")
        return 0
    for number, (path, line, heading, around) in enumerate(results, 1):
        print(f"{number}. {path}:{line}")
        print(f"   {titles[path][:140]}")
        print(f"   {heading[:100]} | {around[:260]}" if heading else f"   {around[:260]}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
