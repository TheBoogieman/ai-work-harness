# A day with the harness — a worked example

This document follows one piece of work from the moment somebody picks it up to
the moment they put it down: what the person does, what the machinery does in
reply, and what is left on disk afterwards.

It is written for a reader who has never seen this project before. Every term it
uses is explained where it is used. You should not have to open another document
to follow it.

**It prints real output rather than describing it.** Everything below the `$`
lines is what the commands actually printed, copied from a real run. That is not
a style choice: a sentence like "the validator confirms everything is in order"
cannot be checked by a machine, so a document written that way rots quietly. This
one is executed — see *How this document is kept true* at the end.

---

## The words you will need

**The harness** is a set of small shell scripts and written rules that sit
alongside an AI coding assistant. The assistant does the work; the harness makes
the assistant leave a record a human can read later without having been in the
room.

**An estate** is one folder on your own machine holding all of that: your work
records, your notes, and the harness's own scripts. It is an ordinary git
repository with no remote — nothing is ever pushed anywhere, unless you opt in to
one private remote of your own. The estate in this
document lives at `~/Work`.

**A ticket** is one piece of work. It is a folder under `Tickets/` whose name
follows a fixed pattern — year and month, one or more letters marking its order
within that month, the name of your issue board, and the issue's number — for example
`202607A-PROJ-4021`. Inside it sits a markdown file with the same name: that file
is **the record** of the work.

**The session log** is a section at the bottom of that record. Each work session
appends one block headed `## YYYYMMDDHHMMSS - <one line saying what happened>`.
That fourteen-digit stamp is your machine's local date and time.

**A knowledge note** is anything you learned that would be expensive to learn
twice. It goes in the ticket's `AI-Knowledge/` folder as its own markdown file,
and it must be listed in that folder's `_index.md` — one line per file, linking
the file and saying what it covers.

**The validator** is `_harness/scripts/check-ticket-log.sh`. It reads the records
and refuses the ones that are broken. It judges nothing subjective: it checks
that a changed record gained a session-log entry, that the record has a
`## Current State` section, and that the knowledge index and the knowledge files
agree with each other. It prints one line per finding and exits non-zero if any
line says `FAIL:`.

**The status report** is `_harness/scripts/harness-status.sh`. It looks at the
whole estate rather than one ticket, and it never changes anything. Its lines
start with `OK:`, `NOTE:`, `WARN:` or `FAIL:`. A `WARN:` schedules work; a
`FAIL:` blocks.

**An agent** is a markdown file under `_agents/` holding instructions for the AI
assistant — one file per job. `ticket-scribe`, for instance, is the one that
writes session-log entries, through the one helper script that places them,
`_harness/scripts/append-session-entry.sh`. In a normal day you never type the commands that
those agents run; you ask your assistant, and it does what its agent file says.
This document types them out so that you can see exactly what lands on disk.

**A context pack** is a throwaway zip of the estate's own state, with a small
list of known identifiers stripped out of it, for handing to something outside
your machine.

---

## How to read the blocks below

Inside each block, a line beginning with `$ ` is a command that was typed.
Every other line is output the machinery printed, exactly as it printed it.

Six spans differ from machine to machine and are written in angle brackets. They
are the **only** things below that are not literal:

| Span | What it is |
| --- | --- |
| `<ESTATE>` | the absolute path of your estate, e.g. `/home/you/Work` |
| `<HOW-LONG-AGO>` | git's phrasing for the age of the last commit, e.g. `3 seconds ago` |
| `<SIZE>` | a size in MiB, e.g. `0.3` |
| `<TIMESTAMP>` | a fourteen-digit local date-and-time stamp |
| `<PACK-DIR>` | the folder a context pack was written to |
| `<PACK-STAMP>` | a pack's own date-and-time stamp, e.g. `20260727-2120` |

Angle brackets also appear inside the harness's own messages — `<what it covers>`
is a blank the harness is asking *you* to fill in. Those are literal text and are
compared character for character like everything else.

One more difference is not a span but a platform quirk, and it is named here
rather than hidden. The status report builds its count of knowledge files with
the `wc` command, and the `wc` that ships with macOS pads its number with spaces
where the one on Linux does not. On a Mac that line therefore reads
`knowledge files:` followed by a run of spaces and then the number. No single
page can print both, so the check treats that run of spaces as one space — and
still compares the number itself exactly.

## What the day assumes

* An estate already exists at `~/Work`, created by the installer. Installing is a
  separate job with its own manual, `INSTALL-INSTRUCTIONS.md`, which sits beside
  this page at the top of your estate; this document starts the morning after.
* Every command is run from the top of the estate (`cd ~/Work`).
* Git knows who you are — the usual `user.name` and `user.email` settings.
* The knowledge notes the estate shipped with are inside their review window.
  Each carries a `Last reviewed:` date, and status flags a note more than 90
  days past it. If your release is older than that, the morning report also
  prints one `WARN: stale knowledge …` line per such note, before
  `OK: estate healthy.` That is the knowledge sweep working: re-verify the
  note, or cull it.

---

## 1. Morning: ask the estate how it is

You have not opened anything yet. The first question is whether the estate is
sound, and the status report answers it. Nothing here is written to; the report
only looks.

```console
$ bash _harness/scripts/harness-status.sh
OK: work repo present; last commit <HOW-LONG-AGO>.
OK: estate key set (harness.estate=true) — the auto-commit hooks are armed.
OK: nothing uncommitted — every change in the estate is in git.
OK: record repo .git <SIZE> MiB (working tree <SIZE> MiB) — under the 50 MiB housekeeping threshold.
OK: hooks config parses.
NOTE: no estate audit report yet — run the estate-auditor agent when the estate has grown (CONSTITUTION.md §15).
OK: 999912Z-PROJ-99999 — last session 20260101000000, knowledge files: 0.
OK: estate healthy.
```

The one ticket it can see is `999912Z-PROJ-99999`, the empty template every
estate ships with. Its session-log stamp is a placeholder date. Nothing has
happened here yet. The `NOTE` is the audit clock: there is no estate audit yet,
and once there is one this line dates it and turns yellow when it grows old.

The first two lines answer different questions, and the difference matters.
*Last commit* says **when** git last recorded anything — on a fresh estate that
is the installer's own commit, not yours. *Nothing uncommitted* says **whether**
everything on disk is in git, which is what git's undo depends on. If you leave
work uncommitted, the second line turns into a yellow `WARN` that counts the
changes and tells you to commit them; it never turns red, because uncommitted
work blocks nothing and loses nothing.

## 2. Pick the work up

The issue you have been handed is number 4021 on a board called `PROJ`: rows are
going missing from a staging model. You start a ticket for it by copying the
template and renaming both the folder and the record inside it to the ticket's
name. When you work through your assistant, the `ticket-init` agent does this
for you and interviews you for the background; the two commands are what it
performs.

Then you ask the validator whether the estate accepts what you just made.

```console
$ cp -r Tickets/999912Z-PROJ-99999 Tickets/202607A-PROJ-4021
$ mv Tickets/202607A-PROJ-4021/999912Z-PROJ-99999.md Tickets/202607A-PROJ-4021/202607A-PROJ-4021.md
$ bash _harness/scripts/check-ticket-log.sh
OK: 202607A-PROJ-4021 validated.
```

The template ticket is not mentioned because it has not changed since the last
time it was validated — the validator only re-reads records that moved.

**On a machine that has had a harness estate on it before, it *is* mentioned,
and it is the only thing mentioned.** The sentence above is what a genuinely new
machine prints, and this page is written against one. A re-installer sees that
same run also print

```
FAIL: 999912Z-PROJ-99999 changed but no new Session Log entry since last validation. Fix: run ticket-scribe (or log 'session unrecorded; changes per commits' from git history).
FAIL: 1 ticket(s) need attention — red blocks.
```

and exit `1`. Nothing is broken, and the validator is right. It keeps its
validation stamps in `~/.harness/validated/` (`$HARNESS_STATE_DIR`, if you set
one) — **outside every estate, deliberately**, so that deleting an estate never
destroys its validation history. That location is not a defect and is not moved.
What follows from it is that a stamp written by your *previous* estate outlives
that estate, and this one's freshly-installed copy of `999912Z-PROJ-99999` is a
file newer than that stamp whose newest session-log header is still the
template's placeholder date — a record that changed without gaining an entry,
which is exactly what the validator refuses. Clear it with the manual half of
the fix it prints, and the ticket validates:

```bash
printf -- '- Session not recorded at the time; the changes are in the commits.\n' \
  | bash _harness/scripts/append-session-entry.sh \
      Tickets/999912Z-PROJ-99999/999912Z-PROJ-99999.md "session unrecorded; changes per commits"
bash _harness/scripts/check-ticket-log.sh    # OK: 999912Z-PROJ-99999 validated.
```

It happens once, on the first validator run in a new estate; the rest of the day
below is unaffected.

## 3. Do the work, and record it

You spend the morning on the staging model and find the cause: rows whose
effective date is null are dropped. Searches, file reads, lint, and the ordinary
test run stay ephemeral because code, tests, and CI already own their results.
The null-date behavior is different: it is undocumented, verified, expensive to
rediscover, and changes what a future editor must do, so the parent names it as a
candidate and it passes the Durable Knowledge Gate. It becomes one compact
retrieval card. Then you record the session in the log with the helper the
`ticket-scribe` agent itself uses, `append-session-entry.sh`: you give it the
ticket, a one-line description and the bullets, and it reads the local clock,
writes the header and appends the block at the bottom, so neither the time nor
the place is anyone's judgement. (That agent also refreshes the record's
`## Current State` section in the same breath. That part is prose about your own
work rather than machinery, so it is left out of this transcript.)

Then you ask the validator again.

```console
$ printf '%s\n' '# Staging model null-date behavior' '' '## Finding' 'Rows with a null effective date are dropped by the staging model.' '' '## Evidence' 'Verified against the staging model and its focused test.' '' '## Use when' 'Read before changing effective-date handling in the staging model.' '' '## Consequence' 'Preserve or explicitly replace the null-date behavior when editing the model.' > Tickets/202607A-PROJ-4021/AI-Knowledge/staging-model-quirk.md
$ printf -- '- Null effective dates are dropped by the staging model.\n' | bash _harness/scripts/append-session-entry.sh Tickets/202607A-PROJ-4021/202607A-PROJ-4021.md "Traced the missing rows"
OK: appended to Tickets/202607A-PROJ-4021/202607A-PROJ-4021.md
## <TIMESTAMP> - Traced the missing rows
Ticket files refreshed: +1 -0 link(s), 3 file(s) listed
$ bash _harness/scripts/check-ticket-log.sh
FAIL: 202607A-PROJ-4021 orphan file AI-Knowledge/staging-model-quirk.md not in _index.md. Fix: echo '- staging-model-quirk.md — [Read note](staging-model-quirk.md) — <what it covers> — <when to read it>' >> '<ESTATE>/Tickets/202607A-PROJ-4021/AI-Knowledge/_index.md'
FAIL: 1 ticket(s) need attention — red blocks.
$ echo $?
1
```

The helper's last line is the record keeping itself navigable: in the same write as the
entry it refreshed the record's `## Ticket files` section, which links every file in the
ticket folder, and the new note had no other link yet.

This is the part worth watching. You wrote a note and did not list it, so the
next person to open the folder would find a file nobody had described. The
validator refuses, names the file, names the index it is missing from, and hands
you the exact line to run. It exits `1`, which is what "red blocks" means: a
tool wired to this exit code stops here.

Notice also what it did **not** do. It did not add the missing line for you. A
record that a machine quietly repaired is no longer a record of what happened.

## 4. Do what the red line says

```console
$ echo '- staging-model-quirk.md — [Read note](staging-model-quirk.md) — null effective dates are dropped — read before editing the model' >> Tickets/202607A-PROJ-4021/AI-Knowledge/_index.md
$ bash _harness/scripts/check-ticket-log.sh
OK: 202607A-PROJ-4021 validated.
```

Green. The index now describes every file beside it.

## 5. Commit the record

The estate is a git repository, so every version of the record is kept. When you
work through an assistant, a hook — a short command your assistant is configured
to run by itself every time it writes a file — commits for you, and you never
type this. By hand it is two commands, and they print nothing when they succeed.

```console
$ git add -A
$ git commit -q -m "PROJ-4021: traced the missing rows; captured the quirk"
```

## 6. Ask the estate how it is again

The same command as this morning, and the difference is the point: the day's
ticket is now part of what the estate reports on, with the session stamp you
wrote and a count of the knowledge you captured. *Nothing uncommitted* is true
again because you committed in step 5; run this before that step and the same
line is a `WARN` counting the files you had not yet committed.

```console
$ bash _harness/scripts/harness-status.sh
OK: work repo present; last commit <HOW-LONG-AGO>.
OK: estate key set (harness.estate=true) — the auto-commit hooks are armed.
OK: nothing uncommitted — every change in the estate is in git.
OK: record repo .git <SIZE> MiB (working tree <SIZE> MiB) — under the 50 MiB housekeeping threshold.
OK: hooks config parses.
NOTE: no estate audit report yet — run the estate-auditor agent when the estate has grown (CONSTITUTION.md §15).
OK: 202607A-PROJ-4021 — last session <TIMESTAMP>, knowledge files: 1.
OK: 999912Z-PROJ-99999 — last session 20260101000000, knowledge files: 0.
OK: estate healthy.
```

## 7. Hand the work on

Somebody else needs the context — or a fresh assistant session does. The pack
builder bundles the estate's own state and the named ticket's record into one
zip, removing a short list of known identifiers on the way. The zip is
disposable; you can build another one whenever you like. Left to itself it lands
on your Desktop.

```console
$ bash _harness/scripts/make-context-pack.sh --ticket 202607A-PROJ-4021
OK: pack written to <PACK-DIR>/harness-pack-<PACK-STAMP>.zip (disposable — delete after upload; regenerate anytime).
NOTE: manually SKIM the zip before it leaves the machine. Automation reduces redaction errors; it does not replace the human check.
```

The second line is the harness being honest about its own limits: the stripping
is a fixed list, not a judgement, so a human still looks before anything leaves
the machine.

## 8. What is on disk at the end of the day

Seven things, and you can read all of them without any tool. (`LC_ALL=C` only fixes
the sort order, so the listing reads the same on every machine.)

```console
$ LC_ALL=C ls -1 Tickets/202607A-PROJ-4021
202607A-PROJ-4021.md
AI-Knowledge
Agent-Output
Agent-Prompts
Checks
Dump
Logs
$ cat Tickets/202607A-PROJ-4021/AI-Knowledge/_index.md
# _index.md — one line per file: `- <file>.md — [Read note](<file>.md) — <what it covers> — <when to read it>`
# Tombstones for promoted files: `- <file>.md (promoted -> General AI-Knowledge/<Topic>) — [Read promoted note](<relative path to the note>)`
- staging-model-quirk.md — [Read note](staging-model-quirk.md) — null effective dates are dropped — read before editing the model
$ grep -A3 '^## Current State' Tickets/202607A-PROJ-4021/202607A-PROJ-4021.md
## Current State
- Now: template only; no ticket work started.
- Next: run ticket-init against a real issue.
- Blocked: no issue identity or interview answers yet.
$ sed -n '/^## Session Log/,$p' Tickets/202607A-PROJ-4021/202607A-PROJ-4021.md
## Session Log

## 20260101000000 - Template initialised
- Created from the harness template; awaiting first real session.

## <TIMESTAMP> - Traced the missing rows
- Null effective dates are dropped by the staging model.
$ git log --format='%s'
PROJ-4021: traced the missing rows; captured the quirk
day-zero: harness estate scaffolded by install.sh
```

The ticket folder; the index describing the knowledge beside it; Current State,
which is the summary anyone picking this ticket up reads first and the one the
validator insists every record has; the session log with the day's entry appended
under the template's; and a commit history in which the day is one line.
`Checks/`, `Dump/` and `Logs/` came from the template: `Checks/` holds a notebook
and scratch queries, and the other two are for bulk that git deliberately ignores.
`Agent-Prompts/` and `Agent-Output/` also came from the template and stay empty
today; they hold planner prompts and implementer handbacks when you use the build
loop (CONSTITUTION §11), and git keeps them.

Current State above still carries the template's words, and that is the one place
this transcript falls short of a real day. Rewriting it is the other half of the
job section 3 handed to `ticket-scribe`, and this page left it out because it is
prose about your work rather than machinery. In a real session it would now say
what you found and what comes next.

## The same day, when you are actually using it

You will not type most of what is above; it was typed out here so that you could
see it. The day you will actually have is a conversation: you say you are picking
up PROJ-4021, and `ticket-init` pulls the issue, asks you three questions and
creates the folder from section 2; you work; and when the task ends
`ticket-scribe` writes the session-log entry through `append-session-entry.sh` and
rewrites Current State in the same step, while `knowledge-keeper` writes the note and its index line in one step —
for the named candidate that passed the gate. An ordinary task invokes no keeper
and adds no notebook cell, so the red block in section 3 is rarer than this page
makes it look.
For larger work you start a `planner` session, which has `recall` report what your
records already say and `explorer` check the code and the live systems, then writes
numbered prompts that an `implementer` session runs one at a time; a `reviewer` checks the plan before
it is built and the change before its PR; and you finish with `ticket-closer`,
which verifies the status you state, updates the map and, when you ask for
one, writes the walkthrough.
The hook commits behind all of it. What is left for you is what only a person can
do: decide the work is worth a ticket, say in your own words what you learned,
and read the reds. The commands above are not the interface. They are what the
interface leaves behind — ordinary files you can open, and a record you can check
without asking the assistant anything.

---

## How this document is kept true

Every command in a `console` block above is run by an automatic check, in the
order it appears, in a brand-new estate built from scratch for the purpose. The
check compares what each command actually printed against what this document says
it printed — character for character, apart from the six angle-bracket spans
listed near the top, each of which is matched against a tight pattern rather than
skipped.

**One block is deliberately not run, and it is named here rather than left
looking like the others.** The re-install remedy in section 2 is written as a
`bash` block instead of a `console` transcript, because the condition it clears —
a validation stamp left behind by an *earlier* estate — is one the check's own
estate deliberately cannot be in: the check points the validator's stamp
directory at a throwaway folder, so that running it never reads or writes the
stamps on the machine it runs on. That block was checked by hand against a
planted stamp, and it is the only thing on this page that was.

It waits a second between the steps, and that is worth knowing because it says
something about the machinery: the validator decides whether a record has changed
by comparing whole-second file timestamps, so two acts inside the same second look
like one act to it. A person's day never does that. A check running the day back
to back would, so it pauses to keep the spacing a real day has.

The check fails if any output line differs from the line printed here, and it
fails if a block produces more or fewer lines than this document shows. A command
that has stopped working is caught by the same rule rather than by a separate
one: it stops printing what this document says it prints. When the check fails it
names this file, gives the line number in it, and prints the document's line
above the line that was actually produced.

So: if a script is renamed, if a message is reworded, if a line is dropped from a
report, if a check gains a line — this document goes red and says so. Prose usually rots
in silence. This prose reports when it has rotted, and the report is the
instruction to fix it: bring the block back into line with what the machinery now
prints, or change the machinery back.

The check is not in your estate and you are not expected to run it. It lives in
the harness's own source repository, at `dev/demo/cases/worked-example.case.sh`,
and runs as part of that project's acceptance suite, `dev/scripts/run-demo.sh`.
The page you are reading is a copy the installer laid down, checked before it was
shipped to you.
