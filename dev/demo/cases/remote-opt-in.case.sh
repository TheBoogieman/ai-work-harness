#!/usr/bin/env bash
# remote-opt-in.case.sh — #439: local-only by default, one named private remote by opt-in, synced by
# the hooks. SOURCED by the runner; see dev/scripts/run-demo.sh.
#
# Three guards, one family, because all three read the same rule from the same key
# (git config --local harness.remote): an estate may have exactly one remote, whose URL equals it.
#   [remote-opt-in-status]   harness-status: no remote OK; the opted-in remote OK (and NOT through the
#                            demo's NOTE); a remote with no key, two remotes, or a mismatched URL
#                            FAIL by name; a missing harness.estate FAILs.
#   [remote-opt-in-install]  install.sh lets the opted-in estate through its remote guard (so it can
#                            still be upgraded) and still refuses a remote with no key.
#   [remote-opt-in-sync]     sync.sh does nothing without the opt-in; pushes after a write; brings
#                            the other device's commits in; rebases when both moved; aborts a
#                            conflicting rebase, changes nothing and names the file; waits on the
#                            index lock and never deletes it.
# REVERT-PROOF: on the pre-#439 status the opted-in remote FAILs and the missing key passes, so
# [remote-opt-in-status] reds on both; on the pre-#439 installer the opted-in target is refused, so
# [remote-opt-in-install] reds; drop the `rebase --abort` from sync.sh and [remote-opt-in-sync]
# reds on the conflict leaving a rebase in progress. Put back the raw `remote get-url` comparison
# (pre-#443) in any of the three scripts and its guard reds on the url.<base>.insteadOf fixture.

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
  # #443: a url.<base>.insteadOf rewrite (as a ~/.gitconfig that sends https://github.com/ over SSH
  # does) changes the URL git reports for the remote but not the key. Still the opt-in's OK, with
  # the key in either spelling.
  git -C "$E" config url."ssh://git@example.invalid/".insteadOf "https://example.invalid/"
  out=$(ro_status "$E")
  ro_expect remote-opt-in-status "$out" "^OK: one remote, 'origin', opted in" \
    "a URL rewrite in git config must not break the opt-in (#443)"
  git -C "$E" config harness.remote "ssh://git@example.invalid/estate.git"
  out=$(ro_status "$E")
  ro_expect remote-opt-in-status "$out" "^OK: one remote, 'origin', opted in" \
    "the key written in the rewritten spelling matches too (#443)"
  git -C "$E" config harness.remote "$url"
  # A mismatched URL, still refused with the rewrite in place.
  git -C "$E" remote set-url origin "https://example.invalid/other.git"
  out=$(ro_status "$E")
  ro_expect remote-opt-in-status "$out" "^FAIL: remote 'origin' points at .*other.git, but harness.remote names" \
    "a remote the key doesn't name FAILs"
  git -C "$E" config --remove-section url."ssh://git@example.invalid/"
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
  # #443: the same with a url.<base>.insteadOf rewrite in git config: still let through.
  git -C "$E" config url."ssh://git@example.invalid/".insteadOf "https://example.invalid/"
  set +e; err=$(bash estate/install.sh --yes --dry-run "$E" 2>&1 >/dev/null); rc=$?; set -e
  [ "$rc" -eq 0 ] && ! printf '%s\n' "$err" | grep -q 'REMOTE configured' \
    || { echo "BUG [remote-opt-in-install]: a URL rewrite got the opted-in remote refused (#443):" \
           "$err"; exit 1; }
  echo "  ok [remote-opt-in-install] — install.sh refuses a keyless remote and lets the opted-in" \
    "one through"
}

# ro_device <bare> <dir> — one device's clone of the shared remote, armed and opted in.
ro_device() {
  git -c core.autocrlf=input clone -q "$1" "$2" 2>/dev/null
  git -C "$2" config user.email t@t.local; git -C "$2" config user.name t
  git -C "$2" config core.autocrlf input
  git -C "$2" config harness.estate true
  git -C "$2" config harness.remote "$1"
}
ro_sync() {  # <dir> <mode> — prints output, then "rc=N"
  local out rc
  set +e; out=$( HARNESS_SYNC_FOREGROUND=1 bash "$1/_harness/scripts/sync.sh" "$2" 2>&1 ); rc=$?; set -e
  # Empty output prints no line of its own, so a silent run reads exactly "rc=0".
  [ -z "$out" ] || printf '%s\n' "$out"
  printf 'rc=%s\n' "$rc"
}
ro_head() { git -C "$1" rev-parse "${2:-HEAD}"; }

ro_sync_guard() {
  local T="$1" B A Z out seed lock
  B="$T/sync/remote.git"; A="$T/sync/a"; Z="$T/sync/b"
  git init -q --bare "$B"
  # The seed holds sync.sh at the estate's path, so each clone runs its own copy from its own root.
  seed="$T/sync/seed"; mkdir -p "$seed/_harness/scripts"; git -C "$seed" init -q
  git -C "$seed" config user.email t@t.local; git -C "$seed" config user.name t
  git -C "$seed" config core.autocrlf input
  cp estate/_harness/scripts/sync.sh "$seed/_harness/scripts/sync.sh"
  printf 'one\ntwo\nthree\n' > "$seed/notes.md"
  git -C "$seed" add -A; git -C "$seed" commit -q -m seed
  git -C "$seed" push -q "$B" HEAD:refs/heads/main 2>/dev/null
  git -C "$B" symbolic-ref HEAD refs/heads/main
  ro_device "$B" "$A"; ro_device "$B" "$Z"

  # 1. No opt-in: silent, and nothing leaves the device.
  git -C "$A" config --unset harness.remote
  echo a1 > "$A/a1.md"; git -C "$A" add -A; git -C "$A" commit -q -m a1
  out=$(ro_sync "$A" after-write)
  [ "$out" = "rc=0" ] && [ "$(ro_head "$B" main)" != "$(ro_head "$A")" ] \
    || { echo "BUG [remote-opt-in-sync]: sync acted without the opt-in: $out"; exit 1; }
  git -C "$A" config harness.remote "$B"
  # 2. after-write pushes.
  out=$(ro_sync "$A" after-write)
  [ "$(ro_head "$B" main)" = "$(ro_head "$A")" ] \
    || { echo "BUG [remote-opt-in-sync]: after-write did not push: $out"; exit 1; }
  # 3. The other device's start fast-forwards.
  out=$(ro_sync "$Z" start)
  [ "$(ro_head "$Z")" = "$(ro_head "$A")" ] \
    || { echo "BUG [remote-opt-in-sync]: start did not bring the other device's commit in: $out"; exit 1; }
  # 4. Both moved, different files: start rebases and pushes, end of story.
  echo a2 > "$A/a2.md"; git -C "$A" add -A; git -C "$A" commit -q -m a2; ro_sync "$A" after-write >/dev/null
  echo b2 > "$Z/b2.md"; git -C "$Z" add -A; git -C "$Z" commit -q -m b2
  out=$(ro_sync "$Z" start)
  [ -f "$Z/a2.md" ] && [ "$(ro_head "$B" main)" = "$(ro_head "$Z")" ] \
    || { echo "BUG [remote-opt-in-sync]: both moved, but start did not rebase and push: $out"; exit 1; }
  ro_sync "$A" start >/dev/null
  [ -f "$A/b2.md" ] || { echo "BUG [remote-opt-in-sync]: the rebased commit never reached device A"; exit 1; }
  # 5. Both changed the same line: the rebase is aborted, nothing changes, the file is named.
  sed 's/two/two-from-a/' "$A/notes.md" > "$A/n.tmp" && mv "$A/n.tmp" "$A/notes.md"
  git -C "$A" commit -qam conflict-a; ro_sync "$A" after-write >/dev/null
  sed 's/two/two-from-b/' "$Z/notes.md" > "$Z/n.tmp" && mv "$Z/n.tmp" "$Z/notes.md"
  git -C "$Z" commit -qam conflict-b
  local before; before=$(ro_head "$Z")
  out=$(ro_sync "$Z" start)
  printf '%s\n' "$out" | grep -q '^rc=1$' && printf '%s\n' "$out" | grep -q 'FAIL \[sync\].*notes.md' \
    || { echo "BUG [remote-opt-in-sync]: a conflict did not FAIL naming the file: $out"; exit 1; }
  [ "$(ro_head "$Z")" = "$before" ] && [ ! -d "$Z/.git/rebase-merge" ] && [ ! -d "$Z/.git/rebase-apply" ] \
    && [ -z "$(git -C "$Z" status --porcelain)" ] \
    || { echo "BUG [remote-opt-in-sync]: a conflict left the device changed or mid-rebase"; exit 1; }
  git -C "$Z" reset -q --hard "$(ro_head "$B" main)"      # the fixture's own resolution
  # 6. A held index lock: a NOTE, nothing done, the lock left where it was.
  echo a3 > "$A/a3.md"; git -C "$A" add -A; git -C "$A" commit -q -m a3; ro_sync "$A" after-write >/dev/null
  lock="$Z/.git/index.lock"; : > "$lock"; before=$(ro_head "$Z")
  out=$(ro_sync "$Z" start)
  printf '%s\n' "$out" | grep -q 'NOTE \[sync\]: the git index lock' && [ -e "$lock" ] \
    && [ "$(ro_head "$Z")" = "$before" ] \
    || { echo "BUG [remote-opt-in-sync]: a held lock was not waited on and left alone: $out"; exit 1; }
  rm -f "$lock"
  # 7. #443: the remote and the key spelled as an https address that git config rewrites to the
  # shared remote (as a ~/.gitconfig sends https://github.com/ over SSH). Still syncs: the push lands.
  git -C "$A" config url."$T/sync/".insteadOf "https://example.invalid/sync/"
  git -C "$A" remote set-url origin "https://example.invalid/sync/remote.git"
  git -C "$A" config harness.remote "https://example.invalid/sync/remote.git"
  echo a4 > "$A/a4.md"; git -C "$A" add -A; git -C "$A" commit -q -m a4
  out=$(ro_sync "$A" after-write)
  [ "$(ro_head "$B" main)" = "$(ro_head "$A")" ] \
    || { echo "BUG [remote-opt-in-sync]: a URL rewrite stopped the opted-in estate syncing (#443):" \
           "$out"; exit 1; }
  ro_sync "$Z" start >/dev/null
  # 8. A remote the key doesn't name: a NOTE, and nothing pushed to it.
  git -C "$Z" config harness.remote "$T/sync/elsewhere.git"
  out=$(ro_sync "$Z" start)
  printf '%s\n' "$out" | grep -q "remotes don't match it" \
    || { echo "BUG [remote-opt-in-sync]: a mismatched remote was not refused: $out"; exit 1; }
  echo "  ok [remote-opt-in-sync] — silent without the opt-in; after-write pushes; start fast-forwards," \
    "rebases when both moved, aborts a conflict unchanged and names the file; a held lock waits and" \
    "stays; a URL rewrite still syncs; a mismatched remote is left alone"
}

case_remote_opt_in() {
  local T
  echo "--- #439 remote opt-in: local-only by default, one named remote by opt-in, synced ---"
  T=$(mktemp -d)
  ro_status_guard "$T"
  ro_install_guard "$T"
  ro_sync_guard "$T"
  rm -rf "$T"
}
