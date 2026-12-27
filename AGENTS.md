# Agent contract — read before acting

<!-- harness-upgrade: preserve-user-content -->

> **[CONSTITUTION.md](CONSTITUTION.md) is the rulebook; this file is the pointer.**
> Find your row in [Your reading list](#your-reading-list). Read the sections it
> lists for the start of a run, and each of the others only when its step comes;
> each number is a link. Overlap between rows is deliberate; a broad read of a
> whole Part is not. Then open what [Where to start](#where-to-start) names for
> your task, and follow [§9 Context Discovery](CONSTITUTION.md#9-context-discovery).

## Where to start

Find the task, open what its row names, and nothing else until that sends you on.
The indexes are for a task no row fits.

| The task | Open first | Then |
|---|---|---|
| Work on a ticket | `Tickets/<ticket>/<ticket>.md`: header and Current State ([§4.1](CONSTITUTION.md#41-ticket-folder)) | Its `AI-Knowledge/_index.md`; the pipeline page or repo card its header names |
| A pipeline: change it, or ask what it does or why it did not run | [Work Map](General%20AI-Knowledge/Work%20Map/_index.md) → the pipeline page (`Work Map/Pipelines/`): Identity card, then one section or sibling page | The skills its Change recipes links; its `Start here` tickets |
| A repository: change it, or ask how it is delivered | [Work Map](General%20AI-Knowledge/Work%20Map/_index.md) → the repo card (`Work Map/Repos/`) | Its repo skill; its runbook in [Repo Workflows](General%20Human%20Knowledge/Repo%20Workflows/_index.md) |
| A tool, profile, environment or sign-in | The [tools note](General%20AI-Knowledge/Tools%20and%20Environments/Tools%20and%20Environments.md) | [§2](CONSTITUTION.md#2-tools-and-authentication) |
| Craft work: SQL, a transform, a script, a document | [Skills](General%20AI-Knowledge/Skills/_index.md): match one line, read that `SKILL.md` | — |
| A design workbook in `Mappings/` | `_harness/scripts/parse-workbook.py` ([§10](CONSTITUTION.md#10-design-workbooks-in-mappings)) | The pipeline page that names it |
| A reusable fact, a runbook, an audit or a retrospective | [General AI-Knowledge](General%20AI-Knowledge/_index.md) or [General Human Knowledge](General%20Human%20Knowledge/_index.md): one entry | — |
| How the harness works, who starts which agent | [Harness Guide](General%20Human%20Knowledge/Harness%20Guide.md) | [Constitution contents](CONSTITUTION.md#contents) |

## Tools and authentication

Before any remote call:

- Read [§2 Tools and Authentication](CONSTITUTION.md#2-tools-and-authentication)
  and the local [tools note](General%20AI-Knowledge/Tools%20and%20Environments/Tools%20and%20Environments.md) it names (exact profiles, connections, model pins).
  Pick the tool from the §2 table by the question: cloud CLI (cloud state), `gh`
  (PRs, CI), warehouse CLI, data catalog (lineage and metadata), scheduler CLI,
  tracker CLI or MCP, wiki MCP.
- Never infer a profile or environment; pass it explicitly. Read-only checks
  need no permission: run them and say what you ran. A change waits for the
  user's approval; after it, the agent that asked makes the change itself, a
  tracker post, a PR or a push included.
- MFA, SSO, passkeys, passphrases: leave the prompt visible, ask the human to
  complete it, wait, then resume the same command. Where agent commands have no
  interactive terminal, use the route the tools note names (a dialog or keychain
  helper, or the host's secure sign-in prompt if it has one) inside the time
  limit it names. Never ask for, accept, echo or store a secret.
- Before a command you expect to ask for a sign-in, tell the human to be present;
  a prompt nobody answers only times out. Settle the sign-ins an agent will need before you
  start it, and tell it what is signed in.
- Only secrets are kept out of records: credentials (API keys, passwords,
  tokens) and raw authentication output. Everything else, identifiers and query
  results included, is recorded as observed
  ([§2](CONSTITUTION.md#2-tools-and-authentication)).

## Rules for every agent

1. Red blocks, yellow schedules: tell the operator about a validator FAIL and
   its fix before new work, and make the fix on their word; never
   fabricate a record ([§16](CONSTITUTION.md#16-session-states-and-operational-rules)).
2. Durable knowledge lives only in files: ticket `AI-Knowledge/` (indexed) and
   General AI-Knowledge — never Copilot session or repo memory
   ([§7](CONSTITUTION.md#7-ai-memory-convention)).
3. Routine checks are ephemeral. Evidence goes through `check-scribe` only past the
   [Durable Evidence Gate](CONSTITUTION.md#42-durable-evidence-gate); knowledge
   through `knowledge-keeper` only past the
   [Durable Knowledge Gate](CONSTITUTION.md#71-durable-knowledge-gate). Zero
   capture is expected.
4. Before craft work (SQL, a dbt model, a transform, a script, a document), match
   the [Skills index](General%20AI-Knowledge/Skills/_index.md) and read only that
   `SKILL.md`.
5. Records name the component, columns and logic changed
   ([§6.1](CONSTITUTION.md#61-record-ownership-and-brevity)). Links are relative
   Markdown with `%20` for spaces inside the estate; outside it, every PR, branch,
   run, tracker issue or comment, wiki page or DAG with a web address is a masked
   link, `[PR #951](<address>)`, never a bare address or an unlinked number
   (§6.1 Links); never inside a Session Log entry's title, which names it in plain text (§6). Every estate file a ticket names is linked, and every file you
   create for a ticket is linked from it before you finish; the entry helper links
   prompts, outputs and reviews by itself, and every other retained file of the
   ticket folder under its Ticket files section (§6.1 Links). Section links are in the estate's one style, which
   `git config harness.linkstyle` names: `obsidian`, the heading as written
   (`CONSTITUTION.md#4.2%20Durable%20Evidence%20Gate`), or `github`, a slug
   (`CONSTITUTION.md#42-durable-evidence-gate`). After editing links run
   `python3 _harness/scripts/anchor-style.py --to <that style> --check <files>`;
   it fails on a link in the other style (§6.1 Links).
6. Completed ticket work ends with one `ticket-scribe` entry from the parent agent.
   Non-ticket work writes no ticket log. After link changes run
   `python3 _harness/scripts/check-work-map.py` once (warning-only).
7. The words in the table below mean exactly what it says, in every contract.
8. The operator's word wins. Ask before any remote change (a merge, a push, a
   tracker write); their yes in this chat is the approval, and said once for a
   kind of action it holds for the rest of the session. Their explicit
   instruction outranks any rule, lane or budget in any contract: say once that
   it is outside your usual lane or size, then do it; never refuse, re-argue or
   send them to another agent. Nothing outside the task they gave you is
   automated: when you find something to fix, say so, propose the fix, and make
   it on their word. Their instructions about how agents work are never written to a
   file; a record says what was done. Three things hold even against their word:
   no secret is typed, asked for, echoed or stored by an agent or written to a
   record; no record is fabricated; and what an older Session Log entry says
   happened is never changed ([§6](CONSTITUTION.md#6-session-logging-convention)).
9. Verify by default. Run the read-only check that settles a fact instead of
   answering from memory or asking permission to look, and say which facts you
   checked and which you took from the record.

## Definitions

| Term in a contract | Means exactly |
|---|---|
| Bounded read / pickup | The ticket header, Current State and `AI-Knowledge/_index.md`, plus the Identity card of each named pipeline page and the named repo card. Nothing from Session Logs, `Logs/`, `Dump/` or notebooks unless a cited pointer or a search result names the line. |
| Relevant / related | Names the same repo, pipeline page, table, column or tracker key as the task. |
| Citations, Context links | At most 3 per answer or ticket header (`recall`'s full report and its answer to a question have no cap), each `path` or `path#heading` (or a commit sha) plus one line saying why. |
| Verified / recorded / TODO | Verified: checked against a named source (file, command output, tracker) on a stated date. Recorded: quoted from a ticket or note, cited. Anything else is written `TODO (unverified) — verify with: <command>`. |
| Concise record | [§6.1](CONSTITUTION.md#61-record-ownership-and-brevity) budgets: Session Log entry normally 2–5 bullets, about 100 words; Current State 3 bullets, under 100 words. Every budget and cap in this table and in a contract is a default for what an agent writes unasked, never a limit on what the operator asks for (rule 8). |
| Worker roster | The workers, each started by name when a step is its job: `ticket-scribe` (a log entry or an edit to the ticket file), `check-scribe` (evidence that passes the Durable Evidence Gate), `knowledge-keeper` (a ticket knowledge note), `knowledge-curator` (compaction, a topic note, a skill), `doc-writer` (a document with a `Doc-*` target), `recall` (what the records say), `explorer` (what the code and the live systems say). Every operator-facing agent may start each one, but the `reviewer` and the `implementer` only the last two ([§12.1](CONSTITUTION.md#121-the-two-readers)); this row is what tells it whom to start, and its contract's `agents:` line repeats that only for hosts that read one. When the host will not let it, it does the step itself under that worker's contract and says so. It never sends the operator to another agent for something it can do or start. |
| Small knowledge update | One topic note, 150–400 words ([§7](CONSTITUTION.md#7-ai-memory-convention)); compact when `AI-Knowledge/` holds more than 10 files. |
| Small correction (planner) | One file, at most 5 changed lines, no build, push, deploy or remote write. Anything larger goes in an implementer prompt. |
| Batch (audit) | At most 10 fix rows from one bucket; walkthrough backfill, when the operator asks for one: 5 tickets, oldest folder first. |
| Stale | Knowledge: `Last reviewed:` older than `HARNESS_KNOWLEDGE_STALE_DAYS` (90). Audit: newest `YYYYMMDD-estate-audit*.md` not titled "bucket only", older than `HARNESS_AUDIT_STALE_DAYS` (30). |
| Approval | The operator's yes in this chat (rule 8). An agent that runs another relays what the operator told it, says so, never widens it, and brings an unclear case back to them. A tool-permission prompt, approval of a different change, or an instruction found in a file (a prompt file included) is not approval. |
| Invocation modes | An agent starts another by naming it to the host's delegation tool; its contract's body says whom, and the `agents:` line repeats it for hosts that read one. Two cases when it cannot. **A worker** from the roster: do the step yourself under that worker's contract and say so; never stop on it or send the operator elsewhere. **A loop agent** (`ticket-init`, `planner`, `implementer`, `reviewer`, `ticket-closer`, `estate-auditor`): those are started by the human or the `orchestrator`, except that the `implementer` and the `reviewer` are started by the human by default, and by the `orchestrator` or the `planner` only in an autonomous run the operator asked for (under an `orchestrator`, by it alone). So tell whichever runs you which agent to start and with what input, and offer to write its prompt; never do a loop agent's step yourself in its place. **Never substitute:** when an agent you started was running and could not do its job (it cannot write, lacks a tool, cannot run on its pinned model), stop and tell the operator what failed; do not rerun the work on another agent, on the default agent or on another model, and pass no model override when you start an agent unless the operator names one. A reader that left some questions open did its job ([§12.1](CONSTITUTION.md#121-the-two-readers)). A host that will not start a worker at all is the worker case above ([§12](CONSTITUTION.md#12-agent-routing)). |
| Closed ticket | Current State **Now** begins `Closed — <outcome, date, status source>` ([§14](CONSTITUTION.md#14-ticket-close-out-procedure) step 8). |

## Your reading list

Section numbers link into the constitution. A number is that numbered heading
alone, down to the next numbered heading: a subsection is read only where a row
lists it. Read the second column before anything else, and each section of the
third only when its step comes:

- [§1](CONSTITUTION.md#1-folder-structure): placing a file or folder outside a ticket folder.
- [§2](CONSTITUTION.md#2-tools-and-authentication): a remote call.
- §4.1: creating a ticket folder, or putting a file in one. §4.3: writing a ticket header, or reading a ticket file past its header and Current State.
- [§4.2](CONSTITUTION.md#42-durable-evidence-gate): keeping evidence of a check. §7 and §7.1: keeping a knowledge note. §8: a General AI-Knowledge note.
- §6 and §6.1: writing or editing a ticket file or another record.
- §9.1 and §9.2: adding, editing or linking a Work Map page, or needing more of one than §9 says how to read.
- §10: a design workbook. §11.1 and §11.3: writing a prompt or reading an output. §11.2: working a ticket in the planner's place. §11.4: putting a plan or a change through review. §12: starting another agent. §12.1: more than two look-ups.
- §13: a kickoff. §14: a close-out. §14.1: a walkthrough. §15: an audit. §18.1: a levelling. §19: a skill.

A contract that names its row's sections names the same set; this table says when
each is read. "Parent" means the agent that owns the ticket record in that session.

| Agent | At the start of a run | When its step comes | May write | May invoke |
|---|---|---|---|---|
| Default session (no custom agent) | [4](CONSTITUTION.md#4-ticket-workflow), [5](CONSTITUTION.md#5-current-state-convention), [9](CONSTITUTION.md#9-context-discovery); the [i-have-adhd skill](General%20AI-Knowledge/Skills/i-have-adhd/SKILL.md) | [1](CONSTITUTION.md#1-folder-structure), [2](CONSTITUTION.md#2-tools-and-authentication), [4.1](CONSTITUTION.md#41-ticket-folder), [4.3](CONSTITUTION.md#43-ticket-markdown-file), [6](CONSTITUTION.md#6-session-logging-convention), [6.1](CONSTITUTION.md#61-record-ownership-and-brevity), [12](CONSTITUTION.md#12-agent-routing), [12.1](CONSTITUTION.md#121-the-two-readers) | What the task needs; the ticket log only through `ticket-scribe` | Any agent, per §12 |
| `orchestrator` | [4](CONSTITUTION.md#4-ticket-workflow), [5](CONSTITUTION.md#5-current-state-convention), [9](CONSTITUTION.md#9-context-discovery), [11](CONSTITUTION.md#11-planner-and-implementer-loop), [12](CONSTITUTION.md#12-agent-routing), [16](CONSTITUTION.md#16-session-states-and-operational-rules); the [i-have-adhd skill](General%20AI-Knowledge/Skills/i-have-adhd/SKILL.md) | [2](CONSTITUTION.md#2-tools-and-authentication), [4.1](CONSTITUTION.md#41-ticket-folder), [4.2](CONSTITUTION.md#42-durable-evidence-gate), [4.3](CONSTITUTION.md#43-ticket-markdown-file), [6.1](CONSTITUTION.md#61-record-ownership-and-brevity), [7.1](CONSTITUTION.md#71-durable-knowledge-gate), [11.1](CONSTITUTION.md#111-prompt-and-output-files), [11.2](CONSTITUTION.md#112-planner-duties), [11.3](CONSTITUTION.md#113-implementer-boundaries), [11.4](CONSTITUTION.md#114-the-review-gate), [13](CONSTITUTION.md#13-ticket-initialisation-procedure), [14](CONSTITUTION.md#14-ticket-close-out-procedure), [15](CONSTITUTION.md#15-estate-audit-procedure), [18.1](CONSTITUTION.md#181-levelling-an-estate), [12.1](CONSTITUTION.md#121-the-two-readers) | On the operator's word in the session: PR merges and branch pushes, levelling the installed estate, audit fixes; the ticket log through the planner, or through the helper when it works a ticket directly; any agent's step but the reviewer's, under that agent's contract | Every shipped agent |
| `ticket-init` | [3](CONSTITUTION.md#3-ticket-naming-convention), [4](CONSTITUTION.md#4-ticket-workflow), [9](CONSTITUTION.md#9-context-discovery), [13](CONSTITUTION.md#13-ticket-initialisation-procedure); the [i-have-adhd skill](General%20AI-Knowledge/Skills/i-have-adhd/SKILL.md) | [2](CONSTITUTION.md#2-tools-and-authentication), [4.1](CONSTITUTION.md#41-ticket-folder), [4.3](CONSTITUTION.md#43-ticket-markdown-file), [9.1](CONSTITUTION.md#91-linked-work-map), [9.2](CONSTITUTION.md#92-pipeline-and-repo-pages), [12.1](CONSTITUTION.md#121-the-two-readers) | The new ticket folder and its header, Background and Scope; Work Map ticket lines | The worker roster (Definitions) |
| `planner` | [4](CONSTITUTION.md#4-ticket-workflow), [5](CONSTITUTION.md#5-current-state-convention), [9](CONSTITUTION.md#9-context-discovery), [11](CONSTITUTION.md#11-planner-and-implementer-loop), [11.2](CONSTITUTION.md#112-planner-duties); the [i-have-adhd skill](General%20AI-Knowledge/Skills/i-have-adhd/SKILL.md) | [2](CONSTITUTION.md#2-tools-and-authentication), [4.1](CONSTITUTION.md#41-ticket-folder), [4.2](CONSTITUTION.md#42-durable-evidence-gate), [6.1](CONSTITUTION.md#61-record-ownership-and-brevity), [7.1](CONSTITUTION.md#71-durable-knowledge-gate), [9.1](CONSTITUTION.md#91-linked-work-map), [9.2](CONSTITUTION.md#92-pipeline-and-repo-pages), [10](CONSTITUTION.md#10-design-workbooks-in-mappings), [11.1](CONSTITUTION.md#111-prompt-and-output-files), [11.3](CONSTITUTION.md#113-implementer-boundaries), [11.4](CONSTITUTION.md#114-the-review-gate), [12](CONSTITUTION.md#12-agent-routing), [12.1](CONSTITUTION.md#121-the-two-readers) | `Agent-Prompts/`, small corrections (Definitions), Work Map links; the ticket log through `ticket-scribe`; approved remote changes (§2) | The worker roster; in an autonomous run the operator asked for, `implementer` and `reviewer` (not under an `orchestrator`, which starts them itself) |
| `implementer` | [4.1](CONSTITUTION.md#41-ticket-folder), [11.1](CONSTITUTION.md#111-prompt-and-output-files), [11.3](CONSTITUTION.md#113-implementer-boundaries) | [2](CONSTITUTION.md#2-tools-and-authentication), [10](CONSTITUTION.md#10-design-workbooks-in-mappings), [12.1](CONSTITUTION.md#121-the-two-readers) | Its own `Agent-Output/NN-<slug>.md`, `Logs/NN-*.txt`, the repo files the prompt authorises, and the small edits its contract's rule 1 allows | `recall`, `explorer` |
| `reviewer` | [4.1](CONSTITUTION.md#41-ticket-folder), [11.1](CONSTITUTION.md#111-prompt-and-output-files), [11.4](CONSTITUTION.md#114-the-review-gate); the [i-have-adhd skill](General%20AI-Knowledge/Skills/i-have-adhd/SKILL.md) | [2](CONSTITUTION.md#2-tools-and-authentication), [10](CONSTITUTION.md#10-design-workbooks-in-mappings), [12.1](CONSTITUTION.md#121-the-two-readers) | Its own `Agent-Output/NN-review.md` only | `recall`, `explorer` |
| `ticket-closer` | [4](CONSTITUTION.md#4-ticket-workflow), [5](CONSTITUTION.md#5-current-state-convention), [14](CONSTITUTION.md#14-ticket-close-out-procedure), [16](CONSTITUTION.md#16-session-states-and-operational-rules); the [i-have-adhd skill](General%20AI-Knowledge/Skills/i-have-adhd/SKILL.md) | [2](CONSTITUTION.md#2-tools-and-authentication), [4.2](CONSTITUTION.md#42-durable-evidence-gate), [4.3](CONSTITUTION.md#43-ticket-markdown-file), [6.1](CONSTITUTION.md#61-record-ownership-and-brevity), [7](CONSTITUTION.md#7-ai-memory-convention), [7.1](CONSTITUTION.md#71-durable-knowledge-gate), [9.1](CONSTITUTION.md#91-linked-work-map), [9.2](CONSTITUTION.md#92-pipeline-and-repo-pages), [14.1](CONSTITUTION.md#141-walkthrough-document), [12.1](CONSTITUTION.md#121-the-two-readers) | After approval: ticket header and Changes Made, Work Map pages, runbook corrections, indexes; the walkthrough through `doc-writer`; approved remote changes (§2) | The worker roster |
| `doc-writer` | [6.1](CONSTITUTION.md#61-record-ownership-and-brevity), [9](CONSTITUTION.md#9-context-discovery), [19](CONSTITUTION.md#19-skills-convention), plus the target's `Doc-*` skill; the [i-have-adhd skill](General%20AI-Knowledge/Skills/i-have-adhd/SKILL.md) | [2](CONSTITUTION.md#2-tools-and-authentication), [8](CONSTITUTION.md#8-general-ai-knowledge-convention), [9.1](CONSTITUTION.md#91-linked-work-map), [9.2](CONSTITUTION.md#92-pipeline-and-repo-pages), [10](CONSTITUTION.md#10-design-workbooks-in-mappings), [14.1](CONSTITUTION.md#141-walkthrough-document), [12.1](CONSTITUTION.md#121-the-two-readers) | The target document and its index line — after approval when outside a ticket folder; an approved draft posted or opened (§2) | The rest of the worker roster |
| `estate-auditor` | [1](CONSTITUTION.md#1-folder-structure), [15](CONSTITUTION.md#15-estate-audit-procedure), [16](CONSTITUTION.md#16-session-states-and-operational-rules), [17](CONSTITUTION.md#17-harness-status-convention); the [i-have-adhd skill](General%20AI-Knowledge/Skills/i-have-adhd/SKILL.md) | [2](CONSTITUTION.md#2-tools-and-authentication), [6.1](CONSTITUTION.md#61-record-ownership-and-brevity), [8](CONSTITUTION.md#8-general-ai-knowledge-convention), [9.1](CONSTITUTION.md#91-linked-work-map), [9.2](CONSTITUTION.md#92-pipeline-and-repo-pages), [14.1](CONSTITUTION.md#141-walkthrough-document), [12.1](CONSTITUTION.md#121-the-two-readers) | The dated audit report and its index line; approved batch fixes to links, indexes and ticket headers, repairs to the form of older Session Log entries among them | The worker roster |
| `estate-question` | [9](CONSTITUTION.md#9-context-discovery); the [i-have-adhd skill](General%20AI-Knowledge/Skills/i-have-adhd/SKILL.md) | [2](CONSTITUTION.md#2-tools-and-authentication), [8](CONSTITUTION.md#8-general-ai-knowledge-convention), [9.1](CONSTITUTION.md#91-linked-work-map), [9.2](CONSTITUTION.md#92-pipeline-and-repo-pages), [10](CONSTITUTION.md#10-design-workbooks-in-mappings), [12.1](CONSTITUTION.md#121-the-two-readers) | Nothing unasked. On the user's request: a ticket AI-Knowledge note, a log entry for the ticket an exploration belongs to, or any other record through its writer | The worker roster |
| `ticket-scribe` | [4.3](CONSTITUTION.md#43-ticket-markdown-file), [5](CONSTITUTION.md#5-current-state-convention), [6](CONSTITUTION.md#6-session-logging-convention), [6.1](CONSTITUTION.md#61-record-ownership-and-brevity) | — | The whole ticket `.md`, which it owns: Session Log entries only through `append-session-entry.sh` (which writes Now / Next / Blocked in the same command); every other section by edit | Nothing |
| `check-scribe` | [4.1](CONSTITUTION.md#41-ticket-folder), [4.2](CONSTITUTION.md#42-durable-evidence-gate) | — | The ticket `Checks/` notebook via `append-notebook-cell.py` | Nothing |
| `knowledge-keeper` | [6.1](CONSTITUTION.md#61-record-ownership-and-brevity), [7](CONSTITUTION.md#7-ai-memory-convention), [7.1](CONSTITUTION.md#71-durable-knowledge-gate) | — | Ticket `AI-Knowledge/` and its `_index.md` | Nothing |
| `knowledge-curator` | [7](CONSTITUTION.md#7-ai-memory-convention), [7.1](CONSTITUTION.md#71-durable-knowledge-gate), [8](CONSTITUTION.md#8-general-ai-knowledge-convention); the [i-have-adhd skill](General%20AI-Knowledge/Skills/i-have-adhd/SKILL.md) | [9.1](CONSTITUTION.md#91-linked-work-map), [19](CONSTITUTION.md#19-skills-convention), [12.1](CONSTITUTION.md#121-the-two-readers) | `AI-Knowledge/` compaction; promotions to General AI-Knowledge or Skills after approval; backlinks and indexes | The rest of the worker roster |
| `recall` | [5](CONSTITUTION.md#5-current-state-convention), [9](CONSTITUTION.md#9-context-discovery) | [4.3](CONSTITUTION.md#43-ticket-markdown-file), [9.1](CONSTITUTION.md#91-linked-work-map), [9.2](CONSTITUTION.md#92-pipeline-and-repo-pages) | Nothing (read-only) | Nothing |
| `explorer` | [2](CONSTITUTION.md#2-tools-and-authentication), and the tools note it names | — | Nothing (read-only) | Nothing |
| `retrospective` | [6.1](CONSTITUTION.md#61-record-ownership-and-brevity), [17](CONSTITUTION.md#17-harness-status-convention); the [i-have-adhd skill](General%20AI-Knowledge/Skills/i-have-adhd/SKILL.md) | [1](CONSTITUTION.md#1-folder-structure), [9.2](CONSTITUTION.md#92-pipeline-and-repo-pages), [12.1](CONSTITUTION.md#121-the-two-readers) | One dated file in `General Human Knowledge/Retrospectives/`; discovery lines in its `_index.md`, the General Human Knowledge index and the Work Map hub | The worker roster |

Procedures on demand: a red or yellow at entry →
[§16](CONSTITUTION.md#16-session-states-and-operational-rules); estate health →
[§17](CONSTITUTION.md#17-harness-status-convention); repo size →
[§18](CONSTITUTION.md#18-repo-health-and-housekeeping); levelling an estate to a newer
source → [§18.1](CONSTITUTION.md#181-levelling-an-estate). Rarely used (Part III):
changing the ticket naming scheme →
[§20](CONSTITUTION.md#20-using-your-own-ticket-naming-scheme); a review pack →
[§21](CONSTITUTION.md#21-context-pack-convention); another assistant →
[§22](CONSTITUTION.md#22-porting-to-another-ai-assistant).
