---
name: prop-fix
description: >-
  Fix the findings of an examination or an audit that the author names, and nothing else (the
  "ship fixes" step that the proofread walk used to end with). Its input is a closed list:
  findings of the per-proposition walk, findings of the premise check of an outline, stumbles
  from the readability sweep, items of an audit report that are to be fixed, and body paragraphs of
  one sentence that the author lists (joined to a paragraph beside them or left with a reason).
  Each finding is
  routed to its edit (the ledger, the manuscript and its sibling files, or an issue to file),
  shown first, and written only after the author confirms it. Use when the author says "fix these
  findings", "fix the stalls you found", "ship fixes", "apply the fixes", "修這幾個" after an
  examination or an audit, or "把這些只有一句的段落併掉", "merge these one-sentence paragraphs". Does not look for problems of its own: examining is
  /propositions:prop-proofread and /propositions:prop-audit; rewriting one passage the author
  points at is /propositions:prop-clarify.
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash
  - AskUserQuestion
---

# Fix — the findings the author names

This skill changes files only for findings the author names. It does not look for problems of
its own: it reports no finding beyond the ones it was given.

## Its input: these five sources and no other

The findings come from these five sources and no other:

1. Findings of the per-proposition walk of `propositions:prop-proofread` (Mode A: L1-L5 and
   location; Mode B: E1-E10 and location), as the § Findings table of its
   `.proofread/<file>.md` checklist records each one, or the `audit-finding` issue the walk
   escalated it to (its Step 4). The second walk of an empirical section (L1, L2, L3, L5 and
   location) records its findings in the table of a checklist of its own,
   `.proofread/ledger/<file>.md`. Or the findings of one of its readings for the obligations table, in
   the reader's reply under `.proofread/readings/`.
2. Findings of the premise check of an outline.
3. Stumbles from the readability sweep of `propositions:prop-proofread`, each with its category
   and its place.
4. Items of an audit report by `propositions:prop-audit` that are to be fixed.
5. Body paragraphs of one sentence that the author names: the author's own list, or the lines that
   `propositions single-sentence-paragraphs` printed (a command of version 0.9.0 of the
   tool, which is not released yet; until it is, the author gives a list of their own. This skill does
   not run it).

When the request names no findings, ask the author which ones to fix (AskUserQuestion). This
skill does not examine the manuscript to find some: that is `propositions:prop-proofread` or
`propositions:prop-audit`.

## Each fix is shown before it is written

For each finding the author names, choose the edit by its route below, show the change (the
diff of the ledger, the manuscript or the sibling file, or the title and body of the issue to
file), and write it only after the author confirms it (AskUserQuestion). A finding whose fix the
author declines is left as it is, and nothing is written for it.

A fix that adds a sentence to the manuscript, by any route, puts it into a paragraph that is
already there. When it makes a paragraph of its own instead, say why with the change.

## Routes

### Findings of the per-proposition walk

These routes are the walk's former Step 5, moved from `propositions:prop-proofread`; Mode A
(derivation, L1-L5) and Mode B (empirical, E1-E10) are the walk's two modes there. Where a route
says to re-validate, run `/propositions:prop-validate` after the edit.

Route each finding through `manuscript-jsonl-sync.md`:

- L1 / L3 cite-completeness → jsonl-only edit (add the missing UUID)
- L2 misclassification → fix `prop.claim_type`, then re-validate
- L4 "COMPRESS" (a camera-ready candidate: the prose is terser than the claim) → expand wording in main.tex, then sync `prop.text`
- L5 mismatch → fix `evidence_class`, verify against the schema

Mode B routes differently, because most findings are **not** ledger edits:

- E1 value drift → fix the prose to match the artifact, **and sweep every sibling file**
  (cover letter, highlights, slides, lay summary). A value fixed in one place and not the
  others is the same finding re-opened.
- E2 not computable → this is an authors' decision, not an edit. Record
  `evidence_class: not_computable`, surface it, and **do not** silently reword the claim into
  something the data does support — that substitutes your judgement for theirs.
- E3 / E4 figure findings → regenerate from the model, or withdraw the figure. Never patch the
  caption to match a figure you have not verified.
- E5 → either estimate the contrast, or restate it descriptively. Say which was done.
- E6 → weaken the assertion to the test's outcome. The title is the highest-yield surface.
- E7 → disclose the analytic N; do not quietly change the stated cohort.
- E8 → resolve what the variable *is* before touching any sentence that uses it.
- E9 → restate the claim for the components for which it holds, or report each component with its
  own estimate. Which of the two is the authors' choice.
- E10 → the authors choose which of the two exposures stays, or report the two as one. No sentence
  then claims a separate effect for each.

After each prose correction the value is re-checked against the artifact, as § Mode B ROI and
§ Provenance of `propositions:prop-proofread` say; that re-check is a pass of its walk, not of
this skill.

**Discipline**: E2, E5, E7, E8, E9 and E10 change what the paper claims. Those belong to the authors.
Produce the evidence and the options; do not decide.

Commit with a cross-link to the `.proofread` ledger entry.

### Findings of the readings for the obligations table

- Two propositions contradict each other → which one gives way is the author's decision. Show both with
  the words that conflict, then edit main.tex and sync `prop.text`.
- A structure sidecar does not say what the text does → `/propositions:prop-annotate`; this skill does
  not edit the sidecars.
- The profile does not fit → the author's decision: `"profile": "empirical"` in `_meta.json`, with a
  `schema_version` of 1.7 or later. The propositions that report the manuscript's own data then need an
  evidence class of that profile.
- A result of the manuscript's own data has another evidence class → fix `evidence_class`, then
  re-validate.
- A sentence of a method section interprets a result → move or reword it in main.tex, then sync the ledger.

### Findings of the premise check of an outline

A finding of the premise check is fixed by revising the outline, which is
`propositions:prop-outline-revise`; its procedure is not repeated here, and this skill does not
edit the outline files.

### Stumbles from the readability sweep

First read `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/reader-stumbles.md` (the nine reader
stumbles, and the fix of each) and `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/rewriting-method.md`
(how a stumble is rewritten). When either cannot be read, stop and name the file that is
missing; do not rebuild its text.

Each stumble is rewritten by § Procedure of `rewriting-method.md`, one stumble at a time, with
the fix that `reader-stumbles.md` gives for its category, keeping to § Voice and honesty of
`rewriting-method.md`.
The rewrite is shown, and written only after the author confirms it, as every fix here is.

### Items of an audit report

An item of a `propositions:prop-audit` report follows that report's triage (its Step 3 and
Step 4); the author names the items to fix. An issue the audit already filed for an item is not
filed again. An item whose fix is a manuscript or ledger edit is
shown and confirmed like the others, and a ledger edit is re-validated through
`/propositions:prop-validate`.

### Paragraphs of one sentence

First read `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/rewriting-method.md`. When it cannot be read,
stop and name it; do not rebuild its text. Then, for each paragraph the author named, one at a
time:

1. Read the paragraph and the ones around it. A line of the command marked `estimate` was counted
   from punctuation: when the paragraph holds more than one sentence, or is one of the four cases of
   § Where an added sentence goes, say so and leave it. When `article.json` says
   `"single_sentence_paragraphs": false`, tell the author and ask whether these are still wanted.
2. Find its place by the three steps of § Where an added sentence goes, and say which step gave it.
3. Show the change: the sentence in its new place, with the paragraph that takes it, or the
   reason why it stays. Move the sentence as it is; a word changed so that it fits (a "this" that
   would now point at something else) is named with the change.

After the author confirms, the ledger follows the manuscript with `/propositions:prop-sync`: the
text of the propositions is the same, their locations, their order and the paragraphs of
`structure.json` may not be.

## Cross-link

- `/propositions:prop-proofread` — the walk and the readability sweep whose findings this fixes
- `/propositions:prop-audit` — the audit whose items this fixes
- `/propositions:prop-validate` — re-validation after a ledger edit
- `/propositions:prop-sync` — the ledger after a sentence moved to another paragraph
- `/propositions:prop-clarify` — rewrites one passage the author points at, without a sweep
- `/propositions:prop-outline-revise` — revises the outline for a finding of the premise check
- Rule [`../../rules/manuscript-jsonl-sync.md`](../../rules/manuscript-jsonl-sync.md) — sync discipline for L1/L3/L4 fixes
