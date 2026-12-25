# Scripts and paths

The opening that the skills which run the plugin's scripts on a ledger share. The skill that
reads this file has already set `PLUGIN_ROOT` in its own text (`README.md` of this directory
says why that line is not here). Each Bash call is a new shell: run the lines below in the same
call as the skill's `PLUGIN_ROOT` line, after it.

## The scripts

```bash
SCRIPTS="$PLUGIN_ROOT/scripts"
VALIDATOR="$SCRIPTS/validate-propositions.py"
ASSIGN="$SCRIPTS/assign-prop-ids.py"
COVERAGE="$SCRIPTS/check-extraction-coverage.py"
REFRESH="$SCRIPTS/refresh-prop-locations.py"
VSTRUCT="$SCRIPTS/validate-structure.py"
STATE="$SCRIPTS/structure-state.py"
METRICS="$SCRIPTS/structure-metrics.py"
MIGRATE="$SCRIPTS/migrate-structure-v2.py"
EXPLAIN="$SCRIPTS/structure-explain.py"
LINKS="$SCRIPTS/structure-links.py"
```

Then check that the scripts the skill runs are there. The skill names them; put their variables
in the loop in place of the two shown here:

```bash
for f in "$VALIDATOR" "$COVERAGE"; do [ -f "$f" ] || { echo "missing $f"; exit 2; }; done
```

A `missing` line names a script that this copy of the plugin lacks: stop and say which.

## The ledger and the manuscript

Establish, from the request or by asking once (AskUserQuestion, all at once, together with
anything else the skill asks for):

- `LEDGER` — the ledger directory (holds `main.jsonl` and `_meta.json`).
- `MAIN` — the manuscript's main `.tex` file.

## The lines that begin every call

A variable that one Bash call sets is gone in the next. So every call of the skill begins, in this
order, with:

1. the paths, written out:

   ```bash
   LEDGER='<ledger directory>'
   MAIN='<main .tex file>'
   ```

2. the skill's own block that sets `PLUGIN_ROOT`, with the lines of "The scripts" in it;
3. each value that an earlier call of the skill printed as `NAME=<value>`, written
   `NAME='<value>'`, and each placeholder line of an earlier block (`ID='<paragraph id>'`), with its
   value.

Every value stands between single quotes, also one that was printed without them, and a `'` inside
it is written `'\''`. Do not run a line again to get its value back: `mktemp` would make a new, empty
directory, and a fingerprint taken again would be compared with itself.

When a skill runs steps of another skill, the calls of those steps begin with the lines of that
other skill, and what they print belongs to it.

## When there is no ledger

If `LEDGER` has no `_meta.json`, the manuscript has no ledger: stop and point to
`/propositions:prop-onboard`, which scaffolds the ledger, and then to `/propositions:prop-extract`.
A skill whose own text says what it does for a manuscript without a ledger does that instead.

## What runs without a question

The `allowed-tools` of a SKILL.md names the tools that Claude Code runs without asking the author,
from the start of the skill until the author's next message. It spares questions and restricts
nothing: a skill can use a tool that is not on the list, and then the author's permission settings
decide whether Claude Code asks.

No skill of this repository's plugins lists `Write`, `Edit` or `Agent`. Where the settings ask
before a file is written, the author is asked for each file that a skill writes with those tools,
also for a file in a stage directory, until the author allows it for the rest of the session. That
question is Claude Code's own and comes on top of the confirmation a skill asks for. In a run with
nobody to answer, such as `claude -p`, Claude Code refuses the write instead of asking: the settings
have to allow `Write` and `Edit` before the run.

This makes the list shorter and blocks no write. Most of the skills list `Bash`, because they
use it at nearly every step, and a Bash command can write files. That a skill writes only the files
it names is kept by its rules.
