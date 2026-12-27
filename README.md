# AI Work Harness

**A local-first harness that turns an AI coding assistant into a disciplined
colleague.** Rules live in one file, cheap agents do the bookkeeping, a bash
script catches misses, and git undoes mistakes. Born from a 40,000-credit
month of undisciplined frontier-model use; rebuilt so that never happens
again — to anyone. MIT licensed.

## What it does, plainly

You work on tickets with an AI assistant. The harness makes that work leave
**records** instead of vibes: every ticket folder keeps its own log, current
state, and captured knowledge; a check worth keeping becomes a replayable
notebook cell (routine checks stay ephemeral); every file write auto-commits to a
local-only git repo (one private remote of your own by opt-in, synced for you); and a dumb bash validator refuses to let a session start on
top of an undocumented mess. Small
AI agents do the clerical work (logging, capturing, compacting) and the looking up
(your records, your code, your live systems) so the
expensive model — and you — only do the thinking. Nothing self-heals, nothing
phones home, and one markdown file is the law.

## Not only for data engineering

The harness grew out of one person's individual-contributor workflow as a data
engineer, which is why its examples talk about pipelines, warehouses and dbt.
None of those tools is a dependency, and the data-flavoured conventions
(pipeline pages, the SQL skill, design workbooks) are optional, so the harness
can be customised for any project and any discipline. To start customising,
change the ticket naming scheme
([constitution §20](estate/CONSTITUTION.md#20-using-your-own-ticket-naming-scheme)),
swap the craft modules in [Skills](estate/General%20AI-Knowledge/Skills/_index.md),
and write [Work Map](estate/General%20AI-Knowledge/Work%20Map/_index.md) pages for
your own repos and systems.

## Setup

Installing takes two steps: prove the machinery on your own machine, then lay
the estate down and wire your assistant.

**Every command, prerequisite and caveat lives in exactly one place —
[INSTALL-INSTRUCTIONS.md](estate/INSTALL-INSTRUCTIONS.md)**, which also carries
reconfiguration and the hook-activation caveat. This page repeats none of them
on purpose: two install documents drift apart, so every install command is told
once, there.

*P.S. Upgrading an installed estate to a newer release? Using the `orchestrator`
and the [Estate-Levelling skill](<estate/General AI-Knowledge/Skills/Estate-Levelling/SKILL.md>)
is recommended: the orchestrator reads the skill before every levelling and walks
you through the upgrade and the three-way merge of your customised files, one
diff at a time. The upgrade commands themselves are in INSTALL-INSTRUCTIONS.md.*

## Assumptions

This harness assumes — and only works as designed with — the following.
Anything marked *swappable* degrades gracefully if you differ.

### Who is working, and with what

- **A single operator working one active session at a time** — not concurrent
  multi-user access to a shared record repo. The auto-commit-per-write and
  single-writer git model assume one writer.
- **GitHub Copilot with custom agents + lifecycle hooks** (CLI and/or
  VS Code). Both features are preview-grade — verify config schemas against your
  version's docs (see **Setup**). Without Copilot the conventions and scripts
  still work — you just invoke agents' jobs by hand.
- **VS Code** as the editor (*swappable* — nothing hard-depends on it, but
  the notebook/interpreter flow is written for it).

### The toolchain it expects

- **git** installed; the harness creates a **local-only** repo at the
  workspace root. By default it never gets a remote (this public repo is the
  sanitised exception); an estate may opt in to exactly one private remote, to
  carry it between your own devices (L1 below).
- **A Python environment whose interpreter can `import nbformat`** — that is
  the whole requirement. The notebook helper runs under whatever `python3` is
  on the path, and nothing in the machinery reads, requires or validates the
  environment's name. Create it yourself (the harness never creates one) and
  set it as the workspace default interpreter so notebooks pick up its kernel.
  The documentation's examples use Python 3.12 in a venv called `venv_global`
  — a convention worth keeping, not a requirement. (`openpyxl` is needed to run
  the acceptance demo, and afterwards only if you parse design workbooks with
  `parse-workbook.py`.)
- **An issue tracker, or several** — any works (*swappable*): Jira, GitHub
  Issues or another. Each board you work from gets a row in your [tools note](estate/General%20AI-Knowledge/Tools%20and%20Environments/Tools%20and%20Environments.md)'s
  Boards table (constitution §2); the template's `PROJ` key is only an example.
  `ticket-init` degrades to template-with-TODOs when a tracker is unreachable.
- **Your real code lives under `GitHub/`** in the workspace (a folder of
  clones and a `.code-workspace`; *optional* — the harness gitignores it and
  never touches it, but the repo-mapping conventions assume it exists).

### Where the machinery runs

- **bash** (macOS/Linux; the scripts auto-detect GNU vs BSD userland, so
  stock macOS works without installing coreutils).
- **Windows:** the integrated **Git-Bash/Cygwin** bash runs the machinery (the
  #8 hooks-parse fix makes it viable); plain PowerShell can push the repo with
  git but cannot run the scripts.
- **WSL** is for an *ephemeral* Linux check only (clone inside `~`, never a
  `/mnt/c` mount) — never a standing home.

### How the Windows lane is verified (the one home for this fact)

By the maintainer, by hand — `run-demo.sh` ending in *ALL 6 DEMO STAGES PASSED*
in Git-Bash/Cygwin on real Windows hardware, which is the seat this harness is
developed on.

**No automated check touches Windows at all** — the `windows-latest` witness job
that used to re-run the demo informationally was removed (#281). The lanes that
gate a change are the Linux + macOS ones named under **Developing this harness
with an AI assistant**, below.

On your own Windows box the demo you run (**Setup**, step 1) is the proof; there
is no green badge standing in for it.

---

## The folder map

The annotated estate structure — every folder, what it is for, which part of the
machinery owns it, and the four states a `Tickets/` folder can be in — lives in
**[folder-map.md](estate/folder-map.md)**. It has its own document because it names
every shipped script, so the map grows every time the machinery grows; a front page
cannot carry that and stay a front page.

## The layers, bottom to top

### L1 — Git (local-only by default, rooted at `Work/`, whitelist-scoped)

The undo button. Every write auto-commits — via the Copilot `postToolUse` hook,
or Claude Code's, which runs the same command (#440), when it fires; harness-status warns if commits fall behind session activity, and
whenever the working tree holds uncommitted changes (if the hook were firing, it
would not).

One history covers the RECORDS: tickets (minus each `Logs/` and `Dump/`), the
constitution, `AGENTS.md`, and General AI-Knowledge — promoted knowledge never
leaves version control, and every other `Work/` folder never enters it. By
default no remote exists and nothing ever pushes.

**One private remote, by opt-in (#439).** To carry an estate between your own
devices, it may have exactly one remote, named in its own git config:
`git config --local harness.remote <url>`. Sync is then automatic: the hooks call
`_harness/scripts/sync.sh`, which brings the other device's commits in at session
start and pushes in the background after each auto-commit; nobody pushes or pulls
by hand. A rebase conflict is the one thing it never resolves: it aborts, changes
nothing and names the files. harness-status FAILs any other remote, and FAILs an
estate without its `harness.estate` key, because a clone never carries git config
and auto-commit is off without it. An estate that doesn't opt in behaves exactly
as before.

### L2 — Hooks + `check-ticket-log.sh`

The dumb inspector. Runs at session START (the entry gate — it audits what the
previous session left behind; sessionEnd is a best-effort bonus), and checks
facts only: log appended? Current State exists? Index matches files? Fails
loudly, judges nothing. A second, separate `sessionStart` command runs the
warning-only, read-only work-map observer (`check-work-map.py`: links, the
`repos` / `pipelines` frontmatter, and bare web addresses or unlinked PR numbers
that should be masked links), so its notes
cannot mask the validator; it never blocks work.

### L3 — Filesystem

Single source of truth. `CONSTITUTION.md` holds every rule; each ticket folder
holds its own log, state, and knowledge; `General AI-Knowledge/` holds the
durable stuff; `AGENTS.md` is the pointer Copilot loads on every surface —
a task router (which file to open first for which kind of task), tools and
authentication, nine rules, and a per-agent reading list into the constitution's
numbered sections: the few an agent reads at the start of a run, and the ones it
reads only when their step comes.

### L4 — The agents

The workers (who reads which constitution sections: the reading list in
`AGENTS.md`; who starts which agent: the Harness Guide).

What every one of them does, whichever you start:

- **Your word wins.** Each agent has a lane, and the lanes are defaults. Ask one
  for something outside its lane and it says so once and does it; it never sends
  you to another agent. It starts the worker whose job a step is, or does the
  step itself.
- **It checks instead of asking.** Read-only checks run unasked, and it tells you
  what it ran. A command that needs your sign-in is announced first, so you are
  there for the prompt, and the session you work in settles sign-ins before it starts
  agents that need them.
- **Approvals stay, and your word is the approval.** A push, a merge, a tracker
  comment or any other remote change waits for your yes; the agent that asked
  then makes the change itself. Say it once for a kind of action ("merge when the
  checks are green") and it holds for that session. No file stores it.
- **Nothing is automated that you did not ask for.** An agent that finds something
  to fix tells you and proposes the fix; it makes it when you say so. Say it once
  ("fix those as you find them") and it holds for that session.
- **Only secrets are kept out of records.** API keys, passwords, tokens and
  credentials never go in. Everything else, customer data included, is recorded as
  observed, and answers use the real values. A public surface stays generic.
- **Every agent holds every tool your session has**, MCP servers included. What
  an agent should do is said in its contract, not by a tool list.

The agents:

- `orchestrator` (strongest tier, started by hand) — runs a ticket end to end:
  starts `ticket-init` and the `planner`, carries each hand-off (by hand it tells
  you when to start the `implementer` and the `reviewer`; in an autonomous run it
  starts them), waits on CI, then starts `ticket-closer`; approves, merges or
  pushes only on your word in that session, and when you ask levels your
  estate (CONSTITUTION §18.1: your custom files win, merged three-way)
- `ticket-init` (smart, at pickup) — pulls the issue from its board's
  tracker, interviews you (your words, non-negotiables, repos), suggests
  branch names, births the folder
- `planner` (smart, started by hand or by the orchestrator) — plans the ticket end to end, starting
  from what `recall` says is already known and what `explorer` finds in the code and the
  live systems, writes
  numbered prompts one at a time to `Agent-Prompts/`, reviews each `Agent-Output/` handback, may fold
  small corrections into the next prompt, and owns the ticket record; by hand by
  default (you start the implementer and the reviewer), autonomous when you say so
- `implementer` (worker tier, started by hand, or by the planner or the orchestrator in an autonomous run) — runs one planner prompt,
  gets past small blockers itself and lists them, and
  writes its handback to `Agent-Output/`; never touches the ticket log, and starts
  no agent but `recall` and `explorer`
- `reviewer` (smart, a different vendor's model recommended; started by hand, or by the planner or the
  orchestrator in an autonomous run) — trusts nothing it is handed: checks the plan before
  it is built and the finished change before its PR, runs what it needs to
  verify, and writes `Agent-Output/NN-review.md`; a blocking finding stops the
  loop until the reviewer passes the fix or you unblock it
- `ticket-closer` (smart, started by hand or by the orchestrator) — validates the estate, checks Work
  Map links, verifies status against your statement, links the work everywhere,
  and, when you ask for one, has `doc-writer` write the walkthrough next to the ticket log
- `estate-auditor` (smart, started by hand or by the orchestrator) — dated estate audit from
  `audit-inventory.py`, then batch-by-batch
  fixes you approve; on request, retrospective walkthroughs five tickets at a time
- `estate-question` (smart, started by hand) — answers a general question
  ("how do I check X", "what is table Y in pipeline Z") from the estate, the repos
  and read-only live tools, with three citations by default, sending its look-ups to
  `recall` and `explorer`; writes nothing unasked, and on request keeps what it found
  through the worker whose job it is
- `recall` (cheap, before every plan, at pickup or on demand) — read-only; give it a ticket, a
  topic (repo, pipeline, component, alias) or both. It finds related tickets,
  knowledge and workflows through the linked indexes, with a ranked word search
  of every record (`find-records.py`) when they do not lead there, and returns up
  to three ranked pointers first, then, for a ticket, fixed sections (Done /
  Changed / Unresolved / Suggested next). Before a plan, or when asked for the full
  report, it reads every page and
  past ticket that bears on the change, in a context that is thrown away, and
  reports each match, quoted, with what it means, so the planner does not have to
  read them. Writes nothing
- `explorer` (cheap, several at once) — read-only; looks things up in the code of every
  repo and in the live systems (did the commit land, is the column there, did the job run),
  and answers each question with the command and the line that prove it. Writes nothing.
  `recall` and `explorer` are the two readers (CONSTITUTION §12.1): any other agent but the
  three scribes sends them its look-ups, so the reading stays out of the expensive session
- `ticket-scribe` (cheap) — owns the ticket file: after completed ticket work it
  writes the Session Log entry through `append-session-entry.sh`, which reads
  the clock, places the entry by code, rewrites Now / Next / Blocked and links
  the ticket's prompt, output and review files; every other section it edits
  directly
- `check-scribe` (cheap) — records a parent-qualified, durable check (any
  language) via the helper; zero is the normal outcome
- `doc-writer` (smart) — creates, refreshes or checks any estate document
  against a `Doc-*` skill target: pipeline pages, walkthroughs, runbooks,
  knowledge notes, and PR, README and tracker drafts, which it posts or opens
  itself after your yes
- `knowledge-keeper` (cheap) — captures a named learning into `AI-Knowledge/`;
  zero capture is expected
- `knowledge-curator` (smart, rare) — compacts and promotes, and mints skills
  (`Repo-*`, `Pipeline-*`) from the templates, always with your approval; any
  agent may propose one to it
- `retrospective` (smart, at review time) — interviews you for the window and,
  after reading the record, for context it cannot show (asking rather than
  assuming); writes a period retrospective FOR THE HUMAN in accomplishment
  register, first person by default, with the context you supply that the
  record lacks labelled as yours; then writes the cuts you ask for (a
  150-character line, two paragraphs) and takes your in-place edits until you
  close it —
  one timestamped file to `General Human Knowledge/Retrospectives/` carrying its
  window (`since` / `until`) and its tickets' `repos` / `pipelines` as
  frontmatter, with Work Map links, plus discovery
  lines in the Retrospectives index, the General Human Knowledge index and the
  Work Map hub; nothing else

### L5 — You + a frontier model

The thinking. Everything below exists so this layer stays cheap, focused, and
honest.

## Find the useful record

Ticket summaries name the component, fields and logic changed. Current State is
short Now / Next / Blocked bullets; historical Session Logs stay unchanged.
See the constitution's *Record Ownership and Brevity* convention for writer defaults.

The constitution's [Context Discovery](estate/CONSTITUTION.md#9-context-discovery)
route points to reusable knowledge, repo workflows and the Work Map. Real
repo/pipeline pages link to tickets and existing notes, giving Obsidian a
navigable graph without a plugin; `repos` / `pipelines` frontmatter lets it
group and filter documents by repo or pipeline. The shipped indexes are starting points,
not fictional work. The [Harness Guide](estate/General%20Human%20Knowledge/Harness%20Guide.md)
explains how the graph is maintained, what runs automatically versus what you
start, and the optional model profile.

You seldom follow that route by hand. `recall` reads the records and `explorer` the
code and the live systems, each in a context that is thrown away, and they hand back
short answers with their proof ([The Two Readers](estate/CONSTITUTION.md#121-the-two-readers)).
An agent starts them when it needs more than a look or two, and you can start either
yourself. `find-records.py`, the ranked word search behind `recall`, also runs by hand.

Ticket initialization uses the actual full template and a deterministic scaffold
helper; the agent still supplies the interview, facts and final validation.
Configured CLI/MCP tools are used for relevant live checks, with read-only
defaults and human authentication. The constitution owns these procedures.

## The maintenance port (offline, on demand)

Seven human-run tools; each has a one-line purpose in the folder map, and its full
telling lives in `CONSTITUTION.md` (Part II) or the home named inline.

- `harness-status.sh` — estate-wide health report; every FAIL line ends with its fix.
- `audit-inventory.py` — read-only estate inventory (stale tickets, open PRs,
  missing walkthroughs, broken `#anchors`, dead links in the root documents,
  pipeline-page gaps) that feeds the `estate-auditor`; CONSTITUTION §15.
- `anchor-style.py` — rewrites section links between GitHub slugs
  (`#42-durable-evidence-gate`) and Obsidian heading text
  (`#4.2%20Durable%20Evidence%20Gate`); `--check` fails on an unresolved link or
  one in the other style. An estate keeps one style, recorded at install.
- `tracker-sweep.sh` — board-vs-estate drift through a pluggable, tracker-agnostic
  fetch seam that fails open offline; the seam is documented in the script's header.
- `make-context-pack.sh` — scrubbed, disposable zip of the harness for external
  review; skim before it leaves the machine.
- `harness-housekeeping.sh` — `git gc`/repack to reclaim `.git` growth, all history kept.
- `harness-drill.sh` — rehearse recovery on a calm day: three read-only modes
  (`restore-drill`, `bundle-drill`, `undo-drill`); modes documented in the script's header.
- `sync.sh` — keeps an estate that opted in to one private remote in step with it;
  called by the hooks, silent and inert without the opt-in; modes documented in the
  script's header.

## Capture — checks and records

**There is one door into a notebook, and one door into a Session Log.**

- **`_harness/scripts/append-notebook-cell.py`** — the single deterministic writer
  for `Checks/checks_master.ipynb`: one why-note + one **real, executable** code
  cell per durable claim. The parent qualifies a result against the constitution's
  *Durable Evidence Gate* and the `check-scribe` agent appends the cell; you open the
  notebook and run it, and the notebook format binds the actual output to the cell
  that produced it. An appended but unexecuted cell is a captured replay definition,
  not proof; most checks are never captured. Detail: the script's own commented header.
- **`_harness/scripts/append-session-entry.sh`** — the single writer of a Session
  Log entry in a ticket `.md`, used by the `ticket-scribe` agent and by a human
  recording a gap. The words are judgement (an entry restates where the ticket now
  stands, written by you or the scribe); the clock, the header and the place are
  not, so the helper owns them: it reads local time itself, appends at the bottom,
  refuses anything it cannot place, and checks its copy before it replaces the
  ticket. Current State is still edited in the same step. `check-ticket-log.sh`
  then validates the record, and names a newest entry that is not at the bottom.
  CONSTITUTION §6 (*Writing an entry*) is its full reference.

Three earlier tools sat here — a record appender, a shell-output transcriber and a
block-transport helper (#280). Nothing called any of them, and none had a job the
two routes above did not do better; they were removed rather than kept for symmetry.
The Session Log helper above is not that appender returning: it exists because
hand-placed entries went wrong in practice (#377), and the scribe calls it on
every entry.

**Design workbooks** are an input, not a record: they sit in `Mappings/`
(untracked), and `parse-workbook.py` turns one into CSVs, a version history and
per-version change lists in the ticket's `Dump/workbooks/` (CONSTITUTION §10).
A pipeline page names its workbooks; `mappings-index.py --write` lists every
workbook with its versions and the page that names it, and the ones no page names.

## The one pattern, repeated everywhere

file states the rule → agent does the work → hook catches the miss →
git undoes the damage

And its corollary: **status observes, failures prescribe, nothing heals
itself.** A fixed record is always a human act.

## When it yells

**Red blocks, yellow schedules.** A `FAIL` at session start: the agent tells you
and proposes the printed fix, or a reconstruction from the Work git history,
before working; never a fabricated record. `WARN`/`NOTE` = keep working, handle the
chore at the next natural boundary. Machinery itself misbehaving =
`harness-status.sh` prescribes. Full state table: `CONSTITUTION.md` §16,
*Session States and Operational Rules*.

## Developing this harness with an AI assistant

> **About the SOURCE repository, not your work estate.** This section is for
> people hacking on the harness itself (branches, PRs, CI). None of it is estate
> setup — the files it names (`CLAUDE.md`, `.github/`, `run-demo.sh`) live
> outside the `estate/` tree and never ship. To *install* the harness, see
> **Setup** above; nothing here points a user at dev machinery.

### The rules live in `CLAUDE.md`, not here

The harness is developed the way you'd use it: clone the repo and point an
agentic AI assistant at it. The repo root's **`CLAUDE.md`** — read automatically
by the assistant — holds the full development rules **and** the environment
setup: LF line endings (`core.autocrlf input` + the `.gitattributes` pins), the
demo dependencies, the Linux/macOS standing lanes, and WSL as an ephemeral check
only (never a `/mnt/c` home).

**The development loop is stated once, in `CLAUDE.md`, and this section does not
restate it** — which changes must run the demo, which classes of change are exempt,
and the regression guard a fix owes all live there, in one home, so the two
documents cannot drift apart. Read it before you change anything; don't hand-edit
the machinery from memory.

### Setting up the native-Windows lane

Install **Git for Windows** (or Cygwin) and **VS Code** with your agent
extension, and do all shell work in the integrated Git-Bash/Cygwin terminal —
plain PowerShell runs `git` but not the bash machinery.

Verify the host once, end to end:

```bash
bash dev/scripts/run-demo.sh   # must end with: ALL 6 DEMO STAGES PASSED
```

That hand-run is the whole of the Windows lane's verification, because no merge
gate covers Windows (**Assumptions**, above, is the one home for that fact).

### Merge gate

Work is issues-first — open or claim an issue, branch or fork, then open a PR
whose body closes it (`Fixes #NN`). **One workflow gates every merge**
(`.github/workflows/demo.yml`):

- **The acceptance demo on Linux *and* macOS** — required on both because the
  GNU/BSD split is real and the demo is the only thing that exercises it.
- **Six documentation detectors** — broken links, unbalanced code fences,
  carriage returns, dead pointers, the HTML style or script element written as a
  tag, and a line that starts with an HTML block element's name in angle brackets — which run as a step in the Linux lane on
  every pull request and fail it when one reds.

Four separate gates used to sit beside the demo: documentation, governance,
shell lint and a Windows witness. They were removed (#281) — a checking layer
built to make an implementer paranoid has no job once the findings come from
using the product; the four detectors worth keeping moved into the lane that
was already running, and two more joined them later (#421, #425).

Branch naming and issue anchoring are still the convention
(`NN-lowercase-kebab`), now kept by review rather than by a script.

### For an external design review

Take the scrubbed, disposable zip from `make-context-pack.sh` (the maintenance
port, above) to a design session, then let the acceptance demo prove the change
you bring back. The system was built that way.

## Document catalogue

The documentation surfaces this page does not already point at, each with its
one home. **Pointers only** — an entry points at where a thing lives; it never
restates the thing (the one-home law).

A document reached from **Setup**, **The folder map** or **Developing this
harness** above is not repeated here, and `folder-map.md` owns estate
*structure* while this owns document *navigation*.

### The project spec

**[`estate/SPEC.md`](estate/SPEC.md)** — what the harness guarantees today, and
the vocabulary those guarantees are written in. *Referenced by:* this page.

### Skills — craft modules and documentation targets

**[`estate/General AI-Knowledge/Skills/`](<estate/General AI-Knowledge/Skills/>)**
— `_index.md`, `SKILL-TEMPLATE.md`, `SQL-Writing/SKILL.md`, the eight `Doc-*`
documentation targets `doc-writer` writes to, discovered index-first, and
`i-have-adhd/` (an MIT output-style module copied from ayghri/i-have-adhd, which
the operator-facing agents load at the start of each run), and `Estate-Levelling/`
(the levelling runbook the orchestrator reads before every levelling). *Referenced by:*
`AGENTS.md` (rule 4 and the reading list), the operator-facing agent contracts,
constitution (§19 Skills Convention, §18.1 Levelling an Estate).

### Design notes and the diagram-currency ledger

**[`estate/General AI-Knowledge/AI Harness/DESIGN.md`](<estate/General AI-Knowledge/AI Harness/DESIGN.md>)**
— design notes plus the dated diagram-currency ledger (the honest-lag record).
*Referenced by:* the folder map, `CLAUDE.md` (diagram ownership).

### The two blueprint drawings

**[`estate/General AI-Knowledge/AI Harness/`](<estate/General AI-Knowledge/AI Harness/>)**
— the Architecture and Session-flow sheets, operator-maintained: what the
machine is, and how a day moves through it. *Referenced by:* the folder map,
`DESIGN.md`.

### The development rules

**[`CLAUDE.md`](CLAUDE.md)** (source repository only; never shipped to an estate)
— the four standing rules, the branch/PR loop, the environment. *Referenced by:*
this page (Developing this harness).

---

*Rev E · 2026-07 · MIT licensed. Built human-and-AI, pair-designed over ~20 review cycles.*
