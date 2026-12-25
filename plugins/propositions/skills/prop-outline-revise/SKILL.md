---
name: prop-outline-revise
description: >-
  Change an outline that exists, only as the author instructs: reword, add, move, merge, split or
  leave out a section, a paragraph record or a point, plan the commitments a paragraph opens or
  discharges, or set a length target, without losing where each passage of the original went.
  Use when the user wants to revise the outline ("revise the outline", "change section 3 of the
  outline", "改綱要", "綱要這裡要改", "merge these two paragraphs of the outline", "move this
  point", "leave this section out", "revise") — even if they never name this skill. It changes
  only the section file and the paragraph file, keeps every id stable, and says which sections
  no longer stand as approved. Not for making an outline where none exists
  (/propositions:prop-outline-draft), examining it (/propositions:prop-proofread), approving it
  (/propositions:prop-approve), writing manuscript text from it (/propositions:prop-write,
  /propositions:prop-reorganize), or putting the lines of the ledger in reading order
  (/propositions:prop-annotate).
allowed-tools:
  - Read
  - Write
  - Edit
  - Bash
  - AskUserQuestion
---

# Outline revise — change the outline as the author instructs

This skill changes an outline that exists, only as the author instructs. Its procedure is the
one the outline actions share, in `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/outline-actions.md`:
first read that file. When it cannot be read, stop and name the file that is missing; do not
rebuild its text from memory or from another skill. In that file "this skill" is this skill, and
the files it calls files of this plugin (`docs/OUTLINE.md` among them) are under
`${CLAUDE_PLUGIN_ROOT}`, the root of this plugin.

## What this skill writes

In the repository this skill changes only the section file and the paragraph file of the
outline, and only as the author instructs. When the author leaves open which of several paragraphs
will stay, or chooses one, it writes `outline-choices.jsonl` too. It does not change or remove a line of the approvals
file, and it writes no other file: not the manuscript, not the ledger, not the structure
sidecars, not the verification records. It writes no manuscript text. Its temporary files go to
the stage directory, outside the repository.

A record and a point keep their `id` when their content changes and when they move. A new record
or point, a replacement included, gets an `id` that is in neither outline file and in no
approval record ("Ids are stable", under "revise").

## The plugin's tool

The shared file writes the records and runs three of its checks with the plugin's command-line tool
where that is installed ("Writing a record", "The plugin's tool"). The call of the launcher names the plugin's
data directory, which only this text receives. Put these two lines before the shared file's lines in
every Bash call that uses `CLI`:

```bash
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"
CLI=(bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}")
```

## The sections to follow

Follow these sections of the shared file, without restating their steps here:

- "What the outline actions write" and "What this skill keeps, and what it does not";
- "How commands are run", with "Writing a record";
- "Resolve paths", with "The root is the repository of the outline directory" and "The lines
  that begin every call";
- "revise", with the two steps of "draft" it refers to: step 2, for a file the author points to,
  and step 3, for what comes first;
- "The plugin's tool";
- after the edits, the checks that "revise" runs: "The write check", "Locators: do they
  resolve" and "References to another outline: do they resolve";
- then "status" as a whole (its write check on both files, then its two commands), to say which
  sections no longer stand as approved and which were removed since their approval;
- "The report";
- "Hard rules".

## What comes next

A section whose records changed no longer stands as approved: recording the author's approval
again is `propositions:prop-approve`. An outline that does not exist yet is made with
`propositions:prop-outline-draft`, not here. When the author asks for manuscript text to be
written or rewritten to match the outline, say that this skill does not write it:
`propositions:prop-write` and `propositions:prop-reorganize` do, from an outline that stands as
approved.
