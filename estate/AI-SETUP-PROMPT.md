# AI-SETUP-PROMPT.md — final-gate prompt for your AI assistant (paste after `install.sh`)

Paste everything below into your AI assistant of choice, working **in the newly
installed estate**. `install.sh` has already laid down the PRODUCT files,
scaffolded absent ticket anatomy, initialised a whitelist-scoped, remote-free
git repo with a day-zero commit, copied the verified hook config, deployed the
agents, and run the validator + status. Your job is the **final gate**: audit
what the installer established, verify green, finish the personalisation the
installer deliberately left to you, and check the hook fires — you build
nothing the installer already built.

---

You are in my freshly-installed harness estate; `CONSTITUTION.md` at the
root is the rulebook and `AGENTS.md` the pointer — read the constitution sections
your row in `AGENTS.md` lists first. `install.sh` has run. Showing me
diffs before every write:

1. **Read the installer's closing SUMMARY** (board key or keys, model pins, the derived
   workspace root, and the tunable knobs with their defaults). Confirm the git
   repo is whitelist-scoped and has **no remote** (estates are local-only unless the operator opts in to one
   private remote of their own).
2. **Shipping audit:** confirm the estate contains **zero DEV files** — nothing
   from outside the source's `estate/` tree (`dev/`, `.github/`, `CLAUDE.md`,
   `run-demo.sh`).
3. **Green verification:** run `_harness/scripts/check-ticket-log.sh` and
   `_harness/scripts/harness-status.sh`; both must be green. Spot-check the
   scaffolded tickets — each has a valid `AI-Knowledge/_index.md` and the
   git-ignored `Logs/` + `Dump/`. **One red here is expected rather than a
   defect, and only on a machine that has had a harness estate before:**
   `FAIL: 999912Z-PROJ-99999 changed but no new Session Log entry since last
   validation.` The validator keeps its stamps in `~/.harness/validated/`
   (`$HARNESS_STATE_DIR` if set) — outside every estate on purpose, so deleting
   an estate never destroys its validation history — so a stamp from the previous
   estate outlives it and this estate's fresh copy of the template ticket looks
   changed with no new entry. Do not conclude the machinery is broken and do not
   move or delete the stamp directory; apply the manual half of the fix the
   validator prints (append one session-log line to that ticket), re-run it, and
   tell me you did — on the record.
4. **Finish the personalisation the installer left to me** (it never edits a
   pre-existing file — only `--upgrade` does, and only if you type it; see
   `INSTALL-INSTRUCTIONS.md`): any model pin still `PICK-A-*` → enumerate the models
   actually enabled in my Copilot org and pin real **scalar** IDs, in the form my
   harness's own completions insert (Harness Guide, "Host compatibility"), into each
   `_agents/*.agent.md` (cheap tier for the scribes, keeper, `recall` and `explorer`, and
   for `implementer`; Sonnet- or Opus-class for orchestrator, init, planner, reviewer,
   ticket-closer, doc-writer, estate-auditor, estate-question, curator and retrospective), then
   re-run `_harness/scripts/deploy-agents.sh`;
   the `LICENSE` name; the `make-context-pack.sh` scrub-table seeds (my
   identifier classes — employee ID, org domains, cloud account IDs); the
   `CONSTITUTION.md` Owner and key-repos lines.
5. **Live hook-fire check:** with the config at `.github/hooks/harness.json`,
   confirm `postToolUse` produces an auto-commit in a real session. Per the
   hook-activation caveat in `INSTALL-INSTRUCTIONS.md`, a freshly-created workspace may
   not fire until a first real session or a Copilot restart — the git safety
   net is the backstop, so if a write isn't auto-committed, commit it by hand.
6. **Format is load-bearing:** if I later try to CHANGE an already-established
   ticket-folder format, warn me it will break the harness and show exactly
   what would have to change — never rename or edit my tickets for me.

Then open `General AI-Knowledge/Tools and Environments/Tools and Environments.md`, the blank tools note
CONSTITUTION §2 names, and fill in with me what applies to this seat: the tools and the exact profile for
each, the boards, the sign-in route and time limit, the model pins. Never a secret.

Then try the two readers once, because every other agent leans on them. Have me sign in to each tool the
note names, and start `explorer` with one read-only question per tool; start `recall` with one question about
my records. Each must answer with its proof. A sign-in that did not reach `explorer` goes on the note's line
for that, under Sign-ins.

Non-goals: no agents beyond the shipped ones, no dashboards, no self-healing, no remote on
this repo unless the operator opts in, no changes inside `GitHub/`. Propose anything beyond this in a plan
and wait.
