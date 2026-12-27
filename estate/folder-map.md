# The folder map

The annotated structure of a work estate: every folder, what it is for, and
which part of the machinery owns it. This is the estate's **structure** — the
**rules** are `CONSTITUTION.md` (the constitution), and the front page is
`README.md`.

The map lives in its own document because it has to grow every time the
machinery grows: every shipped script's filename appears below, so a front page
that carried the map would grow with the machinery and stop being a front page.

```
Work/                                        [git root · local-only by default · whitelist]
│
├── .gitignore                               /* deny-all → re-include record set
├── .gitattributes                           pins tracked *.sh/*.py to LF on any clone (a stray CR breaks a shebang)
├── README.md                                THE FRONT PAGE · the tour, and the Setup that wires your assistant · laid down with its links aimed at this estate, not the source repo
├── CONSTITUTION.md                          THE CONSTITUTION (the rulebook) · numbered, linked Contents · Part I: read the sections your AGENTS.md row lists / Part II on demand · user-owned after laydown, KEEP on upgrade
├── SPEC.md                                  what this harness guarantees TODAY · descriptive: a line untrue at HEAD is a defect
├── folder-map.md                            THIS PAGE · the estate's structure (the rules are CONSTITUTION.md)
├── WORKED-EXAMPLE.md                        one piece of work end to end — the day-in-the-life a newcomer reads first
├── AGENTS.md                                THE POINTER · where to start by task, tools/auth, nine rules, per-agent reading list (at the start · when its step comes) → numbered CONSTITUTION.md sections · user-owned after laydown, KEEP on upgrade
├── INSTALL-INSTRUCTIONS.md                  the ONE home for every install command, prerequisite and caveat
├── install.sh                               the dumb creator that laid this estate down · manual: INSTALL-INSTRUCTIONS.md
├── AI-SETUP-PROMPT.md                       the AI-assistant final gate, pasted in after the install
├── LICENSE                                  MIT · root-pinned because the code host renders it there
├── .github/hooks/harness.json               THE ONLY .github/ an estate has: the auto-commit hook config, written AT INSTALL
├── .claude/settings.json                    Claude Code's hooks (#440), written AT INSTALL from _harness/hooks/claude-settings.example.json · in the record
│
├── _harness/
│   ├── hooks/hooks.example.json             the ONE hook-schema home · install.sh copies it to .github/hooks/harness.json above
│   ├── hooks/claude-hook.sh                 Claude Code's hooks: runs harness.json's commands for each event, only under Claude Code (#440)
│   ├── hooks/claude-settings.example.json   install.sh copies it to .claude/settings.json above
│   ├── retire-list.tsv                      shipped DATA (not code): which paths a release SUPERSEDED · the ONLY thing --upgrade retires · cumulative · never inferred
│   └── scripts/                             THE MACHINERY (versioned)
│       ├── check-ticket-log.sh              ← sessionStart hook │ sessionEnd (bonus)
│       │       └── watermark →              ~/.harness/validated/<ticket>  [state · unversioned]
│       ├── check-work-map.py                ← second sessionStart command · read-only, warning-only navigation observer (links and section links, agent files included, mapped tickets, orphan notes, ticket-file coverage, repos/pipelines frontmatter) · --json for counts · --history lists older-entry link notes per ticket · --strict is manual-only, never a hook · asserts no lineage or truth
│       ├── harness-status.sh                stdout report + one primary-observation record (each WARN's first-seen, for aging #71) · roster = _agents/ · checks siblings
│       ├── ticket-grammar.sh                recognition home: TICKET_RE + ticket predicates · validator + status both source it (edit only to change the naming pattern; any board key already matches)
│       ├── init-ticket.sh                   ticket-init's full-template scaffold helper · local month/sequence, duplicate refusal, pending completion preview · never invents ticket facts
│       ├── portability.sh                   shared GNU/BSD shims: ts14→epoch, sourced by validator + status (one home · no drift)
│       ├── append-notebook-cell.py          ← check-scribe · THE ONE DOOR into a notebook: appends one selected evidence capsule · runs on whatever python3 is on the path, needs nbformat [user-created prereq]
│       ├── append-session-entry.sh          ← ticket-scribe · THE ONE DOOR into a Session Log: reads the local clock, appends one entry at the bottom, refuses what it cannot place · links unlinked prompts, outputs and reviews under Iterations, and refreshes the Ticket files list (CONSTITUTION §6)
│       ├── iteration-links.sh               shared: which prompt, output and review files a ticket holds and whether its file links each · sourced by the entry helper, the validator and the backfill (one home · no drift)
│       ├── backfill-iterations.sh           human-run after an upgrade · links older tickets' prompts, outputs and reviews with one new entry each · --dry-run · idempotent
│       ├── ticket-files.py                  shared: which files a ticket folder retains and the generated Ticket files list linking them · used by the entry helper, check-work-map.py and the backfill · dry run by default (one home · no drift)
│       ├── backfill-ticket-files.sh         human-run after an upgrade · adds the Ticket files list and the knowledge-index links to older tickets with one new entry each · --dry-run · --only · idempotent
│       ├── make-context-pack.sh             → ~/Desktop/harness-pack-*.zip [disposable · outside repo] · scrub table user-owned, KEEP on upgrade
│       ├── tracker-sweep.sh                 human-run · on-demand board-vs-estate drift report · pluggable fetch seam · tracker-agnostic · fails open offline
│       ├── retro-stats.sh                    dumb counter for the retrospective agent · closed tickets by completion month from Current State (open, undated apart) + pickup-to-close + per repo/pipeline + merged PRs + checks + promotions · offline, no git dates · exits 0 always
│       ├── deploy-agents.sh                 → user-level agent dir (sync source → live · names retired contracts left there)
│       ├── init-ticket.sh                   ← ticket-init · allocates the folder and copies the template; the agent owns every fact
│       ├── check-work-map.py                ← SessionStart hook │ human-run · read-only Work Map link observer · warnings only
│       ├── parse-workbook.py                human-run · Mappings/ workbook → ticket Dump/workbooks/ (INDEX linking every file, version history, sheet CSVs, changes-<V>) · --relink refreshes an older extract's links without its workbook · needs openpyxl · CONSTITUTION §10
│       ├── mappings-index.py                human-run │ doc-writer · Mappings/ + pipeline pages' workbooks lists → Work Map/Mappings.md (versions, owning page, two gap lists) · writes nothing in Mappings/ · CONSTITUTION §10
│       ├── find-records.py                  ← recall │ human-run · ranked word search over every Markdown record, Session Logs included · read-only, index in memory only, nothing stored
│       ├── audit-inventory.py               ← estate-auditor │ human-run · read-only inventory: ticket staleness, PRs, walkthroughs, broken #anchors, pipeline-page sections and section shapes · CONSTITUTION §15
│       ├── anchor-style.py                  human-run · rewrites section links between GitHub slugs and Obsidian heading text, to the estate's recorded style · older Session Log entries only with --history · --check fails on an unresolved link or one in the other style
│       ├── sync.sh                          ← sessionStart · postToolUse · sessionEnd hooks · only with the harness.remote opt-in · pulls, pushes, rebases; a conflict FAILs and changes nothing
│       ├── harness-housekeeping.sh          human-run · git gc + size report · never touches records
│       └── harness-drill.sh                 human-run · rehearse restore/bundle/undo · read-only toward the estate
│
├── _agents/                                 SOURCE OF TRUTH (versioned) · 16 agents · who reads what: AGENTS.md reading list
│   ├── ticket-init.agent.md                 ┐
│   ├── orchestrator.agent.md                │ hand-started · runs a ticket end to end · approves only on the operator's word in the session
│   ├── planner.agent.md                     │ hand-started · plans the ticket end to end, writes Agent-Prompts/, reviews Agent-Output/ · by hand by default, autonomous on the operator's word
│   ├── implementer.agent.md                 │ hand-started (planner- or orchestrator-started in an autonomous run) · runs ONE prompt · resolves small blockers, lists them · no ticket log · starts only recall and explorer
│   ├── reviewer.agent.md                    │ hand-started (planner- or orchestrator-started in an autonomous run) · design check + review before the PR · blocking findings (CONSTITUTION §11.4)
│   ├── ticket-closer.agent.md               │ hand-started · close-out, and a walkthrough when asked for (CONSTITUTION §14)
│   ├── estate-auditor.agent.md              │ hand-started · dated audit + batch fixes + walkthrough backfill (CONSTITUTION §15)
│   ├── estate-question.agent.md             │ hand-started · answers one general question with citations · writes only on request
│   ├── ticket-scribe.agent.md               │ deploy-agents.sh → user-level dir
│   ├── recall.agent.md                      │
│   ├── explorer.agent.md                    │
│   ├── check-scribe.agent.md                │   [live · derived · unversioned]
│   ├── doc-writer.agent.md                  │   drift check (status): differ ⇒ FAIL
│   ├── knowledge-keeper.agent.md            │   fix ⇒ re-run deploy-agents.sh
│   ├── knowledge-curator.agent.md           │   retired contract left there ⇒ deploy prints LEFTOVER
│   └── retrospective.agent.md               ┘
│
├── Tickets/                                 RECORDS ONLY
│   ├── README.md                            thin pointer (the map lives at the Work root)
│   └── YYYYMM<seq>-<BOARD>-<num>/            one per ticket (recommended name; template: 999912Z-PROJ-99999)
│       ├── YYYYMM<seq>-<BOARD>-<num>.md       source of truth ← ticket-scribe (log entry via append-session-entry.sh + state, one step)
│       ├── <BOARD>-<num>-walkthrough.md       ← ticket-closer via doc-writer · one human-facing walkthrough at close-out, when asked for (CONSTITUTION §14.1)
│       ├── Agent-Prompts/NN-<slug>.md         ← planner · one prompt per implementer run (CONSTITUTION §11.1) [tracked]
│       ├── Agent-Output/NN-<slug>.md          ← implementer · its handback for the matching prompt [tracked]
│       ├── AI-Knowledge/                    ← knowledge-keeper (capture) │ curator (compact)
│       │   ├── _index.md                    roster · tombstones
│       │   └── *.md                         —promotion (approved)→ General AI-Knowledge/
│       ├── Checks/                          selected durable evidence (any language) · routine checks stay ephemeral · workspace default kernel
│       ├── Logs/                            [gitignored · regenerable bulk]
│       └── Dump/                            [gitignored · re-droppable inputs · workbooks/ = parse-workbook.py output]
│
├── General AI-Knowledge/                    durable knowledge (versioned · cull-safe via history)
│   ├── _index.md                           read-before triggers for reusable knowledge, tools and ways of working
│   ├── AI Harness/                          the sheets + build/design notes · Last reviewed: dated
│   ├── Work Map/                            THE HUB · associations, not lineage · _index.md starts empty and links every repo card, runbook and pipeline page as real work establishes them (CONSTITUTION §9.1–9.2)
│   │   ├── Pipelines/                       one home page per pipeline (<pipeline>.md: identity card, how it works, change recipes, traps, ticket history) · its sibling pages in <pipeline>_PAGES/ (dependency-chain, deploy-and-validate, observations, and any other)
│   │   └── Repos/                           one card per repo · routing: path, code-host repo, default branch, runbook, repo skill, pipelines hosted
│   └── Skills/                              the worker tier's craft modules + Doc-* documentation targets · _index.md is BOTH the convention home and the availability index (read the index, then ONE SKILL.md)
│
├── General Human Knowledge/                 human-facing references and dated outputs · agents may read both
│   ├── _index.md                           living discovery index
│   ├── Estate.base                         optional Obsidian Bases views · tickets per repo, walkthroughs, knowledge · read-only by convention
│   ├── Harness Guide.md                    operator guide · what runs by itself, who starts which agent, model pins, sample prompts
│   ├── Repo Workflows/                     living repo runbooks · _index.md routes to verified delivery and environment steps
│   ├── Audits/                             ← estate-auditor · one dated report per audit, "Work commit audited: <sha>" · _index.md is living
│   └── Retrospectives/                      ← retrospective agent · one timestamped file per run, with repos/pipelines frontmatter · _index.md is living
│
├── _retired/<timestamp>/                    QUARANTINE — appears only after install.sh --upgrade [gitignored · deliberately outside the record]
│   └── <original path>                      your copy of a replaced or superseded file, moved never deleted · the run printed the mv that restores it
│
├── _rehearsal/                              appears only after install.sh --rehearsal [gitignored · outside the record, like _retired/]
│   ├── agents/                              where a PRACTICE run deploys, instead of your live assistant directory
│   └── state/                               where a PRACTICE run stamps, instead of ~/.harness/validated
│
└── [GitHub/ · Diagrams/ · Mappings/ · …]    [never enter history — whitelist excludes them] · Mappings/ = design workbooks, parsed into a ticket's Dump/ (CONSTITUTION §10)
```

**On ticket-folder names:** nothing requires a specific ticket-folder name —
name folders however suits your workflow. The tools recognise a recommended
default pattern but never force it. A `Tickets/` folder is in one of four states:

- **(1) Conforming + recorded** — matches the pattern *and* holds a ticket
  record → auto-validated.
- **(2) Hand-made + recorded** — holds a record but doesn't match the pattern →
  `harness-status` gives a heads-up (WARN) to either rename it *or* `touch
  .not-a-ticket` to silence it. Never blocked.
- **(3) Pending** — a real ticket `ticket-init` couldn't name, marked
  `.ticket-pending` → a **non-silenceable** WARN. It nags until *both* of its
  completion steps are done:
  - Two-step completion: rename to a conforming name **and** remove the marker.
  - The **marker, not the name, is the lifecycle token** — a conforming rename
    alone can't leave a real ticket silently misfiled.
  - `.ticket-pending` takes **precedence over `.not-a-ticket`**, so a real
    ticket can't be dismissed.
- **(4) Not a ticket** — no ticket content, *or* explicitly marked
  `.not-a-ticket` → silent.

**Outside the four states**, one edge case: a recognised name commits the folder
to validation, so a conforming folder *missing* its `.md` record is a validator
`FAIL` — add the record.

The two markers:

- `.not-a-ticket` — "not a ticket, leave it alone."
- `.ticket-pending` — "a real ticket awaiting completion; rename **and** remove
  the marker — non-silenceable."

Nothing is ever blocked for a *naming* choice: the tools nudge with yellow,
never wall you off. The recognition pattern lives in one editable line
(`_harness/scripts/ticket-grammar.sh`) that both tools share — e.g. a hyphenated
board key like `DATA-ENG` needs the board segment widened there; see
`CONSTITUTION.md` for the worked example.
