#!/usr/bin/env bash
# section-pointers.case.sh — [section-pointers]: every pointer into the constitution lands on a
# section that exists. SOURCED by the runner; see dev/scripts/run-demo.sh.
#
# The constitution is numbered (§1–§22) and the agents, AGENTS.md's reading list, the operator
# guide and the scripts' own messages cite those numbers. A renumbering or a retired name that
# leaves a pointer behind sends an agent to read the wrong rules, and nothing else would notice:
# the links checker sees Markdown links, not "§11.3" in prose or a script's printed fix line.

SP_CON=estate/CONSTITUTION.md

# sp_cited_sections — every §N / §N.M cited by the files that point agents into the constitution.
sp_cited_sections() {
  grep -ohE '§[0-9]+(\.[0-9]+)?' AGENTS.md estate/_agents/*.agent.md estate/_harness/scripts/* \
    "estate/General Human Knowledge/Harness Guide.md" "$SP_CON" | sort -u
}

# 1. Each cited number has its heading: "## N. Title" for a section, "### N.M Title" below it.
sp_numbers_resolve() {
  local s n missing=""
  echo "--- [section-pointers]: constitution pointers resolve; retired names are gone ---"
  while IFS= read -r s; do
    n=${s#§}
    case "$n" in
      *.*) grep -qE "^### ${n//./\\.} " "$SP_CON" || missing="$missing $s" ;;
      *)   grep -qE "^## ${n}\. " "$SP_CON" || missing="$missing $s" ;;
    esac
  done < <(sp_cited_sections)
  [ -z "$missing" ] \
    || { echo "BUG [section-pointers-resolve]: cited section(s) with no heading in $SP_CON:$missing"; \
         exit 1; }
  echo "  ok [section-pointers-resolve] — every cited §-number has its constitution heading"
}

# 2. The retired "backbone PART I" pointer survives in no agent, script or root document.
sp_retired_names() {
  local hits
  hits=$(grep -lE 'backbone PART|PART I'"'"'s' AGENTS.md estate/_agents/*.agent.md \
    estate/_harness/scripts/* "$SP_CON" 2>/dev/null || true)
  [ -z "$hits" ] \
    || { echo "BUG [section-pointers-retired]: these files still point at the retired" \
           "'backbone PART I' name:"; printf '  %s\n' $hits; exit 1; }
  echo "  ok [section-pointers-retired] — no agent, script or root document cites the retired name"
}

# 3. The validator's printed fix for a missing Current State names the numbered section, executed
#    in a throwaway estate (the validator resolves its root from its own location).
sp_validator_fix_line() {
  local fix out
  fix=$(mktemp -d)
  cp -R estate/_harness "$fix/_harness"
  mkdir -p "$fix/Tickets/202601A-PROJ-1"
  printf '# PROJ-1\n\n## %s - fixture\n- seeded\n' "$(date +%Y%m%d%H%M%S)" \
    > "$fix/Tickets/202601A-PROJ-1/202601A-PROJ-1.md"
  set +e; out=$(HARNESS_STATE_DIR="$fix/.state" bash "$fix/_harness/scripts/check-ticket-log.sh" 2>&1); set -e
  rm -rf "$fix"
  printf '%s\n' "$out" | grep -F "missing '## Current State'" | grep -qF 'CONSTITUTION §5' \
    || { echo "BUG [section-pointers-validator]: the missing-Current-State fix line does not" \
           "name CONSTITUTION §5:"; printf '%s\n' "$out"; exit 1; }
  echo "  ok [section-pointers-validator] — the validator's fix line names CONSTITUTION §5"
}

# 4. What an agent is told to read before it starts stays small (#429). AGENTS.md is loaded whole
#    by every agent, and its reading list sends each one to constitution sections "at the start
#    of a run"; a cold-start measurement found that reading was over half of what an agent read on
#    a task. This counts, from the two shipped files, the words of AGENTS.md and the words under
#    each numbered heading a row lists for the start (the heading alone, down to the next numbered
#    heading, which is what AGENTS.md says a number means). It counts what the documents DIRECT,
#    not what a model chooses to read, so it gives the same answer on every run.
#    The budgets: AGENTS.md itself; a ceiling on every row's start sections; and the two task
#    kinds that were measured, each with the shipped indexes its task opens added to its row's
#    start sections: the General AI-Knowledge and Work Map indexes for the default session, and
#    those two plus the Skills index for the planner. The shipped indexes are the empty templates,
#    so this holds their fixed text, not the entries an estate adds.
#    REVERT-PROVABLE: move the section-2 link of the default-session row from its third column
#    back into its second and this reds.
SP_BUDGET_AGENTS=2800 SP_BUDGET_PLANNER=3200 SP_BUDGET_DEFAULT=1400 SP_BUDGET_ROW=4000
SP_GAK="estate/General AI-Knowledge"
sp_start_budget() {
  local out sp_check
  # The Python is written to a file and then run. It is NOT a here-document inside $( ... ): the
  # bash 3.2 that macOS ships cannot parse a backtick or an unpaired quote in a here-document
  # there, and the whole case file then fails to load (#433). Python's -I keeps the temporary
  # folder off its import path, so nothing planted beside the script is ever imported.
  sp_check=$(mktemp)
  cat > "$sp_check" <<'PY'
import re, sys
constitution, agents = (open(path, encoding="utf-8").read() for path in sys.argv[1:3])
budget_agents, budget_planner, budget_default, budget_row = map(int, sys.argv[3:7])
knowledge_index, map_index, skills_index = (len(open(path, encoding="utf-8").read().split()) for path in sys.argv[7:10])
# Words under each numbered heading. A heading inside a code fence (the ticket template, the
# entry examples) is text of the section it sits in, not a heading.
words, current, fenced = {}, None, False
for line in constitution.split("\n"):
    if re.match(r"\s*(```|~~~)", line):
        fenced = not fenced
    numbered = None if fenced else re.match(r"#{2,3} (\d+(?:\.\d+)?)\.? ", line)
    if numbered:
        current = numbered.group(1)
        words[current] = 0
    elif not fenced and re.match(r"#{1,2} ", line):
        current = None
    if current:
        words[current] += len(line.split())
problems, rows = [], 0
total = len(agents.split())
if total > budget_agents:
    problems.append(f"AGENTS.md is {total} words, over its budget of {budget_agents}")
for row in agents.split("\n"):
    cells = [cell.strip() for cell in row.strip().strip("|").split(" | ")]
    if not row.startswith("| ") or len(cells) != 5 or "](CONSTITUTION.md#" not in cells[1]:
        continue
    rows += 1
    start = sum(words.get(number, 0) for number in re.findall(r"\[(\d+(?:\.\d+)?)\]\(CONSTITUTION", cells[1]))
    if start > budget_row:
        problems.append(f"{cells[0]} is sent to {start} words of the constitution at the start, over the ceiling of {budget_row}")
    # The two measured task kinds: the row's start sections plus the indexes that task opens.
    for agent, indexes, limit in (("`planner`", knowledge_index + map_index + skills_index, budget_planner),
                                  ("Default session (no custom agent)", knowledge_index + map_index, budget_default)):
        if cells[0] == agent and start + indexes > limit:
            problems.append(f"{agent} is sent to {start + indexes} words at the start (its sections and the "
                            f"indexes its task opens), over its budget of {limit}")
if rows < 10:
    problems.append(f"only {rows} reading-list rows with a start column were found in AGENTS.md")
print("\n".join(problems))
PY
  out=$("${HARNESS_TEST_PYTHON:-python3}" -I "$sp_check" "$SP_CON" AGENTS.md \
        "$SP_BUDGET_AGENTS" "$SP_BUDGET_PLANNER" "$SP_BUDGET_DEFAULT" "$SP_BUDGET_ROW" \
        "$SP_GAK/_index.md" "$SP_GAK/Work Map/_index.md" "$SP_GAK/Skills/_index.md") \
    || { rm -f "$sp_check"; echo "BUG [section-pointers-start-budget]: the count could not be made"; exit 1; }
  rm -f "$sp_check"
  [ -z "$out" ] \
    || { echo "BUG [section-pointers-start-budget]: what an agent reads before it starts has grown:"; \
         printf '  %s\n' "$out"; \
         echo "  Move a section to the row's 'When its step comes' column, or shorten the text."; exit 1; }
  echo "  ok [section-pointers-start-budget] — AGENTS.md and every row's start sections are within budget"
}

# 5. A pointer of another kind that goes stale the same way (#450): the message a retire-list row
#    prints when an upgrade retires a file. It is prose, so renaming a script leaves it naming one
#    that is gone, and whoever upgrades from an old release is sent there. Every script a message
#    names must be one the harness ships. The row's own first field is let through, because a
#    message may name the file it is about. Rows are TAB-separated; field two is the message.
#    REVERT-PROVABLE: put append_notebook_cell.py back into a message and this reds.
sp_retire_messages() {
  local list="estate/_harness/retire-list.tsv" old msg rest name checked=0 bad=""
  echo "--- section pointers: every script a retire-list message names is shipped ---"
  while IFS=$'\t' read -r old msg rest; do
    case "$old" in ''|'#'*) continue ;; esac
    for name in $(printf '%s\n' "$msg" | grep -oE '[A-Za-z0-9_-]+\.(sh|py)' || true); do
      [ "$name" = "${old##*/}" ] && continue
      checked=$((checked+1))
      [ -f "estate/_harness/scripts/$name" ] || [ -f "estate/$name" ] || bad="$bad ${old##*/}:$name"
    done
  done < "$list"
  # A list that was not read, or a pattern that matches nothing, must not pass in silence.
  [ "$checked" -gt 0 ] \
    || { echo "BUG [retire-list-names]: no script name was found in any message of $list"; exit 1; }
  [ -z "$bad" ] \
    || { echo "BUG [retire-list-names]: a message sends an upgrading user to a script that is not" \
           "shipped (row:script):$bad"; exit 1; }
  echo "  ok [retire-list-names] — all $checked script names in the retire list's messages are shipped"
}

case_section_pointers() {
  sp_numbers_resolve
  sp_retired_names
  sp_validator_fix_line
  sp_start_budget
  sp_retire_messages
}
