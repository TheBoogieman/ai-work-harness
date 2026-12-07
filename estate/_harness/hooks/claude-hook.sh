#!/usr/bin/env bash
# claude-hook.sh — Claude Code's hooks for a harness estate (#440).
#
# ONE HOME FOR THE LOGIC: this script holds no hook command of its own. For each Claude Code event
# it runs, in order, the `bash` commands that .github/hooks/harness.json holds for the same event
# (the file install.sh copies from hooks.example.json), exactly as Copilot runs them. So a command
# the harness adds or changes there, like the #439 sync steps, reaches Claude Code with no second
# copy to drift.
#
#   claude-hook.sh sessionStart   Claude Code's SessionStart: the validator, the work map, sync start
#   claude-hook.sh postToolUse    PostToolUse on a writing tool: the auto-commit, sync after-write
#   claude-hook.sh sessionEnd     SessionEnd: the validator, a last commit, sync end
#
# .claude/settings.json calls it; install.sh lays that file down from claude-settings.example.json
# when an estate has none.
#
# ONLY CLAUDE CODE RUNS IT. Copilot reads .claude/settings.json as repo settings too, and it runs
# harness.json itself already: a second run would race it for git's index lock. Claude Code sets
# CLAUDECODE=1 for its hooks and Copilot doesn't, so without it this script exits at once.
#
# The estate-key guard (#60) needs nothing here: the commit-bearing commands in harness.json carry
# it themselves. Every command runs from the estate's root with no stdin, its output passed on
# (Claude Code adds a SessionStart hook's output to the session), and this script always exits 0,
# so a hook can never block Claude Code.
#
# Reading harness.json without jq or Python: each entry sits on its own line as
# `{ "type": "command", "bash": "<JSON string>", ...`, the witnessed shape hooks.example.json ships,
# so a small awk reads the one string on each entry's line and undoes its escapes. A command must
# be one line, as every shipped one is.

event="${1:-}"
case "$event" in
  sessionStart|postToolUse|sessionEnd) ;;
  *) echo "usage: claude-hook.sh sessionStart|postToolUse|sessionEnd" >&2; exit 0 ;;
esac
[ "${CLAUDECODE:-}" = 1 ] || exit 0

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd) || exit 0
cd "$root" || exit 0
cfg=.github/hooks/harness.json
if [ ! -f "$cfg" ]; then
  echo "NOTE [claude-code]: $cfg is missing, so the harness's hooks did not run" \
    "(install.sh lays it down from _harness/hooks/hooks.example.json)."
  exit 0
fi

# claude_hook_commands <event> — print each of the event's `bash` commands, one per line.
claude_hook_commands() {
  awk -v ev="$1" '
    !inside { if (index($0, "\"" ev "\": [")) inside = 1; next }
    /^[[:space:]]*\]/ { exit }
    {
      p = index($0, "\"bash\": \""); if (!p) next
      s = substr($0, p + 9); out = ""; n = length(s); i = 1
      while (i <= n) {
        c = substr(s, i, 1)
        if (c == "\\") {
          d = substr(s, i + 1, 1)
          if (d == "n") out = out "\n"; else if (d == "t") out = out "\t"; else out = out d
          i += 2; continue
        }
        if (c == "\"") break
        out = out c; i++
      }
      print out
    }' "$cfg"
}

# Claude Code fires PostToolUse for parallel tool calls in parallel, and two auto-commits at once
# race for git's index lock. So the commit-bearing events take turns on a lock of their own (mkdir
# is atomic; a lock older than two minutes is a crashed run's). A run that can't get it within ten
# seconds leaves its change to the next hook, as the auto-commit does when git's own lock is held.
if [ "$event" != sessionStart ]; then
  gitdir=$(git rev-parse --git-dir 2>/dev/null) || exit 0
  lock="$gitdir/claude-hook.lock"
  find "$lock" -maxdepth 0 -mmin +2 -exec rmdir {} \; 2>/dev/null
  got=0
  for _ in $(seq 1 40); do mkdir "$lock" 2>/dev/null && { got=1; break; }; sleep 0.25; done
  if [ "$got" != 1 ]; then
    echo "NOTE [claude-code]: another hook still holds $lock; this change is left for the next hook."
    exit 0
  fi
  trap 'rmdir "$lock" 2>/dev/null' EXIT
fi

[ "$event" = sessionStart ] && echo "[harness] Claude Code $event: the commands of $cfg"
ran=0
while IFS= read -r cmd; do
  ran=1
  bash -c "$cmd" </dev/null
done < <(claude_hook_commands "$event")
[ "$ran" = 1 ] || echo "NOTE [claude-code]: $cfg holds no $event commands; nothing ran."
exit 0
