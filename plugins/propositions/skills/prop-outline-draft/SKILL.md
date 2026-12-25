---
name: prop-outline-draft
description: >-
  Make the outline of an article before its text is written: derive one from a manuscript that
  is already written, or draft one from a title, ideas or an outline of the author's own. One
  sentence for each section and at least one sentence for each paragraph, kept in the section file
  and the paragraph file of the outline beside the ledger. Use whenever the user wants to plan or
  restructure a paper on sentences first ("先排綱要", "段落綱要", "每段一句話", "把這篇反推出綱要",
  "這篇要重排", "先定綱要再寫", "outline this paper", "derive an outline from the manuscript",
  "draft an outline", "derive", "draft") — even if they never name this skill. It writes only
  those two files, after the author agrees, and never overwrites an outline that exists. Not for
  changing an outline that exists (/propositions:prop-outline-revise), examining it
  (/propositions:prop-proofread), approving it (/propositions:prop-approve), writing manuscript
  text from it (/propositions:prop-write, /propositions:prop-reorganize), splitting text into
  propositions (/propositions:prop-extract), or annotating the structure of text that exists
  or putting the lines of its ledger in reading order (/propositions:prop-annotate).
allowed-tools:
  - Read
  - Write
  - Edit
  - Bash
  - AskUserQuestion
---

# Outline draft — make an outline, derived from a manuscript or drafted for one

This skill makes the outline of an article: it derives one from a manuscript that is already
written (derive), or drafts one from a title, ideas, or an outline the author gives (draft). Its
procedure is the one the outline actions share, in
`${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/outline-actions.md`: first read that file. When it cannot
be read, stop and name the file that is missing; do not rebuild its text from memory or from
another skill. In that file "this skill" is this skill, and the files it calls files of this
plugin (`docs/OUTLINE.md` among them) are under `${CLAUDE_PLUGIN_ROOT}`, the root of this plugin.

## What this skill writes

In the repository this skill writes only the section file and the paragraph file of the outline
(`outline-sections.jsonl` and `outline-paragraphs.jsonl`, in the outline directory), and only
after the author agrees (step 9 of "derive"). It writes no other file there: not the approvals
file, not the manuscript, not the ledger, not the structure sidecars, not the verification
records. It writes no manuscript text. Its temporary files go to the stage directory, outside
the repository.

It never overwrites an outline that exists, and does not add to one. When the command that
"Pick the action" gives for derive and draft finds the section file or the paragraph file, an
outline exists and the request is a revision: say so, write nothing, and name
`propositions:prop-outline-revise`. When only the approvals file is there, say what "Pick the
action" says for that case, and write nothing.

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

Follow these sections of the shared file, in the order it gives them, without restating their
steps here:

- "What the outline actions write" and "What this skill keeps, and what it does not";
- "How commands are run", with "Writing a record";
- "Resolve paths", with "The root is the repository of the outline directory" and "The lines
  that begin every call";
- "Pick the action": derive or draft, as its table says, and the command that starts both;
- "The plugin's tool, for three of the checks";
- "The write check";
- "Locators: do they resolve";
- "References to another outline: do they resolve";
- "derive" or "draft";
- "The report";
- "Hard rules".

## What comes next

Agreeing to have the files written is not an approval of the outline. Changing the outline is
`propositions:prop-outline-revise`, examining it before the author reads it is
`propositions:prop-proofread`, and recording the author's approval is `propositions:prop-approve`.
When the author asks for manuscript text to be written from the outline, say that this skill does
not write it: `propositions:prop-write` (one paragraph at a time) and
`propositions:prop-reorganize` (a finished manuscript) do, from an outline that stands as
approved.
