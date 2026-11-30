#!/usr/bin/env bash
# skills-index.case.sh — [skills-index]: Skills tree <-> _index.md correspondence, both directions,
# plus the frozen module shape. SOURCED by the runner; see dev/scripts/run-demo.sh.
#
# The worker tier discovers craft modules INDEX-FIRST: it matches its task against
# Skills/_index.md and reads only the matching SKILL.md, never crawling the tree. That only holds
# if the index and the folders stay in exact correspondence — a folder missing from the index is a
# SILENT absence (invisible under index-first discovery), and an index line for a deleted folder
# sends an agent looking for nothing. So this dumb, revert-provable case checks BOTH directions,
# plus the frozen module shape. SKILL-TEMPLATE.md at the root is the blank template, not a skill,
# and is exempt by name.

# si_setup — the paths and the skill NAMES the index lists: every non-comment line starting "- "
# has the folder name as its first whitespace-delimited token (line format
# "- <Name> — triggers: ... — tools: ...").
si_setup() {
  echo "--- [skills-index]: index <-> Skills/ tree correspondence + frozen module shape ---"
  SKILLS_DIR="estate/General AI-Knowledge/Skills"
  SKILLS_INDEX="$SKILLS_DIR/_index.md"
  indexed_skills=$(grep -E '^- ' "$SKILLS_INDEX" | sed -E 's/^- ([^ ]+).*/\1/')
}

# Direction 1: every skill folder (a subdirectory of Skills/) MUST have a line in the index.
si_folders_indexed() {
  local d name
  while IFS= read -r d; do
    [ -z "$d" ] && continue
    name=$(basename "$d")
    printf '%s\n' "$indexed_skills" | grep -qx "$name" \
      || { echo "BUG [skills-index]: skill folder '$name' has no line in _index.md — invisible" \
             "under index-first discovery"; exit 1; }
  done < <(find "$SKILLS_DIR" -mindepth 1 -maxdepth 1 -type d)
}

# Direction 2: every indexed skill line MUST name a folder that exists.
si_index_lines_real() {
  local name
  while IFS= read -r name; do
    [ -z "$name" ] && continue
    [ -d "$SKILLS_DIR/$name" ] \
      || { echo "BUG [skills-index]: _index.md lists skill '$name' but no such folder exists —" \
             "sends an agent looking for nothing"; exit 1; }
  done < <(printf '%s\n' "$indexed_skills")
}

# Shape: every skill's SKILL.md (mindepth 2 skips the root SKILL-TEMPLATE.md by name) carries all
# four frozen section headings and the required tool-availability line.
si_module_shape() {
  local sk h
  while IFS= read -r sk; do
    [ -z "$sk" ] && continue
    for h in "WHEN TO USE" "CRAFT GUIDANCE" "NAMED TOOLS" "Last reviewed:"; do
      grep -qF "$h" "$sk" \
        || { echo "BUG [skills-index]: $sk is missing the frozen section heading '$h'"; exit 1; }
    done
    grep -qF "degrade gracefully to guidance-only" "$sk" \
      || { echo "BUG [skills-index]: $sk is missing the required tool-availability line (check" \
             "the tool exists, degrade gracefully to guidance-only if absent)"; exit 1; }
  done < <(find "$SKILLS_DIR" -mindepth 2 -name SKILL.md)
}

# [skill-map] (#385) Skills/SKILL-MAP.md says which skill fits which situation and which agent
# reads which. A skill missing from it is one no situation leads to, so every skill folder must be
# linked there as "(<Name>/SKILL.md)". The other direction needs no check here: a map link to a
# folder that does not exist is a broken link, which the documentation check already fails.
si_skill_map() {
  local map="$SKILLS_DIR/SKILL-MAP.md" d name
  echo "--- [skill-map]: every skill is on the skill map ---"
  [ -f "$map" ] \
    || { echo "BUG [skill-map]: $map is missing — there is no map from a situation to a skill"; exit 1; }
  while IFS= read -r d; do
    [ -z "$d" ] && continue
    name=$(basename "$d")
    grep -qF "($name/SKILL.md)" "$map" \
      || { echo "BUG [skill-map]: skill '$name' is not linked from SKILL-MAP.md — add it to the" \
             "situation table as [$name]($name/SKILL.md)"; exit 1; }
  done < <(find "$SKILLS_DIR" -mindepth 1 -maxdepth 1 -type d)
  echo "  ok [skill-map] — every skill folder is linked from SKILL-MAP.md"
}

# [skills-index-linked] (#397) The name is the first token an agent matches, but a reader (and an
# editor's graph) follows links, so every skill line also links its own module as
# "(<Name>/SKILL.md)" after the name. A line that names a skill without linking it is a dead end in
# the one index every craft task starts from.
# REVERT-PROVABLE: drop the link from one line of the shipped index and this reds naming it.
si_index_lines_linked() {
  local name line
  while IFS= read -r line; do
    name=$(printf '%s\n' "$line" | sed -E 's/^- ([^ ]+).*/\1/')
    printf '%s\n' "$line" | grep -qF "]($name/SKILL.md)" \
      || { echo "BUG [skills-index-linked]: the _index.md line for '$name' does not link" \
             "$name/SKILL.md — write it as '- $name — [Read skill]($name/SKILL.md) — triggers: ...'"; exit 1; }
  done < <(grep -E '^- ' "$SKILLS_INDEX")
  echo "  ok [skills-index-linked] — every skill line links its own SKILL.md after the name"
}

# A template's placeholders show in a reading view (#428). A placeholder written as bare
# "<Branch naming and where to branch from.>" is read as an HTML tag by a Markdown reading view and
# dropped, so the template's numbered steps showed as empty items exactly when someone opened it to
# mint a skill. Every placeholder in a shipped *-TEMPLATE.md therefore sits inside a code span.
# The check blanks fenced blocks and code spans (a span may wrap across a line), then looks for a
# "<" followed by a letter in what is left.
# REVERT-PROVABLE: take the backticks off one placeholder in a template and this reds naming it.
si_template_placeholders() {
  local f hit si_check
  # The Python is written to a file and then run. It is NOT a here-document inside $( ... ): the
  # bash 3.2 that macOS ships cannot parse a backtick or an unpaired quote in a here-document
  # there, and the whole case file then fails to load (#433). Python's -I keeps the temporary
  # folder off its import path, so nothing planted beside the script is ever imported.
  si_check=$(mktemp)
  cat > "$si_check" <<'PY'
import re, sys
sys.stdout.reconfigure(encoding="utf-8")  # the quoted line may hold a dash a Windows code page cannot print
raw = open(sys.argv[1], encoding="utf-8").read()
keep_lines = lambda match: re.sub(r"[^\n]", " ", match.group(0))
text = re.sub(r"^(```|~~~).*?^\1[ \t]*$", keep_lines, raw, flags=re.M | re.S)
text = re.sub(r"(`+)(?!`).*?(?<!`)\1(?!`)", keep_lines, text, flags=re.S)
bare = re.search(r"<[A-Za-z]", text)
if bare:
    line = text.count("\n", 0, bare.start()) + 1
    print(f"{line}: {raw.splitlines()[line - 1].strip()[:80]}")
PY
  for f in "$SKILLS_DIR"/*-TEMPLATE.md; do
    [ -f "$f" ] || { rm -f "$si_check"; echo "BUG [skills-template-placeholders]: no *-TEMPLATE.md at the Skills root"; exit 1; }
    hit=$("${HARNESS_TEST_PYTHON:-python3}" -I "$si_check" "$f") \
      || { rm -f "$si_check"; echo "BUG [skills-template-placeholders]: could not read $f"; exit 1; }
    [ -z "$hit" ] \
      || { rm -f "$si_check"; echo "BUG [skills-template-placeholders]: $f:$hit — a placeholder outside a code span;" \
             "a reading view drops it as an HTML tag. Put it in backticks."; exit 1; }
  done
  rm -f "$si_check"
  echo "  ok [skills-template-placeholders] — every placeholder in a shipped template is in a code span"
}

case_skills_index() {
  si_setup
  si_folders_indexed
  si_index_lines_real
  si_module_shape
  echo "  ok [skills-index] — every skill folder indexed, every index line has a folder, every" \
    "SKILL.md carries the four frozen sections + availability line"
  si_index_lines_linked
  si_skill_map
  si_template_placeholders
}
