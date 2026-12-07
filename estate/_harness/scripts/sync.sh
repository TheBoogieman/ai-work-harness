#!/usr/bin/env bash
# sync.sh — keep an opted-in estate in step with its one private remote (#439). The hooks call it;
# nobody has to push or pull by hand.
#
# Usage: sync.sh start | after-write | end
#   start        at session start: bring the remote's commits in and send the estate's own out.
#                Only the remote moved: fast-forward. Only the estate moved: push. Both moved: rebase
#                the estate's commits onto the remote's, then push. A rebase that conflicts is aborted,
#                everything is left exactly as it was, and a FAIL names the files and the fix. A clean
#                rebase is syncing, not healing; a conflict is the only thing that ever needs a person.
#   after-write  straight after the auto-commit: push in the BACKGROUND, so the agent never waits.
#                A push that fails (offline, rejected) is left for the next run: the work is committed
#                either way, and the next `start` or `after-write` sends it.
#   end          the same as `start`, best-effort: session-end hooks don't always fire, so nothing may
#                depend on this one. The next `start` and every `after-write` catch what it missed.
#
# IT DOES NOTHING unless this repo opted in. Three things must all hold, read from the repo's OWN git
# config, which the worktree can't reach or forge: harness.estate=true (the #60 estate key), a
# harness.remote URL (the #439 opt-in), and exactly one remote whose URL equals it (the same rule
# harness-status enforces, so sync never talks to a remote status would FAIL). An estate without the
# opt-in, and every stock install, behaves exactly as before this script existed.
#
# THE RULES IT KEEPS: it waits for git's index lock like the commit hooks (#343) and otherwise leaves
# the work for the next run; it never deletes a lock, never forces a push, never resets, never
# discards a change; and it stays quiet when there is nothing to do. Grammar: NOTE:/FAIL: lines.
# Exit 1 only on a FAIL (a rebase conflict), so it shows; every other outcome exits 0.
set -uo pipefail

mode="${1:-}"
case "$mode" in
  start|after-write|end) ;;
  *) echo "usage: sync.sh start | after-write | end" >&2; exit 2 ;;
esac

# The estate root is where this script lives, never the session's current directory (which can be
# a project checkout nested inside the estate).
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
g() { git -C "$root" "$@"; }

# Never let git stop to ask for a password inside a hook: a prompt nobody can see would hang the
# session until the hook's timeout. A push that needs credentials fails fast and says so.
export GIT_TERMINAL_PROMPT=0

# The opt-in, all three parts. Any part missing means this estate doesn't sync: say nothing.
g rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
[ -z "$(g rev-parse --show-prefix 2>/dev/null)" ] || exit 0          # root must be the repo's top
[ "$(g config --local harness.estate 2>/dev/null)" = "true" ] || exit 0
opted="$(g config --local harness.remote 2>/dev/null)" || exit 0
[ -n "$opted" ] || exit 0
remotes="$(g remote)"
# The remote's URL and the key are compared as git will use them, each through the user's
# url.<base>.insteadOf rewrites (git ls-remote --get-url: config only, no network). Comparing the
# raw key against the rewritten URL never matched where ~/.gitconfig rewrites https://github.com/
# to SSH, so an opted-in estate never synced (#443).
if [ "$(printf '%s\n' "$remotes" | sed '/^$/d' | wc -l | tr -d ' ')" != 1 ] \
   || [ "$(g ls-remote --get-url "$(g config --get "remote.$remotes.url")" 2>/dev/null)" \
        != "$(g ls-remote --get-url "$opted" 2>/dev/null)" ]; then
  echo "NOTE [sync]: harness.remote is set, but the repo's remotes don't match it (harness-status" \
       "names the fix); nothing synced."
  exit 0
fi
remote="$remotes"

branch="$(g symbolic-ref --quiet --short HEAD 2>/dev/null)" || {
  echo "NOTE [sync]: the estate is not on a branch (detached HEAD); nothing synced."
  exit 0
}
tracking="refs/remotes/$remote/$branch"

# Wait up to 2 s for another git's index lock to clear, exactly as the commit hooks do (#343). Never
# delete it: a lock can belong to a git that is still running.
wait_for_index_lock() {
  local lock n=0
  lock="$(g rev-parse --absolute-git-dir)/index.lock"
  while [ -e "$lock" ] && [ "$n" -lt 20 ]; do sleep 0.1; n=$((n + 1)); done
  [ ! -e "$lock" ] && return 0
  echo "NOTE [sync]: the git index lock is still held after 2 s (another git is running, or one" \
       "crashed); sync is left for the next run."
  return 1
}

# A network call bounded in time where the host has `timeout` (Git Bash and Linux do; stock macOS
# doesn't, and there git's own network timeouts apply). A hook has a time limit of its own.
net() {
  if command -v timeout >/dev/null 2>&1; then timeout 45 git -C "$root" "$@"; else g "$@"; fi
}

# Send the branch. Never forced: a remote that moved on makes this fail, and the next `start`
# rebases and tries again.
push_now() {
  local out
  if out=$(net push --quiet "$remote" "HEAD:refs/heads/$branch" 2>&1); then
    return 0
  fi
  echo "NOTE [sync]: push to $remote failed; the work is committed and the next sync sends it." \
       "git said: $(printf '%s' "$out" | tail -1)"
  return 1
}

# How many commits the estate has that the remote doesn't, and the other way round, by the
# remote-tracking ref (absent before the first push: then everything local is ahead).
count_ahead_behind() {
  if g rev-parse --verify --quiet "$tracking" >/dev/null; then
    ahead=$(g rev-list --count "$tracking..HEAD")
    behind=$(g rev-list --count "HEAD..$tracking")
  else
    ahead=$(g rev-list --count HEAD)
    behind=0
  fi
}

if [ "$mode" = after-write ]; then
  # Nothing new since the last push: quiet, and no network call on every write.
  if g rev-parse --verify --quiet "$tracking" >/dev/null \
     && [ "$(g rev-parse HEAD)" = "$(g rev-parse "$tracking")" ]; then
    exit 0
  fi
  # In the background, detached from the hook's output, so the agent never waits on the network.
  # Its own output goes to a file inside .git (never part of the record), the last run's only.
  # HARNESS_SYNC_FOREGROUND=1 runs it in the foreground instead, for the acceptance demo.
  if [ -n "${HARNESS_SYNC_FOREGROUND:-}" ]; then
    push_now
    exit 0
  fi
  log="$(g rev-parse --absolute-git-dir)/harness-sync.log"
  ( push_now ) </dev/null >"$log" 2>&1 &
  exit 0
fi

# start and end: fetch, then do whichever of fast-forward, push or rebase-then-push applies.
if ! out=$(net fetch --quiet "$remote" 2>&1); then
  echo "NOTE [sync]: could not reach $remote (offline?); nothing synced, the next run tries again." \
       "git said: $(printf '%s' "$out" | tail -1)"
  exit 0
fi
count_ahead_behind
[ "$ahead" -eq 0 ] && [ "$behind" -eq 0 ] && exit 0                    # in step: say nothing

wait_for_index_lock || exit 0

if [ "$behind" -gt 0 ] && [ "$ahead" -eq 0 ]; then
  # Only the remote moved. A fast-forward works even with uncommitted files, as long as the
  # incoming commits don't touch them; if they do, git refuses and changes nothing.
  if ! out=$(g merge --ff-only --quiet "$tracking" 2>&1); then
    echo "NOTE [sync]: $behind incoming commit(s) touch files with uncommitted changes, so they" \
         "were not brought in; they will be once those changes are committed."
  fi
  exit 0
fi

if [ "$behind" -gt 0 ]; then
  # Both sides moved: rebase the estate's own commits onto the remote's. A rebase needs a clean
  # tree, and sync never stashes or discards a change to get one.
  if [ -n "$(g status --porcelain --untracked-files=no)" ]; then
    echo "NOTE [sync]: both this device and $remote have new commits, and there are uncommitted" \
         "changes, so nothing was rebased; the next sync after they're committed does it."
    exit 0
  fi
  if ! g rebase --quiet "$tracking" >/dev/null 2>&1; then
    conflicted=$(g diff --name-only --diff-filter=U | tr '\n' ' ')
    g rebase --abort >/dev/null 2>&1
    echo "FAIL [sync]: this device and $remote changed the same lines, so the rebase stopped;" \
         "it was aborted and nothing was changed. Conflicting files: ${conflicted:-unknown}." \
         "Fix: cd '$root' && git pull --rebase $remote $branch, resolve those files, git add them," \
         "git rebase --continue, then git push $remote $branch."
    exit 1
  fi
fi

push_now || true
exit 0
