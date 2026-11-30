#!/usr/bin/env bash
# backfill-guards.case.sh — issue #18: retroactive guards for #1 and #3, and the one-home guard
# for the epoch helper. SOURCED by the runner; see run-demo.sh.
#
# These bugs were fixed and closed BEFORE the guard-per-bug law (#18) existed, so they shipped
# without guards. One guard each below, all witnessable on this host (no Mac needed), each
# provably red on the pre-fix behaviour. Two guards that used to sit here were removed by #413
# because their subject was the suite itself, not shipped behaviour: [sigpipe-safety] (this
# file's own match helpers) and [wip-not-absorbed] (the runner's closing commit).

# code_has / code_hasE — does the comment-stripped script text $code contain PATTERN?
# HERE-STRING, deliberately NOT `printf '%s' "$code" | grep -q`: under `set -o pipefail`
# grep -q's early exit on a match closes the pipe while printf is still writing, printf
# takes SIGPIPE, and pipefail turns that into a FALSE pipeline failure on a match (#35 —
# the exact class the #10 guard already avoids). A here-string has no pipe, so a match
# always reads as success. code_has = BRE (grep -q); code_hasE = ERE (grep -qE).
code_has()  { grep -q  "$1" <<< "$code"; }
code_hasE() { grep -qE "$1" <<< "$code"; }

# [bsd-fallback] — the macOS/BSD portability contract. Static lexical check: every GNU-only command
# in the shell machinery must sit behind a BSD fallback, so nothing bare-GNU can regress in. HONEST
# LIMITATION: this is a commit-time lexical check, NOT a BSD runtime test (that needs BSD hardware
# — a deferred evidence box); it catches the #1 regression CLASS (GNU-only commands with no
# fallback) without a Mac. Comments are stripped first so a construct merely NAMED in prose doesn't
# count. Paired forms (stat -c/-f, date -d/-j) must co-occur per file (a GNU call implies its BSD
# twin); unpaired GNU-only forms (GNU in-place sed, find -printf, readlink -f, grep -P) must be
# absent.
#
# SCOPE, STATED: the scan is `estate/_harness/scripts/*.sh`. The suite's OWN sources under dev/demo/
# are outside that glob, and deliberately so — this very file necessarily holds the six token
# patterns as SEARCH LITERALS (they would self-match), and its sibling cases hold GNU/BSD probe
# pairs written for a different purpose. That is the same carve-out the pre-split suite had, where
# the one file holding those literals was skipped by name; splitting moved the literals out of
# estate/_harness/scripts/ entirely, so the skip is gone rather than relocated and the runner
# itself is
# now scanned like every other script in that directory. The demo files are covered instead by
# being RUN end to end, on both CI lanes, by the demo you are reading.
bg_bsd_fallback() {
  local g1_bad=0 s code
  echo "--- #1/#3/#10: retroactive backfill guards (issue #18) ---"
  for s in estate/_harness/scripts/*.sh; do
    code=$(sed 's/#.*//' "$s")     # drop comments (full + inline); only executable text is scanned
    if code_has 'stat -c' && ! code_has 'stat -f'; then
      echo "FAIL [bsd-fallback]: $(basename "$s") uses GNU 'stat -c' with no BSD" \
        "'stat -f' fallback."
      g1_bad=1; fi
    if code_has 'date -d' && ! code_has 'date -j'; then
      echo "FAIL [bsd-fallback]: $(basename "$s") uses GNU 'date -d' with no BSD" \
        "'date -j' fallback."
      g1_bad=1; fi
    if code_hasE 'sed +(-[A-Za-z]+ +)*-i'; then
      echo "FAIL [bsd-fallback]: $(basename "$s") uses GNU in-place sed (not BSD-portable;" \
        "use tmp+mv)."
      g1_bad=1; fi
    if code_hasE 'find .*-printf'; then
      echo "FAIL [bsd-fallback]: $(basename "$s") uses GNU 'find -printf' — not in BSD."
      g1_bad=1; fi
    if code_has 'readlink -f'; then
      echo "FAIL [bsd-fallback]: $(basename "$s") uses GNU 'readlink -f' (absent in BSD readlink)."
      g1_bad=1; fi
    if code_hasE 'grep -[a-zA-Z]*P'; then
      echo "FAIL [bsd-fallback]: $(basename "$s") uses GNU 'grep -P' PCRE — not in BSD."
      g1_bad=1; fi
  done
  [ "$g1_bad" -eq 0 ] \
    || { echo "BUG [bsd-fallback]: an unguarded GNU-only construct is present (see FAILs above)"; \
         exit 1; }
  echo "  ok [bsd-fallback] — every GNU call has a BSD fallback"
}

# [independent-clocks] — the dual-clock watermark. The stamp is two lines: line 1 = wall-clock
# (date +%s; recency = newest header >= last validation), line 2 = md mtime (freshness = did the
# file change since last validation). Different clocks, kept separate. This pins that freshness
# reads line 2 (mtime), independent of line 1 (wall): a change whose new mtime lands BETWEEN the
# stored mtime and the stored wall time is noticed only by a line-2 read. A single-line stamp (one
# value for both) would use the wall clock for freshness and MISS such a change — the exact #3 bug.
# (Distinct from the session-clock family, about the header's TIMEZONE; this is about the two stamp
# lines being separate values.) touch -t is POSIX (GNU+BSD).
#
# Mnemonics: mt1 = the anchored mtime (Jan 1), mt2 = the advanced mtime (Feb 1), wall1 = the
# wall-clock at validation ('now'). Ordering that matters: mt1 < mt2 < wall1.
#
# Case A — make a REAL change (content) and pin its mtime to Feb 1 (mt1 < mt2 < wall1), with NO new
# header. The change is above the stored mtime but below the wall clock, so only a line-2 (mtime)
# freshness read notices it.
# Two-clock → re-checks and FAILs "no new Session Log entry". Single-clock (line2=line1=wall1) →
# mt2 < wall1 → "unchanged" → silently skips (the bug).
# The vehicle is a content edit, not a bare touch: #309 made freshness judge CONTENT, so a
# mtime-only bump is now deliberately absorbed and can no longer stand in for a change. The
# invariant under test is untouched — that freshness reads the stamp's mtime line, not the wall
# clock — and pinning mtime after the edit is what keeps mt2 below wall1.
# Case B — complement: a genuine new header at/after the watermark AND mtime advances → both axes
# satisfied → validates OK.
bg_independent_clocks() {
  local G3T g3md G3A G3B
  G3T="estate/Tickets/202607S-PROJ-33"; g3md="$G3T/202607S-PROJ-33.md"
  r09_make "$G3T"
  sleep 1   # make the validation wall-clock strictly after the header time
  touch -t "$(date +%Y)01010000" "$g3md"      # anchor mtime to Jan 1 this year (mt1)
  # the stamp is written here: line 1 = wall1 (now), line 2 = mt1 (Jan 1)
  bash estate/_harness/scripts/check-ticket-log.sh >/dev/null 2>&1 || true
  printf '\n<!-- content edit carrying no new session header -->\n' >> "$g3md"
  touch -t "$(date +%Y)02010000" "$g3md"      # pin mtime below wall1 AFTER the edit (mt2)
  set +e; G3A=$(bash estate/_harness/scripts/check-ticket-log.sh 2>&1); set -e
  printf '%s\n' "$G3A" | grep -q "202607S-PROJ-33 changed but no new Session Log entry" \
    || { echo "BUG [independent-clocks]: an mtime change below the wall clock was NOT noticed —" \
           "freshness isn't reading the stamp's mtime line:"; printf '%s\n' "$G3A"; exit 1; }
  printf '\n## %s - real new session\n- work recorded\n' "$(date +%Y%m%d%H%M%S)" >> "$g3md"
  set +e; G3B=$(bash estate/_harness/scripts/check-ticket-log.sh 2>&1); set -e
  printf '%s\n' "$G3B" | grep -q "OK: 202607S-PROJ-33 validated" \
    || { echo "BUG [independent-clocks]: a real new session header was not accepted:"; \
         printf '%s\n' "$G3B"; exit 1; }
  rm -rf "$G3T"
  echo "  ok [independent-clocks] — mtime change noticed, new header accepted"
}

# [epoch-one-home] — epoch_from_ts14 must live ONCE (portability.sh), sourced by both the validator
# and status so they can't drift (they were duplicated once). Assert: neither script defines its
# own copy; both source portability.sh; and the one shared function converts a known header
# correctly. Re-introducing a local copy in either script reddens this.
bg_epoch_one_home() {
  grep -qE '^[[:space:]]*epoch_from_ts14\(\)' estate/_harness/scripts/check-ticket-log.sh \
    && { echo "BUG [epoch-one-home]: check-ticket-log.sh defines its own epoch_from_ts14 (drift" \
           "risk — source portability.sh)"; exit 1; }
  grep -qE '^[[:space:]]*epoch_from_ts14\(\)' estate/_harness/scripts/harness-status.sh \
    && { echo "BUG [epoch-one-home]: harness-status.sh defines its own epoch_from_ts14 (drift" \
           "risk — source portability.sh)"; exit 1; }
  { grep -q 'source .*portability\.sh' estate/_harness/scripts/check-ticket-log.sh \
    && grep -q 'source .*portability\.sh' estate/_harness/scripts/harness-status.sh; } \
    || { echo "BUG [epoch-one-home]: validator and status must source portability.sh"; exit 1; }
  ( source estate/_harness/scripts/portability.sh
    r21_got=$(epoch_from_ts14 "20260101120000")
    r21_want=$(date -d "2026-01-01 12:00:00" +%s 2>/dev/null \
      || date -j -f "%Y-%m-%d %H:%M:%S" "2026-01-01 12:00:00" +%s 2>/dev/null || echo x)
    [ -n "$r21_got" ] && [ "$r21_got" = "$r21_want" ] \
      || { echo "BUG [epoch-one-home]: shared epoch_from_ts14 gave '$r21_got', expected" \
             "'$r21_want'"; exit 1; } )
  echo "  ok [epoch-one-home] — single shared function, both tools source it, converts correctly"
}

case_backfill_guards() {
  bg_bsd_fallback
  bg_independent_clocks
  bg_epoch_one_home
}
