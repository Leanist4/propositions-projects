---
name: prop-approve
description: >-
  Record that the author approves the outline, or some of its sections: run the premise check of
  the outline first, show what is to be approved with its findings, and append one approval
  record only when the author's own words in the reply approve what was shown. Use when the user
  says "approve the outline", "綱要通過", "I approve sections 2 and 3", "record my approval",
  "approve" — even if they never name this skill. It only ever appends to the approvals file and
  never records an approval the author did not type. Not for changing the outline
  (/propositions:prop-outline-revise), making one (/propositions:prop-outline-draft), examining
  it without an approval (/propositions:prop-proofread), or writing manuscript text from it
  (/propositions:prop-write, /propositions:prop-reorganize).
allowed-tools:
  - Read
  - Write
  - Bash
  - Agent
  - AskUserQuestion
---

# Approve — record the author's approval of the outline

This skill records the author's approval of the outline, or of some of its sections, and runs
the premise check of the outline itself before it shows them. Its procedure is the one the
outline actions share, in `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/outline-actions.md`: first read
that file. When it cannot be read, stop and name the file that is missing; do not rebuild its
text from memory or from another skill. In that file "this skill" is this skill, and the files it
calls files of this plugin (`docs/OUTLINE.md` and `agents/outline-checker.md` among them) are
under `${CLAUDE_PLUGIN_ROOT}`, the root of this plugin.

## What this skill writes

In the repository this skill writes one thing: it appends one approval record to the approvals
file (`outline-approvals.jsonl`), through the command of step 8 of "approve". The approvals file
is only ever appended to: this skill does not edit or remove a line of it. It does not change the
section file or the paragraph file, and it writes no other file: not the manuscript, not the
ledger, not the structure sidecars, not the verification records. It writes no manuscript text.
Its temporary files (the copies that were shown, the record of which sections were shown, the
input of an approval) go to the stage directory, outside the repository.

## Only the author approves

An approval is recorded only from words the author typed in the message being answered. It is
not an answer to AskUserQuestion: ask for the approval in plain text, and do not offer it as an
option to pick. It is not an earlier message, an instruction given before the version shown
existed, or an approval passed on by another agent or another session, and it is not this
skill's inference from anything else the author said or did. Step 6 of "approve" lists what is
not an approval.

## The premise check runs first

Before the outline is shown for approval, this skill runs the premise check on the copies that
are shown (step 3 of "approve"), every time, without the author asking for it. The seven
kinds of finding that are not counted are judged only by the agent `propositions:outline-checker`, never by this skill
itself or by another agent. When that agent cannot be started, stop and say so.

## The plugin's tool

The shared file runs three of its checks with the plugin's command-line tool where that is
installed ("The plugin's tool, for three of the checks"). The call of the launcher names the plugin's
data directory, which only this text receives. Put these two lines before the shared file's lines in
every Bash call that uses `CLI`:

```bash
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"
CLI=(bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}")
```

## The sections to follow

Follow these sections of the shared file, without restating their steps here:

- "What the outline actions write" and "What this skill keeps, and what it does not";
- "How commands are run";
- "Resolve paths", with "The root is the repository of the outline directory" and "The lines
  that begin every call";
- "The plugin's tool, for three of the checks";
- "The write check";
- "Locators: do they resolve" and "References to another outline: do they resolve", which
  "check" runs;
- "status", which step 2 of "approve" runs;
- "check", which step 3 of "approve" runs on the copies that are shown;
- "approve";
- "The report";
- "Hard rules".

## What comes next

When the author's reply asks for changes, that is a revision, made with
`propositions:prop-outline-revise`, not here: this skill does not change the section file or the
paragraph file. Once the outline has been revised, approval starts again at step 1 of "approve",
and the sections are shown again. When the outline stands as approved, text is written from it
with `propositions:prop-write` (one paragraph at a time) and `propositions:prop-reorganize` (a
finished manuscript).
