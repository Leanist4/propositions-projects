---
name: prop-status
description: >-
  Say how far a LaTeX manuscript has got, from its files: which of seven states it is in (no
  ledger, ledger invalid, ledger incomplete, no structure, structure invalid, no moves, ready), the
  read-out and the report once it is ready, which sections of its outline stand as approved and
  what has changed since, and which skill does the next thing. It invokes no skill and writes
  nothing to the repository; its scratch files go to the stage directory. Start here from a manuscript when the next skill is not known. Use whenever the user
  wants a paper analyzed as a whole or asks how far it has got ("分析這篇文章", "整篇分析",
  "這篇做到哪裡了", "analyze this paper", "where am I", "what is done", "status", "which sections are
  approved", "what changed in the outline since I approved it", "start here") — even if they never
  name this skill. Not for running the next step (/propositions:prop-all), one passage
  (/propositions:prop-extract), the next sentence (/propositions:prop-next), how the sentences of
  one paragraph relate (/propositions:prop-structure), one unclear passage
  (/propositions:prop-clarify), validating a ledger (/propositions:prop-validate), or outlining
  the paper or reordering it (/propositions:prop-outline-draft): those go straight to their own
  skills.
allowed-tools:
  - Read
  - Bash
  - AskUserQuestion
---

# Status — how far this manuscript has got

This skill says where a manuscript stands: the state its files are in, the read-out and the report
once it is `ready`, which sections of its outline stand as approved and what has changed since,
and which skill does the next thing. From a manuscript, when the next skill is not known, start
here.

It invokes no skill and writes nothing to the repository: not the manuscript, the ledger, the
sidecars or the outline files; its scratch files go to the stage directory. It names the next skill and does not run it; running the next
steps is `propositions:prop-all`.

How the state is determined, the read-out and the report are shared with `propositions:prop-all`,
in `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/article-state.md`: first read that file. When it cannot
be read, stop and name the file that is missing; do not rebuild its text from memory or from
another skill. In that file "the skill" is this skill.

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

Follow "Determine the state" of the shared file, with "Coverage: read the runs". State the current
state and what decided it: for `ledger-invalid` and `structure-invalid`, the validator's failures;
for `ledger-incomplete`, the sections with counted runs. List the uncovered runs not counted, by
location. A command that exits with an error (exit 2) decides no state: report what it printed,
and assume no state. A ledger scaffolded before version 0.10.0 has `_meta.json` but no
`main.jsonl`, and the validator exits 2: tell the user to create an empty `main.jsonl` and run this
skill again; this skill creates no file in the repository (its scratch files go to the stage
directory).

## The outline

When the manuscript has an outline, say which of its sections stand as approved and what has
changed since they were approved. The procedure is the outline's "status", in
`${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/outline-actions.md`: read that file for this part. When it
cannot be read, stop and name the file that is missing; do not rebuild its text from memory or
from another skill. In that file "this skill" is this skill, and the files it calls files of this
plugin (`docs/OUTLINE.md` among them) are under `${CLAUDE_PLUGIN_ROOT}`, the root of this plugin.

Follow these sections of that file, without restating their steps here:

- "What the outline actions write" and "What this skill keeps, and what it does not";
- "How commands are run";
- "Resolve paths", with "The root is the repository of the outline directory" and "The lines
  that begin every call";
- "The plugin's tool, for three of the checks";
- "The write check", which "status" runs first;
- "status", both of its commands;
- "Hard rules".

The shared file runs three of its checks with the plugin's command-line tool where that is
installed ("The plugin's tool, for three of the checks"). The call of the launcher names the plugin's
data directory, which only this text receives. Put these two lines before the shared file's lines in
every Bash call that uses `CLI`:

```bash
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"
CLI=(bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}")
```

The outline's commands make their own stage directory and set their own variables in each call;
they are not the `STAGE` of this skill's lines above.

There is an outline when the listing of "Resolve paths" (the command that finds `OUTDIR`) prints an
`outline file` line. When it prints none, the manuscript has no outline: say so, and leave this
part out. When a command of the outline's procedure stops (no git repository, a tool missing, a
file that cannot be read), this part ends there: say why. The state of the ledger and the sidecars
stands as determined above.

Changing the outline is `propositions:prop-outline-revise`, and approving it is
`propositions:prop-approve`; this skill does neither.

## The read-out and the report

In state `ready`, give the read-out and the report as "Read-out" and "Report" of the shared file
say. This skill runs no step and writes no file to the repository: item 1 gives the state reached and no steps run,
and item 8 names no file. For item 9, name the three steps that `propositions:prop-all` runs only
on request, `propositions:prop-proofread`, `propositions:prop-audit` and `propositions:prop-clarify`:
none of them has run here.

## The next skill

For the current state, say in one sentence which skill does the next thing: the one the Action
column of the shared file's table gives for that state (in state `ready`, item 10 of the report).
Do not invoke it. The user runs it, or asks `propositions:prop-all` to run the next steps.

## Compare the fingerprints

Whatever the state, end with the comparison of the fingerprints that closes "Read-out" of the
shared file (in state `ready` the read-out has already run it). This skill writes nothing to the
repository, so the diff must be empty; if it is not, say so before anything else.
