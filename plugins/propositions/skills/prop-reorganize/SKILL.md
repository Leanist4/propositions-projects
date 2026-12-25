---
name: prop-reorganize
description: >-
  Rewrite the manuscript from its approved outline (reorganize): every paragraph of a finished
  draft is written again from one paragraph record of an outline revised and approved as a whole,
  sections in the outline's order, with the ledger brought up through the revise commands and the
  structure sidecars annotated again, all in staged copies; five gates and a reader for each
  paragraph written from a record run before one confirmation, and the whole manuscript is
  written in one commit. Also makes a preview: copies of the rewritten manuscript to read before the
  outline is approved, which are never written back. Use whenever a user wants to reorganize a finished draft from its revised
  outline ("重組草稿", "照改過的綱要重寫", "reorganize the draft", "rewrite the manuscript from its
  approved outline"), or to see the reorganized draft before approving its outline ("先看重組後的草稿",
  "show me the draft first", "preview the reorganization") — even if they never name this skill. Not for reordering a paper that has no
  approved outline yet (/propositions:prop-outline-draft), writing one more paragraph into a draft
  (/propositions:prop-write), making, revising or approving the outline
  (/propositions:prop-outline-draft, /propositions:prop-outline-revise, /propositions:prop-approve),
  or splitting text into propositions (/propositions:prop-extract).
allowed-tools:
  - Read
  - Write
  - Edit
  - Bash
  - AskUserQuestion
---

# Reorganize — the whole manuscript from its revised outline

## Resolve scripts and paths

First read `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/scripts-and-paths.md` (the scripts, `LEDGER`
and `MAIN`, and what to do when there is no ledger) and
`${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/command-line-tool.md` (the launcher and what its exit
status says). When either cannot be read, stop and name the file that is missing; do not rebuild
its text.

Resolve the plugin root, then run the lines of "The scripts" in `scripts-and-paths.md` in the
same call, with this skill's own lines after them. The last line names the launcher, which every
step below calls as `"${CLI[@]}"`:

```bash
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"
# here the lines of "The scripts" in scripts-and-paths.md, then:
for f in "$VALIDATOR" "$COVERAGE" "$VSTRUCT" "$MIGRATE"; do [ -f "$f" ] || { echo "missing $f"; exit 2; }; done
CLI=(bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}")
```

Establish `LEDGER` and `MAIN` as `scripts-and-paths.md` says.

Each Bash call is a new shell: begin every call below with the lines that "The lines that begin
every call" of `scripts-and-paths.md` names.

If `LEDGER/_meta.json` is missing, the manuscript has no ledger: point to
`/propositions:prop-onboard`, then `/propositions:prop-extract`.

## Reorganize

This skill rewrites a finished manuscript from its revised outline (`docs/OUTLINE.md` of this
plugin, "Writing text from the outline"): every paragraph of the new text comes from one paragraph
record, sections in the outline's order. It is one write of the whole manuscript behind one
confirmation, through `propositions write prepare --rewrite`. "重組草稿", "照改過的綱要重寫",
"reorganize the draft" mean this skill.

**G1 — The outline first.** The plan is made with `/propositions:prop-outline-draft`, `/propositions:prop-outline-revise` and `/propositions:prop-approve`, not here: derive the
outline from the manuscript, revise it as the author says, and record the author's approval of the
whole outline. Then establish `OUTDIR` (O1 of `/propositions:prop-write`) and check:

```bash
OUTDIR='<outline directory>'
"${CLI[@]}" outline status "$OUTDIR"
```

Every section has to stand as approved, and so does the order of sections; otherwise stop and say
that the outline has to be approved as a whole first, and that the reorganized draft can be read
before that ("Preview"). When the directory holds
`outline-choices.jsonl`, read it (`docs/OUTLINE.md`, "Paragraphs of which only some will stay"):
while a group has no `chosen`, stop and name it to the author. The records of the options that were
not chosen are not part of the rewrite and are not in the map. The installed command may not know
that file yet: when, after G2, `outline/` of the staging directory has no copy of it, stop, and say
that the paragraphs that do not stay are first left out of the outline with
`/propositions:prop-outline-revise`. The preconditions of W1 of `/propositions:prop-write` hold as well.

**G2 — Prepare.**

```bash
WRITE_STAGE=$(mktemp -d)/write; echo "WRITE_STAGE=$WRITE_STAGE"
"${CLI[@]}" write prepare --jsonl "$LEDGER/main.jsonl" --tex "$MAIN" \
  --structure "$LEDGER/structure.json" --discourse "$LEDGER/discourse.jsonl" --stage "$WRITE_STAGE" \
  --outline "$OUTDIR" --rewrite
```

It prints the path of `outline-map.jsonl` and of each copy. Edit only the copies from here on.
Read the `article.json` that `prepare` copied as W3 of `/propositions:prop-write` says, before any text is rewritten.

It prints an `[unread]` line for each included file that was not read when the outline was
derived, for every section; tell the author before rewriting, as in O3 of `/propositions:prop-write`. With `destinations` in
`$OUTDIR/article.json`, a rewrite is of one document: give the main file, ledger and sidecars of
that document, and rewrite only the sections that go to it (a section goes to its own `part`,
else to the part of the section it is under, else to `main`). The sections of another document
are rewritten in a run of their own. When the revised outline moves content from one document to
another, rewrite in two runs (issue 133): first the document that receives it, so that its ledger
holds the new propositions, committed; then the document that gives it up, whose retirements name
those propositions in the other ledger (G4). Tell the author the order before the first run. `prepare` also refuses when any
section that is not dropped goes to a part for which `article.json` names no destination, even a
section of another document: stop and tell the author which part needs one.

**G3 — Rewrite the copies.** Follow the outline: its sections in order, each with its heading
line, and in each section its paragraph records in order. A record that carries `carry` is the
block its `from` names, copied character for character with only the changes its `edits` lists. Any
other record says its points, in order: where a sentence of the passages its `from` names still
says a point, keep that sentence as it is written, so that its proposition is found again in G4.
A record that carries `enters_with` or `hands_on` allows a topic sentence, linking sentences and,
with `"order": "free"`, another order of its points, as O2 of `/propositions:prop-write` says and no
further. A point with `pending` gets `{PENDING: <the pending text>}`; results, numbers and citations follow
the rules of O2 of `/propositions:prop-write`, and so does what comes first (an example, a definition or a result whose question
nothing earlier raises is told to the author in G8). Keep what is not a paragraph as it was: the preamble, `\begin{document}`, the
title, the bibliography, `\end{document}`. Change an included file only when the outline moves
text into or out of it.

**G4 — Bring the ledger up, in the copies.** Run the revision procedure of `/propositions:prop-sync` (R1
to R6 there, and R8 for the new propositions) on the staged ledger and the staged main file, with these choices:

- In its retire step, the replacements of a proposition that is not found again are the new
  propositions of the paragraph whose record names, in `from`, the passage the proposition stood
  in, other than its topic sentence and its linking sentences (`commentary` with the move
  `transition`): these make no claim, so no citation may be moved to one. When only those are new, it has no
  replacement. A proposition in a passage no record names is retired with no replacement: its text
  was dropped. Say which propositions are retired and with what.
- Run its commands on the staged paths (`--jsonl <staged ledger> --tex <staged main file>`), never
  on the ledger.
- When the passage moved to another document (the second of the two runs), its replacements are
  the propositions that the first run wrote in that document's ledger: write each one
  `<ledger>#<id>`, the path relative to the directory of the original ledger (not of the staged
  copy), and give `revise retire`, `revise redirect` and `revise check` `--ledger-dir "<directory
  of the original ledger>"`, in this run and in every later rewrite of this document. A citation
  is not carried into the other ledger: `redirect` drops it and says so. The propositions of a
  moved paragraph are those of the other ledger from the `first_prop` the first run traced for
  it, in reading order, up to the next traced paragraph.
- When `revise check` reports an item of another ledger that is retired (the receiving document
  retired it later), no command can change that retirement and the rewrite refuses to: stop and
  tell the author that the retirement in the original ledger has to be edited by hand, outside
  a rewrite, before this document can be rewritten.

**G5 — Rebuild the sidecars, in the copies.** The paragraphs changed, so `discourse.jsonl` and
`structure.json` are annotated again for the new text, as `/propositions:prop-annotate` does (A2 to A4), in the
staged copies.

**G6 — The map.** Write `$WRITE_STAGE/outline-map.jsonl`: one line `{"outline": <record id>,
"first_prop": <id>}` per paragraph record that is not dropped, in the order of the paragraph file,
naming the proposition that starts the paragraph written from it. With `destinations`, list only
the records whose sections go to the document being rewritten.

**G7 — The gates, on the copies.**

```bash
"${CLI[@]}" write check --stage "$WRITE_STAGE"
python3 "$VALIDATOR" --jsonl "<staged ledger>" --meta "$WRITE_STAGE/ledger/_meta.json" --tex "<staged main file>"
python3 "$VSTRUCT" --jsonl "<staged ledger>" --structure "<staged structure.json>" --discourse "<staged discourse.jsonl>"
"${CLI[@]}" revise check --jsonl "<staged ledger>" --ledger-dir "<directory of the original ledger>"
"${CLI[@]}" cite-order --jsonl "<staged ledger>" --tex "<staged main file>"
```

Run the structure validator with `--partial` only when the manuscript was unfinished before the
rewrite. All five have to pass (`cite-order` as in W7 of `/propositions:prop-write`). When one fails, fix the copies and run them
all again. On a rewrite `write check` also reports a banned phrasing of `article.json` anywhere in
the staged manuscript, a paragraph that does not open and discharge what its record plans (when
the outline plans commitments), and a file the staged manuscript includes that `prepare` did not
copy: a rewrite cannot add a file to the input tree.
The two reports that W7 of `/propositions:prop-write` says are not about the draft are handled as that step says, starting again from G2; a launcher exit of 3 counts as not run, as that step says, and this skill then stops.

**G8 — The readers, then show it and ask once.** For each paragraph written from a record (not a
record that carries `carry`), dispatch `propositions:outline-point-reader` as in O4 of `/propositions:prop-write`, the record and
that paragraph in two files of the staging directory; dispatch them together. Then show the author:

- `diff -u` of every file that changed against its copy (the main file, any included file, the
  ledger, the two sidecars);
- how many propositions were found again, retired (and with which replacements), and added;
- the placeholders and their lines;
- each topic sentence and linking sentence written because its record allows it, and each paragraph
  whose points stand in another order than its record's;
- each example, definition or result whose question nothing before it raises (G3), or that there
  is none;
- the readers' findings, record by record.

Ask once (AskUserQuestion): write it, change something, or stop. A change to the copies runs G7
and the readers again, then asks again.

**G9 — Write on confirmation.**

```bash
"${CLI[@]}" write commit --stage "$WRITE_STAGE"
```

It writes the files that changed and writes `outline-trace.jsonl` anew from the map. With
`destinations`, the records of the other documents are kept as they were, before the records of
the map, which then carry their `part`: those kept records are not stale. The originals
are in `$WRITE_STAGE/backup/`, and `backup/restore.jsonl` says where each came from (the old trace
included). When a write fails part way, report what was written and that list, and stop: putting
the originals back is the author's decision. Then run `outline trace` and report its count, and
the lengths as in O5 of `/propositions:prop-write` when the outline or `article.json` has a `length`.

When the author changes the `banned` list of `article.json` after text was written, a document
is compared with `"${CLI[@]}" phrasing --tex "$MAIN" --article <the article file>`: it reads the
input tree of that main file and no other, so with `destinations` run it once for each main
file they name, and say which document could not be compared. Exit 1 lists each occurrence
with its line. Report them; rewording them is a revision the author
asks for.

## Preview

The author can ask to read the reorganized draft before approving the outline: where the sections went
and how the sentences join are easier to judge on the page than in a list of sentences. A preview is a
set of copies. It changes nothing in the repository, it is never written back, and accepting it is
**not** an approval of the outline: only words of the author about the outline are
(`/propositions:prop-approve`).

**V1 — Prepare.** The outline is derived and revised as the author says; it need not stand as
approved. Establish `OUTDIR`, and run the command of G2 with `--preview` added after `--rewrite`, in a
staging directory of its own. The launcher's exit 3, or a message that the option `--preview` is
unknown (the installed tool is older than 0.9.0), means that this skill cannot make a preview here:
say so and stop. When a group of `outline-choices.jsonl` has no `chosen`, ask which option the preview
is to show; that is no choice of the author's for the outline, and nothing is written there. Before
anything is edited, keep the text the preview starts from, for V5:
`cp -R "$WRITE_STAGE/manuscript" "$WRITE_STAGE/before"`.

**V2 — Write it.** Write the copies as G3 says. Leave the staged ledger and the sidecars as they are,
and write no `outline-map.jsonl`: G4 to G6 are for a rewrite. While writing, keep
`$WRITE_STAGE/preview-records.jsonl`, one line `{"outline": <record id>, "starts": <the opening words
of its paragraph>}` for each paragraph; it is for V4, and no command reads it.

**V3 — Check and show.** `"${CLI[@]}" write check --stage "$WRITE_STAGE"` lists each live proposition
whose text is not in the preview word for word, and how many there are. Compare the list with what was
rewritten: a proposition is there because its sentence was reworded, because the outline leaves its
passage out, or because something was lost by mistake. Correct the last kind and run it again. Then
keep the text as it is shown: `rm -rf "${WRITE_STAGE:?}/shown" && cp -R "$WRITE_STAGE/manuscript"
"$WRITE_STAGE/shown"` (without the `rm`, a second copy would land inside the first). Show the author:

- the staged main file, and the PDF when the author wants one (compile a copy outside the
  repository);
- the sections in their new order, with the ones that moved;
- each paragraph that was reworded, by `diff -u` against the original file, and each passage that is
  left out;
- the propositions of the list, each with its reason, and the placeholders with their lines.

Say that nothing was written, and that the outline still has to be approved before anything is: with
`/propositions:prop-approve`, in words about the outline as that skill shows it, not about this text.

**V4 — Bring the author's changes back to the outline.** The author may answer in words, or edit the
staged files. For edits, compare the files with `shown/`. Take the changes one at a time and find the
record of each with `preview-records.jsonl`:

- a paragraph moved, joined, split, added or left out, a section moved, a heading changed, or a
  sentence that says something else: a change of the outline. Propose the change of the record in the
  outline's terms, and make it with `/propositions:prop-outline-revise` when the author agrees;
- wording that leaves what the paragraph says as it was: nothing in the outline changes. Keep it for
  the rewrite.

Tell the author of each change which of the two it is, and leave none out: a change that is only in the
preview is lost when the manuscript is rewritten. Do not derive the outline again from the preview;
that would lose the ids, the sources and the keys the author gave.

When the author wants to read it once more after the outline changed, make a new preview: V1 in another
staging directory, because `write check` reports an outline that changed after `prepare`. Compare the
two `before/` directories as V5 does, copy the files of the earlier `manuscript/` and its
`preview-records.jsonl` into the new directory, bring the text into line with the outline, and repeat
V3. When only wording changed, the directory stays, and V3 is repeated in it.

**V5 — After the approval.** When the outline stands as approved as a whole, start at G1 in a new
staging directory. Before G3 edits anything there, see whether the manuscript changed after the
preview was made: `diff -r "<staging directory of the preview>/before" "$WRITE_STAGE/manuscript"`.
Each difference is a change the author made in the manuscript since; carry it into the text that is
taken over, and tell the author, or the old text would undo it. In G3 take over the
text of the preview, `shown/` with the author's wording, for every record that is as the preview had it, so that the author does not read a second version of it,
and write anew only what changed. The gates, the readers and the confirmation are the same as ever.
The staging directories of the preview can be removed once the rewrite is written (G9), or when the
author gives the reorganization up; not before, since the text taken over is only there.

## Report

- **Reorganize**: the outline's status, the counts of G8, the gates (G7), the readers' findings and
  what the author decided, what was written and where the originals are (`backup/restore.jsonl`),
  or that the author stopped and where the copies are; every placeholder with its line.
- **Preview**: that nothing was written; where the copies are; how many propositions are not in the
  preview word for word, and why; the changes carried back to the outline, and the ones that are
  wording only; and that the outline waits for its approval.
