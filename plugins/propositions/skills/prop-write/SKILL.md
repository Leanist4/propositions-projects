---
name: prop-write
description: >-
  Write the next paragraph into the draft of a manuscript that has a propositions ledger: one
  paragraph after the last one written, with its propositions and structure records, drafted in
  staged copies, checked by the gates, shown with every placeholder and written only after one
  confirmation, through the plugin's write commands; also from an approved outline, one paragraph
  record at a time, read back against its points by a reader. It never invents a result, a number
  or a citation. Use whenever a user wants the next paragraph written ("幫我把下一段寫進稿件", "寫進稿件",
  "write the next paragraph", "write the next paragraph into the draft", "照綱要寫", "write from the
  outline", "write the next paragraph from the outline") — even if they never name this skill. When
  it is unclear whether a suggestion or a written paragraph is wanted, the request belongs to
  /propositions:prop-next. Not for rewriting a finished manuscript from its revised outline
  (/propositions:prop-reorganize), splitting text into propositions (/propositions:prop-extract),
  or making, changing or approving an outline (/propositions:prop-outline-draft,
  /propositions:prop-outline-revise, /propositions:prop-approve).
allowed-tools:
  - Read
  - Write
  - Edit
  - Bash
  - AskUserQuestion
---

# Write — the next paragraph of the draft

The user is writing; write the next paragraph into the draft, with its propositions and records,
behind one confirmation. "寫進稿件" / "write the next paragraph" means this skill. When it is
unclear whether the user wants a suggestion or a written paragraph, it is
`/propositions:prop-next`, which changes no file.

## Resolve scripts and paths

First read `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/scripts-and-paths.md` (the scripts, `LEDGER`
and `MAIN`, and what to do when there is no ledger) and
`${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/command-line-tool.md` (the launcher and what its exit
status says). When either cannot be read, stop and name the file that is missing; do not rebuild
its text.

Resolve the plugin root, then run the lines of "The scripts" in `scripts-and-paths.md` in the
same call, with this skill's own lines after them. The last line names the launcher, which the
steps below call as `"${CLI[@]}"`:

```bash
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"
# here the lines of "The scripts" in scripts-and-paths.md, then:
for f in "$VALIDATOR" "$ASSIGN" "$COVERAGE" "$VSTRUCT" "$STATE" "$LINKS"; do [ -f "$f" ] || { echo "missing $f"; exit 2; }; done
CLI=(bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}")
```

Establish `LEDGER` and `MAIN` as `scripts-and-paths.md` says.

Each Bash call is a new shell: begin every call below with the lines that "The lines that begin
every call" of `scripts-and-paths.md` names.

If `LEDGER/_meta.json` is missing, the manuscript has no ledger: point to
`/propositions:prop-onboard`, then `/propositions:prop-extract`.

## Write

This skill adds one paragraph at the end of the draft: after the paragraph that holds the last
live proposition in reading order. It writes four files, the manuscript file that gets the
paragraph, the ledger, `discourse.jsonl` and `structure.json`, and only through
`propositions write commit`, which writes nothing unless the files are as they were when the
copies were made and the copies differ from them only by a new paragraph. When it writes from an
outline, `write commit` also appends one record to `outline-trace.jsonl` in the outline directory
(O5). Everything is drafted in those copies.

### W1 — Preconditions

The same as N1 of `/propositions:prop-next`: the ledger passes the validator and the sidecars pass `--partial`. Then check
that the tool is there:

```bash
"${CLI[@]}" write prepare --help > /dev/null
```

Exit 3 means the pinned tool is not installed (it is a macOS binary): say that this skill needs
it, offer `/propositions:prop-next` instead, and stop.

### W2 — Decide what the paragraph does

Run N2 to N5 of `/propositions:prop-next` for the first sentence of a new paragraph, or take the plan the author gives. Agree
with the author, in one question (AskUserQuestion), what the paragraph does: what it attaches
to, which commitments it advances, and its claims. A claim that changes what the paper argues is
the author's to make; when the author has not made it, write a placeholder for it.

Each example, definition or result comes after text that raises the question it answers: earlier
in the paragraph, or anywhere in the text before it (the obligation group `motivation`, axiom
`academic-writing/A2_motivated_by_prefix`; issue 139). When nothing before an example, a
definition or a result raises its question, write the sentence that raises it first, or tell the
author that nothing does (W8). The sentence may only restate what the paragraph agreed in this
step already argues; a sentence that would state a choice, a gap or a claim the author has not
made is a placeholder, as above. Unlike an outline point, which is written into the plan without
showing the text, this sentence is shown at W8 before anything is written. No command checks this:
in an outline the premise check looks for it, and in written text it is this skill's judgment.

When what was agreed comes to one sentence, do not write it as a paragraph of its own by default.
Read § Where an added sentence goes of
`${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/rewriting-method.md` (when it cannot be read, stop and name
it), and name the paragraph that would take the sentence. This skill only adds a paragraph at the
end, so it does not write into that one: give the author the sentence and its place, and point to
`/propositions:prop-sync` for the ledger once the author has put it there. Go on to W3 with a
paragraph of one sentence only when no paragraph fits, or the author wants it so, and keep the
reason for W8.

Never invent a result, a number or a citation. Write each as a placeholder
`{PENDING: <what is to be supplied>}`. It needs no macro, compiles as it is and shows in the PDF.
A citation key may be used only when it is in the manuscript's bibliography file; any other
citation is a placeholder.

### W3 — Prepare the copies

```bash
WRITE_STAGE=$(mktemp -d)/write; echo "WRITE_STAGE=$WRITE_STAGE"
"${CLI[@]}" write prepare --jsonl "$LEDGER/main.jsonl" --tex "$MAIN" \
  --structure "$LEDGER/structure.json" --discourse "$LEDGER/discourse.jsonl" --stage "$WRITE_STAGE"
```

It prints the line after which the paragraph goes and the path of each copy: the manuscript
file, the main file, the ledger, `structure.json` and `discourse.jsonl`. Every later step uses
those paths. Exit 2 names what it refused; a warning names a retired proposition whose location
will shift. Edit nothing outside the staging directory from here on, and in the staging
directory only these four copies and, when writing from an outline, the two files O4 writes for
the reader.

`prepare` copies `article.json` too (`docs/OUTLINE.md` of this plugin, "article.json"), as a file
that may not change, when there is one: the one beside the ledger, or, in a run with an outline
(O3, or G2 of `/propositions:prop-reorganize`), the one in the outline directory. After every `prepare` that succeeds, look whether
`$WRITE_STAGE/article/article.json` is there, and read it before any manuscript text is written or
changed: its `banned` list names phrasings that are not to appear in the article, each with a
reason. Do not write them. Exit 2 that names `article.json`
means the file is not in its format; say what was printed and stop, the author corrects it.

### W4 — Write the paragraph in the copy

In the staged manuscript file, after the line `prepare` named, add one blank line and the
paragraph: one run of non-blank lines, ending with a line ending. When text follows, the line
after the paragraph has to be blank; add one. Write no other line.

### W5 — Its propositions

Follow steps 1 and 5 to 7 of `/propositions:prop-extract` on the staged manuscript file, over the
lines of the new paragraph. Locations use the staged file's line numbers, which are the numbers
the lines will have after the commit. Then add the lines with the new ids at the end of the staged
ledger:

```bash
EXTRACT_STAGE='<the STAGE that step 5 of /propositions:prop-extract printed>'
cat "$EXTRACT_STAGE/new.ids.jsonl" >> "<staged ledger>"
```

The coverage check runs with `--tex <staged manuscript file> --main <staged main file>`. Any text
it reports uncovered is extracted, or the author accepts leaving it out.

### W6 — Its records

Add one record per new proposition at the end of the staged `discourse.jsonl`, chosen as in
`/propositions:prop-annotate` (A3): `head` and `relation` inside the new paragraph, `move`, and `opens` or
`discharges` for the commitments W2 agreed. Add the new paragraph to the staged `structure.json`
as `/propositions:prop-annotate` records a paragraph. Only add to it: `write check` refuses a structure that
loses or changes anything it had.

### W7 — Run the gates on the copies

```bash
"${CLI[@]}" write check --stage "$WRITE_STAGE"
python3 "$VALIDATOR" --jsonl "<staged ledger>" --meta "$WRITE_STAGE/ledger/_meta.json" --tex "<staged main file>"
python3 "$VSTRUCT" --jsonl "<staged ledger>" --structure "<staged structure.json>" \
  --discourse "<staged discourse.jsonl>" --partial
"${CLI[@]}" cite-order --jsonl "<staged ledger>" --tex "<staged main file>"
```

All four have to pass: the first three exit 0, and `cite-order` prints no `WARN` line
that names a new proposition, unless the proposition that cites is in the abstract, which may
point forward. A forward citation of the abstract, or one the draft already had, is reported, not
fixed here. When one fails, fix the copies and run all four again. `write check`
prints the lines that hold a placeholder; they are allowed, and the report lists them. A line
`<file>:L<n>: the banned phrasing "…" (<reason>)` is a phrasing of `article.json` in the new
paragraph: reword the paragraph and run the gates again. Do not change `article.json` to make
the check pass; when the author says the phrasing is wanted here, the author changes the list,
and this skill starts again from W3.

Two reports are not about the draft and are not fixed in the copies: an input that changed
after prepare (`article.json`, `_meta.json`, an outline file, or one of its copies), and a
`write.json` that no longer names what prepare copied (`prepare again`). The staging directory
can no longer be used: start again from W3 (O3, or G2 of `/propositions:prop-reorganize`) in a new one. Never edit
`write.json`, and never edit a staged copy of an input to make a check pass. A launcher
exit of 3 counts as not run, and this skill then stops: nothing is written without the check.

### W8 — Show it and ask once

Show the author:

- the new paragraph as it will stand in the manuscript, with its line numbers;
- the new propositions as a table (location, claim_type, evidence_class, first words);
- the new records (head, relation, move, commitments);
- each example, definition or result of the paragraph whose question nothing before it raises
  (W2), or that there is none, and each sentence written to raise such a question;
- when the paragraph is one sentence, the reason why it is a paragraph of its own (W2);
- from an outline, each topic sentence and linking sentence that O2 allowed, and, when the points
  stand in another order than the record's, both orders;
- the placeholders and their lines;
- `diff -u` of each of the four files against its copy.

Then ask once (AskUserQuestion): write it, change something, or stop. The answer covers only what
was shown. If anything in the copies changes afterwards, run W7 again and ask again.

### W9 — Write on confirmation

```bash
"${CLI[@]}" write commit --stage "$WRITE_STAGE"
```

Exit 0 lists the files written and where the originals are kept (`$WRITE_STAGE/backup/`). Exit 2
writes nothing when the files changed after W3 or the check fails: say why, and start again from
W3 if the author wants to. When the message names files already written, a write failed part
way: report which files were written and where the originals are, and stop. Putting the
originals back is the author's decision; do not do it unasked.

After a commit, the draft has a new end: `/propositions:prop-next` and this skill start again from it.

### Writing from an outline

When the author asks to write from the outline ("照綱要寫", "write the next paragraph from the
outline"), this skill takes its plan from one paragraph record of an approved outline (the
outline's format: `docs/OUTLINE.md` of this plugin, "Writing text from the outline"). The steps
are W1 to W9, with these differences.

**O1 — Which record.** Establish `OUTDIR`, the directory that holds the outline files, from the
request or by asking once. When `$OUTDIR/article.json` has `destinations`, a part of the article
can be another document (two parts can also name the same one). `outline trace` then checks the
records of the document whose ledger it is given and lists the others as `in the document of the
part <part>`: run it once for the ledger of each document the destinations name, so that a
record written into any of them counts as written. `outline status` takes the directory alone.
Then:

```bash
OUTDIR='<outline directory>'
"${CLI[@]}" outline status "$OUTDIR"
"${CLI[@]}" outline trace "$OUTDIR" --jsonl "$LEDGER/main.jsonl"
```

`outline trace` exits 2 when there is no `outline-trace.jsonl` yet; that means nothing has been
written from the outline. The record to write is the first line of `outline-paragraphs.jsonl`
that does not carry `dropped`, whose section the status shows as `stands as approved`, and that
the trace does not name. When the directory holds `outline-choices.jsonl` (`docs/OUTLINE.md`,
"Paragraphs of which only some will stay"), read it: a record that an option of a group without
`chosen` names, and a record of an option other than the one `chosen` counts, is not written. Name
the group to the author when it waits; the choice is made with `/propositions:prop-outline-revise`.
The installed command may not know that file yet: `outline status` then prints no line that begins
`groups that wait for a choice`, and `write prepare` does not refuse such a record. In that case take
what stands as approved from the first command under "status" in
`${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/outline-actions.md`, run as that file says: the installed one
does not see a choice that was changed after its approval. When the trace names a record of an option
that was not chosen and its proposition is not retired, that paragraph is still in the manuscript
(`outline trace` reports it when it knows the file): tell the author to take it out, and to retire its
propositions with `/propositions:prop-sync`, before another option is written.

Tell the author which record is to be written, and stop when there is none: a
section that does not stand as approved is approved first, with `/propositions:prop-approve`. Text is
written in the order of the paragraph file; a record further down is written only when the author
asks for it by its id.

**O2 — Instead of W2.** The paragraph says the record's points, in their order, and nothing that
the points do not say.

A record that says what its paragraph is for, that is, one that carries `enters_with` or
`hands_on` and not `carry`, allows three things more. The list is closed: nothing is added because
it is like one of them.

1. A topic sentence: one sentence, the first of the paragraph, that says what the paragraph is
   for. Take it from `enters_with` and the points.
2. Linking sentences, each leading the reader from one point to the next, or from the text before
   the paragraph into it or on to the text after it (`hands_on`).
3. When the record carries `"order": "free"`, the points in the order that reads best.

Neither sentence makes a claim that no point states: no result, number, citation, reason,
comparison, limit or definition. When the paragraph cannot be linked without one, that claim is a new
point: say so at W8, and point to `/propositions:prop-outline-revise`. Write such a sentence only where a reader needs it; the keys
allow it and do not ask for it. In W5 each is a `commentary`, and in W6 its `move` is
`transition`. A record with neither key gets none of the three.

A point with `pending` gets a placeholder `{PENDING: <the pending text>}`
for what it names. A record that carries `carry` is the block its `from` names, copied character
for character, with only the changes its `edits` lists. The rule of W2 on what comes first holds
here too: when a point gives an example, a definition or a result whose question nothing earlier
raises, say so at W8 instead of reordering the record's points, which are the outline's. A record
whose text comes to one sentence is written as the paragraph the approved outline plans; W8 says
that it is one sentence, and joining it to another record is a change of the outline
(`/propositions:prop-outline-revise`). A citation is the key a point's `basis` or
the manuscript's bibliography gives; any other is a placeholder. When the record is the first of
its section and the section's heading is not in the draft yet, the paragraph comes with the
heading line, written from the section record's `heading`.

The record can plan commitments: `opens` lists the commitments its paragraph opens, each with an
id and a kind, and `discharges` the ids it discharges. The paragraph then does exactly that, and
in W6 its records carry those ids and kinds as written, on the propositions that open or
discharge them. When any record of the outline that is in the article (not dropped, and not in an option that was
not chosen) carries either key and this
one carries neither, its paragraph opens and discharges nothing. When no record carries either,
the commitments are chosen as in W2. `write check` compares the staged records with the plan and
reports each difference (W7): fix the paragraph or its records; a plan that is wrong is changed
with `/propositions:prop-outline-revise` and the section approved again with `/propositions:prop-approve`, not here.

**O3 — Instead of the W3 command.** Add the outline, and `--heading` when O2 writes a heading:

```bash
WRITE_STAGE=$(mktemp -d)/write; echo "WRITE_STAGE=$WRITE_STAGE"
"${CLI[@]}" write prepare --jsonl "$LEDGER/main.jsonl" --tex "$MAIN" \
  --structure "$LEDGER/structure.json" --discourse "$LEDGER/discourse.jsonl" --stage "$WRITE_STAGE" \
  --outline "$OUTDIR" --outline-paragraph "<record id>" [--heading]
```

Exit 2 names why the record cannot be written from: the outline does not pass `outline check`,
the id names no record or a dropped one, the record waits for a choice or is in an option that was
not chosen, or the section does not stand as approved.

With `destinations` in `$OUTDIR/article.json`, exit 2 can also say that the section goes to a
part and name the `--tex` and `--jsonl` to give: that part is another document. Run `prepare`
again with those two files and with the `structure.json` and `discourse.jsonl` beside that ledger
(ask the author where they are when they are not there; a document with no ledger yet is set up
first, with `/propositions:prop-onboard`), and use that document's files in every
later step. Before going on, run the preconditions of W1 (the validator and the structure
validator) on that document's ledger and sidecars: they were run on another document. When it
says that `article.json` names no destination for the part, stop: the author adds one. A run with an outline reads `article.json` from `OUTDIR`, not from the directory of the
ledger.

`prepare` prints a line that begins with `[unread]` for each included file of the record's
section, or of a section above it, that was not read when the outline was derived. Tell the
author at once, before writing: the outline does not say what those files hold, so the section's
plan may leave out what they say. Go on when the author says to, and repeat the lines in W8.

**O4 — Between W7 and W8, the reader.** Write the paragraph record, as one JSON object, to
`$WRITE_STAGE/outline-record.json`, and the new paragraph, exactly as it stands in the staged
manuscript file, to `$WRITE_STAGE/paragraph.tex`. Then dispatch the agent `propositions:outline-point-reader`
with a task message that holds those two paths and nothing else. It reports points the paragraph
does not say, results, numbers or citations the points do not state (for a record that says what
its paragraph is for, any claim they do not state), and points in another order when the record
does not leave it free. Show its findings in W8
with the rest; they are a reader's judgment, not a check, and the author decides what to change.
After a change to the copies, run W7 and the reader again.

**O5 — After W9.** `write commit` appends the record to `outline-trace.jsonl` itself; do not
write that file. Run `outline trace` once more and report its count.

When a section record carries `length` or `$OUTDIR/article.json` has `length`, report the
lengths as well:

```bash
"${CLI[@]}" outline length "$OUTDIR" --jsonl "$LEDGER/main.jsonl" --tex "$MAIN"
```

With `destinations`, give `--written` in place of `--jsonl` and `--tex`: each part is counted
from its own document. Report the line of the section just written, the lines of the parts and
the `limit` line, and say which are marked as over. The numbers are an estimate in words and stop
nothing; what to cut is the author's decision.

## Report

- **Write**: what the paragraph does (from an outline: the record's id, and the reader's findings
  with what the author decided), the gates (W7), what was written and where the originals
  are, or that the author stopped and where the copies are. List every placeholder with its
  line: the paragraph is not finished while one remains. Say that the paragraph was checked
  mechanically and not proofread; `/propositions:prop-proofread` and `/propositions:prop-clarify`
  run when the author asks.
