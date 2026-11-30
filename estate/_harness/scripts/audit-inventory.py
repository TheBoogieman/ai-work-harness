#!/usr/bin/env python3
"""audit-inventory.py — read-only inventory of an estate for the estate-auditor (CONSTITUTION §15).

It observes; it never writes, repairs or judges truth. It reports what the other
observers do not:

  tickets    every Tickets/<folder>/<folder>.md (year-9999 templates skipped): last
             Session Log stamp and its age, whether Current State exists and says
             "Closed", PR links in the header and the state words beside them,
             TODO markers in header and Current State, the walkthrough
             (<ID>-walkthrough.md, or a header link to another ticket's one: shared,
             CONSTITUTION §14.1), older explainer/Q&A files, and the
             Agent-Prompts/Agent-Output ledger (prompts with no output and the reverse);
             the sources a walkthrough can draw on (Session Log entries, AI-Knowledge
             notes, evidence notebooks with saved output, Work Map pipeline pages that
             link the ticket) and a fixed list of walkthrough gaps
  documents  every Markdown file under General AI-Knowledge and General Human
             Knowledge, plus the root AGENTS.md, CONSTITUTION.md, README.md and
             folder-map.md: kind, 'Last reviewed:' age, TODO count, size, broken
             #anchors in relative links, missing relative file targets in the
             root documents, missing pipeline-page sections (a pipeline home that has
             a <pipeline>_PAGES folder is read with every page in it, whatever its name), a
             Ticket history of more than three tickets with no Start here line, a
             home section whose form is not the one shape the Doc-Pipeline-Home skill
             gives it, and Sources written other than as the collapsed callout on a
             pipeline page (#437), and duplicate first headings
  audits     the newest YYYYMMDD-estate-audit*.md report in General Human
             Knowledge/Audits/ and the
             Work commit it recorded ("Work commit audited: <sha>"), plus the files
             changed since that commit (the incremental audit scope)

Ticket recognition is deliberately grammar-free (a folder holding <folder>/<folder>.md),
the same rule check-work-map.py uses, so the one ticket grammar stays in ticket-grammar.sh.
Broken file links outside the root documents, orphans and unmapped tickets are
check-work-map.py's job; run both.
Exit code is always 0 (an observer), 2 only for bad arguments.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import subprocess
import sys
from pathlib import Path
from urllib.parse import unquote

LAST_REVIEWED_RE = re.compile(r"Last reviewed:\s*(\d{4}-\d{2}-\d{2})")
# A Session Log heading is the 14-digit stamp, then a title or nothing: an untitled
# "## 20260615132700" is still an entry, so the stamp may end the line.
SESSION_RE = re.compile(r"^## (\d{14})(?:[ \t]|$)", re.M)
PR_RE = re.compile(r"https://github\.com/[^/\s)]+/[^/\s)]+/pull/\d+")
STATE_WORDS_RE = re.compile(r"\b(draft|in review|open|merged|closed|abandoned)\b", re.I)
# A header that states "Pull Requests: None" (same line or first bullet) has no PR on purpose,
# so the walkthrough gap "no PR link in header" does not apply to it.
PR_NONE_RE = re.compile(r"^Pull Requests:[ \t]*(?:\n[ \t]*-?[ \t]*)?None\b", re.M | re.I)
LINK_RE = re.compile(r"(?<!!)\[[^\]]*\]\(<?([^)\s>]+)>?(?:\s+\"[^\"]*\")?\)")
FENCE_RE = re.compile(r"^\s*(```|~~~)")
WALKTHROUGH_RE = re.compile(r"^.+-\d+-walkthrough\.md$")
SHARED_WALKTHROUGH_RE = re.compile(r"\]\(<?\.\./([^/()<>\s]+)/([^/()<>\s]+-\d+-walkthrough\.md)>?\)")
LEGACY_DOC_RE = re.compile(r"(explainer-source|walkthrough-QA|implementation-walkthrough)\.md$", re.I)
LEDGER_RE = re.compile(r"^(\d{2})-.+\.md$")
# Fixed pipeline-page sections the audit reports when absent; Dependency Chain added by #333.
PIPELINE_SECTIONS = ["Identity card", "How it works", "Dependency Chain", "Deploy", "Validate", "Behaviour and traps", "Ticket history"]
# Where a pipeline keeps the sections that left its home: the folder beside the home whose name is
# the home's plus this suffix (#427, #435). The home's missing-section list is worked out over the
# home and every page in that folder, so a section may sit in a page of any name.
PIPELINE_PAGES_SUFFIX = "_PAGES"
# A Ticket history longer than this needs a Start here line naming the tickets to read first (#431).
START_HERE_OVER = 3
ROOT_DOCS = ["AGENTS.md", "CONSTITUTION.md", "README.md", "folder-map.md"]
SKIP_DIRS = {"Logs", "Dump", ".git", "_retired", ".ipynb_checkpoints"}


def slug(heading: str) -> str:
    """GitHub-style heading anchor: lowercase, drop punctuation except - and _, spaces to hyphens."""
    text = re.sub(r"[^a-z0-9 _-]", "", heading.strip().lower())
    return text.replace(" ", "-")


def prose_lines(text: str, keep_code: bool = False) -> list[str]:
    """Lines outside fenced code blocks; inline code spans blanked unless keep_code."""
    out, fenced = [], False
    for line in text.splitlines():
        if FENCE_RE.match(line):
            fenced = not fenced
            out.append("")
            continue
        if fenced:
            out.append("")
        else:
            out.append(line.replace("`", "") if keep_code else re.sub(r"`[^`]*`", "", line))
    return out


def anchors_of(path: Path, cache: dict[Path, set[str]]) -> set[str]:
    if path not in cache:
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            cache[path] = set()
            return cache[path]
        found = set()
        # Heading slugs keep inline-code text, as GitHub does.
        for line, raw in zip(prose_lines(text, keep_code=True), text.splitlines()):
            match = re.match(r"^#{1,6}\s+(.*?)\s*#*\s*$", line)
            if match:
                found.add(slug(match.group(1)))
                # Obsidian-style fragments (anchor-style.py --to obsidian) are the heading text itself.
                found.add(match.group(1).strip().lower())
                # anchor-style.py writes that text with its backticks, where the line above has them
                # stripped, so a heading holding inline code is known in both spellings (#406).
                as_written = re.match(r"^#{1,6}\s+(.*?)\s*#*\s*$", raw)
                if as_written:
                    found.add(as_written.group(1).strip().lower())
        cache[path] = found
    return cache[path]


def broken_anchors(path: Path, root: Path, cache: dict[Path, set[str]]) -> list[str]:
    broken = []
    text = path.read_text(encoding="utf-8", errors="replace")
    for number, line in enumerate(prose_lines(text), start=1):
        for target in LINK_RE.findall(line):
            if "#" not in target or re.match(r"^[a-z][a-z0-9+.-]*:", target, re.I):
                continue
            file_part, fragment = target.split("#", 1)
            # Skip empty fragments, Obsidian block refs and GitHub line anchors (#L12, #L1-L14).
            if not fragment or fragment.startswith("^") or re.fullmatch(r"L\d+(-L\d+)?", fragment):
                continue
            dest = path if not file_part else (path.parent / unquote(file_part)).resolve()
            if root not in dest.parents or dest.suffix.lower() != ".md" or not dest.is_file():
                continue  # missing files are check-work-map.py's finding; outside the estate is not ours
            if unquote(fragment).lower() not in anchors_of(dest, cache):
                broken.append(f"{number}: {target}")
    return broken


def broken_file_links(path: Path) -> list[str]:
    """Relative links whose target file or folder does not exist. Used for the root documents
    only: check-work-map.py resolves links in the knowledge trees and tickets, not at the root."""
    broken = []
    text = path.read_text(encoding="utf-8", errors="replace")
    for number, line in enumerate(prose_lines(text), start=1):
        for target in LINK_RE.findall(line):
            file_part = target.split("#", 1)[0]
            if not file_part or re.match(r"^[a-z][a-z0-9+.-]*:", file_part, re.I):
                continue  # same-file anchors and URLs are not file links
            if not (path.parent / unquote(file_part)).exists():
                broken.append(f"{number}: {target}")
    return broken


def age_days(date_text: str | None, today: dt.date) -> int | None:
    if not date_text:
        return None
    try:
        return (today - dt.date.fromisoformat(date_text)).days
    except ValueError:
        return None


def section(text: str, heading: str) -> str:
    match = re.search(rf"^##\s+{re.escape(heading)}\s*$(.*?)(?=^##\s|\Z)", text, re.M | re.S)
    return match.group(1) if match else ""


def executed_notebooks(folder: Path) -> tuple[int, int]:
    """(notebooks, notebooks with saved non-error output) under the ticket's Checks/ and SQL/.

    An error output is not evidence: a template cell that failed (for example a missing
    profile) leaves an output behind, so only non-error outputs count as saved output.
    """
    books = sorted(folder.glob("Checks/*.ipynb")) + sorted(folder.glob("SQL/**/*.ipynb"))
    executed = 0
    for book in books:
        try:
            cells = json.loads(book.read_text(encoding="utf-8")).get("cells", [])
        except (OSError, ValueError):
            continue
        executed += any(o.get("output_type") != "error" for c in cells for o in c.get("outputs", []))
    return len(books), executed


def ticket_record(folder: Path, today: dt.date, pipeline_links: dict[str, list[str]]) -> dict:
    md = folder / f"{folder.name}.md"
    text = md.read_text(encoding="utf-8", errors="replace")
    head = text.split("\n## ", 1)[0]
    current = section(text, "Current State")
    stamps = SESSION_RE.findall(text)
    last = stamps[-1] if stamps else None
    last_age = None
    if last:
        last_age = (today - dt.datetime.strptime(last[:8], "%Y%m%d").date()).days
    now_line = next((l.strip() for l in current.splitlines() if l.strip().lower().startswith("- now:")), "")
    prs = []
    for line in head.splitlines():
        for url in PR_RE.findall(line):
            states = STATE_WORDS_RE.findall(line)
            prs.append({"url": url, "state_words": sorted({s.lower() for s in states})})
    prompts = {m.group(1): p.name for p in (folder / "Agent-Prompts").glob("*.md") if (m := LEDGER_RE.match(p.name))}
    outputs = {m.group(1): p.name for p in (folder / "Agent-Output").glob("*.md") if (m := LEDGER_RE.match(p.name))}
    walkthrough = sorted(p.name for p in folder.glob("*.md") if WALKTHROUGH_RE.match(p.name) and not LEGACY_DOC_RE.search(p.name))
    shared = False
    if not walkthrough:
        for other, name in SHARED_WALKTHROUGH_RE.findall(head):
            if (folder.parent / unquote(other) / unquote(name)).is_file():
                walkthrough, shared = [f"../{unquote(other)}/{unquote(name)}"], True
                break
    notes = [p for p in (folder / "AI-Knowledge").glob("*.md") if p.name != "_index.md"]
    books, executed = executed_notebooks(folder)
    pages = pipeline_links.get(folder.name, [])
    # Fixed gap vocabulary so audit reports stay comparable run to run.
    gaps = [label for label, missing in (
        ("no walkthrough", not walkthrough),
        ("no Work Map pipeline page links this ticket", not pages),
        ("no PR link in header", not prs and not PR_NONE_RE.search(head)),
        ("no AI-Knowledge notes", not notes),
        ("no evidence notebook with saved output", not executed),
        ("at most one Session Log entry", len(stamps) <= 1),
    ) if missing]
    return {
        "ticket": folder.name,
        "record": str(md),
        "last_session": last,
        "last_session_age_days": last_age,
        "has_current_state": bool(current.strip()),
        "now": now_line[:200],
        "closed": now_line.lower().startswith("- now: closed"),
        "pull_requests": prs,
        "todo_markers": len(re.findall(r"\bTODO\b", head + current)),
        "walkthrough": walkthrough,
        "walkthrough_shared": shared,
        "legacy_docs": sorted(p.name for p in folder.glob("*.md") if LEGACY_DOC_RE.search(p.name)),
        "prompts": len(prompts),
        "outputs": len(outputs),
        "prompts_without_output": sorted(prompts[n] for n in prompts if n not in outputs),
        "outputs_without_prompt": sorted(outputs[n] for n in outputs if n not in prompts),
        "session_entries": len(stamps),
        "ai_knowledge_notes": len(notes),
        "notebooks": books,
        "notebooks_with_output": executed,
        "pipeline_pages": pages,
        "walkthrough_gaps": gaps,
    }


def ticket_history(text: str) -> tuple[int, bool]:
    """How many tickets a page's Ticket history lists, and whether it opens with a Start here
    line (#431). A ticket is one list item, or one table row, that begins with a link; the section
    ends at the next heading of the same level. Only the page's own text is read."""
    section = re.search(r"^##[ \t]+Ticket history[ \t#]*$(.*?)(?=^##[ \t]|\Z)", text, re.M | re.S)
    if not section:
        return 0, False
    body = section.group(1)
    tickets = len(re.findall(r"^[ \t]*(?:[-*][ \t]+|\|[ \t]*)\[", body, re.M))
    start = bool(re.search(r"^[ \t]*(?:[-*>][ \t]+)?\**Start here\b", body, re.M))
    return tickets, start


# Section shapes (#437): the Doc-Pipeline-Home skill gives each home section ONE form, because
# homes written by separate agent runs drifted into tables, bullets and paragraphs for the same
# section, and a reader could not tell where a fact would be. Each line of a section is put in a
# class below; a section is off its shape when it holds a class its shape does not allow, or lacks
# one it needs. Only a section that is present and has content is judged: a missing section is
# already missing_pipeline_sections, and an empty one has no form yet. Lines that say what is not
# known yet (TODO) are allowed anywhere, as the skill's provenance rule asks for them.
#   allowed: the line classes the section may hold
#   needs:   (description, test over the section's lines) pairs, each of which must hold
SHAPE_BOLD_BULLET_RE = re.compile(r"^[-*+][ \t]+\*\*[^*]+\*\*")
SHAPE_SOURCES_CALLOUT_RE = re.compile(r"^>[ \t]*\[!quote\]-[ \t]*Sources\b", re.I)


def shape_class(line: str) -> str:
    """The class of one non-blank line of a section, read outside code fences."""
    if line.startswith(">"):
        return "callout"
    if line.lstrip().startswith("|"):
        return "table"
    if line[:1] in (" ", "\t"):
        return "continuation"
    if re.match(r"^\d+[.)][ \t]", line):
        return "numbered"
    if re.match(r"^[-*+][ \t]", line):
        return "bold-bullet" if SHAPE_BOLD_BULLET_RE.match(line) else "bullet"
    if line.startswith("###"):
        return "sub"
    if re.match(r"^(?:\*\*)?TODO\b", line):
        return "todo"
    return "para"


def table_after(lines: list[str], label: str) -> bool:
    """Whether a line holding label is followed, past blank lines, by a table."""
    for index, line in enumerate(lines):
        if label.lower() in line.lower():
            rest = [later for later in lines[index + 1:] if later.strip()]
            return bool(rest) and rest[0].lstrip().startswith("|")
    return False


SECTION_SHAPES = {
    "Identity card": ({"table", "callout", "todo"},
                      [("the table", lambda ls, cs: "table" in cs)]),
    "How it works": ({"para", "numbered", "continuation", "table", "sub", "callout", "todo"},
                     [("a numbered flow", lambda ls, cs: "numbered" in cs),
                      ("a Where each step runs table", lambda ls, cs: table_after(ls, "Where each step runs")),
                      ("at most one sub-heading", lambda ls, cs: cs.count("sub") <= 1)]),
    "Scheduling and triggers": ({"bold-bullet", "continuation", "callout", "todo"},
                                [("bold-labelled bullets", lambda ls, cs: "bold-bullet" in cs)]),
    # No prose here: the only paragraphs are the two labels the shape names, classed apart below.
    "Change recipes": ({"label", "bullet", "bold-bullet", "continuation", "table", "sub", "callout", "todo"},
                       [("the Skills for this pipeline list", lambda ls, cs: any("Skills for this pipeline" in l for l in ls)),
                        ("a This pipeline's values table", lambda ls, cs: table_after(ls, "This pipeline's values"))]),
    # Each trap is a bold-labelled bullet, `- **<trap>:** …`, so a plain bullet is off the shape.
    "Behaviour and traps": ({"bold-bullet", "continuation", "callout", "todo"},
                            [("bold-labelled bullets", lambda ls, cs: "bold-bullet" in cs)]),
    "Read before": ({"bullet", "bold-bullet", "continuation", "todo"},
                    [("bullets", lambda ls, cs: "bullet" in cs or "bold-bullet" in cs)]),
    # The Start here line is the one paragraph Ticket history holds (#431); it is classed apart.
    "Ticket history": ({"bullet", "bold-bullet", "continuation", "todo", "start-here"},
                       [("bullets", lambda ls, cs: "bullet" in cs or "bold-bullet" in cs)]),
}
SHAPE_NAMES = {"table": "a table", "numbered": "a numbered list", "bullet": "a plain bullet",
               "bold-bullet": "a bullet", "para": "a paragraph", "sub": "a sub-heading",
               "callout": "a callout", "continuation": "an indented line", "code": "a code block"}


def sources_issues(text: str) -> list[str]:
    """Sources written other than as the collapsed callout (#437), on a home or a sibling page:
    a plain Sources: line, or a Sources callout that is not collapsed. Outside code fences only."""
    issues = []
    for number, line in enumerate(prose_lines(text, keep_code=True), start=1):
        if re.match(r"^(?:\*\*)?Sources:", line):
            issues.append(f"line {number}: a plain Sources: line, not the collapsed > [!quote]- Sources callout")
        elif (re.match(r"^>[ \t]*(?:\*\*)?Sources:", line)
              or (re.match(r"^>[ \t]*\[!quote\][+]?[ \t]*Sources\b", line, re.I) and not SHAPE_SOURCES_CALLOUT_RE.match(line))):
            issues.append(f"line {number}: a Sources callout that is not collapsed (> [!quote]- Sources)")
    return issues


def shape_issues(text: str) -> list[str]:
    """Each home section, of the seven the skill gives a shape, whose form is not its shape (#437)."""
    issues = []
    sections = re.split(r"^##[ \t]+(.+?)[ \t#]*$", text, flags=re.M)
    for name, body in zip(sections[1::2], sections[2::2]):
        rule = SECTION_SHAPES.get(name.strip())
        if rule is None:
            continue
        allowed, needs = rule
        lines, classes, fenced = [], [], False
        for line in body.splitlines():
            if FENCE_RE.match(line):
                if not fenced:
                    classes.append("code")
                fenced = not fenced
                continue
            if fenced or not line.strip():
                continue
            lines.append(line)
            kind = shape_class(line)
            if name.strip() == "Ticket history" and kind == "para" and re.match(r"^\**Start here\b", line):
                kind = "start-here"
            # Change recipes holds two label lines and no other paragraph.
            if (name.strip() == "Change recipes" and kind == "para"
                    and re.match(r"^\**(?:Skills for this pipeline:|This pipeline's values)", line)):
                kind = "label"
            classes.append(kind)
        if not classes:
            continue
        wrong = [SHAPE_NAMES.get(kind, kind) for kind in dict.fromkeys(classes) if kind not in allowed]
        lacking = [what for what, test in needs if not test(lines, classes)]
        if wrong or lacking:
            parts = ([f"holds {', '.join(wrong)}"] if wrong else []) + ([f"lacks {', '.join(lacking)}"] if lacking else [])
            issues.append(f"{name.strip()}: " + "; ".join(parts))
    return issues


def doc_kind(rel: str) -> str:
    if rel in ROOT_DOCS:
        return "root"
    if "/Work Map/Pipelines/" in rel:
        # Pipelines/<p>.md is the pipeline page, its home; a file in the folder Pipelines/<p>_PAGES/
        # is one of its sibling pages (#427, #435).
        return "pipeline-page" if "/" not in rel.split("/Work Map/Pipelines/", 1)[1] else "pipeline-part"
    if "/Work Map/Repos/" in rel:
        return "repo-card"
    if "/Work Map/" in rel:
        return "work-map"
    if "/Skills/" in rel:
        return "skill"
    if rel.startswith("General Human Knowledge/Repo Workflows/"):
        return "runbook"
    if rel.startswith("General Human Knowledge/Audits/"):
        return "audit"
    if rel.startswith("General Human Knowledge/Retrospectives/"):
        return "retrospective"
    if rel.startswith("General Human Knowledge/"):
        return "human-reference"
    return "topic-note"


def document_records(root: Path, today: dt.date, stale_days: int) -> list[dict]:
    files = [root / name for name in ROOT_DOCS if (root / name).is_file()]
    for tree in ("General AI-Knowledge", "General Human Knowledge"):
        for dirpath, dirnames, filenames in os.walk(root / tree):
            dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
            files += [Path(dirpath) / f for f in sorted(filenames) if f.endswith(".md")]
    cache: dict[Path, set[str]] = {}
    records, titles = [], {}
    for path in files:
        rel = path.relative_to(root).as_posix()
        text = path.read_text(encoding="utf-8", errors="replace")
        reviewed = LAST_REVIEWED_RE.search(text)
        age = age_days(reviewed.group(1) if reviewed else None, today)
        kind = doc_kind(rel)
        title_match = re.search(r"^#\s+(.+)$", text, re.M)
        title = title_match.group(1).strip() if title_match else ""
        if title:
            titles.setdefault(title.lower(), []).append(rel)
        headings = anchors_of(path, cache)
        missing, history_tickets, start_here = [], 0, False
        if kind == "pipeline-page":
            # A home that has its folder keeps its longer sections in sibling pages there, so every
            # page of the folder is read with it (#435: no page name is required). A section that
            # is in none of them is still missing. A symlinked page is skipped, as elsewhere.
            pages = path.parent / (path.stem + PIPELINE_PAGES_SUFFIX)
            if pages.is_dir() and not pages.is_symlink():
                for page in sorted(pages.rglob("*.md")):
                    if page.is_file() and not page.is_symlink():
                        headings = headings | anchors_of(page, cache)
            missing = [s for s in PIPELINE_SECTIONS if slug(s) not in headings]
            history_tickets, start_here = ticket_history(text)
        # Section shapes are a home's (#437); the Sources callout is every pipeline page's.
        shapes = shape_issues(text) if kind == "pipeline-page" else []
        if kind in ("pipeline-page", "pipeline-part"):
            shapes += sources_issues(text)
        records.append({
            "path": rel,
            "kind": kind,
            "title": title,
            "last_reviewed": reviewed.group(1) if reviewed else None,
            "review_age_days": age,
            "stale": age is not None and age > stale_days,
            "lines": text.count("\n") + 1,
            "todo_markers": len(re.findall(r"\bTODO\b", text)),
            "broken_anchors": broken_anchors(path, root, cache),
            "broken_links": broken_file_links(path) if kind == "root" else [],
            "missing_pipeline_sections": missing,
            "section_shape_issues": shapes,
            "ticket_history_tickets": history_tickets,
            "needs_start_here": history_tickets > START_HERE_OVER and not start_here,
        })
    duplicates = {t: paths for t, paths in titles.items() if len(paths) > 1}
    for record in records:
        record["duplicate_title_with"] = [p for p in duplicates.get(record["title"].lower(), []) if p != record["path"]]
    return records


def is_bucket_only(path: Path) -> bool:
    """True when a report's first "# " heading says "bucket only": a run limited to some buckets."""
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith("# "):
            return "bucket only" in line.lower()
    return False


def audit_state(root: Path) -> dict:
    # The §15 report name only; other dated notes in Audits/ (e.g. handoffs) are not audits.
    audits = sorted((root / "General Human Knowledge" / "Audits").glob("[0-9]" * 8 + "-estate-audit*.md"))
    # A report titled "… bucket only" covered some buckets, not the estate, so it is not the baseline
    # for "changed since the last audit"; harness-status skips it the same way (#331).
    audits = [path for path in audits if not is_bucket_only(path)]
    state = {"latest_report": None, "recorded_commit": None, "changed_since": None}
    if not audits:
        return state
    latest = audits[-1]
    state["latest_report"] = latest.relative_to(root).as_posix()
    match = re.search(r"Work commit audited:\s*`?([0-9a-f]{7,40})", latest.read_text(encoding="utf-8", errors="replace"))
    if match:
        state["recorded_commit"] = match.group(1)
        try:
            out = subprocess.run(
                ["git", "-C", str(root), "log", "--name-only", "--pretty=format:", f"{match.group(1)}..HEAD"],
                capture_output=True, text=True, check=True,
            ).stdout
            state["changed_since"] = sorted({l for l in out.splitlines() if l.strip()})
        except (subprocess.CalledProcessError, FileNotFoundError):
            state["changed_since"] = None
    return state


def main() -> int:
    parser = argparse.ArgumentParser(description="Read-only estate inventory for the estate-auditor.")
    parser.add_argument("--root", default=str(Path(__file__).resolve().parents[2]), help="estate root (default: this script's estate)")
    parser.add_argument("--json", action="store_true", help="print the full inventory as JSON")
    parser.add_argument("--stale-days", type=int, default=int(os.environ.get("HARNESS_KNOWLEDGE_STALE_DAYS", "90")),
                        help="review age that counts as stale (default HARNESS_KNOWLEDGE_STALE_DAYS or 90)")
    args = parser.parse_args()
    root = Path(args.root).expanduser().resolve()
    if not (root / "Tickets").is_dir():
        print(f"audit-inventory: no Tickets/ under {root}", file=sys.stderr)
        return 2

    today = dt.date.today()
    # Which Work Map pipeline pages mention each ticket folder (pages link tickets by path).
    pipeline_links: dict[str, list[str]] = {}
    folders = sorted(p for p in (root / "Tickets").iterdir() if p.is_dir())
    # Sibling pages in a pipeline's folder count too (#427), each named by its path under Pipelines/.
    pipelines_dir = root / "General AI-Knowledge" / "Work Map" / "Pipelines"
    for page in sorted(list(pipelines_dir.glob("*.md")) + list(pipelines_dir.glob("*/*.md"))):
        text = page.read_text(encoding="utf-8", errors="replace")
        for folder in folders:
            if folder.name in text:
                pipeline_links.setdefault(folder.name, []).append(page.relative_to(pipelines_dir).as_posix())
    tickets = []
    for folder in folders:
        if folder.name.startswith("9999") or not (folder / f"{folder.name}.md").is_file():
            continue
        tickets.append(ticket_record(folder, today, pipeline_links))
    documents = document_records(root, today, args.stale_days)
    inventory = {"root": str(root), "date": today.isoformat(), "tickets": tickets, "documents": documents, "audits": audit_state(root)}

    if args.json:
        print(json.dumps(inventory, indent=2))
        return 0

    open_prs = [t for t in tickets if t["pull_requests"] and not t["closed"]]
    print(f"audit-inventory: {root} on {today}")
    print(f"  tickets: {len(tickets)}; closed: {sum(t['closed'] for t in tickets)}; "
          f"with walkthrough: {sum(bool(t['walkthrough']) for t in tickets)}; open with PR links: {len(open_prs)}")
    for t in tickets:
        notes = []
        if not t["has_current_state"]:
            notes.append("no Current State")
        if t["prompts_without_output"]:
            notes.append(f"prompts without output: {', '.join(t['prompts_without_output'])}")
        if t["outputs_without_prompt"]:
            notes.append(f"outputs without prompt: {', '.join(t['outputs_without_prompt'])}")
        if t["closed"] and not t["walkthrough"]:
            notes.append("closed without walkthrough")
        if t["todo_markers"]:
            notes.append(f"{t['todo_markers']} TODO in header/Current State")
        if t["walkthrough_gaps"] and not t["walkthrough"]:
            notes.append("walkthrough gaps: " + ", ".join(t["walkthrough_gaps"]))
        if notes:
            print(f"  NOTE ticket {t['ticket']}: " + "; ".join(notes))
    stale = [d for d in documents if d["stale"]]
    print(f"  documents: {len(documents)}; stale (> {args.stale_days} days): {len(stale)}; "
          f"undated: {sum(d['last_reviewed'] is None for d in documents)}")
    for d in documents:
        if d["broken_anchors"]:
            print(f"  NOTE broken anchor(s) in {d['path']}: " + "; ".join(d["broken_anchors"][:5]))
        if d["broken_links"]:
            print(f"  NOTE broken link(s) in {d['path']}: " + "; ".join(d["broken_links"][:5]))
        if d["missing_pipeline_sections"]:
            print(f"  NOTE pipeline page {d['path']} lacks: {', '.join(d['missing_pipeline_sections'])}")
        for issue in d["section_shape_issues"]:
            print(f"  NOTE pipeline page {d['path']} off its shape (Doc-Pipeline-Home section shapes): {issue}")
        if d["needs_start_here"]:
            print(f"  NOTE pipeline page {d['path']} lists {d['ticket_history_tickets']} tickets and has no "
                  f"'Start here' line naming the three to read first")
        if d["duplicate_title_with"]:
            print(f"  NOTE duplicate title '{d['title']}': {d['path']} = {', '.join(d['duplicate_title_with'])}")
    audits = inventory["audits"]
    print(f"  latest audit: {audits['latest_report'] or 'none'}; recorded commit: {audits['recorded_commit'] or 'none'}; "
          f"files changed since: {len(audits['changed_since']) if audits['changed_since'] is not None else 'n/a'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
