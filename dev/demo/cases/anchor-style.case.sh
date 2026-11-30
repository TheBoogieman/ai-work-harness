#!/usr/bin/env bash
# anchor-style.case.sh — [anchor-style]: the section-link converter rewrites only what it can
# resolve, round-trips byte for byte, and never touches code. SOURCED by the runner; see
# dev/scripts/run-demo.sh.
#
# GitHub and VS Code resolve a #fragment only as a GitHub slug; Obsidian only as the heading text.
# anchor-style.py converts between the two. A converter that rewrote a link it could not resolve,
# or one inside code, would silently break documents, so each of those is a labelled red here.
# Everything runs in a throwaway folder; cleanup is an explicit rm (the runner owns the trap).

as_fixture() {
  echo "--- [anchor-style]: section links convert both ways, round-trip, and leave code alone ---"
  AS_ROOT=$(mktemp -d)
  AS_PY="${HARNESS_TEST_PYTHON:-python3}"
  AS_HELPER="${HARNESS_ANCHOR_STYLE:-$PWD/estate/_harness/scripts/anchor-style.py}"
  [ -f "$AS_HELPER" ] || { echo "BUG [anchor-style-present]: the helper is absent ($AS_HELPER)"; exit 1; }
  printf '# Rules\n\n## Contents\n\n## 4.2 Durable Evidence Gate\n\n## C#\n\ntext\n' > "$AS_ROOT/rules.md"
  # One link per rule: a numbered heading, a plain one, a renumbered link whose old number is gone,
  # an inline-code span and a fenced block that must both stay untouched.
  cat > "$AS_ROOT/pointer.md" <<'ASMD'
# Pointer

- [gate](rules.md#42-durable-evidence-gate)
- [contents](rules.md#contents)
- [renumbered](rules.md#7-durable-evidence-gate)
- code: `[gate](rules.md#42-durable-evidence-gate)`
- [`gate` in code](rules.md#contents)
- [csharp](rules.md#c)

```text
[gate](rules.md#42-durable-evidence-gate)
```
ASMD
  cp "$AS_ROOT/pointer.md" "$AS_ROOT/pointer.orig"
}

# 1. --to obsidian rewrites resolvable prose links to the heading text, follows a renumbered
#    section by its words, and leaves the inline-code span and the fenced block byte-identical.
as_to_obsidian() {
  local out
  "$AS_PY" "$AS_HELPER" --to obsidian "$AS_ROOT/pointer.md" >/dev/null \
    || { echo "BUG [anchor-style-obsidian]: conversion to Obsidian form failed"; exit 1; }
  out=$(cat "$AS_ROOT/pointer.md")
  printf '%s\n' "$out" | grep -qF -- '- [gate](rules.md#4.2%20Durable%20Evidence%20Gate)' \
    && printf '%s\n' "$out" | grep -qF -- '- [contents](rules.md#Contents)' \
    || { echo "BUG [anchor-style-obsidian]: prose links were not rewritten to heading text:"; \
         echo "$out"; exit 1; }
  printf '%s\n' "$out" | grep -qF -- '- [renumbered](rules.md#4.2%20Durable%20Evidence%20Gate)' \
    || { echo "BUG [anchor-style-renumbered]: a link to a renumbered section was not followed by" \
           "its words:"; echo "$out"; exit 1; }
  # A heading ending in "#" keeps it: "## C#" is C#, not C (#437).
  printf '%s\n' "$out" | grep -qF -- '- [csharp](rules.md#C%23)' \
    || { echo "BUG [anchor-style-closing-hash]: a heading ending in # lost it:"; echo "$out"; exit 1; }
  # A link whose label holds inline code is a real link and is converted (#437).
  printf '%s\n' "$out" | grep -qF -- '- [`gate` in code](rules.md#Contents)' \
    || { echo "BUG [anchor-style-code-label]: a link whose label holds inline code was not" \
           "converted:"; echo "$out"; exit 1; }
  [ "$(printf '%s\n' "$out" | grep -cF 'rules.md#42-durable-evidence-gate')" -eq 2 ] \
    || { echo "BUG [anchor-style-code]: a link inside inline code or a fenced block was" \
           "rewritten:"; echo "$out"; exit 1; }
  echo "  ok [anchor-style-obsidian] — prose links to heading text, renumbered link followed," \
    "code untouched"
}

# 2. --to github restores the GitHub slugs; apart from the renumbered link (now the true number)
#    the file is byte-identical to the original.
as_round_trip() {
  "$AS_PY" "$AS_HELPER" --to github "$AS_ROOT/pointer.md" >/dev/null \
    || { echo "BUG [anchor-style-round-trip]: conversion back to GitHub slugs failed"; exit 1; }
  sed 's|rules.md#7-durable-evidence-gate|rules.md#42-durable-evidence-gate|' \
    "$AS_ROOT/pointer.orig" > "$AS_ROOT/pointer.want"
  cmp -s "$AS_ROOT/pointer.want" "$AS_ROOT/pointer.md" \
    || { echo "BUG [anchor-style-round-trip]: Obsidian -> GitHub did not restore the original:"; \
         diff "$AS_ROOT/pointer.want" "$AS_ROOT/pointer.md"; exit 1; }
  echo "  ok [anchor-style-round-trip] — GitHub -> Obsidian -> GitHub is byte-identical (the" \
    "renumbered link now carries its true number)"
}

# [anchor-style-check-style] (#406) --check is the test for a style: on a file wholly in the other
#   style it exits 1 and names the file; on a file in the asked style it exits 0. Before #406 it
#   exited 0 either way, so a mixed estate could not be found. Runs after the round trip, when the
#   file is back in GitHub slugs.
as_check_style() {
  local out rc
  set +e; out=$("$AS_PY" "$AS_HELPER" --to obsidian --check "$AS_ROOT/pointer.md" 2>&1); rc=$?; set -e
  [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q '^OTHER-STYLE .*pointer.md: 5 link' \
    || { echo "BUG [anchor-style-check-style]: a GitHub-style file passed --to obsidian --check (rc=$rc):"; \
         echo "$out"; exit 1; }
  "$AS_PY" "$AS_HELPER" --to github --check "$AS_ROOT/pointer.md" >/dev/null \
    || { echo "BUG [anchor-style-check-style]: a GitHub-style file failed --to github --check"; exit 1; }
  echo "  ok [anchor-style-check-style] — --check fails on the other style and names the file"
}

# 3. --check on a fragment no heading matches lists it as UNRESOLVED, exits 1 and writes nothing.
as_check_unresolved() {
  local out rc before
  printf -- '- [lost](rules.md#no-such-heading)\n' >> "$AS_ROOT/pointer.md"
  before=$(cksum < "$AS_ROOT/pointer.md")
  set +e; out=$("$AS_PY" "$AS_HELPER" --to obsidian --check "$AS_ROOT/pointer.md" 2>&1); rc=$?; set -e
  [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'UNRESOLVED .*#no-such-heading' \
    || { echo "BUG [anchor-style-unresolved]: an unmatched fragment was not reported (rc=$rc):"; \
         echo "$out"; exit 1; }
  [ "$(cksum < "$AS_ROOT/pointer.md")" = "$before" ] \
    || { echo "BUG [anchor-style-check-read-only]: --check wrote to the file"; exit 1; }
  echo "  ok [anchor-style-unresolved] — an unmatched fragment is listed, rc=1, --check writes nothing"
}

# [anchor-style-reserved-history] (#397) Obsidian decodes a fragment the way decodeURI does, so a
#   heading holding a comma, a colon or a slash only resolves with those raw. And a ticket file's
#   older Session Log entries are history: never rewritten, never reported; the newest still is.
#   REVERT-PROVABLE: quote with safe="-._~" again, or drop the history range, and this reds.
as_reserved_and_history() {
  local dir="$AS_ROOT/t" before
  mkdir -p "$dir"
  printf '# Note\n\n## Join grain, recency: and ties / why\n\ntext\n\n## Café — rules\n' > "$dir/note.md"
  printf '# U\n\n- [cafe](note.md#café--rules)\n' > "$dir/u.md"
  printf '# T\n\n- [grain](note.md#join-grain-recency-and-ties--why)\n\n## Session Log\n\n## 20260101000000 - old\n- [old](note.md#join-grain-recency-and-ties--why)\n\n## 20260102000000 - newest\n- [new](note.md#join-grain-recency-and-ties--why)\n' > "$dir/t.md"
  before=$(sed -n '/^## 20260101000000/,/^## 20260102000000/p' "$dir/t.md")
  "$AS_PY" "$AS_HELPER" --to obsidian "$dir/t.md" >/dev/null
  [ "$(grep -c '](note.md#Join%20grain,%20recency:%20and%20ties%20/%20why)' "$dir/t.md")" -eq 2 ] \
    && [ "$(sed -n '/^## 20260101000000/,/^## 20260102000000/p' "$dir/t.md")" = "$before" ] \
    || { echo "BUG [anchor-style-reserved-history]: reserved characters were encoded, or an older" \
           "Session Log entry was rewritten:"; cat "$dir/t.md"; exit 1; }
  # (#406) Characters outside ASCII stay raw, as ticket-files.py keeps them in a path: encoded,
  # the link would not match what that script and a person write for the same heading.
  "$AS_PY" "$AS_HELPER" --to obsidian "$dir/u.md" >/dev/null
  grep -qF '](note.md#Café%20—%20rules)' "$dir/u.md" \
    || { echo "BUG [anchor-style-reserved-history]: a heading with characters outside ASCII was" \
           "percent-encoded:"; cat "$dir/u.md"; exit 1; }
  # (#406) --history converts the older entry too: a repair of its form, asked for by name.
  "$AS_PY" "$AS_HELPER" --to obsidian --history "$dir/t.md" >/dev/null
  [ "$(grep -c '](note.md#Join%20grain,%20recency:%20and%20ties%20/%20why)' "$dir/t.md")" -eq 3 ] \
    || { echo "BUG [anchor-style-reserved-history]: --history did not convert the older entry:"; \
         cat "$dir/t.md"; exit 1; }
  echo "  ok [anchor-style-reserved-history] — commas, colons and slashes stay raw in an Obsidian" \
    "fragment; older Session Log entries are left as written unless --history asks, the newest is converted"
}

# [anchor-style-skips] (#406) Given a folder, the converter never descends into the code checkouts
#   an estate keeps under GitHub/ or into Audits/ and Retrospectives/, which are dated reports. The
#   install document tells an operator to pass whole folders on that promise. A file named on the
#   command line is still read. Red on a converter without those names in its skip list.
as_skips() {
  local dir="$AS_ROOT/s" n
  mkdir -p "$dir/GitHub/repo" "$dir/General/Audits" "$dir/General/Retrospectives" "$dir/General/Notes"
  printf '# Rules\n\n## 4.2 Durable Evidence Gate\n' > "$dir/rules.md"
  for n in GitHub/repo General/Audits General/Retrospectives General/Notes; do
    printf '# N\n\n- [gate](%s#42-durable-evidence-gate)\n' \
      "$(printf '%s' "$n" | sed 's|[^/]*|..|g')/rules.md" > "$dir/$n/n.md"
  done
  "$AS_PY" "$AS_HELPER" --to obsidian "$dir" >/dev/null
  grep -qF '#4.2%20Durable%20Evidence%20Gate' "$dir/General/Notes/n.md" \
    && [ "$(cat "$dir/GitHub/repo/n.md" "$dir/General/Audits/n.md" "$dir/General/Retrospectives/n.md" \
            | grep -cF '#42-durable-evidence-gate')" -eq 3 ] \
    || { echo "BUG [anchor-style-skips]: a folder run rewrote a code checkout, an audit or a" \
           "retrospective, or skipped an ordinary note:"; grep -r 'rules.md#' "$dir"; exit 1; }
  echo "  ok [anchor-style-skips] — a folder run leaves GitHub/, Audits/ and Retrospectives/ alone"
}

case_anchor_style() {
  as_fixture
  as_to_obsidian
  as_round_trip
  as_check_style
  as_check_unresolved
  as_reserved_and_history
  as_skips
  rm -rf "$AS_ROOT"
}
