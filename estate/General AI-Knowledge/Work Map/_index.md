# Work Map
Last reviewed: 2026-11-30

Find the repository or pipeline in the tables, open its page, and stop reading here. On a pipeline page read
the Identity card first, then one section (CONSTITUTION §9.2). Everything under
[How this map is kept](#how-this-map-is-kept) is for whoever edits the map.

[Reusable knowledge](../_index.md) | [Repo workflows](../../General%20Human%20Knowledge/Repo%20Workflows/_index.md) | [Skills](../Skills/_index.md) | [Design workbooks](Mappings.md) | [Retrospectives](../../General%20Human%20Knowledge/Retrospectives/_index.md)

## Repositories

No operator repositories indexed yet. Add one row per repo card as real ticket
work establishes it:

| Repo card | Delivery runbook | Pipelines it hosts |
|---|---|---|
| `Repos/<repo>.md` | `General Human Knowledge/Repo Workflows/<runbook>.md` | one line |

## Pipelines

No operator pipelines indexed yet. Add one row per pipeline page as real ticket
work establishes it. Record only observed aliases, not guesses:

| Pipeline page | Runtime and aliases | Repos | Design workbook |
|---|---|---|---|
| `Pipelines/<stable-name>.md` | scheduler DAG or job name, names seen in tickets | repos | workbook in `Mappings/`, or — |

## How this map is kept

Read this part only when adding or editing a page. The map is a living link directory, not data lineage, a
deployment inventory or a replacement for ticket records. Pipeline pages are the one home of each pipeline's
facts; repo cards are routing.

### Page Shape

- **Pipeline page** (`Pipelines/<stable-name>.md`, the home, with its sibling pages in the folder
  `Pipelines/<stable-name>/`): the home holds an Identity card, How it works, Scheduling and triggers,
  Change recipes, Behaviour and traps, Read before and Ticket history, in 800 to 1,200 words. The folder
  holds `dependency-chain.md`, `deploy-and-validate.md` and `observations.md`, each linked from the
  Identity card. Every section ends with a `Sources:` line. `doc-writer` creates and refreshes the pages
  with the [Doc-Pipeline-Home](../Skills/Doc-Pipeline-Home/SKILL.md) skill, which holds the templates and
  how to split a page written before the folder layout. The home's frontmatter lists the hosting repos in
  `repos`, its own file name in `pipelines`, and the design workbooks it is built from in `workbooks`
  (file names in `Mappings/`); a sibling carries the same `repos` and `pipelines`.
  [Design workbooks](Mappings.md) is the generated list of every workbook and the
  page that names it; refresh it with `python3 _harness/scripts/mappings-index.py --write`.
- **Skills on a pipeline page:** Change recipes opens with `Skills for this pipeline:`, one linked line per
  `Pipeline-*` or `Repo-*` skill that applies. Ticket history opens with a `Start here (at most 3):` line
  once it lists more than three tickets.
- **Repo card** (`Repos/<repo>.md`): local path, code-host repo, default branch,
  its delivery runbook, a `Skill` line linking its `Repo-<repo>` skill
  (`[Repo-<repo>](../../Skills/Repo-<repo>/SKILL.md)`) when the estate has one, the pipelines it hosts,
  and ticket history. Its frontmatter `repos` lists its own file name (CONSTITUTION §9.2).
- Related repo/pipeline links only when backed by a source; ticket links with
  one-line context; status and change detail stay in the ticket.

Use relative Markdown links and encode spaces. A page linking to a ticket creates
the Obsidian graph connection without changing historical logs. On new/active
tickets, add useful reverse links under Context. No plugin is required. For a
focused graph, filter to `path:Tickets OR path:"General AI-Knowledge/Work Map"`;
use a repo/pipeline page's local graph for its immediate neighbours.

### Maintenance

The parent agent adds or updates the repo/pipeline page and this index when work
first establishes a relationship, then hands the scribe the links. Afterwards run
the warning-only observer once; `--json` gives counts and findings, and
`--strict` is for manual use only, never a hook:

```
python3 _harness/scripts/check-work-map.py
python3 _harness/scripts/check-work-map.py --json
```

It reports link, mapping and orphan gaps, a pipeline home over its size and a skill
its card or page does not link, not whether a fact is true. See the
[Harness guide](../../General%20Human%20Knowledge/Harness%20Guide.md).

### Coverage

This template contains no indexed work. Record coverage as links are added.
Absence here is not evidence of no related ticket: fall back to scoped searches
of ticket headers, Current States and knowledge indexes. Follow at most three
relevant pointers by default. Do not bulk-read logs or notebooks.
