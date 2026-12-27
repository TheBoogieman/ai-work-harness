# Tools and Environments
Last reviewed: <YYYY-MM-DD, and what you checked>

The local tools note [CONSTITUTION §2](../../CONSTITUTION.md#2-tools-and-authentication) names: what
this seat has, where each board's issues live, and how sign-ins work here. §2 owns the rules; this
note owns the facts. **Agents read it before any remote call.** It is yours: the installer lays this
blank copy down once and no upgrade touches it. Fill in what applies and delete the rest. Never put
a secret in it (a password, a token, a key).

## Tools on this seat

| Tool | What it is for here | Profile, connection or account to pass | How to check it works |
|---|---|---|---|
| `<cli or MCP server>` | `<cloud state / PRs and CI / warehouse / scheduler / tracker / wiki>` | `<exact name, never inferred>` | `<one read-only command>` |

Not configured on this seat: `<tools from the §2 table you do not have>`.

## Boards

One row per board (§2). A one-board estate may keep one row.

| Board | Tracker: where its issues live | Identity rule: issue → `<BOARD>-<num>` | Repos it delivers into | Closed words |
|---|---|---|---|---|
| `<BOARD>` | `<the tracker and its project or repo>` | `<for example the issue number as is>` | `GitHub/<repo>` | `<only if they differ from tracker-sweep.sh's default>` |

## Sign-ins

- **Route for a prompt that needs you** (MFA, SSO, a passphrase): `<the terminal / a system dialog helper / the OS keychain helper / the host's secure sign-in prompt>`.
- **Time limit for a command that can prompt:** `<for example timeout 180s>`.
- **Sign-ins that complete by themselves here:** `<cached sessions, service profiles, or none>`.
- **Sign-ins that do not reach an agent started from the main session:** `<for example a token set in one terminal, or none>`.

## Model pins

`<which model each agent group is pinned to on this seat, and where the pin is set>`

## Last levelled

`<the first levelling writes the Last levelled line here>`

## What may be recorded

Only secrets are kept out of records (§2). If your organisation is stricter, say so here and that
rule governs: `<none, or the rule>`.

## Commands and gotchas

`<the few commands you run often, and anything that has bitten you on this seat>`
