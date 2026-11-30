#!/usr/bin/env bash
# audit-inventory.case.sh — [audit-inventory]: the estate-auditor's read-only inventory reports what
# the other observers do not, and reports it truthfully. SOURCED by the runner; see
# dev/scripts/run-demo.sh.
#
# Everything runs against a THROWAWAY estate built here — no operator record is ever read. Each
# label below is revert-provable: point HARNESS_AUDIT_INVENTORY at a copy of the helper that lacks
# the behaviour and that label reds by name. Cleanup is an explicit rm; the runner owns the trap.

# ai_manifest — every fixture file's checksum, one per line, read path by path because the
# fixture's folder names carry spaces ("General Human Knowledge").
ai_manifest() {
  (cd "$AI_ROOT" && find . -type f | LC_ALL=C sort | while IFS= read -r f; do cksum "$f"; done)
}

# ai_fixture — four tickets, two root documents and two dated notes under Audits/, each shaped to
# exercise exactly one rule:
#   202601A-PROJ-1  closed; "Pull Requests: None"; an untitled Session Log heading; a notebook whose
#                   only saved output is an error
#   202601B-PROJ-2  no PR section at all; a notebook with real output; its header links the
#                   walkthrough that lives in 202601C (a shared walkthrough)
#   202601C-PROJ-3  owns PROJ-3-walkthrough.md
#   202601D-PROJ-4  links a walkthrough file that does not exist
# plus two pipeline pages that differ only in the Dependency Chain section (#333).
ai_fixture() {
  echo "--- [audit-inventory]: read-only inventory — sessions, PRs, notebooks, walkthroughs," \
    "root links, audits ---"
  AI_ROOT=$(mktemp -d)
  AI_PY="${HARNESS_TEST_PYTHON:-python3}"
  AI_HELPER="${HARNESS_AUDIT_INVENTORY:-$PWD/estate/_harness/scripts/audit-inventory.py}"
  [ -f "$AI_HELPER" ] \
    || { echo "BUG [audit-inventory-present]: the helper is absent ($AI_HELPER)"; exit 1; }
  local t
  for t in 202601A-PROJ-1 202601B-PROJ-2 202601C-PROJ-3 202601D-PROJ-4; do
    mkdir -p "$AI_ROOT/Tickets/$t/Checks"
  done
  cat > "$AI_ROOT/Tickets/202601A-PROJ-1/202601A-PROJ-1.md" <<'AIMD'
# PROJ-1 — closed ticket with no PR

Pull Requests:
- None.

## Current State
- Now: Closed — finished, 2026-01-02, tracker
- Next: none
- Blocked: none

## Session Log

## 20260101090000 - first entry
- started

## 20260102090000
AIMD
  # A notebook whose only saved output is an error (a template cell that failed) is not evidence.
  printf '%s\n' '{"cells":[{"cell_type":"code","execution_count":1,"id":"a1","metadata":{},' \
    '"outputs":[{"output_type":"error","ename":"ProfileNotFound","evalue":"x","traceback":[]}],' \
    '"source":"x"}],"metadata":{},"nbformat":4,"nbformat_minor":5}' \
    > "$AI_ROOT/Tickets/202601A-PROJ-1/Checks/checks_master.ipynb"
  cat > "$AI_ROOT/Tickets/202601B-PROJ-2/202601B-PROJ-2.md" <<'AIMD'
# PROJ-2 — layered on PROJ-3

Context:
- [Shared walkthrough](../202601C-PROJ-3/PROJ-3-walkthrough.md)

## Current State
- Now: in progress
AIMD
  printf '%s\n' '{"cells":[{"cell_type":"code","execution_count":1,"id":"b1","metadata":{},' \
    '"outputs":[{"output_type":"stream","name":"stdout","text":"42\n"}],"source":"x"}],' \
    '"metadata":{},"nbformat":4,"nbformat_minor":5}' \
    > "$AI_ROOT/Tickets/202601B-PROJ-2/Checks/checks_master.ipynb"
  printf '# PROJ-3\n\n## Current State\n- Now: in progress\n' \
    > "$AI_ROOT/Tickets/202601C-PROJ-3/202601C-PROJ-3.md"
  printf '# PROJ-3 walkthrough\n' > "$AI_ROOT/Tickets/202601C-PROJ-3/PROJ-3-walkthrough.md"
  printf '# PROJ-4\n\nContext:\n- [Gone](../202601C-PROJ-3/PROJ-9-walkthrough.md)\n\n## Current State\n- Now: x\n' \
    > "$AI_ROOT/Tickets/202601D-PROJ-4/202601D-PROJ-4.md"
  # Root documents: one dead relative link in README.md, one live link in AGENTS.md.
  printf '# Readme\n[Install](missing-install.md) and [Rules](CONSTITUTION.md)\n' > "$AI_ROOT/README.md"
  # The second link is Obsidian style to a heading that holds inline code (#406): anchor-style.py
  # writes the heading with its backticks, so the inventory must know it in that spelling too.
  printf '# Agents\n[Rules](CONSTITUTION.md#rules)\n[Flag](CONSTITUTION.md#The%%20%%60--now%%60%%20flag)\n' > "$AI_ROOT/AGENTS.md"
  printf '# Constitution\n\n## Rules\n\n## The `--now` flag\n' > "$AI_ROOT/CONSTITUTION.md"
  # Audits: the dated estate audit, and a LATER dated note that is not an audit (a handoff).
  mkdir -p "$AI_ROOT/General Human Knowledge/Audits" "$AI_ROOT/General AI-Knowledge"
  printf '# Audit\nWork commit audited: `abc1234`\n' \
    > "$AI_ROOT/General Human Knowledge/Audits/20260101-estate-audit.md"
  printf '# Handoff\n' > "$AI_ROOT/General Human Knowledge/Audits/20260301-harness-handoff.md"
  # Pipeline pages: identical except that only one carries the Dependency Chain section (#333).
  local ai_pipes="$AI_ROOT/General AI-Knowledge/Work Map/Pipelines" ai_base
  mkdir -p "$ai_pipes"
  ai_base='# P\n\n## Identity card\n\n## How it works\n\n## Deploy\n\n## Validate\n\n## Behaviour and traps\n\n## Ticket history\n'
  printf "$ai_base" > "$ai_pipes/no-chain.md"
  printf "$ai_base"'\n## Dependency Chain\n' > "$ai_pipes/with-chain.md"
  # A pipeline with a folder (#427, #435): the home holds no Dependency Chain, Deploy or Validate
  # section, because the sibling pages in its <pipeline>_PAGES folder do, under any page name.
  # "split" keeps its chain in a page named lineage.md; "half" has no page that holds the chain.
  mkdir -p "$ai_pipes/split_PAGES" "$ai_pipes/half_PAGES"
  local ai_home='# H\n\n## Identity card\n\n## How it works\n\n## Behaviour and traps\n\n## Ticket history\n'
  printf "$ai_home" > "$ai_pipes/split.md"
  printf '# Split: dependency chain\n\n## Dependency Chain\n' > "$ai_pipes/split_PAGES/lineage.md"
  printf '# Split: deploy and validate\n\n## Deploy\n\n## Validate\n' > "$ai_pipes/split_PAGES/deploy-and-validate.md"
  printf "$ai_home" > "$ai_pipes/half.md"
  printf '# Half: deploy and validate\n\n## Deploy\n\n## Validate\n' > "$ai_pipes/half_PAGES/deploy-and-validate.md"
  # Ticket history (#431): four tickets and no Start here line is reported; the same four under a
  # Start here line, and three tickets without one, are not.
  local ai_four='- [A-1](a.md) — one\n- [A-2](b.md) — two\n- [A-3](c.md) — three\n- [A-4](d.md) — four\n'
  printf "$ai_base"'\n'"$ai_four"'\n## Dependency Chain\n' > "$ai_pipes/history-plain.md"
  printf "$ai_base"'\nStart here (at most 3): [A-1](a.md), [A-4](d.md). Why.\n\n'"$ai_four"'\n## Dependency Chain\n' \
    > "$ai_pipes/history-start.md"
  # The same four tickets written as a table are counted too.
  local ai_table='| Ticket | Outcome |\n|---|---|\n| [A-1](a.md) | one |\n| [A-2](b.md) | two |\n| [A-3](c.md) | three |\n| [A-4](d.md) | four |\n'
  printf "$ai_base"'\n'"$ai_table"'\n## Dependency Chain\n' > "$ai_pipes/history-table.md"
  # Section shapes (#437): "shaped" writes every home section in its one shape, with Sources as the
  # collapsed callout, and so does its sibling; "drifted" writes How it works as bullets, Scheduling
  # as a paragraph and Sources as a plain line, and its sibling's Sources callout is not collapsed.
  mkdir -p "$ai_pipes/shaped_PAGES" "$ai_pipes/drifted_PAGES"
  local ai_src='> [!quote]- Sources\n> - `jobs/load.py:12`, read 2026-01-01.\n'
  printf '# S\n\n## Identity card\n\n| Item | UAT | PROD |\n|---|---|---|\n| Runtime | `load` | `load` |\n\n'"$ai_src"'\n## How it works\n\nIt loads orders for billing.\n\n1. **Read:** reads the day'"'"'s files.\n2. **Load:** writes the table.\n\n**Where each step runs**\n\n| Step | Runs | Repo and path | Writes |\n|---|---|---|---|\n| Read | `load` | `jobs/load.py` | — |\n\n'"$ai_src"'\n## Scheduling and triggers\n\n- **Schedule:** daily at 06:00.\n  It waits for the files.\n\n'"$ai_src"'\n## Change recipes\n\nSkills for this pipeline:\n- [Pipeline-add-column](../../Skills/x/SKILL.md): adding a column.\n\n**This pipeline'"'"'s values**\n\n| Change | Item | Value |\n|---|---|---|\n| Test locally | command | `make test` |\n\n'"$ai_src"'\n## Behaviour and traps\n\n- **Late files:** the run waits.\n\n'"$ai_src"'\n## Read before\n\n- [Runbook](r.md)\n\n## Ticket history\n\n- [A-1](a.md) — built it.\n' \
    > "$ai_pipes/shaped.md"
  printf '# S: chain\n\n## Dependency Chain\n\n| Hop |\n|---|\n| 1 |\n\n'"$ai_src" > "$ai_pipes/shaped_PAGES/dependency-chain.md"
  printf '# D\n\n## How it works\n\n- reads files\n- writes the table\n\nSources: `jobs/load.py`\n\n## Scheduling and triggers\n\nIt runs daily at 06:00.\n\n## Change recipes\n\nSkills for this pipeline:\n- [S](s.md): a skill.\n\nTo add a column, edit the model and rerun.\n\n## Behaviour and traps\n\n- the run waits for late files\n' \
    > "$ai_pipes/drifted.md"
  printf '# D: chain\n\n## Dependency Chain\n\n> [!quote] Sources\n> - a log\n' > "$ai_pipes/drifted_PAGES/dependency-chain.md"
  AI_BEFORE=$(ai_manifest)
}

# ai_assert — run the helper once with --json and check every rule in one Python pass, so each
# failure is printed by its own label. A missing JSON key is a failure, never a crash. The checker
# is written to its own temp file (outside the fixture, so the read-only manifest is unaffected).
ai_assert() {
  local ai_json ai_rc ai_check
  set +e
  ai_json=$("$AI_PY" "$AI_HELPER" --root "$AI_ROOT" --json 2>&1); ai_rc=$?
  set -e
  [ "$ai_rc" -eq 0 ] \
    || { echo "BUG [audit-inventory-runs]: the helper exited rc=$ai_rc:"; echo "$ai_json"; exit 1; }
  ai_check=$(mktemp)
  cat > "$ai_check" <<'AIPY'
import json
import sys

inv = json.load(sys.stdin)
tickets = {x["ticket"]: x for x in inv["tickets"]}
docs = {x["path"]: x for x in inv["documents"]}
bad = []


def check(label, ok, why):
    if not ok:
        bad.append("BUG [%s]: %s" % (label, why))


one = tickets.get("202601A-PROJ-1", {})
two = tickets.get("202601B-PROJ-2", {})
four = tickets.get("202601D-PROJ-4", {})
check("inventory-untitled-session", one.get("session_entries") == 2,
      "an untitled '## <14 digits>' heading was not counted (entries=%r, want 2)"
      % one.get("session_entries"))
check("inventory-closed", one.get("closed") is True, "a '- Now: Closed' ticket did not read as closed")
check("inventory-pr-none", "no PR link in header" not in one.get("walkthrough_gaps", ["?"]),
      "an explicit 'Pull Requests: None' still raised the no-PR gap")
check("inventory-pr-gap", "no PR link in header" in two.get("walkthrough_gaps", []),
      "a header with no PR section did not raise the no-PR gap")
check("inventory-error-output", one.get("notebooks_with_output") == 0,
      "an error-only notebook counted as saved output (%r)" % one.get("notebooks_with_output"))
check("inventory-real-output", two.get("notebooks_with_output") == 1,
      "a notebook with real output was not counted (%r)" % two.get("notebooks_with_output"))
check("inventory-shared-walkthrough",
      two.get("walkthrough_shared") is True
      and "no walkthrough" not in two.get("walkthrough_gaps", ["no walkthrough"]),
      "a header link to another ticket's existing walkthrough did not count as the walkthrough")
check("inventory-shared-missing", "no walkthrough" in four.get("walkthrough_gaps", []),
      "a header link to a walkthrough file that does not exist counted as a walkthrough")
readme = docs.get("README.md", {})
agents = docs.get("AGENTS.md", {})
check("inventory-root-links", any("missing-install.md" in b for b in readme.get("broken_links", [])),
      "a dead link in a root document was not listed (broken_links=%r)" % readme.get("broken_links"))
check("inventory-anchor-inline-code", agents.get("broken_anchors", ["?"]) == [],
      "an Obsidian-style link to a heading with inline code was listed as broken (%r)" % agents.get("broken_anchors"))
check("inventory-root-links-live", agents.get("broken_links", ["?"]) == [],
      "a live root-document link was listed as broken (%r)" % agents.get("broken_links"))
latest = inv.get("audits", {}).get("latest_report") or ""
check("inventory-audit-name", latest.endswith("20260101-estate-audit.md"),
      "a later dated note that is not an estate audit was taken as the latest audit (%s)" % latest)
pipes = "General AI-Knowledge/Work Map/Pipelines/"
no_chain = docs.get(pipes + "no-chain.md", {}).get("missing_pipeline_sections")
with_chain = docs.get(pipes + "with-chain.md", {}).get("missing_pipeline_sections")
check("inventory-dependency-chain", no_chain == ["Dependency Chain"],
      "a pipeline page without a Dependency Chain section was not reported (missing=%r)" % no_chain)
check("inventory-dependency-chain-present", with_chain == [],
      "a pipeline page with every fixed section was reported as missing one (%r)" % with_chain)
split = docs.get(pipes + "split.md", {})
half = docs.get(pipes + "half.md", {})
check("inventory-pipeline-folder", split.get("kind") == "pipeline-page" and split.get("missing_pipeline_sections") == [],
      "a pipeline home whose sibling pages hold the other sections, one under a name of its own, was reported as missing them (%r)"
      % split.get("missing_pipeline_sections"))
check("inventory-pipeline-folder-missing", half.get("missing_pipeline_sections") == ["Dependency Chain"],
      "a pipeline folder with no page holding the Dependency Chain was not reported (%r)" % half.get("missing_pipeline_sections"))
check("inventory-pipeline-part", docs.get(pipes + "split_PAGES/lineage.md", {}).get("kind") == "pipeline-part",
      "a sibling page in a pipeline folder was not read as a part of that pipeline")
check("inventory-start-here", docs.get(pipes + "history-plain.md", {}).get("needs_start_here") is True,
      "a Ticket history of four tickets with no Start here line was not reported")
check("inventory-start-here-table", docs.get(pipes + "history-table.md", {}).get("needs_start_here") is True,
      "a Ticket history of four tickets written as a table was not reported")
check("inventory-start-here-present",
      docs.get(pipes + "history-start.md", {}).get("needs_start_here") is False
      and docs.get(pipes + "with-chain.md", {}).get("needs_start_here") is False,
      "a Ticket history with a Start here line, or with three tickets or fewer, was reported")
shaped = docs.get(pipes + "shaped.md", {}).get("section_shape_issues")
shaped_part = docs.get(pipes + "shaped_PAGES/dependency-chain.md", {}).get("section_shape_issues")
check("inventory-section-shapes-kept", shaped == [] and shaped_part == [],
      "a home with every section in its shape, or its sibling, was reported off its shape (%r, %r)" % (shaped, shaped_part))
drifted = docs.get(pipes + "drifted.md", {}).get("section_shape_issues") or []
drifted_part = docs.get(pipes + "drifted_PAGES/dependency-chain.md", {}).get("section_shape_issues") or []
check("inventory-section-shapes",
      any(i.startswith("How it works: holds a plain bullet") for i in drifted)
      and any(i.startswith("Scheduling and triggers: holds a paragraph") for i in drifted)
      # Prose in Change recipes and a plain bullet in Behaviour and traps are off their shape too.
      and any(i.startswith("Change recipes: holds a paragraph") for i in drifted)
      and any(i.startswith("Behaviour and traps: holds a plain bullet") for i in drifted)
      and any("plain Sources: line" in i for i in drifted)
      and any("not collapsed" in i for i in drifted_part),
      "a home section off its shape, or Sources not in the collapsed callout, was not reported (%r, %r)"
      % (drifted, drifted_part))
if bad:
    print("\n".join(bad))
sys.exit(1 if bad else 0)
AIPY
  printf '%s\n' "$ai_json" | "$AI_PY" "$ai_check" || { rm -f "$ai_check"; exit 1; }
  rm -f "$ai_check"
  [ "$(ai_manifest)" = "$AI_BEFORE" ] \
    || { echo "BUG [audit-inventory-read-only]: the inventory changed a file in the estate it read"; \
         exit 1; }
  echo "  ok [audit-inventory] — untitled session counted, PR None honoured, error-only notebook" \
    "not evidence, shared walkthrough counted (missing one not), root dead link listed, only" \
    "estate-audit reports date the audit, pipeline page without Dependency Chain reported," \
    "pipeline folder read with its sibling pages, long Ticket history without Start here reported," \
    "home sections off their shape and Sources not collapsed reported, nothing written"
}

case_audit_inventory() {
  ai_fixture
  ai_assert
  rm -rf "$AI_ROOT"
}
