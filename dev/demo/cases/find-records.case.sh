#!/usr/bin/env bash
# find-records.case.sh — [find-records]: the ranked search recall uses prints the best records
# first (#447). SOURCED by the runner; see dev/scripts/run-demo.sh.
#
# WHY IT MATTERS. A wide `rg` cut off by `head` keeps the first lines in FOLDER order, so the right
# line often never appears, and a cheaper model then reports "not found". The fixture is built so
# that folder order and the right order disagree: forty tickets that sort before the target each
# hold one common word of the question, and only the target holds the thing that was asked, in one
# Session Log line, in a ticket whose title does not say it.
#   [find-records]          the target is first; a ticket and its other files are one result, shown
#                           with the file and line that hold the text; a living page is found too;
#                           the year-9999 example ticket and the harness's own folders are not.
#   [find-records-phrases]  one-word wordings beside the question do not push the target out of the
#                           ten: a wording counts for as much as it says.
#   [find-records-quiet]    nothing is written in the estate; a record git ignores is not read; one
#                           not committed yet is; no match says so and exits 0; no wording exits 2.
# REVERT-PROVABLE: order the results by folder, or give every wording the same weight, and the
# first or the second reds.

fr_ticket() {  # $1 = folder, $2 = title, $3 = the one Session Log line
  mkdir -p "$FR_ROOT/Tickets/$1"
  printf -- '# %s\n\n## Current State\n- Now: Closed.\n\n## Session Log\n\n## 20260301100000 - Done\n- %s\n' \
    "$2" "$3" > "$FR_ROOT/Tickets/$1/$1.md"
}

fr_fixture() {
  echo "--- [find-records]: the best records first, whatever folder they are in ---"
  FR_ROOT=$(mktemp -d)
  FR_PY="${HARNESS_TEST_PYTHON:-python3}"
  FR_TOOL="$PWD/estate/_harness/scripts/find-records.py"
  local i
  [ -f "$FR_TOOL" ] || { echo "BUG [find-records]: the script is absent ($FR_TOOL)"; exit 1; }
  mkdir -p "$FR_ROOT/_agents" "$FR_ROOT/General AI-Knowledge/Work Map/Pipelines"
  # Forty tickets that sort first and share one word with the question ("refund"), in the title too.
  for i in $(seq -w 1 40); do
    fr_ticket "202601A-PROJ-1$i" "PROJ-1$i — refund screen, part $i" "The refund screen shows the shop's name."
  done
  # The target: its title says nothing, its log line says it all. A second file of the same ticket
  # says it too, so the ticket would show up twice if its files were not one result.
  fr_ticket "202609Z-PROJ-900" "PROJ-900 — Night job changes" \
    "Customers were paid twice because the refund job was started again by hand after a time-out."
  printf '# Notes\n\nThe refund job was started again by hand and customers were paid twice.\n' \
    > "$FR_ROOT/Tickets/202609Z-PROJ-900/call-notes.md"
  # The year-9999 example says it as well and must stay out, as must an agent contract.
  fr_ticket "999912Z-PROJ-99999" "PROJ-99999 — example" "Customers were paid twice by the refund job."
  printf 'Customers were paid twice by the refund job.\n' > "$FR_ROOT/_agents/recall.agent.md"
  # A living page, for a question no ticket answers.
  printf '# Price list\n\n## Behaviour and traps\n\n- A missing price means the product is not for sale.\n' \
    > "$FR_ROOT/General AI-Knowledge/Work Map/Pipelines/price_list.md"
  # A log git ignores must not be read; it would otherwise win.
  printf 'Logs/\n' > "$FR_ROOT/.gitignore"
  mkdir -p "$FR_ROOT/Tickets/202601A-PROJ-101/Logs"
  printf 'customers paid twice refund job started again by hand\n' > "$FR_ROOT/Tickets/202601A-PROJ-101/Logs/run.md"
  git -C "$FR_ROOT" init -q
  git -C "$FR_ROOT" add -A
  git -C "$FR_ROOT" -c user.name=demo -c user.email=demo@example.invalid commit -qm fixture
}

fr_run() { "$FR_PY" "$FR_TOOL" --root "$FR_ROOT" "$@" 2>&1; }

# fr_first — the path on the first result line, without its number and its line number.
fr_first() { printf '%s\n' "$1" | sed -n 's/^1\. \(.*\):[0-9][0-9]*$/\1/p'; }

fr_ranking() {
  local out
  out=$(fr_run "why did some customers get their refund paid twice") \
    || { echo "BUG [find-records]: the script failed on a well-formed estate:"; echo "$out"; exit 1; }
  case "$(fr_first "$out")" in
    Tickets/202609Z-PROJ-900/*) ;;
    *) echo "BUG [find-records]: the ticket that answers is not first; folder order won:"; echo "$out"; exit 1 ;;
  esac
  [ "$(printf '%s\n' "$out" | grep -c '^[0-9]*\. .*PROJ-900/')" = 1 ] \
    || { echo "BUG [find-records]: one ticket's files came back as more than one result:"; echo "$out"; exit 1; }
  [ "$(printf '%s\n' "$out" | grep -c '^[0-9]*\. ')" = 10 ] \
    || { echo "BUG [find-records]: it did not print ten results:"; echo "$out"; exit 1; }
  if printf '%s\n' "$out" | grep -qE '999912Z|_agents/|/Logs/'; then
    echo "BUG [find-records]: the example ticket, a contract or an ignored log was searched:"; echo "$out"; exit 1
  fi
  # A question about a page: the page, with the line its section starts on.
  out=$(fr_run "what does it mean when a price is missing")
  printf '%s\n' "$out" | grep -qxF '1. General AI-Knowledge/Work Map/Pipelines/price_list.md:3' \
    || { echo "BUG [find-records]: a pipeline page's section is not found, or its line is wrong:"; echo "$out"; exit 1; }
  echo "  ok [find-records] — the one ticket that answers comes before forty that share a word," \
    "its files are one result, and a page is found at its section's line"
}

fr_phrases() {
  local out
  # The forty decoys win all three single words. Counted in full, those votes push the target far
  # past the tenth place; counted as the quarter votes they are, it stays among the ten recall reads.
  out=$(fr_run "why did some customers get their refund paid twice" "refund" "screen" "shop")
  printf '%s\n' "$out" | grep -q '^[0-9]*\. Tickets/202609Z-PROJ-900/' \
    || { echo "BUG [find-records-phrases]: one-word wordings pushed the right record out of the ten:"; echo "$out"; exit 1; }
  echo "  ok [find-records-phrases] — three one-word wordings do not push the right record out of the ten"
}

fr_quiet() {
  local out rc
  [ -z "$(git -C "$FR_ROOT" status --porcelain)" ] \
    || { echo "BUG [find-records-quiet]: a search changed the estate:"; git -C "$FR_ROOT" status --porcelain; exit 1; }
  # A record written a moment ago, before any commit, is part of the estate already.
  fr_ticket "202610A-PROJ-901" "PROJ-901 — Cat pictures" "The lighthouse lamp was replaced."
  out=$(fr_run "lighthouse lamp")
  case "$(fr_first "$out")" in
    Tickets/202610A-PROJ-901/*) ;;
    *) echo "BUG [find-records-quiet]: a record not committed yet is not found:"; echo "$out"; exit 1 ;;
  esac
  out=$(fr_run "zeppelin xylophone") \
    || { echo "BUG [find-records-quiet]: no match is an answer, not a failure:"; echo "$out"; exit 1; }
  printf '%s\n' "$out" | grep -q '^No record holds' \
    || { echo "BUG [find-records-quiet]: no match is not said plainly:"; echo "$out"; exit 1; }
  rc=0; fr_run >/dev/null || rc=$?
  [ "$rc" = 2 ] || { echo "BUG [find-records-quiet]: no wording should exit 2, not $rc"; exit 1; }
  echo "  ok [find-records-quiet] — nothing written, a new record found before its commit," \
    "no match said plainly"
}

case_find_records() {
  fr_fixture
  fr_ranking
  fr_phrases
  fr_quiet
  rm -rf "$FR_ROOT"
}
