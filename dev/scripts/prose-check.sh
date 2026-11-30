#!/usr/bin/env bash
# prose-check.sh — the FAST LANE for a change that touches only prose (#413): agent contracts, the
# constitution, guides, skills, this repository's own documents. One command, well under a minute
# on every platform, that runs exactly the checks such a change can break:
#   1. dev/scripts/docs-check.sh     — the six documentation detectors (broken link, unclosed
#                                      fence, carriage return, dead pointer, the HTML style
#                                      or script element as a tag, a line starting with a block tag);
#   2. the agent-invocability case   — every contract's frontmatter, its agents list, its effort
#                                      line and the reading list that names it;
#   3. the section-pointers case     — every cited §-number has its constitution heading, and what
#                                      AGENTS.md sends an agent to read at the start is within its
#                                      word budget (#429);
#   4. the skills-index case         — the skills index matches the skill folders, and every
#                                      placeholder in a skill template is in a code span (#428).
#
# IT IS NOT THE DEMO AND NEVER STANDS IN FOR IT. A behaviour change to shipped machinery still runs
# dev/scripts/run-demo.sh, which is the truth-teller for that class (CLAUDE.md, GUARD-PER-BUG). This
# lane exists because the full demo takes many minutes on Windows Git Bash, and an author fixing a
# sentence in a contract should not have to choose between waiting that long and pushing unchecked.
# CI is unchanged by it: both lanes still run what .github/workflows/demo.yml decides.
#
# The two cases run through the demo runner's own --only switch, so they are the same case files
# CI runs, inside the same setup: the runner sends every state file the machinery writes to a
# temporary folder, which a case sourced by hand would leave in the checkout.
#
# Run it from anywhere:  bash dev/scripts/prose-check.sh
set -euo pipefail

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../.."

# docs-check exits 1 on any red detector; under `set -e` that ends this lane with its message.
bash dev/scripts/docs-check.sh

# Each case exits 1 with a BUG line naming its guard when it reds, so nothing is added here.
bash dev/scripts/run-demo.sh --only agent-invocability --only section-pointers --only skills-index

echo
echo "PROSE CHECK PASSED — documents, contract frontmatter, section pointers and skills. This is not the demo:"
echo "a behaviour change to shipped machinery still runs dev/scripts/run-demo.sh."
