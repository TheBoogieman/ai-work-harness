#!/usr/bin/env bash
# Exercise navigation observation in generic temporary estates, never an operator's records.
# Standalone: source dev/demo/cases/work-map.case.sh; case_work_map
case_work_map() {
  local wm_repo wm_python
  wm_repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)" || return 1
  wm_python="${HARNESS_TEST_PYTHON:-python3}"
  # The override lets a caller prove this guard goes red against an absent or broken temp copy.
    "$wm_python" - "$wm_repo" "${HARNESS_WORK_MAP_HELPER:-$wm_repo/estate/_harness/scripts/check-work-map.py}" <<'PY'
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


HELPER = Path(sys.argv.pop()).resolve()
REPO = Path(sys.argv.pop()).resolve()
GAK = "General AI-Knowledge"
GHK = "General Human Knowledge"
MAP = f"{GAK}/Work Map"
TICKET = "Tickets/custom-case/custom-case.md"
WALKTHROUGH = "Tickets/custom-case/TASK-1-walkthrough.md"
# The repos property every fixture document carries, in the block-list form Obsidian writes. The
# fixture ticket's header lists the same repo, so the frontmatter checks find nothing to report.
FM_ORDERS = "---\nrepos:\n  - orders\n---\n"
# The healthy ticket links every retained file of its folder (#397): the support note directly and the
# knowledge note through the knowledge index it links.
TICKET_FILES = "\n## Ticket files\n- [Support](support.md)\n- [Knowledge index](AI-Knowledge/_index.md)\n"
# The template's agent pointer: a ticket header links the estate's rules (#397).
POINTER = ("> **For AI agents — read this first.** [AGENTS.md](../../AGENTS.md) is the pointer: read your "
           "row in its reading list, then this ticket's header and Current State. "
           "[CONSTITUTION.md](../../CONSTITUTION.md) is the rulebook it points into.\n\n")
TICKET_BODY = ("# TASK-1 - Orders\n\n" + POINTER + "Repos:\n- Work/GitHub/orders\n\n## Current State\n- Now: active.\n"
               + TICKET_FILES)
CARD_BODY = "[Ticket](../../../Tickets/custom-case/custom-case.md)\n[Knowledge](../../Topic/_index.md)\n"


# Ask the platform once whether it can make a REAL symlink. Stock Windows refuses without
# Developer Mode (WinError 1314), and these fixtures cannot be faked with copies. A CI runner
# must always be able to link: there these tests are the only coverage, so failing beats skipping.
def can_symlink():
    with tempfile.TemporaryDirectory(prefix="harness-link-probe-") as probe:
        target = Path(probe) / "target"
        target.write_text("probe\n", encoding="utf-8")
        link = Path(probe) / "link"
        try:
            link.symlink_to(target)
        except (OSError, NotImplementedError):
            return False
        return link.is_symlink()


CAN_SYMLINK = can_symlink()
if not CAN_SYMLINK and os.environ.get("CI"):
    print("BUG [work-map-symlink-probe]: this CI runner cannot create symlinks, so the symlink"
          " tests would be skipped where they are the only coverage", file=sys.stderr)
    sys.exit(1)


class WorkMapTests(unittest.TestCase):
    # Each test owns its tree and cleanup; the demo runner's EXIT trap remains untouched.
    def setUp(self):
        self.assertTrue(HELPER.is_file(), "[work-map-helper-present] helper is absent")
        self.scratch = tempfile.TemporaryDirectory(prefix="harness-work-map-")
        self.addCleanup(self.scratch.cleanup)
        self.root = Path(self.scratch.name) / "estate"
        self.root.mkdir()
        self.put("AGENTS.md", "# Agents\n")
        self.put("CONSTITUTION.md", "# Constitution\n")
        self.put(f"{GAK}/_index.md", "[Map](Work%20Map/_index.md)\n")
        self.put(f"{GHK}/_index.md", "[Runbooks](Repo%20Workflows/_index.md)\n")
        self.put(f"{GHK}/Repo Workflows/_index.md", "[Guide](guide.md)\n")
        self.put(f"{GHK}/Repo Workflows/guide.md", FM_ORDERS + "[Report](../Reports/report.md)\n")
        self.put(f"{GHK}/Reports/report.md", "# Authored report\n")
        self.put(f"{MAP}/_index.md", "[Orders](Repos/orders.md)\n")
        self.put(f"{MAP}/Repos/orders.md", FM_ORDERS +
                 "[Ticket](../../..//Tickets/custom-case/custom-case.md)\n"
                 "[Knowledge](../../Topic/_index.md)\n")
        self.put(TICKET, FM_ORDERS + TICKET_BODY)
        self.put("Tickets/custom-case/support.md", "[Primary](custom-case.md)\n")
        self.put("Tickets/custom-case/AI-Knowledge/_index.md",
                 "- detail.md - [Read note](detail.md) - local detail - when changing orders\n")
        self.put("Tickets/custom-case/AI-Knowledge/detail.md", "# Detail\n")
        self.put(f"{GAK}/Topic/_index.md", "[Note](Note%20One.md#note)\n")
        self.put(f"{GAK}/Topic/Note One.md", "# Note\n")

    def put(self, name, content):
        target = self.root / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content, encoding="utf-8")
        return target

    def run_check(self, *args, root=None):
        result = subprocess.run(
            [sys.executable, str(HELPER), "--root", str(root or self.root), "--json", *args],
            capture_output=True, text=True, check=False)
        self.assertEqual(result.stderr, "")
        report = json.loads(result.stdout)
        self.assertEqual(set(report), {"files_scanned", "links_checked", "history_links", "findings", "coverage"})
        for finding in report["findings"]:
            self.assertTrue({"code", "path", "line", "message"} <= set(finding))
        return result.returncode, report

    def codes(self, report):
        return {finding["code"] for finding in report["findings"]}

    # Paths of every finding with one code, so a test names exactly which documents it expects.
    def findings_for(self, report, code):
        return {finding["path"] for finding in report["findings"] if finding["code"] == code}

    # Called after every link-free assertion has passed, so a skip never hides a real failure.
    def skip_without_links(self, guard):
        if not CAN_SYMLINK:
            self.skipTest(f"SKIP [{guard}]: this platform cannot create symlinks;"
                          " the Linux/macOS CI lanes run it")

    def test_healthy_encoded_link_and_reachable_report(self):
        before = {str(path): path.read_bytes() for path in self.root.rglob("*") if path.is_file()}
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0)
        self.assertEqual(report["findings"], [])
        self.assertEqual(report["coverage"]["tickets"], 1)
        self.assertEqual(report["coverage"]["mapped"], 1)
        self.assertGreater(report["links_checked"], 0)
        self.assertEqual(report, self.run_check()[1])
        after = {str(path): path.read_bytes() for path in self.root.rglob("*") if path.is_file()}
        self.assertEqual(before, after, "[work-map-read-only] observation changed its inputs")

    # [work-map-frozen-audits] Earlier estate audit reports are frozen (never edited), so a link in
    # one whose target was later removed is counted as history, not raised as a finding; the newest
    # report is still checked like any other note. Red on a helper without history_links.
    def test_dead_link_in_earlier_audit_counts_as_history(self):
        self.put(f"{GHK}/_index.md", "[Runbooks](Repo%20Workflows/_index.md)\n[Audits](Audits/_index.md)\n")
        self.put(f"{GHK}/Audits/_index.md",
                 "[Old](20260101-estate-audit.md)\n[New](20260201-estate-audit.md)\n")
        self.put(f"{GHK}/Audits/20260101-estate-audit.md", "# Old\n[Gone](../../gone.md)\n")
        self.put(f"{GHK}/Audits/20260201-estate-audit.md", "# New\n")
        _, report = self.run_check()
        self.assertEqual(report["history_links"], 1)
        self.assertNotIn("MISSING_LINK", self.codes(report))
        self.put(f"{GHK}/Audits/20260201-estate-audit.md", "# New\n[Gone](../../gone.md)\n")
        _, report = self.run_check()
        self.assertEqual(report["history_links"], 1)
        self.assertIn("MISSING_LINK", self.codes(report))

    def test_missing_link_warning_and_strict(self):
        self.put("Tickets/custom-case/support.md", "# Support\n[Missing](absent%20note.md)\n")
        exit_code, report = self.run_check()
        self.assertEqual(exit_code, 0)
        missing = [item for item in report["findings"] if item["code"] == "MISSING_LINK"]
        self.assertEqual(len(missing), 1)
        self.assertEqual(missing[0]["line"], 2)
        self.assertEqual(missing[0]["path"], "Tickets/custom-case/support.md")
        self.assertEqual(self.run_check("--strict")[0], 1)

    def test_unmapped_primary_not_satisfied_by_index_link(self):
        self.put(f"{MAP}/Repos/orders.md", FM_ORDERS + "[Knowledge](../../Topic/_index.md)\n")
        self.put(f"{MAP}/_index.md", "[Orders](Repos/orders.md)\n"
                 "[Ticket](../../../Tickets/custom-case/custom-case.md)\n")
        exit_code, report = self.run_check()
        self.assertEqual(exit_code, 0)
        self.assertIn("UNMAPPED_TICKET", self.codes(report))
        self.assertEqual(report["coverage"]["mapped"], 0)

    def test_missing_entity_and_orphan_not_alias_guess(self):
        self.put(f"{MAP}/_index.md", "[Orders alias](Repos/missing.md)\n")
        self.put(f"{GAK}/Topic/omitted.md", "# Omitted\n")
        _, report = self.run_check()
        self.assertIn("MISSING_ENTITY", self.codes(report))
        orphans = {item["path"] for item in report["findings"] if item["code"] == "ORPHAN_NOTE"}
        self.assertIn(f"{GAK}/Topic/omitted.md", orphans)
        self.assertIn(f"{MAP}/Repos/orders.md", orphans)
        # An orphan entity cannot make its ticket discoverable from the map index.
        self.assertEqual(report["coverage"]["mapped"], 0)
        self.assertIn("UNMAPPED_TICKET", self.codes(report))

    def test_scope_fences_comments_inline_code_and_references(self):
        self.put("Tickets/custom-case/support.md", '''# Support
```markdown
[ignored](absent-fenced.md)
```
~~~
[ignored](absent-tilde.md)
~~~
`[ignored](absent-inline.md)` and ``[ignored](absent-double.md)``
<!-- [ignored](absent-comment.md)
[ignored](absent-multiline.md) -->
[primary][record]
[record]: custom-case.md "Primary"
[anchor](#support)
[web](https://example.invalid/no-file)
[mail](mailto:person@example.invalid)
[editor](vscode://file/not-a-file)
[vault](obsidian://open?vault=sample)
[placeholder](<path/to/note>)
''')
        for excluded in ("Logs", "Dump", ".git", "_retired", "SQL", "Checks"):
            self.put(f"Tickets/custom-case/{excluded}/bad.md", "[ignored](absent.md)\n")
        for excluded in ("Logs", "Dump", ".git", "_retired"):
            self.put(f"{GAK}/{excluded}/bad.md", "[ignored](absent.md)\n")
        self.put(f"{GAK}/Topic/ignored.ipynb", "not a notebook; must never be parsed")
        self.put("Tickets/not-a-ticket/support.md", "[ignored](absent.md)\n")
        self.put("GitHub/project/README.md", "[ignored](absent.md)\n")
        # Those ticket files are retained files (#397), so the ticket links them; linking one never
        # makes its Markdown parsed. A .git folder is git internals: reported, never entered.
        self.put(TICKET, FM_ORDERS + TICKET_BODY + "".join(
            f"- [{name}]({name}/bad.md)\n" for name in ("Logs", "Dump", "_retired", "SQL", "Checks")))
        _, report = self.run_check()
        self.assertEqual(self.codes(report), {"TICKET_FILE_SKIPPED", "ORPHAN_FILE"}, report["findings"])
        self.assertEqual(self.findings_for(report, "TICKET_FILE_SKIPPED"), {"Tickets/custom-case/.git"})
        # Never parsed, but a knowledge-tree file all the same: nothing links it (#397).
        self.assertEqual(self.findings_for(report, "ORPHAN_FILE"), {f"{GAK}/Topic/ignored.ipynb"})
        self.put("Tickets/custom-case/support.md", "[record]: absent.md\n[use][record]\n")
        self.assertIn("MISSING_LINK", self.codes(self.run_check()[1]))

    def test_custom_template_and_uninitialized_primary(self):
        self.put("Tickets/999912Z-CUSTOM-99999/999912Z-CUSTOM-99999.md",
                 "# Example\n## Current State\n[ignored](absent.md)\n")
        self.put("Tickets/custom-template/custom-template.md",
                 "# <BOARD>-<num> - <Short Ticket Description>\n## Current State\n")
        self.put("Tickets/custom-template/AI-Knowledge/_index.md", "- <file>.md - inert\n")
        self.put("Tickets/marked/marked.md", "# TASK-2\n## Current State\n")
        self.put("Tickets/marked/.not-a-ticket", "")
        _, report = self.run_check()
        self.assertEqual(report["coverage"]["tickets"], 1)
        self.assertEqual(report["coverage"]["mapped"], 1)
        self.assertEqual(report["coverage"]["uninitialized"], 1)
        self.assertIn("UNINITIALIZED_TICKET", self.codes(report))
        self.assertNotIn("UNMAPPED_TICKET", self.codes(report))
        self.assertFalse(report["coverage"]["complete"])

    # [work-map-index-real-links] (#397) An index is read like any other Markdown: its links are
    # routes, and a bare filename-first entry or a promotion declaration is not, because it links
    # nothing a reader or an editor's graph can follow. Red on a helper that still mints routes from
    # bare entries: the first run would find no orphan.
    def test_index_routing_and_promotion_not_grammar_validation(self):
        self.put(f"{GAK}/Topic/_index.md",
                 "- Note%20One.md - detail - read before changes\n"
                 "- old.md (promoted -> General AI-Knowledge/Promoted Topic)\n"
                 "- <file>.md - inert\n# - nonexistent.md - comment\n")
        self.put(f"{GAK}/Promoted Topic/Promoted Topic.md", "# Promoted\n")
        _, report = self.run_check()
        self.assertEqual(self.findings_for(report, "ORPHAN_NOTE"),
                         {f"{GAK}/Topic/Note One.md", f"{GAK}/Promoted Topic/Promoted Topic.md"})
        self.put(f"{GAK}/Topic/_index.md",
                 "- Note%20One.md - [Read note](Note%20One.md) - detail - read before changes\n"
                 "- old.md (promoted -> General AI-Knowledge/Promoted Topic) — "
                 "[Read promoted note](../Promoted%20Topic/Promoted%20Topic.md)\n"
                 "- <file>.md - inert\n# - nonexistent.md - comment\n")
        self.assertEqual(self.run_check("--strict")[0], 0)
        self.put(f"{GAK}/Topic/hidden.md", "# Hidden\n")
        self.put(f"{GAK}/Topic/_index.md", "[Directory](.)\n")
        self.assertIn("ORPHAN_NOTE", self.codes(self.run_check()[1]))

    def test_decoded_escape_symlink_and_absolute_legacy(self):
        outside = Path(self.scratch.name) / "outside.md"
        outside.write_text("[must-not-read](absent.md)\n", encoding="utf-8")
        self.put("Tickets/custom-case/support.md", "[legacy](" +
                 (self.root / TICKET).as_posix() + ")\n[external](" + outside.as_posix() + ")\n")
        self.assertEqual(self.run_check("--strict")[0], 0)
        self.skip_without_links("work-map-symlink-escape")
        (self.root / GAK / "escape.md").symlink_to(outside)
        self.put("Tickets/custom-case/support.md",
                 "[escape](%2e%2e/%2e%2e/%2e%2e/outside.md)\n"
                 "[symlink](../../General%20AI-Knowledge/escape.md)\n")
        _, report = self.run_check()
        self.assertIn("OUTSIDE_ESTATE", self.codes(report))
        self.assertNotIn("MISSING_LINK", self.codes(report))

    def test_missing_map_and_unavailable_root_never_block_default(self):
        (self.root / MAP / "_index.md").unlink()
        exit_code, report = self.run_check()
        self.assertEqual(exit_code, 0)
        self.assertNotIn("UNMAPPED_TICKET", self.codes(report))
        self.assertFalse(report["coverage"]["map_available"])
        exit_code, report = self.run_check(root=self.root / "absent")
        self.assertEqual(exit_code, 0)
        self.assertFalse(report["coverage"]["complete"])
        self.assertIn("UNAVAILABLE", self.codes(report))

    def test_default_root_is_helper_estate(self):
        copied = self.root / "_harness/scripts/check-work-map.py"
        copied.parent.mkdir(parents=True)
        shutil.copyfile(HELPER, copied)
        result = subprocess.run([sys.executable, str(copied), "--json", "--strict"],
                                cwd=self.scratch.name, capture_output=True, text=True, check=False)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(json.loads(result.stdout)["coverage"]["tickets"], 1)

    def test_separate_hook_preserves_validator_and_graceful_missing_python(self):
        # Execute the configured commands in the fixture, not the repository's real validator.
        hook_text = (REPO / "estate/_harness/hooks/hooks.example.json").read_text(encoding="utf-8")
        config = json.loads(hook_text)
        self.assertEqual(set(config), {"$comment", "version", "hooks"})
        hooks = config["hooks"]
        starts = hooks["sessionStart"]
        # Three entries since #439: the validator, this observer, and sync as its own last entry,
        # so neither the observer nor a sync note can mask the validator's verdict.
        self.assertEqual(len(starts), 3)
        self.assertIn("_harness/scripts/sync.sh start", starts[2]["bash"])
        # The validator entry's own line keeps its original text up to the timeoutSec; since #339 the
        # entry continues onto a second line with its Windows ('powershell') variant, which
        # [hooks-windows] checks. Every original field is still asserted exactly.
        original = '      { "type": "command", "bash": "bash _harness/scripts/check-ticket-log.sh", "cwd": ".", "timeoutSec": 60,\n'
        self.assertIn(original, hook_text)
        self.assertEqual({k: v for k, v in starts[0].items() if k != "powershell"},
                         {"type": "command", "bash": "bash _harness/scripts/check-ticket-log.sh",
                          "cwd": ".", "timeoutSec": 60})
        self.assertEqual(set(starts[0]), {"type", "bash", "cwd", "timeoutSec", "powershell"})
        self.assertNotIn("--strict", starts[1]["bash"])
        self.assertEqual(starts[1]["cwd"], ".")
        bash = shutil.which("bash")
        self.assertIsNotNone(bash)
        no_python = self.root / "empty-bin"
        no_python.mkdir()
        result = subprocess.run([bash, "-c", starts[1]["bash"]], cwd=self.root,
                                env={**os.environ, "PATH": str(no_python)},
                                capture_output=True, text=True, check=False)
        self.assertEqual(result.returncode, 0)
        self.assertIn("NOTE", result.stdout)
        self.assertIn("python3 unavailable", result.stdout)
        self.skip_without_links("work-map-hook-tools")
        tools = self.root / "test-bin"
        tools.mkdir()
        (tools / "python3").symlink_to(sys.executable)
        (tools / "bash").symlink_to(bash)
        environment = {**os.environ, "PATH": str(tools)}
        result = subprocess.run([bash, "-c", starts[1]["bash"]], cwd=self.root,
                                env=environment, capture_output=True, text=True, check=False)
        self.assertEqual(result.returncode, 0)
        self.assertIn("helper unavailable", result.stdout)
        self.put("_harness/scripts/check-ticket-log.sh", "exit 7\n")
        self.put("_harness/scripts/check-work-map.py", "raise SystemExit(4)\n")
        validator = subprocess.run([bash, "-c", starts[0]["bash"]], cwd=self.root,
                                   env=environment, capture_output=True, check=False)
        observer = subprocess.run([bash, "-c", starts[1]["bash"]], cwd=self.root,
                                  env=environment, capture_output=True, text=True, check=False)
        self.assertEqual(validator.returncode, 7)
        self.assertEqual(observer.returncode, 0)
        self.assertIn("NOTE", observer.stdout)

    def test_absolute_estate_alias_and_parenthesized_destinations(self):
        # Legacy absolute routes identify the same loaded record, including a symlinked root alias.
        alias = Path(self.scratch.name) / "estate-alias"
        if CAN_SYMLINK:
            alias.symlink_to(self.root, target_is_directory=True)
        else:
            alias = self.root
        self.put(f"{MAP}/Repos/orders.md", FM_ORDERS + f"[Ticket](<{alias / TICKET}>)\n"
                 "[Knowledge](../../Topic/_index.md)\n")
        self.put(f"{GAK}/Topic/_index.md", "[Note](Note%20One.md)\n"
                 "[Paren](note(1).md \"Title\")\n[Angle](<note two.md>)\n")
        self.put(f"{GAK}/Topic/note(1).md", "# Parentheses\n")
        self.put(f"{GAK}/Topic/note two.md", "# Spaces\n")
        self.assertEqual(self.run_check("--strict")[0], 0)
        self.skip_without_links("work-map-root-alias")

    def test_unreadable_markdown_and_symlinked_scope_are_incomplete(self):
        # Invalid UTF-8 deterministically exercises unavailable content even under privileged users.
        damaged = self.put(f"{GAK}/Topic/damaged.md", "")
        damaged.write_bytes(b"\xff")
        outside = Path(self.scratch.name) / "outside"
        outside.mkdir()
        (outside / "secret.md").write_text("[do-not-read](absent.md)\n", encoding="utf-8")
        if CAN_SYMLINK:
            (self.root / GAK / "linked-directory").symlink_to(outside, target_is_directory=True)
        exit_code, report = self.run_check()
        self.assertEqual(exit_code, 0)
        self.assertIn("UNAVAILABLE", self.codes(report))
        self.assertNotIn("MISSING_LINK", self.codes(report))
        self.assertFalse(report["coverage"]["complete"])
        self.skip_without_links("work-map-symlinked-scope")
        self.assertIn("OUTSIDE_ESTATE", self.codes(report))

    # [work-map-frontmatter-forms] Obsidian may save a list in flow form ([a, b]), quote its items,
    # leave an optional list empty or write CRLF line endings; each is the same list. The fixture's
    # three documents of a kind that carries repos (ticket, repo card, runbook) are counted as
    # expected and present. Red on a helper without the frontmatter coverage counts.
    def test_frontmatter_block_and_flow_lists_are_equivalent(self):
        _, report = self.run_check()
        self.assertEqual(report["coverage"]["frontmatter_expected"], 3)
        self.assertEqual(report["coverage"]["frontmatter_present"], 3)
        self.put(TICKET, "---\nrepos: [orders]\npipelines: []\n---\n" + TICKET_BODY)
        self.put(f"{MAP}/Repos/orders.md", "").write_bytes(
            ("---\nrepos: [\"orders\"]\n---\n" + CARD_BODY).replace("\n", "\r\n").encode("utf-8"))
        self.put(f"{GHK}/Repo Workflows/guide.md",
                 "---\nrepos:\n  - 'orders'\npipelines:\n---\n[Report](../Reports/report.md)\n")
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])
        self.assertEqual(report["coverage"]["frontmatter_present"], 3)

    # [work-map-frontmatter-missing] A ticket, walkthrough, repo card, pipeline page or runbook with
    # no repos property is a NOTE, never red: legacy records are grandfathered until a backfill. A
    # knowledge note needs none, and frontmatter holding other keys only still lacks repos.
    # Red on a helper without FRONTMATTER_MISSING.
    def test_frontmatter_missing_on_required_kinds(self):
        self.put(f"{MAP}/_index.md", "[Orders](Repos/orders.md)\n[Load](Pipelines/orders-load.md)\n")
        self.put(f"{MAP}/Pipelines/orders-load.md", "# Orders load\n")
        self.put(WALKTHROUGH, "---\naliases: [Walkthrough]\n---\n# TASK-1 walkthrough\n")
        self.put(TICKET, TICKET_BODY)
        exit_code, report = self.run_check()
        self.assertEqual(exit_code, 0)
        self.assertEqual(self.findings_for(report, "FRONTMATTER_MISSING"),
                         {TICKET, WALKTHROUGH, f"{MAP}/Pipelines/orders-load.md"})
        self.assertEqual(report["coverage"]["frontmatter_expected"], 5)
        self.assertEqual(report["coverage"]["frontmatter_present"], 2)
        self.assertEqual(self.run_check("--strict")[0], 1)

    # [work-map-frontmatter-unknown] A repos value names a repo card (Work Map/Repos/<value>.md) and a
    # pipelines value a pipeline page (Work Map/Pipelines/<value>.md), on any scanned document that
    # carries them; the finding's target is the missing page. A wiki-link or a path is not a page
    # name, so its finding has no target. Red on a helper without UNKNOWN_REPO and UNKNOWN_PIPELINE.
    def test_frontmatter_unknown_values(self):
        self.put(f"{GAK}/Topic/Note One.md", "---\nrepos:\n  - ghost\npipelines: [nightly]\n---\n# Note\n")
        self.put(f"{GHK}/Repo Workflows/guide.md",
                 "---\nrepos: [\"[[orders]]\"]\n---\n[Report](../Reports/report.md)\n")
        _, report = self.run_check()
        unknown = sorted((item["code"], item["path"], item.get("target", "")) for item in report["findings"]
                         if item["code"] in {"UNKNOWN_REPO", "UNKNOWN_PIPELINE"})
        self.assertEqual(unknown, [
            ("UNKNOWN_PIPELINE", f"{GAK}/Topic/Note One.md", f"{MAP}/Pipelines/nightly.md"),
            ("UNKNOWN_REPO", f"{GAK}/Topic/Note One.md", f"{MAP}/Repos/ghost.md"),
            ("UNKNOWN_REPO", f"{GHK}/Repo Workflows/guide.md", "")])
        self.put(f"{MAP}/_index.md",
                 "[Orders](Repos/orders.md)\n[Ghost](Repos/ghost.md)\n[Nightly](Pipelines/nightly.md)\n")
        self.put(f"{MAP}/Repos/ghost.md", "---\nrepos: [ghost]\n---\n# Ghost\n")
        self.put(f"{MAP}/Pipelines/nightly.md", "---\nrepos: [ghost]\npipelines: [nightly]\n---\n# Nightly\n")
        self.put(f"{GHK}/Repo Workflows/guide.md", FM_ORDERS + "[Report](../Reports/report.md)\n")
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])

    # [work-map-frontmatter-ticket-match] A ticket's repos equals the GitHub/<repo> entries of its
    # header Repos list (read from the raw text, so a backticked entry counts; any other entry, such
    # as the estate itself, is prose). Its walkthrough carries at least the ticket's repos (a shared
    # walkthrough may cover more). Red on a helper without FRONTMATTER_MISMATCH.
    def test_frontmatter_ticket_and_walkthrough_match_header(self):
        header = ("# TASK-1 - Orders\n\n" + POINTER + "Repos:\n- Work/GitHub/orders\n- `Work/GitHub/billing`\n"
                  "- Work (the estate records)\n\n## Current State\n- Now: active.\n"
                  + TICKET_FILES + "- [Walkthrough](TASK-1-walkthrough.md)\n")
        self.put(f"{MAP}/_index.md", "[Orders](Repos/orders.md)\n[Billing](Repos/billing.md)\n")
        self.put(f"{MAP}/Repos/billing.md", "---\nrepos: [billing]\n---\n# Billing\n")
        self.put(TICKET, FM_ORDERS + header)
        self.put(WALKTHROUGH, "---\nrepos: []\n---\n# TASK-1 walkthrough\n")
        _, report = self.run_check()
        self.assertEqual(self.findings_for(report, "FRONTMATTER_MISMATCH"), {TICKET, WALKTHROUGH})
        self.put(TICKET, "---\nrepos: [billing, orders]\n---\n" + header)
        self.put(WALKTHROUGH, "---\nrepos:\n  - orders\n  - billing\n---\n# TASK-1 walkthrough\n")
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])

    # [work-map-frontmatter-header-label-forms] The header's Repos label is read when it is bold or
    # annotated, as hand-written headers often are: a ticket listing a repo under "**Repos:**" with
    # repos: [] is a mismatch, and one listing it under "Repos (confirmed by discovery):" with that
    # repo matches. Red on a helper that reads only the bare "Repos:" line (#331).
    def test_frontmatter_header_repos_label_forms(self):
        def ticket(label):
            return (f"# TASK-1 - Orders\n\n{POINTER}{label}\n- Work/GitHub/orders\n\n"
                    "## Current State\n- Now: active.\n" + TICKET_FILES)
        for label in ("**Repos:**", "**Repos**:", "Repos (confirmed by discovery):"):
            self.put(TICKET, "---\nrepos: []\n---\n" + ticket(label))
            _, report = self.run_check()
            self.assertEqual(self.findings_for(report, "FRONTMATTER_MISMATCH"), {TICKET}, label)
            self.put(TICKET, FM_ORDERS + ticket(label))
            exit_code, report = self.run_check("--strict")
            self.assertEqual(exit_code, 0, (label, report["findings"]))

    # [work-map-frontmatter-entity-self] A repo card lists its own name in repos; a pipeline page lists
    # its own slug in pipelines (it is that value's owner) beside the repos that host it.
    # Red on a helper without FRONTMATTER_MISMATCH for entity pages.
    def test_frontmatter_entity_pages_name_themselves(self):
        load = f"{MAP}/Pipelines/orders-load.md"
        self.put(f"{MAP}/_index.md", "[Orders](Repos/orders.md)\n[Load](Pipelines/orders-load.md)\n")
        self.put(load, "---\nrepos: [orders]\npipelines: []\n---\n# Orders load\n")
        self.put(f"{MAP}/Repos/orders.md", "---\nrepos: []\n---\n" + CARD_BODY)
        _, report = self.run_check()
        self.assertEqual(self.findings_for(report, "FRONTMATTER_MISMATCH"), {f"{MAP}/Repos/orders.md", load})
        self.put(load, "---\nrepos: [orders]\npipelines: [orders-load]\n---\n# Orders load\n")
        self.put(f"{MAP}/Repos/orders.md", FM_ORDERS + CARD_BODY)
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])

    # [work-map-frontmatter-malformed] Frontmatter is the plain subset Obsidian writes. No YAML comment
    # (other scripts read a "# ..." line as a Markdown heading, so a comment could become a ticket's
    # title), a closed block, list values for repos and pipelines, no repeated key. A "---" further
    # down a file is a thematic break, not frontmatter.
    # Red on a helper without FRONTMATTER_COMMENT and FRONTMATTER_MALFORMED.
    def test_frontmatter_malformed_and_comments(self):
        self.put(TICKET, "---\n# TODO fill in\nrepos:\n  - orders\n---\n" + TICKET_BODY)
        _, report = self.run_check()
        comments = [(item["path"], item["line"]) for item in report["findings"]
                    if item["code"] == "FRONTMATTER_COMMENT"]
        self.assertEqual(comments, [(TICKET, 2)])
        # The comment is not the ticket's title, so the ticket still counts as initialized.
        self.assertEqual(report["coverage"]["tickets"], 1)
        self.assertNotIn("UNINITIALIZED_TICKET", self.codes(report))
        self.put(TICKET, FM_ORDERS + TICKET_BODY)
        card = f"{MAP}/Repos/orders.md"
        for broken in ("---\nrepos:\n  - orders\n",                      # never closed
                       "---\nrepos: orders\n---\n",                      # a single value, not a list
                       "---\nrepos: [orders\n---\n",                     # flow list never closed
                       "---\nrepos: [orders]\nrepos: [orders]\n---\n",  # repeated key
                       # An unquoted ": " inside any value makes Obsidian drop the whole block.
                       "---\nrepos: [orders]\nsummary: Orders: nightly load\n---\n"):
            self.put(card, broken + CARD_BODY)
            _, report = self.run_check()
            self.assertEqual(self.findings_for(report, "FRONTMATTER_MALFORMED"), {card}, broken)
        # The same value quoted is plain YAML that Obsidian reads, so it is not a finding.
        self.put(card, "---\nrepos: [orders]\nsummary: \"Orders: nightly load\"\n---\n" + CARD_BODY)
        _, report = self.run_check()
        self.assertNotIn("FRONTMATTER_MALFORMED", self.codes(report))
        self.put(card, FM_ORDERS + CARD_BODY)
        self.put("Tickets/custom-case/support.md",
                 "# Support\n\n---\n\nrepos: [ghost]\n[Primary](custom-case.md)\n")
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])


    # [work-map-older-titles] (#421) An older entry's title is the heading other files link to by
    # its text, so a pull request number or an address in it cannot be given a link without
    # breaking those section links. The older-entry reading skips title lines. Red on a helper that
    # reads older titles: OLDER_ENTRY_LINKS appears for a log whose only unlinked references are in
    # an older title.
    # (#425) The newest entry's title is not read either: reporting a number there asks for a link
    # inside a heading, which is the same fault one entry later. Red on a helper that reads the
    # newest title: UNLINKED_PR appears for a log whose only unlinked reference is in that title.
    def test_older_entry_title_is_not_counted(self):
        log = ("\n## Session Log\n## 20260101120000 - PR #1 merged, see https://old.invalid\n"
               "- Merged [PR #1](https://old.invalid/pr/1).\n"
               "## 20260102120000 - PR #2 opened at https://new.invalid, see Agent-Output/01-load.md\n"
               "- Opened [PR #2](https://new.invalid/pr/2).\n")
        self.put("Tickets/custom-case/Agent-Output/01-load.md", "# output\n")
        self.put(TICKET, FM_ORDERS + TICKET_BODY + log)
        _, report = self.run_check()
        self.assertNotIn("OLDER_ENTRY_LINKS", self.codes(report))
        # A file named in the newest title is not asked for a link either.
        self.assertNotIn("UNLINKED_FILE", self.codes(report))
        _, listed = self.run_check("--history")
        self.assertEqual([c for c in self.codes(listed) if c.endswith("_OLDER")], [])
        # The newest entry's title is not read either; its body still is.
        self.assertNotIn("UNLINKED_PR", self.codes(report))
        self.assertNotIn("BARE_URL", self.codes(report))
        self.put(TICKET, FM_ORDERS + TICKET_BODY + log.replace(
            "- Opened [PR #2](https://new.invalid/pr/2).", "- Opened PR #2."))
        _, report = self.run_check()
        self.assertIn("UNLINKED_PR", self.codes(report))

    # [work-map-external-links] (#368) A web address left in prose and a pull request named by
    # number without a link are each one NOTE per file with a count. Linked labels, code and the
    # frontmatter are ignored, and an autolink still counts as bare. Red on a helper without
    # check_external_links: neither code ever appears.
    # (#410) The same two in OLDER Session Log entries are one estate-wide note with counts, or one
    # note per ticket and pattern with --history; repaired, they are gone. Red on a helper that
    # blanks older entries: OLDER_ENTRY_LINKS never appears.
    def test_external_links_bare_and_unlinked_pr(self):
        log = ("\n## Session Log\n## 20260101120000 - Old entry\n- Merged PR #1, see https://old.invalid\n"
               "## 20260102120000 - New entry\n- Opened PR #2 at https://new.invalid/pr/2\n"
               "- Linked [PR #3](https://new.invalid/pr/3) and `PR #4 https://code.invalid`\n")
        self.put(TICKET, FM_ORDERS + TICKET_BODY + log)
        self.put(f"{GAK}/Topic/Note One.md", "# Note\nSee <https://auto.invalid> and PR #5.\n")
        _, report = self.run_check()
        found = {(item["path"], item["code"]): item for item in report["findings"]
                 if item["code"] in ("BARE_URL", "UNLINKED_PR")}
        self.assertEqual(set(found), {(TICKET, "BARE_URL"), (TICKET, "UNLINKED_PR"),
                                      (f"{GAK}/Topic/Note One.md", "BARE_URL"),
                                      (f"{GAK}/Topic/Note One.md", "UNLINKED_PR")})
        # The per-file notes count the newest entry only: one bare address and one PR, both on its
        # first bullet.
        self.assertTrue(found[(TICKET, "BARE_URL")]["message"].startswith("1 "))
        self.assertTrue(found[(TICKET, "UNLINKED_PR")]["message"].startswith("1 "))
        self.assertEqual(found[(TICKET, "UNLINKED_PR")]["line"], 23)
        # The older entry's pair is one estate-wide note with both counts and the file count.
        older = [item for item in report["findings"] if item["code"] == "OLDER_ENTRY_LINKS"]
        self.assertEqual([item["path"] for item in older], ["Tickets"])
        self.assertTrue(older[0]["message"].startswith("1 bare web address(es) and 1 unlinked"), older[0]["message"])
        self.assertIn("of 1 ticket file(s)", older[0]["message"])
        # --history names the ticket and the line of the older entry instead of the one count.
        _, listed = self.run_check("--history")
        per_ticket = {item["code"]: item for item in listed["findings"] if item["code"].endswith("_OLDER")}
        self.assertEqual(set(per_ticket), {"BARE_URL_OLDER", "UNLINKED_PR_OLDER"})
        self.assertEqual({item["path"] for item in per_ticket.values()}, {TICKET})
        self.assertEqual(per_ticket["UNLINKED_PR_OLDER"]["line"], 21)
        self.assertNotIn("OLDER_ENTRY_LINKS", self.codes(listed))
        # Masked, the same references are clean, the older entry's included, and --strict passes again.
        self.put(TICKET, FM_ORDERS + TICKET_BODY + log.replace(
            "Opened PR #2 at https://new.invalid/pr/2", "Opened [PR #2](https://new.invalid/pr/2)").replace(
            "Merged PR #1, see https://old.invalid", "Merged [PR #1](https://old.invalid)"))
        self.put(f"{GAK}/Topic/Note One.md", "# Note\nSee [the page](https://auto.invalid) and [PR #5](https://x.invalid).\n")
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])

    # [work-map-unlinked-file] (#384) A ticket file that names one of its own files by path
    # without linking it is one NOTE with a count of distinct files. Inline code is read, because
    # that is how a path is written; a path that does not exist, a path under a script or config
    # folder, a fenced block and every Session Log entry but the newest are ignored. Red on a
    # helper without check_file_mentions: the code never appears.
    def test_unlinked_file_named_in_a_ticket(self):
        self.put("Tickets/custom-case/Agent-Output/01-load.md", "# output\n")
        self.put("Tickets/custom-case/Agent-Output/02-review.md", "# review\n")
        self.put("_harness/scripts/tool.sh", "echo\n")
        log = ("\n## Session Log\n## 20260101120000 - Old entry\n- Wrote `Agent-Output/01-load.md`.\n"
               "## 20260102120000 - New entry\n- Output in `Agent-Output/01-load.md`, reviewed in Agent-Output/02-review.md.\n"
               "- Again `Agent-Output/01-load.md`; changed `_harness/scripts/tool.sh`; no such `Agent-Output/09-gone.md`.\n"
               "```\nAgent-Output/02-review.md\n```\n")
        self.put(TICKET, FM_ORDERS + TICKET_BODY + log)
        _, report = self.run_check()
        found = [item for item in report["findings"] if item["code"] == "UNLINKED_FILE"]
        self.assertEqual([item["path"] for item in found], [TICKET])
        # Two distinct existing files in the newest entry; the first is on its first bullet.
        self.assertTrue(found[0]["message"].startswith("2 "), found[0]["message"])
        self.assertEqual(found[0]["line"], 23)
        # Linked, the same references are clean, and --strict passes again.
        self.put(TICKET, FM_ORDERS + TICKET_BODY + log.replace(
            "Output in `Agent-Output/01-load.md`, reviewed in Agent-Output/02-review.md.",
            "Output in [the load output](Agent-Output/01-load.md), reviewed in [the review](Agent-Output/02-review.md).")
            .replace("- Again `Agent-Output/01-load.md`;", "- Again the same output;"))
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])

    # [work-map-workbooks] (#385) A pipeline page names its design workbooks in its frontmatter
    # workbooks list. A name with no file in Mappings/ is a note on that page; the workbooks no
    # page names are ONE note with a count; an Office lock file is not a workbook. Red on a helper
    # without check_workbooks: neither code ever appears.
    def test_workbooks_named_by_pipeline_pages(self):
        load = f"{MAP}/Pipelines/orders-load.md"
        self.put(f"{MAP}/_index.md", "[Orders](Repos/orders.md)\n[Load](Pipelines/orders-load.md)\n")
        self.put(load, "---\nrepos: [orders]\npipelines: [orders-load]\n"
                       "workbooks:\n  - Orders Design.xlsx\n  - gone.xlsx\n---\n# Orders load\n")
        for name in ("Orders Design.xlsx", "spare-one.xlsx", "spare-two.xlsm", "~$Orders Design.xlsx", "notes.txt"):
            self.put(f"Mappings/{name}", "not opened\n")
        _, report = self.run_check()
        found = {item["code"]: item for item in report["findings"]
                 if item["code"] in ("MISSING_WORKBOOK", "UNLINKED_WORKBOOK")}
        self.assertEqual(set(found), {"MISSING_WORKBOOK", "UNLINKED_WORKBOOK"}, report["findings"])
        self.assertEqual(found["MISSING_WORKBOOK"]["path"], load)
        self.assertEqual(found["UNLINKED_WORKBOOK"]["path"], "Mappings")
        self.assertTrue(found["UNLINKED_WORKBOOK"]["message"].startswith("2 "), found["UNLINKED_WORKBOOK"])
        self.assertNotIn("FRONTMATTER_MALFORMED", self.codes(report))
        # Every workbook named and every name backed by a file: clean, and --strict passes again.
        self.put(load, "---\nrepos: [orders]\npipelines: [orders-load]\n"
                       "workbooks: [Orders Design.xlsx, spare-one.xlsx, spare-two.xlsm]\n---\n# Orders load\n")
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])

    # [work-map-ticket-files] (#397) Every retained file of a ticket folder, whatever its extension
    # and however deep, Logs/ and Dump/ included although git ignores them, must be reachable from
    # the ticket file through actual links: directly, or through the knowledge index it links. A
    # bare path, a folder link, a link in a fence or a comment, and a bare index entry are not
    # links. Housekeeping is not a retained file. Red on a helper without check_ticket_files: the
    # code never appears and the coverage counts stay zero.
    def test_ticket_files_reachable_through_real_links(self):
        retained = ["Logs/03-build.txt", "Dump/a b (1).csv", "Dump/deep/er/shot.png",
                    "Checks/checks_master.ipynb", "SQL/query.sql", "run.sh"]
        for name in retained:
            self.put(f"Tickets/custom-case/{name}", "x\n")
        for name in (".DS_Store", "Logs/.gitkeep", "__pycache__/m.cpython-312.pyc",
                     ".ipynb_checkpoints/c-checkpoint.ipynb", ".append-session-entry.AbC123"):
            self.put(f"Tickets/custom-case/{name}", "x\n")
        self.put("Tickets/custom-case/AI-Knowledge/_index.md", "- detail.md - local detail - when changing orders\n")
        not_links = ("Paths `Logs/03-build.txt` and Dump/deep/er/shot.png; [Logs](Logs/) and [Dump](Dump).\n"
                     "```\n[run](run.sh)\n```\n<!-- [query](SQL/query.sql) -->\n")
        self.put(TICKET, FM_ORDERS + TICKET_BODY + not_links)
        _, report = self.run_check()
        found = [item for item in report["findings"] if item["code"] == "UNLINKED_TICKET_FILE"]
        self.assertEqual([item["path"] for item in found], [TICKET], report["findings"])
        # The six new files and detail.md, which a bare index entry does not reach.
        self.assertTrue(found[0]["message"].startswith("7 "), found[0]["message"])
        self.assertEqual(report["coverage"]["ticket_files"], 9)
        self.assertEqual(report["coverage"]["ticket_files_linked"], 2)
        self.assertTrue(report["coverage"]["ticket_files_checked"])
        # Real links, one per file, and a linked index entry: every retained file is reachable.
        self.put("Tickets/custom-case/AI-Knowledge/_index.md",
                 "- detail.md - [Read note](detail.md) - local detail - when changing orders\n")
        self.put(TICKET, FM_ORDERS + TICKET_BODY + "".join(
            f"- [{name}]({name.replace(' ', '%20').replace('(', '%28').replace(')', '%29')})\n"
            for name in retained))
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])
        self.assertEqual(report["coverage"]["ticket_files_linked"], 9)

    # [work-map-rules-and-files] (#397) A ticket header links the estate's rules (the template's
    # agent pointer), and a non-Markdown file in a knowledge tree is linked from a reached note, as a
    # note is. Red on a helper without either check: neither code appears and the counts are absent.
    def test_rules_link_and_knowledge_files(self):
        self.put(TICKET, FM_ORDERS + TICKET_BODY.replace(POINTER, ""))
        self.put(f"{GAK}/Topic/diagram.svg", "<svg/>\n")
        self.put(f"{GAK}/Topic/.hidden", "x\n")
        _, report = self.run_check()
        self.assertEqual(self.findings_for(report, "UNLINKED_RULES"), {TICKET}, report["findings"])
        self.assertEqual(self.findings_for(report, "ORPHAN_FILE"), {f"{GAK}/Topic/diagram.svg"})
        self.assertEqual((report["coverage"]["knowledge_files"], report["coverage"]["knowledge_files_linked"]), (1, 0))
        self.put(TICKET, FM_ORDERS + TICKET_BODY)
        self.put(f"{GAK}/Topic/Note One.md", "# Note\n[Diagram](diagram.svg)\n")
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])
        self.assertEqual(report["coverage"]["knowledge_files_linked"], 1)

    # [work-map-pipeline-folder] (#427, #435) A pipeline's home stays Pipelines/<p>.md and its sibling
    # pages live in the folder Pipelines/<p>_PAGES/ beside it, any number of them under any names. A
    # healthy folder, with every sibling linked from the home and listing the pipeline in its
    # frontmatter, has no finding. A sibling that does not list its pipeline is a mismatch; one the
    # home does not link is an orphan; a page in a folder without the suffix is a mismatch that
    # says the folder is misnamed. A home with no folder is read as before. Red on a helper that
    # takes the folder's whole name as the pipeline: every healthy sibling is then a mismatch.
    def test_pipeline_folder_home_and_siblings(self):
        home = f"{MAP}/Pipelines/orders-load.md"
        folder = f"{MAP}/Pipelines/orders-load_PAGES"
        front = "---\nrepos: [orders]\npipelines: [orders-load]\n---\n"
        self.put(f"{MAP}/_index.md",
                 "[Orders](Repos/orders.md)\n[Load](Pipelines/orders-load.md)\n[Old](Pipelines/billing.md)\n")
        self.put(home, front + "# Orders load\n\n## Identity card\n\n"
                 "| More pages | [Chain](orders-load_PAGES/dependency-chain.md) · "
                 "[Deploy](orders-load_PAGES/deploy-and-validate.md) · [Backfill](orders-load_PAGES/backfill.md) |\n")
        self.put(f"{folder}/dependency-chain.md", front + "# Orders load: dependency chain\n")
        self.put(f"{folder}/deploy-and-validate.md", front + "# Orders load: deploy and validate\n")
        # A page under a name of the estate's own choosing is a sibling like the usual three.
        self.put(f"{folder}/backfill.md", front + "# Orders load: backfill\n")
        self.put(f"{MAP}/Pipelines/billing.md", "---\nrepos: [orders]\npipelines: [billing]\n---\n# Billing\n")
        self.put(f"{GAK}/Topic/Note One.md", "---\nrepos: []\npipelines: [orders-load, billing]\n---\n# Note\n")
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])
        # Ticket, runbook and repo card, plus the home, its three siblings and the page with no folder.
        self.assertEqual(report["coverage"]["frontmatter_expected"], 8)
        self.put(f"{folder}/deploy-and-validate.md", "---\nrepos: [orders]\npipelines: []\n---\n# Deploy\n")
        self.put(f"{folder}/observations.md", front + "# Orders load: observations\n")
        # A page nested deeper in the folder is still a part of that pipeline, so it too must list
        # the pipeline. Red on a helper that reads only the folder's own files.
        self.put(f"{folder}/archive/old.md", "---\nrepos: [orders]\npipelines: []\n---\n# Old\n")
        # A folder named like the home, without the suffix, is the name #427 used. Its page lists
        # the pipeline and is linked, and is still reported, because the folder names no pipeline.
        self.put(f"{MAP}/Pipelines/orders-load/left-behind.md", front + "# Left behind\n")
        self.put(home, front + "# Orders load\n\n[Chain](orders-load_PAGES/dependency-chain.md) "
                 "[Deploy](orders-load_PAGES/deploy-and-validate.md) [Backfill](orders-load_PAGES/backfill.md) "
                 "[Left](orders-load/left-behind.md)\n")
        _, report = self.run_check()
        self.assertEqual(self.findings_for(report, "FRONTMATTER_MISMATCH"),
                         {f"{folder}/deploy-and-validate.md", f"{folder}/archive/old.md",
                          f"{MAP}/Pipelines/orders-load/left-behind.md"})
        self.assertEqual(self.findings_for(report, "ORPHAN_NOTE"),
                         {f"{folder}/observations.md", f"{folder}/archive/old.md"})

    # [work-map-pipeline-pages-not-measured] (#435) No pipeline page is measured: a home of 3,000
    # words that has its folder, and an Identity card of 40 lines, are not findings. Red on a helper
    # that still counts them (#427's PIPELINE_HOME_LONG and IDENTITY_CARD_LONG).
    def test_pipeline_home_and_identity_card_are_not_measured(self):
        front = "---\nrepos: [orders]\npipelines: [orders-load]\n---\n"
        self.put(f"{MAP}/_index.md", "[Orders](Repos/orders.md)\n[Load](Pipelines/orders-load.md)\n")
        self.put(f"{MAP}/Pipelines/orders-load_PAGES/dependency-chain.md", front + "# Chain\n")
        self.put(f"{MAP}/Pipelines/orders-load.md", front + "# Page\n\n## Identity card\n\n"
                 + "| row | value |\n" * 40 + "\n## How it works\n\n" + "word " * 3000
                 + "\n[Chain](orders-load_PAGES/dependency-chain.md)\n")
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])
        self.assertEqual(report["findings"], [])

    # [work-map-skill-links] (#430) An agent that arrives through the Work Map follows the page's
    # own links, so a repo skill its repo card does not link, and a pipeline skill no pipeline page
    # links, are each noted; with the links, neither is. A repo skill with no repo card of that name
    # says nothing. Red on a helper without check_skill_links: neither code appears.
    def test_card_and_page_link_their_skills(self):
        card, page = f"{MAP}/Repos/orders.md", f"{MAP}/Pipelines/orders-load.md"
        repo_skill, pipe_skill = f"{GAK}/Skills/Repo-orders/SKILL.md", f"{GAK}/Skills/Pipeline-add-column/SKILL.md"
        self.put(f"{GAK}/_index.md", "[Map](Work%20Map/_index.md)\n[Skills](Skills/_index.md)\n")
        # Repo-ORDERS-CASE differs from the card orders-case.md by letter case only. It is not that card's
        # skill, on any platform: a helper that compares paths reports it on Windows alone, where
        # paths ignore case, so this line is red there and only there.
        self.put(f"{GAK}/Skills/_index.md", "[Repo](Repo-orders/SKILL.md)\n[Column](Pipeline-add-column/SKILL.md)\n"
                                            "[Ghost](Repo-ghost/SKILL.md)\n[Case](Repo-ORDERS-CASE/SKILL.md)\n")
        for skill in (repo_skill, pipe_skill, f"{GAK}/Skills/Repo-ghost/SKILL.md", f"{GAK}/Skills/Repo-ORDERS-CASE/SKILL.md"):
            self.put(skill, "# Skill\n")
        self.put(f"{MAP}/Repos/orders-case.md", "---\nrepos: [orders-case]\n---\n# Orders case\n")
        self.put(f"{MAP}/_index.md", "[Orders](Repos/orders.md)\n[Case](Repos/orders-case.md)\n"
                                    "[Load](Pipelines/orders-load.md)\n")
        self.put(page, "---\nrepos: [orders]\npipelines: [orders-load]\n---\n# Orders load\n")
        _, report = self.run_check()
        self.assertEqual(self.findings_for(report, "REPO_SKILL_UNLINKED"), {card}, report["findings"])
        self.assertEqual(self.findings_for(report, "PIPELINE_SKILL_UNLINKED"), {pipe_skill})
        self.put(card, FM_ORDERS + CARD_BODY + "[Repo-orders](../../Skills/Repo-orders/SKILL.md)\n")
        self.put(page, "---\nrepos: [orders]\npipelines: [orders-load]\n---\n# Orders load\n\n## Change recipes\n\n"
                       "Skills for this pipeline:\n- [Pipeline-add-column](../../Skills/Pipeline-add-column/SKILL.md)\n")
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])

    # [work-map-section-links] (#437) A section link names a heading of its target, in the estate's
    # link style; a line number in a link target opens nothing; and the links of a ticket's
    # Agent-Prompts/ and Agent-Output/ files are checked like the rest. Healthy links pass: either
    # style while none is recorded, GitHub's -1 for a repeated heading, a heading that holds a "#".
    # Red on a helper without the fragment check (no MISSING_ANCHOR, ANCHOR_OTHER_STYLE or
    # LINE_IN_LINK) or without the agent files (the output's broken link is not seen).
    def test_section_links_line_numbers_and_agent_files(self):
        note, index = f"{GAK}/Topic/Note One.md", f"{GAK}/Topic/_index.md"
        self.put(note, "# Note\n\n## Load steps\n\n## Notes\n\n## Notes\n\n## Decided; #150 closed\n\n## C#\n\n"
                       "```\n## Fenced\n```\n")
        healthy = ("[Note](Note%20One.md#note) [a](Note%20One.md#Load%20steps) [b](Note%20One.md#load-steps) "
                   "[c](Note%20One.md#notes-1) [d](Note%20One.md#Decided;%20%23150%20closed) [h](Note%20One.md#C%23)\n")
        self.put(index, healthy)
        exit_code, report = self.run_check("--strict")
        self.assertEqual(exit_code, 0, report["findings"])
        self.put(index, healthy + "[e](Note%20One.md#Fenced)\n[f](Note%20One.md:3-5)\n[g](Note%20One.md#L3)\n")
        output = "Tickets/custom-case/Agent-Output/01-load.md"
        self.put("Tickets/custom-case/Logs/01-load.txt", "log\n")
        self.put(output, "# Output\n[Log](Logs/01-load.txt) [Fine](../Logs/01-load.txt) [Gone](#nowhere)\n")
        _, report = self.run_check()
        anchors = {(f["code"], f["path"], f["line"]) for f in report["findings"]
                   if f["code"] in ("MISSING_ANCHOR", "LINE_IN_LINK", "MISSING_LINK")}
        self.assertEqual(anchors, {("MISSING_ANCHOR", index, 2), ("LINE_IN_LINK", index, 3),
                                   ("LINE_IN_LINK", index, 4), ("MISSING_LINK", output, 2),
                                   ("MISSING_ANCHOR", output, 2)}, report["findings"])
        # With a style recorded, a fragment spelt only in the other style is reported as such.
        subprocess.run(["git", "init", "-q", str(self.root)], check=True)
        subprocess.run(["git", "-C", str(self.root), "config", "harness.linkstyle", "obsidian"], check=True)
        self.put(index, healthy)
        _, report = self.run_check()
        self.assertEqual({(f["code"], f["line"]) for f in report["findings"] if f["path"] == index},
                         {("ANCHOR_OTHER_STYLE", 1)}, report["findings"])

unittest.main(verbosity=2)
PY
}