#!/usr/bin/env bash
# remote-opt-in.case.sh — #439: local-only by default, one named private remote by opt-in.
# SOURCED by the runner; see dev/scripts/run-demo.sh.
#
# Two guards, one family, because both read the same rule from the same key
# (git config --local harness.remote): an estate may have exactly one remote, whose URL equals it.
#   [remote-opt-in-status]   harness-status: no remote OK; the opted-in remote OK (and NOT through the
#                            demo's NOTE); a remote with no key, two remotes, or a mismatched URL
#                            FAIL by name; a missing harness.estate FAILs.
#   [remote-opt-in-install]  install.sh lets the opted-in estate through its remote guard (so it can
#                            still be upgraded) and still refuses a remote with no key.
# REVERT-PROOF: on the pre-#439 status the opted-in remote FAILs and the missing key passes, so
# [remote-opt-in-status] reds on both; on the pre-#439 installer the opted-in target is refused, so
# [remote-opt-in-install] reds.

# ro_estate <dir> — a light fixture: the shipped estate tree as a git repo with a base commit. Enough
# for harness-status's git checks; the case reads only their lines, never the overall verdict.
ro_estate() {
  local d="$1"
  mkdir -p "$d"; cp -R estate/. "$d/"
  git -C "$d" init -q
  git -C "$d" config user.email t@t.local; git -C "$d" config user.name t
  git -C "$d" config core.autocrlf input
  git -C "$d" add -A >/dev/null 2>&1; git -C "$d" commit -q -m seed
}

# ro_status <dir> [env...] — the fixture's own status, as a user runs it: no demo allowance unless
# the caller passes HARNESS_DEMO=1 back in.
ro_status() {
  local d="$1"; shift
  ( cd "$d" && env -u HARNESS_DEMO "$@" bash _harness/scripts/harness-status.sh 2>&1 ) || true
}

ro_expect() {  # <guard> <output> <grep -E pattern> <what it proves>
  printf '%s\n' "$2" | grep -Eq "$3" \
    || { echo "BUG [$1]: expected /$3/ — $4. Output:"; printf '%s\n' "$2" | grep -E '^(OK|FAIL|NOTE)' \
           | grep -Ei 'remote|estate key|harness\.estate' ; exit 1; }
}
ro_reject() {  # <guard> <output> <grep -E pattern> <what it proves>
  printf '%s\n' "$2" | grep -Eq "$3" \
    && { echo "BUG [$1]: did not expect /$3/ — $4. Output:"; printf '%s\n' "$2" \
           | grep -Ei 'remote|estate key|harness\.estate'; exit 1; }
  return 0
}

ro_status_guard() {
  local T="$1" E out url="https://example.invalid/estate.git"
  E="$T/status/Work"; ro_estate "$E"
  git -C "$E" config harness.estate true
  # No remote, no key: local-only, exactly as before #439.
  out=$(ro_status "$E")
  ro_expect remote-opt-in-status "$out" '^OK: work repo present' "a local-only estate is present"
  ro_reject remote-opt-in-status "$out" '^FAIL: .*remote' "no remote must never FAIL"
  ro_expect remote-opt-in-status "$out" '^OK: estate key set' "a keyed estate reads as armed"
  # The key alone: a NOTE that names the next step, never a FAIL.
  git -C "$E" config harness.remote "$url"
  out=$(ro_status "$E")
  ro_expect remote-opt-in-status "$out" '^NOTE: harness.remote names .* no remote yet' \
    "a key with no remote is a half-finished opt-in"
  ro_reject remote-opt-in-status "$out" '^FAIL: .*remote' "a key with no remote is not a FAIL"
  # The opt-in: one remote, its URL equal to the key.
  git -C "$E" remote add origin "$url"
  out=$(ro_status "$E")
  ro_expect remote-opt-in-status "$out" "^OK: one remote, 'origin', opted in by harness.remote" \
    "the opted-in remote is OK"
  ro_reject remote-opt-in-status "$out" '^FAIL: .*remote' "the opted-in remote must not FAIL"
  # The same under HARNESS_DEMO: still the opt-in's OK, never the template-clone NOTE.
  out=$(ro_status "$E" HARNESS_DEMO=1)
  ro_expect remote-opt-in-status "$out" "^OK: one remote, 'origin', opted in" \
    "the opt-in passes on its own, not through the demo's allowance"
  # A mismatched URL.
  git -C "$E" remote set-url origin "https://example.invalid/other.git"
  out=$(ro_status "$E")
  ro_expect remote-opt-in-status "$out" "^FAIL: remote 'origin' points at .*other.git, but harness.remote names" \
    "a remote the key doesn't name FAILs"
  # Two remotes, one of them the named one.
  git -C "$E" remote set-url origin "$url"; git -C "$E" remote add second "https://example.invalid/2.git"
  out=$(ro_status "$E")
  ro_expect remote-opt-in-status "$out" '^FAIL: work repo has 2 remotes' "a second remote FAILs"
  # A remote with no key: the old rule, with the opt-in named in the fix.
  git -C "$E" remote remove second; git -C "$E" config --unset harness.remote
  out=$(ro_status "$E")
  ro_expect remote-opt-in-status "$out" '^FAIL: work repo has a REMOTE configured .*harness.remote' \
    "a remote with no key still FAILs, and the fix names the opt-in"
  # No estate key: auto-commit is off, and status says so.
  git -C "$E" remote remove origin; git -C "$E" config --unset harness.estate
  out=$(ro_status "$E")
  ro_expect remote-opt-in-status "$out" "^FAIL: harness.estate is not 'true'" \
    "a missing estate key FAILs with its fix"
  out=$(ro_status "$E" HARNESS_DEMO=1)
  ro_expect remote-opt-in-status "$out" '^NOTE: no estate key' "a template clone gets a NOTE"
  echo "  ok [remote-opt-in-status] — no remote OK; key alone a NOTE; the opted-in remote OK (also" \
    "under HARNESS_DEMO); mismatched URL, two remotes and a keyless remote FAIL by name; no estate" \
    "key FAILs"
}

ro_install_guard() {
  local T="$1" E err rc url="https://example.invalid/estate.git"
  E="$T/install/Work"; mkdir -p "$E"; git -C "$E" init -q
  git -C "$E" remote add origin "$url"
  # Keyless: refused, as before.
  set +e; err=$(bash estate/install.sh --yes --dry-run "$E" 2>&1 >/dev/null); rc=$?; set -e
  [ "$rc" -ne 0 ] && printf '%s\n' "$err" | grep -q 'REMOTE configured' \
    || { echo "BUG [remote-opt-in-install]: a remote with no opt-in was not refused (rc=$rc): $err"; exit 1; }
  # Opted in: past the remote guard. --dry-run then plans and exits 0, writing nothing.
  git -C "$E" config harness.remote "$url"
  set +e; err=$(bash estate/install.sh --yes --dry-run "$E" 2>&1 >/dev/null); rc=$?; set -e
  printf '%s\n' "$err" | grep -q 'REMOTE configured' \
    && { echo "BUG [remote-opt-in-install]: the opted-in remote was refused: $err"; exit 1; }
  [ "$rc" -eq 0 ] \
    || { echo "BUG [remote-opt-in-install]: the opted-in dry run exited $rc: $err"; exit 1; }
  echo "  ok [remote-opt-in-install] — install.sh refuses a keyless remote and lets the opted-in" \
    "one through"
}

case_remote_opt_in() {
  local T
  echo "--- #439 remote opt-in: local-only by default, one named remote by opt-in ---"
  T=$(mktemp -d)
  ro_status_guard "$T"
  ro_install_guard "$T"
  rm -rf "$T"
}
