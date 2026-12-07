#!/usr/bin/env bash
# claude-hooks.case.sh — #440: Claude Code's hooks ship in the template, with no second copy of any
# hook command. SOURCED by the runner; see dev/scripts/run-demo.sh.
#
#   [claude-hooks-install]   install.sh lays .claude/settings.json down from the shipped example,
#                            the estate's whitelist keeps it in the record while settings.local.json
#                            stays out, and an operator's own settings.json is left byte-for-byte
#                            with a NOTE saying what to add.
#   [claude-hooks-guard]     claude-hook.sh runs nothing unless CLAUDECODE=1 (Copilot reads
#                            .claude/settings.json too, and must not race its own hook), and with
#                            it, postToolUse commits through harness.json's own command.
#   [claude-hooks-key]       with harness.estate unset, the same hook commits nothing: the guard
#                            travels inside harness.json's command, not in a copy of it.
#   [claude-hooks-lock]      parallel PostToolUse runs take turns: with another run's lock held, a
#                            NOTE and no commit, the lock left alone; once it's free, a commit.
#   [claude-hooks-one-home]  a command changed in harness.json is what Claude Code runs next: the
#                            hook reads that file at run time and holds no command of its own.
# REVERT-PROOF: drop the CLAUDECODE test from claude-hook.sh and [claude-hooks-guard] reds on the
# commit it makes; drop the lock and [claude-hooks-lock] reds on the commit made past a held one;
# hard-code the auto-commit in claude-hook.sh and [claude-hooks-one-home] reds on the
# missing mark; drop create_claude_settings from install.sh, or the .claude/settings.json re-include
# from .gitignore, and [claude-hooks-install] reds.

# ch_install <target> — a real install into a throwaway estate, its agents deployed to a throwaway
# sink. Returns install.sh's own exit code; the output goes to <target>.out.
ch_install() {
  local t="$1" sink rc=0
  sink=$(mktemp -d)
  HARNESS_AGENT_DEPLOY_DIR="$sink" HARNESS_AGENT_ADOPT=1 HARNESS_CLAUDE_CODE="${CH_CLAUDE_CODE-1}" \
    bash estate/install.sh --yes "$t" >"$t.out" 2>&1 || rc=$?
  rm -rf "$sink"
  # A committer of its own, like every fixture here: install.sh names one only for its day-zero
  # commit, and a CI runner has no global identity, so the auto-commit would have no author.
  git -C "$t" config user.email t@t.local 2>/dev/null; git -C "$t" config user.name t 2>/dev/null
  return "$rc"
}

# ch_head <estate> — the estate's HEAD commit.
ch_head() { git -C "$1" rev-parse HEAD; }

# ch_hook <estate> <event> [env...] — fire claude-hook.sh as a hook would, with CLAUDECODE taken out
# of the inherited environment first (a run from inside Claude Code has it set) and put back only
# when the caller passes CLAUDECODE=1.
ch_hook() {
  local e="$1" ev="$2"; shift 2
  ( cd "$e" && env -u CLAUDECODE "$@" bash _harness/hooks/claude-hook.sh "$ev" 2>&1 ) || true
}

ch_install_guard() {
  local T="$1" E="$1/est" O="$1/own" out
  ch_install "$E" || { echo "BUG [claude-hooks-install]: install.sh failed:"; tail -5 "$E.out"; exit 1; }
  cmp -s "$E/.claude/settings.json" estate/_harness/hooks/claude-settings.example.json \
    || { echo "BUG [claude-hooks-install]: .claude/settings.json is missing or differs from the example"; exit 1; }
  git -C "$E" ls-files --error-unmatch .claude/settings.json >/dev/null 2>&1 \
    || { echo "BUG [claude-hooks-install]: .claude/settings.json is not in the day-zero commit"; exit 1; }
  : > "$E/.claude/settings.local.json"
  git -C "$E" check-ignore -q .claude/settings.local.json \
    || { echo "BUG [claude-hooks-install]: the whitelist lets .claude/settings.local.json in"; exit 1; }
  # An operator's own settings.json: kept byte-for-byte, and a NOTE names what to add.
  mkdir -p "$O/.claude"
  printf '{ "permissions": { "allow": ["Read"] } }\n' > "$O/.claude/settings.json"
  cp "$O/.claude/settings.json" "$T/own-before.json"
  ch_install "$O" || { echo "BUG [claude-hooks-install]: install.sh failed on an estate with its own settings"; exit 1; }
  cmp -s "$O/.claude/settings.json" "$T/own-before.json" \
    || { echo "BUG [claude-hooks-install]: install.sh changed an operator's own .claude/settings.json"; exit 1; }
  grep -q 'NOTE \[claude-code\]: .claude/settings.json exists but does not run' "$O.out" \
    || { echo "BUG [claude-hooks-install]: no NOTE about the settings.json it left alone"; exit 1; }
  # Not used here: a Copilot-only estate gets no settings.json, and a NOTE says how to add it.
  CH_CLAUDE_CODE=0 ch_install "$T/none" || { echo "BUG [claude-hooks-install]: install.sh failed with Claude Code off"; exit 1; }
  [ ! -e "$T/none/.claude/settings.json" ] && grep -q "NOTE \[claude-code\]: Claude Code isn't used here" "$T/none.out" \
    || { echo "BUG [claude-hooks-install]: a Copilot-only estate got .claude/settings.json, or no NOTE"; exit 1; }
  # Detected: a .claude/ folder already there, with nothing forced either way.
  mkdir -p "$T/seen/.claude"
  CH_CLAUDE_CODE= ch_install "$T/seen" || { echo "BUG [claude-hooks-install]: install.sh failed on an estate with .claude/"; exit 1; }
  [ -e "$T/seen/.claude/settings.json" ] \
    || { echo "BUG [claude-hooks-install]: an estate with a .claude/ folder got no settings.json"; exit 1; }
  echo "  ok [claude-hooks-install] — settings.json laid down from the example and kept in the record;" \
    "settings.local.json stays out; an operator's own file is untouched, with a NOTE; a Copilot-only" \
    "estate gets none, with a NOTE; a .claude/ folder is enough to get it"
}

ch_hook_guards() {
  local E="$1/est" h0 out
  # [claude-hooks-guard] — no CLAUDECODE, nothing runs; with it, the auto-commit commits.
  echo one > "$E/General Human Knowledge/ch-one.md"
  h0=$(ch_head "$E")
  out=$(ch_hook "$E" postToolUse)
  [ "$(ch_head "$E")" = "$h0" ] && [ -z "$out" ] \
    || { echo "BUG [claude-hooks-guard]: the hook ran without CLAUDECODE=1: $out"; exit 1; }
  ch_hook "$E" postToolUse CLAUDECODE=1 >/dev/null
  [ "$(ch_head "$E")" != "$h0" ] && git -C "$E" log -1 --format=%s | grep -q '^auto-write ' \
    || { echo "BUG [claude-hooks-guard]: with CLAUDECODE=1, postToolUse made no auto-write commit"; exit 1; }
  echo "  ok [claude-hooks-guard] — silent without CLAUDECODE=1; with it, postToolUse commits through" \
    "harness.json's command"

  # [claude-hooks-key] — the estate key, unset: no commit.
  git -C "$E" config --unset harness.estate
  echo two > "$E/General Human Knowledge/ch-two.md"
  h0=$(ch_head "$E")
  ch_hook "$E" postToolUse CLAUDECODE=1 >/dev/null
  [ "$(ch_head "$E")" = "$h0" ] \
    || { echo "BUG [claude-hooks-key]: the hook committed in an estate with no harness.estate key"; exit 1; }
  git -C "$E" config harness.estate true
  echo "  ok [claude-hooks-key] — no harness.estate, no commit: the key guard rides in harness.json's command"

  # [claude-hooks-lock] — another hook's lock held: a NOTE, no commit, the lock left; then it commits.
  mkdir "$E/.git/claude-hook.lock"
  out=$(ch_hook "$E" postToolUse CLAUDECODE=1)
  printf '%s\n' "$out" | grep -q 'NOTE \[claude-code\]: another hook still holds' \
    && [ "$(ch_head "$E")" = "$h0" ] && [ -d "$E/.git/claude-hook.lock" ] \
    || { echo "BUG [claude-hooks-lock]: a held lock was not waited on and respected: $out"; exit 1; }
  rmdir "$E/.git/claude-hook.lock"
  ch_hook "$E" postToolUse CLAUDECODE=1 >/dev/null
  [ "$(ch_head "$E")" != "$h0" ] && [ ! -d "$E/.git/claude-hook.lock" ] \
    || { echo "BUG [claude-hooks-lock]: once free, the hook did not commit and release its lock"; exit 1; }
  echo "  ok [claude-hooks-lock] — a held lock: a NOTE and the change left; once free, it commits and lets go"

  # [claude-hooks-one-home] — a mark put into harness.json's postToolUse command is what runs next.
  awk '{ if (!done && index($0, "\"bash\": \"[ \\\"$(git config --local harness.estate")) {
           sub(/"bash": "/, "\"bash\": \"echo ONE-HOME-MARK; "); done = 1 } print }' \
    "$E/.github/hooks/harness.json" > "$E/.github/hooks/harness.json.new"
  mv "$E/.github/hooks/harness.json.new" "$E/.github/hooks/harness.json"
  out=$(ch_hook "$E" postToolUse CLAUDECODE=1)
  printf '%s\n' "$out" | grep -q '^ONE-HOME-MARK$' \
    || { echo "BUG [claude-hooks-one-home]: a command changed in harness.json did not run: $out"; exit 1; }
  echo "  ok [claude-hooks-one-home] — the hook ran the command as harness.json now holds it"
}

case_claude_hooks() {
  local T
  echo "--- #440 Claude Code hooks: shipped, guarded, and one home for every command ---"
  T=$(mktemp -d)
  ch_install_guard "$T"
  ch_hook_guards "$T"
  rm -rf "$T" "$T/est.out" "$T/own.out"
}
