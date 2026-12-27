# Design notes — why the harness is shaped like this
Last reviewed: 2026-10-21

<!-- harness-upgrade: preserve-user-content -->

**The sheets:** [architecture](harness-architecture.svg) · [session flow](harness-session-flow.svg). The
currency notes below say where each lags the machinery.

**Diagram currency (#354):** the sheets do not draw the `orchestrator` agent,
which can start every other agent and carry the planner/implementer hand-offs.
No SVG was edited; this note names the lag.

**Diagram currency (#401):** the session-flow sheet's "[YOU] click Create PR" still
shows the default: every remote change asks first (AGENTS.md rule 8).

**Additional diagram divergence (#311):** the sheets do not show the ticket
scaffold helper, linked Work Map, or general knowledge/workflow indexes. The
entry contract also has additional retrieval/tooling routes. No SVG was edited;
the constitution describes the current behavior.

**Further diagram currency (#311):** the sheets also omit the warning-only
work-map observer that runs as a separate second `sessionStart` command, the
distinction between mechanical hooks and parent-invoked agents, and the optional
model-profile guidance, all described in the Harness Guide. They count seven loader
rules; `AGENTS.md` now carries ten. No SVG was edited; this note names the lag.

**Diagram currency (2026-08-28):** the operator redrew both sheets to REV S /
REV H on 2026-07-29, which cleared three of the four divergences this note used
to carry. THREE now remain; the third was introduced by #307.

**RESOLVED at REV S / REV H.** The architecture sheet labelled the constitution
`folder-structure.md` after `#140` renamed it to `CONSTITUTION.md`; it named
`check_run`, `append_entry` and `literate_capture`, three scripts `#280` removed;
and both sheets spelled the script names the way they were spelled before `#141`
settled every shipped script on the hyphen convention. The redraw corrected all
three: the constitution's label, the scripts strip (three boxes removed, the three
survivors respaced), and every filename on both sheets — `make-context-pack.sh`,
`tracker-sweep`, `retro-stats`, `append-notebook-cell.py` and
`check-ticket-log.sh`. It also corrected the loader's rule count from six to seven,
matching `AGENTS.md`, and dropped a "(NEW)" from the scripts-strip heading that had
long stopped being true.

**Both sheets still show the pre-split repository layout.** This is the one
divergence the redraw did not close. What the sheets do not show is the split
landed by `#136`: every shipped file now sits under an estate tree and every
development file under a development tree, so a sheet read as a map of THIS
CHECKOUT points at pre-split locations. Read as a map of an installed Work root —
which is how an estate's reader meets them — they are still right about where
things sit.

**Both sheets carry `PROJECT: AI HARNESS v2` in the title block.** `#298` deleted
the version apparatus and removed every version statement from the estate's prose,
so these two title blocks are now the only place in the tree that states a harness
version. The claim is not wrong so much as orphaned: nothing else issues or tracks
a "v2", so a reader has no way to check it and no other statement to reconcile it
against. It is named here rather than drawn out.

**The session-flow sheet still shows the pre-#307 capture policy.** It says "a
check worth keeping" without the Durable Evidence Gate and describes
`knowledge-keeper` as writing 0–2 learnings at task end. The current contract
makes routine checks ephemeral, invokes the keeper only for a named candidate,
and normally permits one topic update. The sheet remains operator-owned; this
ledger records the honest lag.

NO WAVE EDITS AN SVG — the remaining divergences are named rather than drawn, and
`#178` is where the redraw is tracked and stays OPEN: REV S / REV H discharged the
label corrections, not the layout. For current enforcement/status/naming behaviour,
`CONSTITUTION.md` (the constitution) remains the source of truth.

**Diagram currency (2026-10-21, #319):** the SVG sheets do not draw this round's
machinery: the numbered constitution with the `AGENTS.md` reading list, the
planner/implementer loop and its `Agent-Prompts/`/`Agent-Output/` folders, the
hand-started `ticket-closer`, `estate-auditor` and `estate-question`, `doc-writer`'s `Doc-*` skill
targets, `parse-workbook.py`, `audit-inventory.py`, `check-work-map.py`,
`anchor-style.py`, the Part III split of the constitution, and the
Work Map pipeline pages. The sheets are hand-maintained and lag on purpose; the
constitution is the source of truth.

**Diagram currency (2026-10-29, #352):** the session-flow sheet still says "paste the Jira link"
and "pulls Jira", and the architecture sheet still says "edit here to retarget your board" beside
`ticket-grammar.sh`. An estate may now hold several boards: the grammar accepts any board key, a
new board needs only its row in the [tools note](../Tools%20and%20Environments/Tools%20and%20Environments.md)'s Boards table (constitution §2), and
`ticket-grammar.sh` is edited only to change the naming pattern. No SVG was edited; this note
names the lag.

**Diagram currency (2026-11-03, #365, #366):** both sheets still draw `ticket-recall`,
`harness-recall` and `weekly-digest`. Those three are retired: one read-only `recall` agent takes
a ticket, a topic or both, and the `retrospective` covers any date window. The sheets also do not
show `recall` as a subagent of `estate-question` and `retrospective`, the `LEFTOVER` line
`deploy-agents.sh` prints for a retired contract still in the discovery directory, or the
retrospective's interview, cuts and closing. No SVG was edited; this note names the lag.

**Diagram currency (2026-11-04, #377):** the sheets draw `ticket-scribe` writing the Session Log
directly. It now writes each entry through `_harness/scripts/append-session-entry.sh`, which
reads the local clock and appends at the bottom, and the validator names a newest entry that is
not at the bottom. Neither the helper nor that check is drawn. No SVG was edited; this note
names the lag.

**Diagram currency (2026-11-13, #383):** the sheets do not draw the `reviewer` agent or its gate:
a design check on the planner's plan before build, a review of the finished change before its PR,
and `Agent-Output/NN-review.md` with blocking findings that stop the loop until the reviewer
passes the fix or the operator unblocks it (CONSTITUTION §11.4). No SVG was edited; this note
names the lag.

**Diagram currency (2026-12-06, #439):** the sheets draw the record repo with no remote. An
estate may now opt in to exactly one private remote, kept in step by `_harness/scripts/sync.sh`
as its own last hook command at session start, after each auto-commit and at session end. Neither
the opt-in nor sync is drawn. No SVG was edited; this note names the lag.

**Diagram currency (2026-11-13, #384):** the sheets do not draw the ticket file's Iterations
section, the entry helper linking prompts, outputs and reviews into it, the validator's
unlinked-file check, or `backfill-iterations.sh`. No SVG was edited; this note names the lag.

**Diagram currency (2026-11-17, #397):** the sheets do not draw the ticket file's Ticket files
section, `ticket-files.py` (which the entry helper and `check-work-map.py` share), the linked
knowledge-index grammar the validator now requires, `backfill-ticket-files.sh`, the header
pointer the entry helper adds to older tickets, or the checker's `UNLINKED_RULES` and
`ORPHAN_FILE` notes. No SVG was edited; this note names the lag.

**Diagram currency (2026-11-13, #385):** the sheets do not draw the skill map, the `Repo-*` and
`Pipeline-*` skill templates, a pipeline page's `workbooks` list, or `mappings-index.py` and the
Work Map's generated `Mappings.md`. No SVG was edited; this note names the lag.

**Diagram currency (2026-11-13, #388):** the sheets predate the agents' present reach: every
agent holds every session tool, a lane is a default the operator's word outranks, read-only
checks run unasked, and only secrets are kept out of records. They also show the VS Code
Local harness, which its vendor has deprecated; the Harness Guide's Host compatibility section
is current. No SVG was edited; this note names the lag.

**Diagram currency (2026-12-26, #447):** the sheets do not draw the `planner` asking `recall` before
every plan, the **Already known** list above the ticket's Plan, or `find-records.py`, the ranked
search `recall` runs. No SVG was edited; this note names the lag.

**Diagram currency (2026-12-27, #447):** the sheets do not draw the `explorer` agent, or the agents
sending their look-ups to it and to `recall` (CONSTITUTION §12.1). No SVG was edited; this note
names the lag.

**The pattern (every layer):** file states the rule → agent does the work →
hook catches the miss → git undoes the damage. Corollary: status observes,
failures prescribe, nothing heals itself — a fixed record is a human act.

**Key decisions**
- One constitution, three parts, numbered and linked: each agent reads only the
  sections its `AGENTS.md` reading-list row names; PART II on demand; PART III
  (rarely used) only when the task names it. The rulebook obeys its own context
  budget.
- Planning and doing are separate sessions: the planner (strong model) writes
  numbered prompts and owns the ticket record; the implementer (worker model)
  runs one prompt and hands back a file, never touching the ticket log and
  starting only the two read-only readers. The handoff is files, not agent calls, so every step is
  reviewable and resumable.
- Nothing in that pair is built to disagree, so a third agent is: the reviewer
  reads the plan and the finished change from a fresh context, trusts neither,
  and its blocking findings stop the loop. Only its own pass or the operator's
  words close one (#383).
- Session semantics are unreliable (idle chats fire nothing; sessionEnd may
  never fire, or fire per-turn) → commits anchor to WRITES (postToolUse),
  validation anchors to ENTRY (sessionStart), sessionEnd is a bonus.
- Whitelist repo: records versioned (tickets minus Logs/Dump, constitution,
  AGENTS.md, _agents/, _harness/, General AI-Knowledge, General Human
  Knowledge), alongside the harness's own shipped files; everything else
  never enters history — containment by construction. `.gitignore` IS the
  whitelist and settles the exact set; this list describes it, never
  overrides it.
- Source vs deployment everywhere: _agents/ is truth, the Copilot discovery
  dir is a derived copy (drift-checked); status output and
  context packs are derived views, never stored state.
- Promotion never exits version control (the "black hole" fix): knowledge
  moves ticket → General AI-Knowledge inside one history; culling is safe.
- Determinism over intelligence wherever possible: notebook edits via
  nbformat helper (any language), linting via linters, validation via bash. Models are for
  judgment only; the agents are tiered accordingly.
- Growth, as first sketched: mint a new agent on the THIRD repetition of a
  task, authored in _agents/, inheriting all constraints. RECORDED INTENT, NOT
  LAW (`#227` determined this) — the sentence dates to this repository's first
  commit and is still the only place it appears: nothing counts repetitions,
  no constitution clause or agent contract owns it, and no commit in the
  history cites it as the reason an agent was minted. The roster grew issue by
  issue instead. It is kept because it records what the design wanted; it is
  not a rule, and nothing is out of compliance for ignoring it. Contrast the
  SKILLS growth rule, which IS law and is fully homed — the constitution's
  *Skills Convention* states it, `knowledge-curator` owns it, and a skill lands
  only on explicit user approval. PR review — not agent restraint — is the
  standards gate for shared code.

**Operational doctrine:** red blocks, yellow schedules, never fabricate,
late-but-true beats fiction. Full state table: CONSTITUTION §16.
