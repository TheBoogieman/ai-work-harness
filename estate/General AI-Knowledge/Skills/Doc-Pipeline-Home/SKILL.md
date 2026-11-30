# Doc-Pipeline-Home — SKILL.md

## WHEN TO USE
Creating or refreshing a pipeline's pages in the Work Map: its home, `General AI-Knowledge/Work Map/Pipelines/<pipeline>.md`,
and the sibling pages in the folder `Pipelines/<pipeline>_PAGES/` beside it. Documenting where a pipeline lives, its
schedule, DAG / data-pipeline / cluster names, tables it populates, egress destination, configuration, the
upstream dependency chain, and how to deploy and validate it in UAT and PROD. Triggers: pipeline doc, pipeline
home, pipeline page, document pipeline, refresh pipeline page, identity card, dependency chain, why didn't it
run, run observation, split a pipeline page, after a ticket changes a pipeline, close-out refresh, audit refresh.

## CRAFT GUIDANCE
**Kind:** living reference, edited in place; git history is the record. **Destination:** the home is named by
the pipeline's exact runtime name in kebab-case (e.g. `Pipelines/orders-daily-load.md`) and its sibling pages
sit in the folder of that name plus `_PAGES` (`Pipelines/orders-daily-load_PAGES/`). Register a new home in `Work Map/_index.md`
(Pipelines table) and link it from each hosting repo card in `Work Map/Repos/`. Tickets and other pages link the
home; a link to a section that lives in a sibling page points at that sibling.

**Which page holds what.** The pages are split by the question an agent arrives with, so it opens the one
that answers it. No page has a size to meet and none is measured: a home is as long as the pipeline's own facts.

| File | Holds | The question it answers |
|---|---|---|
| `<pipeline>.md` (the home) | Frontmatter, Identity card, an optional diagram, How it works, Scheduling and triggers, Change recipes, Behaviour and traps, Read before, Ticket history | What is this pipeline, where does it run, what must I know before changing it |
| `<pipeline>_PAGES/dependency-chain.md` | The Dependency Chain: hop table, hop notes, UAT differences and each hop's check | What feeds it, and why did it not run |
| `<pipeline>_PAGES/deploy-and-validate.md` | Deploy and Validate, UAT and PROD: this pipeline's values for the runbook's steps, and its validation queries | How do I deploy it and prove it worked |
| `<pipeline>_PAGES/observations.md` | Dated run facts (timings, last-seen runs, counts), newest first, added to and never rewritten; created with the first observation | What did earlier runs show |

These three are the usual siblings, not the only ones. A pipeline may keep another page in its folder, under a
name of its own, when a question keeps coming up that none of them answers (a backfill procedure, a tenant's
configuration). Give it the sibling frontmatter and link it from the `More pages` row.

**Home template (keep the headings verbatim so agents can open one section at a time):**

```markdown
---
repos:
  - <repo>
pipelines:
  - <pipeline-file-name>
workbooks:
  - <workbook file name in Mappings/>
---
# <Pipeline display name>

Last reviewed: YYYY-MM-DD (<what was checked against what: repo ref, environment, date>)

Aliases: `<runtime name>`, `<names seen in tickets>`. Read the Identity card first; open one section at a time.

## Identity card

| Item | UAT | PROD |
|---|---|---|
| Repos and source paths | <repo>: `<path>` (both) | |
| Runtime (DAG / data pipeline / job) | | |
| Compute (cluster / warehouse) | | |
| Schedule and trigger | | |
| Sources | | |
| Tables populated | | |
| Egress destination | | |
| Configuration (event handlers, tenant vars) | | |
| Design workbook | [<file>.xlsx](<relative link into Mappings/>), sheets <...> (both) | |
| Delivery runbook | [<repo> workflow](<relative link>) | |
| More pages | [Dependency chain](<pipeline>_PAGES/dependency-chain.md) · [Deploy and validate](<pipeline>_PAGES/deploy-and-validate.md) · [Observations](<pipeline>_PAGES/observations.md) (both) | |

> [!quote]- Sources
> - <path:line, ticket, or command + date>.

## How it works
## Scheduling and triggers
## Change recipes

Skills for this pipeline:
- [<Pipeline-pattern>](<relative link to its SKILL.md>): <when to use it here>
- [<Repo-name>](<relative link to its SKILL.md>): <working in the hosting repository>

**This pipeline's values**

| Change | Item | Value |
|---|---|---|
| <kind of change> | <name, path or parameter> | <this pipeline's value> |
| Test locally | <command, runbook step or specs> | <a one-line command, or a link to [Local test](<pipeline>_PAGES/deploy-and-validate.md#<Local test, in the estate's link style>)> |

## Behaviour and traps
## Read before
## Ticket history

Start here (at most 3): [<ID>](<link>), [<ID>](<link>), [<ID>](<link>). <One sentence on why these.>

- [<ID>](<relative link to the primary record>) — <final outcome in one line>
```

**Sibling templates.** Each sibling carries the home's `repos` and `pipelines` frontmatter (no `workbooks`), a
title that names the pipeline and the page, and a first line that links back to the home. The first template
below shows the frontmatter block; the other two open with the same block.

```markdown
---
repos:
  - <repo>
pipelines:
  - <pipeline-file-name>
---
# <Pipeline display name>: dependency chain

Part of [<Pipeline display name>](../<pipeline>.md). Last reviewed: YYYY-MM-DD (<what was checked>)

## Dependency Chain

Hops and gates apply to both environments (config read on <production branch/ref>; UAT differences below).

| Hop | Runtime | Waits on | Produces | PROD timing (observed YYYY-MM-DD) | UAT timing (observed YYYY-MM-DD) | Check |
|---|---|---|---|---|---|---|
| 1 | <first upstream job / DAG / load>, `<ENV>_name` where names differ | <its own gate> | <table, file or event> | <start → end> or Pending | <start → end> | <read-only command, log or query; PROD and UAT target> |
| N | this pipeline's trigger | <file, table and sensor dependencies> | <run / activation> | | | <trigger log or run listing> |

TODO (unverified): PROD timings marked Pending — verify with: <checks, PROD target>

UAT differences: <config or behaviour that differs from PROD for a hop this page owns, with path:line>

> [!quote]- Sources
> - <path:line, ticket, or command + date>.
```

```markdown
# <Pipeline display name>: deploy and validate

Part of [<Pipeline display name>](../<pipeline>.md). Last reviewed: YYYY-MM-DD (<what was checked>)

## Deploy
### UAT
### PROD
## Validate
### UAT
### PROD
### Local test
```

`### Local test` is optional: add it when the pipeline has its own test commands (code blocks, spec-to-fixture
tables, more than one line). It is always the last sub-heading under Validate, and the home's `Test locally`
row links it.

```markdown
# <Pipeline display name>: observations

Part of [<Pipeline display name>](../<pipeline>.md). Dated run facts, newest first. Add; never rewrite.

- YYYY-MM-DD, <environment>: <what was observed: a timing, a last run, a count>. Source: <command or log>
```

**Rules.**
- Technical, with plain commentary. The page may be as technical as the pipeline is, but every technical
  detail is tied to the business logic it serves in a plain sentence beside it: what a filter keeps out and
  why the business wants that, what a join key means, what a schedule is waiting for. A reader who knows the
  business and not the code should be able to follow How it works; a reader who knows the code should learn
  why it is that way.
- One owner per fact: delivery mechanics (branching, build, generic deploy commands) belong to the repo's
  runbook in `General Human Knowledge/Repo Workflows/`; the deploy and validate page holds the pipeline-specific
  VALUES plugged into them (app name, definition names, YAML patterns, DAG ids, buckets) and the validation
  recipe. Link, never copy.
- Every section ends with its Sources callout, on the home and on every sibling, except the home's Read before
  and Ticket history (their links are the sources) and `observations.md` (each line carries its own). A fact is either verified (say against what and when), recorded (cite the
  ticket or note), or `TODO (unverified) — verify with: <exact read-only command>`. Never fill a cell by analogy
  with a sibling pipeline.
- Mutable runtime facts (schedules, last run, deployed version) carry their observation date. A dated run fact
  that no section owns goes in `observations.md`, not into the home.
- A fact has one owner. Detail belongs to the sibling that owns it, generic how-to to the skill or runbook it
  repeats (link it, do not copy it), and review history to `git log`. Behaviour and traps holds what is
  particular to this pipeline; a trap every pipeline in the repository shares belongs to the repo skill.
- Ticket history: a list, one line per ticket, newest last, `[<ID>](<relative link to the primary record>) — <final
  outcome in one line>`; link the walkthrough when one exists.
- Start here: when Ticket history lists more than three tickets, its first line is `Start here (at most 3):`
  with up to three ticket links and one sentence on why. Choose the ticket that built or last reshaped the
  pipeline, one that has a walkthrough, and the most recent change; fewer when one ticket is two of those.
  An agent follows at most three tickets (CONSTITUTION §9), so this line decides which. Set it when creating or
  refreshing the page, and reconsider it whenever a ticket on the page closes. `audit-inventory.py` reports a
  page with more than three tickets and no such line.
- The Identity card holds what an agent needs to place the pipeline; detail goes into sections.
- Link each runtime name, table and dashboard to its page in the scheduler, catalog or console as a masked
  link (`[orders_daily DAG](<address>)`) when you found its address in command output or the page itself
  (CONSTITUTION §6.1 Links); otherwise write the name plainly. Never a bare or guessed address.
- Layout (readable by a person first; the page is reread far more often than it is written):
  - `Last reviewed:` is one short line with the newest date (status scripts read it). Earlier review passes
    are in `git log`; do not keep a review history on the page.
  - No prose paragraph over about three lines: use bold-labelled bullets (`- **Scope:** …`), or numbered steps
    when order matters. Every object name (table, view, job, DAG, task, sensor, model, file, path, branch, ref,
    commit, profile, connection, env var, command) is in backticks.
  - Table cells stay short; break a long cell with `<br>` and `•`. In the Dependency Chain keep one short row per
    hop and put the detail in a `**Hop notes**` list under the table (one `**Hop N — <runtime>:**` bullet each).
  - Sources are always the collapsed `> [!quote]- Sources` callout, one bullet per source, even for one source,
    on the home and on every sibling; never a plain `Sources:` line. Outside Obsidian the callout renders as a
    plain blockquote, so nothing is hidden.
- Frontmatter (CONSTITUTION §9.2): `repos` lists every hosting repo by its repo card file name (the same repos
  as the Identity card's "Repos and source paths" row); `pipelines` lists the home's own file name without
  `.md`, on the home and on every sibling. No YAML comments; `check-work-map.py` reports a page whose block is
  missing or wrong, and a sibling the home does not link.
- Design workbooks (CONSTITUTION §10): `workbooks` lists the file name of each workbook in `Mappings/` this
  pipeline is designed in (leave the key out when there is none), on the home only, and the Identity card row
  links the same file. The page names the workbook; nothing is ever written in or beside a workbook. Never name
  a version here: a ticket records the version it works from. After changing the list, run
  `mappings-index.py --write` so the Work Map's workbook index follows.
- Change recipes: the section opens with `Skills for this pipeline:`, one line per `Pipeline-*` or `Repo-*`
  skill that applies here and when to use it, each a link to its `SKILL.md`. A skill written for another
  platform's twin of this pipeline is named as a twin, in a sentence, never listed as a recipe. Below the list,
  keep only this pipeline's values for each kind of change (names, paths, parameters). A skill never replaces
  this section. `check-work-map.py` notes a `Pipeline-*` skill that no pipeline page links.
- Section shapes: each home section has one shape, with no alternatives, so a reader finds a fact in the same
  place on every page and a refresh does not drift. In this order:

  | Section | Shape |
  |---|---|
  | Identity card | the table → Sources callout |
  | How it works | one plain sentence of purpose → a numbered flow, one step per line, `1. **<step>:** <what happens, in plain words>` (no paths) → a `**Where each step runs**` table `\| Step \| Runs \| Repo and path \| Writes \|`, one row per flow step → at most one `### <list name>` sub-heading holding only a table, for a long reference list (feeds, tables) → Sources callout |
  | Scheduling and triggers | bold-labelled bullets (`- **<label>:** …`) → Sources callout |
  | Change recipes | `Skills for this pipeline:` bullets → a `**This pipeline's values**` table `\| Change \| Item \| Value \|` → for a change no skill owns, a `### <change>` sub-heading holding only bullets → Sources callout. No numbered recipes, prose or code blocks: a `Test locally` row holds a one-line command or a runbook step, or links the `Local test` heading of `deploy-and-validate.md` (`#Local%20test` or `#local-test`, in the estate's link style) when the commands are longer; deploy commands live in `deploy-and-validate.md` |
  | Behaviour and traps | bullets only, each `- **<trap>:** …` → Sources callout |
  | Read before | bullets only |
  | Ticket history | the `Start here` line → bullets |

  `audit-inventory.py` reports a home section whose form is not its shape, and Sources that are not the
  collapsed callout, on the home or a sibling (warning-only). A section with no source finds the real one or writes `TODO (unverified) — verify with: <command>`; never an
  invented source.
- Dependency Chain: one row per hop, ordered from the first upstream producer to this pipeline's own trigger,
  so a reader can walk up from whatever is missing. Name each hop's gate exactly as it is configured (file
  type, table and date column, sensor and metric row) and give the check that proves it passed. A hop that
  another pipeline page owns gets one row with a link to that page, not a copy of its internals. Timings are
  dated observations. A diagram is optional; the table is the record. Where the chain splits (for example
  per portfolio or region), say which branch holds which output.
- Dependency Chain environments: PROD is the primary environment. Write the hops and gates once for both
  environments, read from the production branch or config, and keep one table with a dated `PROD timing` and
  `UAT timing` column. Prefer a normal day's timing and say which business date it is. Runtime names that
  differ by environment are written once as `<ENV>_name`. A PROD cell not yet observed reads `Pending`, with one
  `TODO (unverified)` line under the table naming the checks. Config or behaviour that differs between
  environments goes in a short **UAT differences** list on the page that owns the hop. Do not add a second
  table or diagram per environment; a diagram that shows one environment's names says so in a caption.
- Refresh mode: show the user each changed fact as **old → new** with its source before writing. A stale fact
  found while writing an approved change is shown old → new and written on the operator's word.

**Splitting a page that has no folder yet.** A home written before the folder layout holds every section in
one file. It is still read as a pipeline page, so split one page at a time, on the operator's word, with no
fact changed:
1. Create `Pipelines/<pipeline>_PAGES/`. The home stays where it is, so no ticket or page that links it changes.
2. Move the Dependency Chain section, whole, into `dependency-chain.md`; the Deploy and Validate sections into
   `deploy-and-validate.md`; dated run facts that sit in other sections into `observations.md`. Give each
   sibling its frontmatter, title and the line that links the home. A relative link inside a moved section
   gains one `../`.
3. Add the `More pages` row to the Identity card, the `Skills for this pipeline:` list and the `Start here`
   line.
4. Search the estate for links to the moved headings, in the estate's link style
   (`git config harness.linkstyle`: `<pipeline>.md#Dependency%20Chain` or `<pipeline>.md#dependency-chain`,
   and the same for Deploy, Validate and their sub-headings), and point each at the sibling. A link inside an older Session Log entry
   is a repair of form (CONSTITUTION §6).
5. Run `check-work-map.py` and `audit-inventory.py`: no missing section, no orphan sibling, no section link left on
   a moved heading (`MISSING_ANCHOR`).

**A folder named `Pipelines/<pipeline>/`** is the name used before the `_PAGES` suffix. Its pages are reported
as a `FRONTMATTER_MISMATCH` that says the folder is misnamed. Rename it with `git mv` to `<pipeline>_PAGES/`
and rewrite every link into it, across the home, the sibling pages, tickets, skills, notes and indexes. Links
are relative, so the same page is written differently from each folder, and a space is `%20`; a sibling's link
back to its home does not change. A link inside an older Session Log entry is a repair of form (CONSTITUTION §6).
Then run `check-work-map.py`, and search the estate for the old folder path: nothing should still link it.

**Sources to mine, in order (stop when the fact is settled):** the existing pages; the repo card and runbook;
linked tickets' header, Current State and Changes Made (not Session Logs); ticket `AI-Knowledge/_index.md`
then the selected note; `Agent-Output/` files for verified observations; the repo's default branch
(`git show origin/<default>:<path>`, never a working tree on another branch); the design workbook via
`parse-workbook.py`; live read-only metadata when the request authorises it. For the Dependency Chain, start
from this pipeline's trigger or sensor configuration on the default branch, follow each dependency to the
configuration of the job that produces it, and stop at a hop another page already owns; confirm timings and
gates from the scheduler's run history and the trigger's own logs.

## NAMED TOOLS
Check each named tool exists before relying on it; if it is absent, degrade gracefully to guidance-only
(residual constraints declared, never assumed). The harness adds no craft-quality gate; repository-required
tests, CI, security and release checks still apply. Tool absence is not a passing check.
Resolve and approve remote targets before use (CONSTITUTION §2):

- `git -C <repo> fetch origin && git -C <repo> show origin/<default>:<path>` — read source facts from the remote default branch.
- `python3 _harness/scripts/parse-workbook.py "<Mappings/file.xlsx>" --out "<Dump dir>" --version <V>` — design rows (needs openpyxl).
- Your cloud CLI's read-only job or pipeline listing, with an explicit profile (for example `aws ... --profile '<profile>'`) — runtime names, state and schedule (human MFA).
- The scheduler's CLI or UI — DAG ids and schedules (read-only; human SSO).
- The trigger's or scheduler's run and task logs — which dependency a run waited on and when it passed (read-only).
- `python3 _harness/scripts/mappings-index.py --write` — refresh the Work Map's workbook index after the `workbooks` list changes.
- `python3 _harness/scripts/check-work-map.py` — confirm links after writing, section links included (a heading that moved to a sibling page leaves `MISSING_ANCHOR` behind); it also notes an unlinked skill and a sibling page in a misnamed folder.
- `python3 _harness/scripts/audit-inventory.py` — missing sections across the home and its siblings, a home section off its shape, Sources not in the collapsed callout, and a Ticket history that needs a Start here line.

Last reviewed: 2026-11-30
