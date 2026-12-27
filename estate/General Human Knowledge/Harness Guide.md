# Harness Guide

<!-- harness-upgrade: preserve-user-content -->

How the harness keeps records connected, what runs by itself, what you start,
and which model profile suits which agent. Rules live in the
[constitution](../CONSTITUTION.md); this guide is the operator's map of them.
Entry points: [Work Map](../General%20AI-Knowledge/Work%20Map/_index.md),
[General AI-Knowledge](../General%20AI-Knowledge/_index.md) and
[General Human Knowledge](_index.md).

## How the graph is maintained

The graph is plain relative Markdown links. No plugin, database or agent holds
it; the files do.

- A repo or pipeline page under `Work Map/Repos/` or `Work Map/Pipelines/` links
  its tickets, runbooks and reusable notes. The map root links each page in its
  Repositories and Pipelines tables. A pipeline page is the one home of that
  pipeline's facts (CONSTITUTION §9.2); a repo card is routing only. The home,
  `Pipelines/<pipeline>.md`, holds what the pipeline is; its dependency
  chain, its deploy and validate values, its dated run observations and any
  other page it needs are sibling pages in the folder `Pipelines/<pipeline>_PAGES/`.
  No page has a size limit. A page written before that
  layout still works, and "Split the `<pipeline>` pipeline page" asks `doc-writer`
  to move its long sections into siblings with no fact changed.
- The parent agent (the session you are talking to) updates the affected page
  and the map root when work first establishes a relationship, and adds up to
  three useful reverse links under the ticket's Context header.
- On creating, moving or renaming a note or runbook, the parent updates the
  matching general root index. Promotion leaves a valid tombstone in the ticket
  index.
- `ticket-scribe` validates the links it is given and asks the parent to repair
  gaps; it does not rebuild the broad map. It writes each Session Log entry with
  `_harness/scripts/append-session-entry.sh`, which reads the clock and places the
  entry at the bottom, so no parent hands it a timestamp (CONSTITUTION §6). The
  same command links every prompt, output and review file the ticket holds under
  its Iterations section, and refreshes the generated `## Ticket files` list that
  links every other file in the ticket folder (notebooks, scripts, SQL, and the
  git-ignored `Logs/` and `Dump/`), so none is left where the record cannot reach
  it. The same write gives an older ticket's header the template's pointer line,
  linking `AGENTS.md` and `CONSTITUTION.md`. Knowledge notes are reached one way, through the ticket's knowledge index,
  whose every line links its note. A link is navigation, not evidence.
  `check-work-map.py` says how many ticket files are reachable; after an upgrade,
  `_harness/scripts/backfill-ticket-files.sh --dry-run` lists the older tickets to
  bring up to this shape (CONSTITUTION §6, §6.1).
  `ticket-init` needs the new ticket's
  page entries linked before its final scribe step. `knowledge-curator` repairs
  backlinks and root indexes after renames and promotion. `doc-writer` registers a
  new runbook in its index. `ticket-closer` updates the affected Work Map pages
  at close-out, and `estate-auditor` repairs drift in approved batches.

The map is partial by design. A missing entry is not evidence of no related
work: fall back to a scoped search of ticket headers and knowledge indexes.

## Checking the graph

```
python3 _harness/scripts/check-work-map.py            # human-readable notes
python3 _harness/scripts/check-work-map.py --json     # counts and findings
python3 _harness/scripts/check-work-map.py --strict   # exit 1 on findings; manual use only
python3 _harness/scripts/check-work-map.py --history  # older-entry link notes per ticket, for an audit
```

It also notes a repo skill its repo card does not link (`REPO_SKILL_UNLINKED`) and a pipeline skill no
pipeline page links (`PIPELINE_SKILL_UNLINKED`). It measures no page.

Its notes also cover the `repos` / `pipelines` frontmatter (CONSTITUTION §9.2): a document of a kind that
should carry `repos` but does not (`FRONTMATTER_MISSING`), a value with no repo card or pipeline page
(`UNKNOWN_REPO`, `UNKNOWN_PIPELINE`), a ticket whose `repos` differs from its Repos list or a page that does
not list itself (`FRONTMATTER_MISMATCH`), and a block it cannot read or a YAML comment
(`FRONTMATTER_MALFORMED`, `FRONTMATTER_COMMENT`). All are warnings.

It also notes links outside the estate that are not masked (CONSTITUTION §6.1, "Links"): a web
address left in prose (`BARE_URL`, an autolink included) and a pull request named by number without a
link (`UNLINKED_PR`), one note per file with a count. Code, frontmatter and earlier audits are
ignored. The same two in older Session Log entries are one note for the whole estate with counts
(`OLDER_ENTRY_LINKS`), so a long history does not fill every session start; `--history` lists them per
ticket for an audit, and each is repaired as CONSTITUTION §6 says. Tracker keys, comments, wiki pages and DAG runs are not
matched; the writing agents link them when they found the address, and leave the plain name when
they did not.

The helper is warning-only and read-only; the default root is its own estate.
It observes encoded relative links, reference definitions, file-index entries
and promotion links, which initialized tickets are reachable from a map entity
page, orphaned General AI-Knowledge or Human Knowledge notes, and gaps in what
it could read. It excludes `Logs`, `Dump`, notebooks and templates, and counts
uninitialized tickets explicitly. It does not judge whether a fact is true, and
it does not establish lineage or anything about cloud state. Its docstring lists
the Markdown it does not parse. Run it after a batch of link changes; links to
files outside the estate and uninitialized tickets are reported, not forced
clean. `--strict` is never wired into a hook.

## What runs automatically, and what you start

Mechanical hooks (see `_harness/hooks/hooks.example.json`):

| Event | Action |
|---|---|
| `sessionStart` | Ticket validator and a separate work-map observer command (navigation notes only; the validator command is unchanged) |
| `postToolUse` | Auto-commit of records, only while the hook is active and the estate key is set |
| `sessionEnd` | Validator plus a best-effort commit |

Agent contracts are instructions followed by the session that invokes them, not
a scheduler. Hooks do not launch custom agents. The parent assistant is
instructed to invoke the specialists below when their conditions apply; this
depends on the assistant following the contract, not a guaranteed background job.

| Start it | Agent |
|---|---|
| You, directly | `orchestrator`, `ticket-init`, `planner`, `implementer`, `reviewer`, `ticket-closer`, `estate-auditor`, `estate-question`, `knowledge-curator`, `retrospective` |
| Any operator-facing agent, as a worker (`AGENTS.md` Definitions: Worker roster), on requested curation or a skill | `knowledge-curator` |
| The `orchestrator`, when you run one | It starts `ticket-init`, `planner`, `ticket-closer` and `estate-auditor` in your place, and the `implementer` and the `reviewer` only in an autonomous run you asked for |
| You, or any agent but the two readers themselves and the three scribes (CONSTITUTION §12.1) | `recall` (read-only; what the records say: a ticket, a topic or a question; the `planner` asks it before every plan) and `explorer` (read-only; what the code and the live systems say; several at once) |
| You, on a plan before build and a change before its PR; in an autonomous run you asked for, the `planner` (the `orchestrator` when you run one) | `reviewer` |
| You, on a planner prompt; in an autonomous run you asked for, the `planner` (the `orchestrator` when you run one) | `implementer` |
| The parent, when ticket work completes | `ticket-scribe` |
| The parent, for a named valuable learning only | `knowledge-keeper` |
| The parent, for qualified evidence only | `check-scribe` |
| You, or any operator-facing agent as a worker (Worker roster), on a requested document | `doc-writer` (targets: the `Doc-*` skills) |

The build loop (CONSTITUTION §11): start a `planner` session on the ticket. It
asks once whether you want to work by hand or have it run the ticket
autonomously, plans the whole ticket, keeps that plan in the ticket, and writes
`Agent-Prompts/NN-<slug>.md`, one prompt at a time: a few for a ticket, each written
after the last one's output is checked and running to the
next point that needs you, a review or an external wait.

- **By hand (the default).** You start an `implementer` session on the prompt; it
  writes `Agent-Output/NN-<slug>.md` and stops. You return to the planner, which
  verifies the output and writes the next prompt. The planner tells you when the
  `reviewer` is due and with what; you start it, or decline. The implementer
  leaves its changes uncommitted, so they stay in your editor's source-control
  view: stage what you have looked at, if you want that mark (nothing waits on
  it). A file you staged and it then edits shows in both lists: staged is what
  you have seen, unstaged is what is new since. It saves a snapshot at the end of each prompt and writes how to restore
  it. It commits when you say "commit", or "commit as you go". When the ticket is up to date
  the planner suggests a new session: a long one pays for its whole history at every step.
- **Autonomous (only when you say so).** The planner starts the implementer and
  the reviewer itself and runs to the end, committing as it goes: every step of
  the plan it showed you, the pull request and tracker updates included. It
  ends with the pull request green and ready; say "and merge" if you want it
  merged too. Name a stop if you want one ("show me the
  reviewer's findings before going on"). It asks for the sign-ins it will need at the start, while you are there. Without a stop from you it still stops at a prompt only you can answer (an MFA code, a passphrase),
  at a check that stays red after it has put right what its change broke, at a
  finding from a review of the pull request, and at a step the plan did not hold. Say "by hand from here" at any point to
  switch back.

The implementer never writes the ticket log, and starts no agent but the two readers
(`recall` and `explorer`); the planner owns the record. It gets past small blockers by itself (a wrong branch name in the
prompt, a missing dependency, a small edit the change cannot work without) and
lists each one under `Self-fixes` in its output; design and scope questions come
back. The `reviewer` (CONSTITUTION §11.4) writes `Agent-Output/NN-review.md`, and
a blocking finding stops the loop until the reviewer passes the fix or you unblock
it. If an agent cannot do its job (it cannot write, its model is not available),
whoever started it stops and tells you; it never reruns the work on another agent
or a more expensive model. Finish with `ticket-closer`
(CONSTITUTION §14), which asks before writing outside the ticket folder. An
`orchestrator` session can run this whole loop for you: it carries every
hand-off (by hand it tells you which agent to start; in an autonomous run it
starts them), waits on CI through your host's PR notifications, and
brings you only what needs you. It approves, merges or pushes only on your
word in that session (below); without it, it asks you.

**Looking things up.** Whichever agent you talk to sends its reading to two cheap,
read-only agents whose context is thrown away (CONSTITUTION §12.1): `recall` for what
your records say, `explorer` for what the code and the live systems say. What you will
see: first a request to sign in, when a live check needs it, so that the agents it
starts do not each ask you; then several of them started at once; then an answer with
the command or the line behind each fact. They change nothing. All of it is a default:
say "look yourself", "use one explorer" or "start no agents" and it holds for that
session. An estate brought up from an older release needs its merges done first
([INSTALL-INSTRUCTIONS](../INSTALL-INSTRUCTIONS.md), Upgrade).

**Tests and review comments.** Each repository's own rules decide its testing:
write them in its contributor file or its runbook (Repo Workflows), and the
agents follow them there and nowhere else. Where a repository states none, the
agents run the checks that already exist and write no new test unless you ask;
they may suggest one in a line. After a pull request opens they watch its checks
and its review comments. A check their change broke they fix. A review finding,
from an automated reviewer or a person, they explain to you with the smallest fix
proposed, or the reason it can be left alone, and they fix nothing until you say.

Which constitution sections each agent reads: the reading list in
[AGENTS.md](../AGENTS.md#your-reading-list).

All of them can be called by a human. Retention is gated: non-ticket work
invokes neither scribe nor keeper, and zero capture is the expected result.
Prose cannot guarantee judgement; the checker's warnings are observations and
never block.

## Model profile

Optional and operator-chosen. The public template keeps its placeholder pins,
which the installer asks you to set; a tier is a capability guide, not a price
guarantee, and the installer's "SONNET-CLASS" label is historical, so it accepts
an Opus profile too.

| Agents | Profile |
|---|---|
| `check-scribe`, `knowledge-keeper`, `recall`, `explorer`, `ticket-scribe` | a Sonnet-class model |
| `ticket-init`, `planner`, `ticket-closer`, `doc-writer`, `estate-auditor`, `estate-question`, `knowledge-curator`, `retrospective` | an Opus-class model |
| `orchestrator` | the strongest model available: an Opus- or Fable-class model |
| `reviewer` | a strong model from a different vendor than the planner's, so the two do not share blind spots. The installer gives it the same pin as the row above; change the `model:` line in `_agents/reviewer.agent.md` by hand and re-run `deploy-agents.sh` |
| `implementer` | the cheapest long-context model that follows a prompt and gets past small blockers (it decides no design or scope) |

**A cost-first profile.** On the maintainer's own tickets (an observation, not a
measurement) the planner and the reviewer are where most of the spend goes,
through how often they run more than how hard they think.
What cuts it, in order: fewer rounds (the planner plans the ticket once and writes
a few large prompts; the implementer does not come back for small things); a new
planner session whenever the ticket is up to date, and look-ups sent to `recall` and
`explorer`, because every step of a session pays again for all it has read; running
the reviewer when you choose to, which by hand is your call; and the strongest
model on the `planner` only, with the `reviewer` on another vendor's model and
every other agent on a cheaper one. Try a cheaper model on real tickets and
compare two numbers per ticket, credits used and prompts needed, before deciding.

**Which form to write.** It depends on the harness, and a pin in the wrong form can
fall back to the session model without saying so. In the Copilot harness, write the
runtime model ID that completion inserts when you type `model:` in an agent file. In
the Local harness (deprecated), write the picker's display name, `<model name> (copilot)`.
"Host compatibility" below has the check that shows a pin took effect.

The tiers were applied on the maintainer's live setup. That does not guarantee
the same models exist on other accounts.

**Effort.** Each contract also carries a `reasoning-effort:` line: how hard its
model thinks before it answers. The `planner` and the `reviewer` ship at `high`,
because a mistake there multiplies downstream; every other agent ships at
`medium`; none ships at `low`. Change the line in a contract like a model pin and
re-run `deploy-agents.sh`; an upgrade keeps your value. The values a host accepts
depend on the model. Effort is not the main cost lever: fewer rounds between the
planner and the implementer, and a cheaper model on the agents that do not decide,
save more ("Host compatibility" below says what is verified).

## Your word, and the orchestrator

An approval is your yes in the chat (`AGENTS.md` rule 8). Say it for one action,
or once for a kind of action ("merge when the checks are green", "commit as you
go", "run this ticket autonomously") and it holds for the rest of that session.
Nothing you say about how agents should work is written to a file. Agents
propose a fix and make it when you say so; your word overrides any rule or
default. A walkthrough for a closed ticket is written when you ask for one
("close it, with a walkthrough"); the closer's plan says when none is planned.

The `orchestrator` (CONSTITUTION §12) runs a ticket end to end. It asks you once,
at the start, whether to run by hand or autonomously, and where to stop. By hand
is the default there too: it tells you which agent to start, and you approve
everything. When you ask it to, it also levels your installed estate after a
merge to the harness source (CONSTITUTION §18.1, the `Estate-Levelling` skill):
your estate's custom files trump the source, and each merge is shown to you as a
diff and written only after your yes.

## Host compatibility

The contracts are plain Markdown with a small frontmatter, and a host may ignore a
frontmatter line without saying so. That has bitten twice: a line that stopped
agents starting each other, and a tool list that cut agents off from MCP servers.
This section says, field by field, what is known and how you check the rest on
your own host in one line. "Read" means read in the vendor's documentation on the
date given; "witnessed" means seen working on a live host; "not verified" means
neither.

**The Copilot harness is the one to target.** VS Code's documentation says the Local
harness is deprecated and will be removed in February 2027 (read 2026-11-13 in the
[custom agent file reference](https://code.visualstudio.com/docs/agents/reference/custom-agent-file-reference), page dated 2026-11-11). Wherever these documents say what
a host does, the Copilot harness is meant unless the Local one is named.

| Contract line or setting | Copilot harness | Check on your host |
|---|---|---|
| `model:` | Read: takes the runtime model ID that completion inserts, not the Local harness's display name; a list is allowed and the first available model is used. What an unrecognised value does is not stated; in the Local harness a wrong form fell back silently (witnessed). **With the session model on Auto the pin does nothing**: a subagent then "always" runs on the model Auto chose (read 2026-12-27, Copilot CLI reference, linked below), so the cheap agents are not cheap. Choose a model for the session where the picker offers one. | Start the agent and ask: "Which model are you running on?" Compare with the pin. Do it once per tier after an install or upgrade. |
| `reasoning-effort:` | Read (2026-11-29, [custom agent file reference](https://code.visualstudio.com/docs/agents/reference/custom-agent-file-reference)): "Initial reasoning effort for the selected model, when supported"; the supported values depend on the model, and you can still change the effort in the model picker. The cloud agent's reference does not list the field. What a host does with a value its model does not support is not stated. Not verified on a live host. | Start the planner and look at the effort the model picker shows for it; compare with the contract's line. |
| No `tools:` line | Not verified. The documentation states "omitted means the enabled tools" for the Local harness only; for the Copilot harness it says `*` selects all tools and `<server name>/*` one server's. | Ask any agent: "List your tools, MCP servers included." If a configured server is missing, add `tools: ['*']` to that contract in your estate and re-run `deploy-agents.sh`. |
| `agents:` | Read: not accepted; the Copilot harness delegates through its own task tool. The lines are kept because they are harmless there, and they bind in the Local harness until it is removed. The Claude Code translation in `INSTALL-INSTRUCTIONS.md` reads a list only for a contract that carries a `tools:` line naming `agent`, and no shipped contract carries a `tools:` line, so it does not read them today. Whom to start is said in `AGENTS.md` (Definitions: Worker roster) and in each agent's `description`, which is what the task tool reads. | Ask the planner: "Start `recall` on this ticket." It should start it, not answer for it. |
| `disable-model-invocation: true` (orchestrator only) | Read: stops other agents starting that agent; default `false`. Nothing overrides it in the Copilot harness. | None needed: no agent should start the orchestrator. |
| `user-invocable: true` | Read: the agent appears in the agents dropdown, in both harnesses; default `true`. | The sixteen agents are in the picker. |
| Deploy directory | Read: user-level agents are read from `~/.copilot/agents`, which is where `deploy-agents.sh` writes. The Local harness keeps its own in VS Code profile storage. | `harness-status.sh` fails with the fix when a contract is missing there or differs. |
| A subagent starting its own subagents | Works, on the maintainer's word (2026-12-27), and read the same day: the [Copilot CLI reference](https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-command-reference) describes "Subagents that spawn their own nested subagents" and, under "Subagent limits", two limits: agents nested at most 6 deep, and a number running at once over the whole session that depends on the plan (2 on Free and Education, 4 on Pro and Pro+, 8 on Max, 16 on Business, 32 on Enterprise and usage-based billing). Over the second, a start is refused until a running agent finishes (CONSTITUTION §12.1 says what an agent then does). `subagents.maxConcurrency` and `subagents.maxDepth` change them, on usage-based billing only. The same page's list of environment variables gives other defaults, with no plan named: `COPILOT_SUBAGENT_MAX_DEPTH` (4) and `COPILOT_SUBAGENT_MAX_CONCURRENT` (32); so nesting may stop at 4. `chat.subagents.allowInvocationsFromSubagents` (off by default, depth at most 5) belongs to the Local harness. | Ask the orchestrator to run the planner and have it start `recall`. If it cannot, the planner does the step itself and says so (`AGENTS.md` Definitions: Invocation modes). |
| Hooks (`.github/hooks/harness.json`) | Witnessed: `sessionStart`, `postToolUse` and `sessionEnd` fired with the shipped file on the Copilot agent host in VS Code (2026-11-11) and on its Copilot CLI harness on Windows (`INSTALL-INSTRUCTIONS.md`). Read: the harness loads `.github/hooks/*.json` and names those three events among its own; hooks are in preview there. The shipped entries use `bash` and `powershell` keys; the documentation's example uses `command`. | Open a session: the validator's `OK:` or `FAIL:` line is its first output. Write a file: `git log -1` shows an `auto-write` commit. |
| Asking you a question | Read: no tool is named for it. The contracts say "ask the user" and never name a host tool; an agent uses the host's question tool when it has one and the chat when it does not. | None needed. |

Sources, all read 2026-11-13: [custom agent file reference](https://code.visualstudio.com/docs/agents/reference/custom-agent-file-reference), [subagents](https://code.visualstudio.com/docs/agents/run/subagents), [agent hooks](https://code.visualstudio.com/docs/agent-customization/hooks).
Nothing in this table was tested on a live Copilot harness for this release except
the hooks row and the row on nested subagents; run the checks once on yours.

Hosts also differ in whether one agent can start another. An agent that cannot start
the agent a step needs hands that step back (`AGENTS.md` Definitions: Invocation
modes).

| Host | What was found |
|---|---|
| VS Code agents, Local harness (deprecated, removal February 2027) | Naming an agent in another agent's `agents:` list overrides its `disable-model-invocation: true`; the listing agent needs the `agent` tool. A subagent cannot start further subagents unless `chat.subagents.allowInvocationsFromSubagents` is on (off by default; nesting depth at most 5). **Turn it on**: every operator-facing agent lists the worker roster, and an agent started by another (the planner under the orchestrator, `doc-writer` under the closer) can start its workers only with this setting; without it that agent does the worker's step itself. Read in the VS Code docs on 2026-10-29: [subagents](https://code.visualstudio.com/docs/agents/run/subagents), [custom agent file reference](https://code.visualstudio.com/docs/agents/reference/custom-agent-file-reference). |
| VS Code agents, Copilot harness; Copilot CLI and cloud agent | They do not accept the `agents:` field and delegate through their own task tool. `disable-model-invocation: true` is documented as stopping other agents starting that agent. Nested agents work: see the table above. |
| Claude Code | `user-invocable` and `disable-model-invocation` have no equivalent (`INSTALL-INSTRUCTIONS.md`, "Running the estate with Claude Code"). On one seat, a subagent started a further subagent of its own (2026-10-29). |

## What each agent can reach

- **CLIs need nothing.** Any agent that can run a command can run every CLI on your path
  (`aws`, `gh`, `snow`, `dbt`, and the rest). All sixteen agents can run commands.
- **No `tools:` line means every tool.** A contract without that line gets whatever the session
  has enabled: the built-in tools, every configured MCP server and every extension tool. No
  shipped contract carries a `tools:` line, so a server you add reaches every agent with no
  contract to edit. What an agent should and should not do is said in its contract's text.
- **A `tools:` line is a closed list.** Add one to a contract in your estate only to restrict
  that agent: it then gets only what the line names, and reaches no MCP server unless the line
  says `<server name>/*`.
- **Who another agent can start.** `disable-model-invocation: true` stops other agents starting
  that agent, and in the Copilot harness no `agents:` list overrides it. Only the `orchestrator`
  carries it; the others omit the line, because `false` is the default, so each can be started
  as a subagent. Whom to start is said by name in
  `AGENTS.md` (Definitions: Worker roster) and in each agent's `description`, which is what a host's delegation tool
  reads; the `agents:` lines repeat it for hosts that read them. A worker that starts nothing (`ticket-scribe`,
  `check-scribe`, `knowledge-keeper`, `recall`, `explorer`) carries `agents: []`,
  because a host that reads the line treats an omitted one as every agent; the `implementer` and
  the `reviewer` list the two readers.
- **Check it on your host.** What an omitted `tools` gives in the Copilot harness is not
  stated in its documentation, so ask an agent to list its tools once. "Host compatibility"
  above has that check and the others, with what to change when one fails.

## Tool adapters

Optional, never harness dependencies: `aws`, `gh`, `snow`, `astro`, `dbt`, Obsidian's CLI (read commands only,
see "Obsidian" below) and
any configured MCP server. Keep the real profile, account, role and
environment mappings in an indexed local `Tools and Environments` note under
General AI-Knowledge (recommended), never in public files. A configured tool is
not an authenticated one. For MFA, SSO or passphrases, the human completes the
prompt in the terminal, a system dialog or the browser and the agent waits;
secrets never reach the model. The session you work in settles the sign-ins before it
starts an agent that needs them, and tells that agent what is signed in; one you start
yourself, or one that meets a prompt all the same, asks you. Check whether your agent host gives commands an
interactive terminal: if it does not, a terminal prompt cannot reach you. Use a
helper that shows a system dialog or reads the OS keychain (or the host's secure
sign-in prompt, if it has one), wrap prompting commands in a time limit, and
record both in the [tools note](../General%20AI-Knowledge/Tools%20and%20Environments/Tools%20and%20Environments.md)
([§2](../CONSTITUTION.md#2-tools-and-authentication)).

**Only secrets are banned from records.** API keys, passwords and tokens never go
into a record. Everything else (identifiers, query text, result rows) agents
record as observed, without redacting or asking, in local records and in drafts
for your tracker and internal PRs. If your organisation is stricter, say so in
your tools note and agents follow that. A public surface and the context pack
stay generic either way.

## Sample prompts

- Init: "Start ticket `<tracker link>`; reuse related work."
- Plan (`planner`): "Plan `<ticket>` end to end, by hand; then write the first implementer prompt."
- Plan and run (`planner`): "Run `<ticket>` autonomously." (add "and merge" to have it merged too)
- Implement (`implementer`): "Run `Tickets/<ticket>/Agent-Prompts/01-<slug>.md`."
- Review (`reviewer`): "Review the branch `<branch>` against `<ticket>`." or "Review PR `<number>` in `<repo>`."
- Review (`planner`): "Review `Agent-Output/01-<slug>.md` and write the next prompt."
- Recall (`recall`): "What do we already know about `<repo or pipeline>`? Cite at most three." or "Pick up `<ticket>`: what's done and what's next?"
- Look up (`explorer`): "1. Did `<sha>` land on `<branch>` in `<repo>`? 2. Which columns differ between `<table A>` and `<table B>` in `<environment>`? 3. Did `<job>` run on `<date>`?"
- Search the records yourself: `python3 _harness/scripts/find-records.py "<your question>" "<the same in other words>"` prints the ten best matches, Session Logs included.
- Record: "Record this ticket's completed change, update the map links, run the checker."
- Close (`ticket-closer`): "Close `<ticket>`: it is merged and deployed to PROD."
- Audit (`estate-auditor`): "Audit the estate; propose the first batch of fixes."
- Backfill (`estate-auditor`): "Write walkthroughs for older tickets; propose the next five."
- Ask (`estate-question`): "How can I check when a table was last recreated?" or "Which warehouse table does the `<pipeline>` pipeline write?"
- Document (`doc-writer`): "Refresh the `<pipeline>` pipeline page; verify live."
- Workbook: "Parse `Mappings/<workbook>.xlsx` version `<V>` into `<ticket>`."
- Workbook index: "Refresh the Mappings index." (`python3 _harness/scripts/mappings-index.py --write`; it lists each workbook, its versions and the pipeline page that names it.)
- Skill: "Propose a `Pipeline-<pattern>` skill from `<ticket>`; show me before publishing." (`knowledge-curator`; the map is `General AI-Knowledge/Skills/SKILL-MAP.md`.)
- Curate: "Compact and promote knowledge for `<ticket>`; show me before publishing."
- Review (`retrospective`): "Write my retrospective from 2026-05-18 to today for an end-of-year review, then give me a two-paragraph cut." It asks for anything you left out, then asks about conditions and off-ticket work before it writes.

## Obsidian

Nothing in the harness needs Obsidian; this recipe makes an estate easier to browse in it. Obsidian keeps its
settings in the estate's `.obsidian/` folder, which the estate does not track, so set these once per machine.

0. **Strict line breaks** (Settings → Editor → Strict line breaks): turn it on. The shipped files are
   wrapped at a fixed width, and without it Obsidian shows a line break at every wrap, which reads as a
   break after every link. Section links follow the estate's recorded style (`git config
   harness.linkstyle`, CONSTITUTION §6.1); in `obsidian` style every one of them opens in Obsidian.
1. **Excluded files** (Settings → Files and links → Excluded files): `GitHub/`, `_retired/`, the Python
   environment folder (for example `venv_global/`) and your assistant's settings folder (for example
   `.claude/`). Code checkouts otherwise fill the graph with notes that are not records.
2. **Graph colour groups** (Graph view → Groups). The first matching group colours a note, so keep this order:
   `file:walkthrough`, `path:Tickets`, `path:"General AI-Knowledge/Work Map"`,
   `path:"General AI-Knowledge/Skills"`, `path:"General AI-Knowledge"`, `path:"General Human Knowledge"`.
   To colour by repo instead, put one group `[repos:<repo>]` per repo above these; it matches the name in
   block and flow lists alike (`[pipelines:<pipeline>]` works the same way).
3. **Properties.** Documents with `repos` / `pipelines` frontmatter (CONSTITUTION §9.2) show both in the
   Properties panel. Property types are vault-wide settings in `.obsidian/`; set both to *List* if Obsidian
   picks another type. Write lists in block form (one `- item` line each): any edit in Obsidian rewrites a
   flow list (`[a, b]`) to block form, keeping the key order, so block form keeps diffs quiet. Quote any
   value that contains `: ` (for example `title: "Orders: daily load"`); unquoted, Obsidian ignores the whole
   block and the note shows no properties at all.
4. **Bases.** With the Bases core plugin on, open `General Human Knowledge/Estate.base`. Its views list
   tickets, tickets in one repo, walkthroughs, Work Map pages, runbooks, retrospectives and knowledge notes. For each repo,
   duplicate the "Tickets in one repo" view and change the name in its `repos.contains("...")` filter.
   Grouping a view by a list property makes one group per exact list (a note listing two repos sits only
   under the group for that pair), so each repo gets its own filtered view instead.
5. **Views are read-only by convention.** Editing a cell or dragging a card writes straight into the file's
   frontmatter, and a ticket file that changes without a Session Log entry fails the validator at the next
   session start. Change `repos` / `pipelines` through the agents (`ticket-scribe` for a ticket).
6. **Obsidian CLI (optional).** Obsidian ships a command-line interface that talks to the running app (checked
   on 1.14.5; on Windows the binary is `Obsidian.com` in the install folder, on macOS
   `/Applications/Obsidian.app/Contents/MacOS/obsidian-cli`). To enable it, close Obsidian,
   back up the app's `obsidian.json` (on Windows `%APPDATA%\obsidian\obsidian.json`, on macOS
   `~/Library/Application Support/obsidian/obsidian.json`), add `"cli": true` to it,
   and start Obsidian again; `Obsidian.com help` (macOS: `obsidian-cli help`) lists the commands. On macOS 1.14.5
   the `version` command answers "not found", so read the version from the app bundle
   (`defaults read /Applications/Obsidian.app/Contents/Info.plist CFBundleShortVersionString`). Record it in your tools note (binary path,
   version, date enabled). Agents use only its read commands, for example
   `search query="[repos:<repo>]" total`, `properties name=repos counts`, `property:read`,
   `base:query path="General Human Knowledge/Estate.base" view="Tickets" format=paths`, `links`, `backlinks`
   and `unresolved`. They never run its write commands on records (`create`, `append`, `prepend`, `delete`,
   `move`, `rename`, `property:set`, `property:remove`, `base:create`, `template:insert`, `history:restore`,
   `plugin:*`, `eval`, `dev:*`): a write changes a file without its owner, and a ticket file changed without a
   Session Log entry fails the validator.

Checked in Obsidian 1.14.5 (2026-10-30): a `[repos:<repo>]` search or graph group matches block and flow
lists; grouping a Base by a list gives one group per exact list; a quoted wiki-link in a property
(`"[[page]]"`) draws a graph edge and a backlink, but `repos` and `pipelines` hold plain names, which is what
`check-work-map.py` checks; an edit in the Properties panel rewrites flow lists to block form
(`check-work-map.py` reads both); an unquoted `: ` in any value hides the whole block from Obsidian,
and `check-work-map.py` reports it as `FRONTMATTER_MALFORMED`.

For a focused graph, filter with
`path:Tickets OR path:"General AI-Knowledge/Work Map"`. Open a repo or pipeline
page and use its local graph for immediate neighbours.

## Auditing

Start an `estate-auditor` session (CONSTITUTION §15). It runs
`_harness/scripts/audit-inventory.py` (read-only: stale tickets, open PRs, missing
walkthroughs, broken `#anchors`, pipeline-page gaps) and the map checker, writes a
dated report under `General Human Knowledge/Audits/` recording `Work commit audited: <sha>`, then
proposes fixes batch by batch — each stating what is fixed, added, changed or
removed — and applies only what you approve. `harness-status.sh` warns when the
latest audit is older than `HARNESS_AUDIT_STALE_DAYS` (default 30). A run limited to some
buckets titles its report "… bucket only" and does not reset that clock.

The same rules bind a hand audit: label each claim as observed from a source
(code, CI, a tracker) or only recorded in a note, and fix the owner rather than
copying the fact. Preserve history: what a dated log entry or a retrospective
says stays as written, a correction is a new dated entry, and only living
references are edited in place. A problem of form in an older log entry (a broken
link, a malformed header, a typo) is different: an agent that finds one shows it
to you with the repair it proposes, never refuses it because the entry is old, and
on your word repairs it where it stands and adds a one-line entry saying which
line and how (CONSTITUTION §6). Say "fix those as you find them" to cover a session.
