---
name: prop-all
description: >-
  Run the next steps for a whole LaTeX manuscript: work out from its files how far it has got,
  run the next unfinished step through the existing propositions skills, determine the state again
  and go on, and end with a report of what was done, what was found and what comes next. It writes
  nothing itself: every write is confirmed inside the skill it invokes. Use whenever the user wants
  a paper taken through the process as a whole or its next step run for them ("這篇文章跑一遍",
  "go through the whole article", "run the next step", "do whatever comes next", "run it all") —
  even if they never name this skill. Not for only saying how far it has got
  (/propositions:prop-status), one passage (/propositions:prop-extract), the next sentence
  (/propositions:prop-next), how the sentences of one paragraph relate
  (/propositions:prop-structure), one unclear passage (/propositions:prop-clarify), validating a
  ledger (/propositions:prop-validate), or outlining the paper or reordering it
  (/propositions:prop-outline-draft): those go straight to their own skills.
allowed-tools:
  - Read
  - Bash
  - Skill
  - AskUserQuestion
---

# All — run the next steps for the whole article

This skill is an orchestration skill. It holds the order of the other skills and what each one needs
first; they hold how each step is done. Read a step in its own skill: nothing here restates one.

It keeps no progress file. The state comes from the files on every run, so a run that was
interrupted or declined resumes by running it again.

How the state is determined, the read-out and the report are shared with
`propositions:prop-status`, in `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/article-state.md`: first
read that file. When it cannot be read, stop and name the file that is missing; do not rebuild its
text from memory or from another skill. In that file "the skill" is this skill.

## Resolve scripts and paths

```bash
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"
SCRIPTS="$PLUGIN_ROOT/scripts"
STAGE=$(mktemp -d "${TMPDIR:-/tmp}/analyze-XXXXXX") && echo "STAGE=$STAGE"
```

Run this block once. Each Bash call is a new shell: begin every later call as "The lines that begin
every call" of the shared file says.

Then follow "The ledger and the manuscript" of the shared file: establish `LEDGER` and `MAIN`, and
fingerprint the files before anything else.

## Determine the state

Follow "Determine the state" of the shared file, with "Coverage: read the runs". The table there
gives the action for each state.

## Act on the state

State the current state and what you will do, then do it. Invoke the skill in the table with
`LEDGER` and `MAIN` already resolved, so that it does not ask again. For `ledger-incomplete`, give
`/propositions:prop-extract` the first section that has counted runs.

When the invoked skill finishes, determine the state again and continue, until the state is `ready`
or something below stops the run.

This skill writes nothing to the manuscript, the ledger or the sidecars. Every write happens inside
the invoked skill, under that skill's own dry-run and confirmation, and this skill never answers a
confirmation on the user's behalf.

## When to stop

Stop, say the current state, and say that running this skill again resumes from the files, when:

- the user declines a confirmation;
- an invoked skill stops or fails: pass on its reason;
- a tool exits with an error (exit 2): assume no state;
- the state is `ledger-invalid` or `structure-invalid`: report the failures.

Do not retry, and do not work around the failure. An invalid ledger or sidecar is not repaired here.
A ledger scaffolded before version 0.10.0 has `_meta.json` but no `main.jsonl`, and the validator
exits 2: tell the user to create an empty `main.jsonl` and run this skill again.

## Read-out

In state `ready`, give the read-out as "Read-out" of the shared file says, and compare the
fingerprints as it says at its end.

## Steps that run only on request

These run only when the user asks for them. In the report, say what each one not run would answer.

| Skill | Answers | Needs |
|---|---|---|
| `/propositions:prop-proofread` | Is each claim faithful to the text and supported by what it cites (the walk over the ledger)? Where does a reader stall (the readability sweep)? | for the walk over the ledger, a ledger that passes `validate-propositions.py`; the readability sweep runs in any state |
| `/propositions:prop-audit` | Do the manuscript, ledger, code and bibliography agree? | a ledger that passes `validate-propositions.py` |
| `/propositions:prop-clarify` | How can a passage the author points at be rewritten so that a reader can follow it? | nothing: it runs in any state |

A request for readability alone runs nothing else above: the readability sweep of
`/propositions:prop-proofread` for a request to sweep a section or the manuscript, or
`/propositions:prop-clarify` for a passage the author points at; neither needs a ledger or creates
one.

## Report

End a run that reached `ready` with the items of "Report" in the shared file, in its order.
