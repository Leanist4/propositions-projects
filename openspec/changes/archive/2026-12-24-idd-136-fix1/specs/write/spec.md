## MODIFIED Requirements

### Requirement: A whole manuscript is rewritten from an outline approved as a whole

`propositions write prepare --rewrite --outline <directory>` SHALL stage a rewrite of the whole manuscript. It takes neither `--outline-paragraph` nor `--heading` (exit 2). It reads the three outline files once and stages nothing unless the outline passes `propositions outline check` and stands as approved as a whole: every section stands as approved, the order of sections stands as approved, no section is removed since its approval, and no paragraph record names no section (as `propositions outline status` says). It copies every file of the input tree; the files other than the main file are recorded, with their SHA-256, as files a rewrite may change. Every file the run writes has to be named once (an included file cannot also be a sidecar) and none may be `_meta.json`, an outline file or `outline-trace.jsonl`. It prints `rewrite: every file of the input tree may change; list the outline records in <the map file>` in place of the line of a new paragraph. A `write.json` that holds the fields of both modes is refused.

`write check` on a rewrite SHALL report, and exit with 1 when any holds: a file of an input of the run (`_meta.json`, an outline file) or its copy changed; a staged file of the manuscript is not UTF-8; a line of either ledger writes a key twice, in any object of the line at any depth (the problem names the line), or a line of the original ledger has no id or shares its id with another line; a line of the original ledger is not exactly one line of the staged ledger (by id); such a line changed in anything other than `location`, `cites` and `retired`; a line that was retired changed its retirement in anything other than `replaced_by`; a new line is retired, or its id names several lines; the staged discourse sidecar is not one JSON object per line, or the staged structure is not JSON (both read as strict UTF-8); a live proposition of the staged ledger is located outside the staged input tree; the staging directory holds no `outline-map.jsonl`, or a line of it is not an object with exactly the keys `outline` and `first_prop`, names no paragraph record of the outline that is not dropped, names a proposition that is not exactly one live line of the staged ledger, names a proposition that does not start a paragraph (its line follows neither a blank line nor a sectioning line), or repeats an outline record or a proposition; a paragraph record of the outline that is not dropped is not listed. When `article.json` names destinations, the records that have to be listed, and may be, are those whose sections go to the document rewritten, as the requirement on destinations says. That a paragraph says what its record plans is the author's to confirm, not this check's. The order of the ledger's lines may change. It prints `rewrite: <n> file(s) changed, <n> new proposition(s), <n> outline record(s) listed`.

`write check` and `write commit` on a rewrite SHALL judge the staged files of the tree from the bytes they read once: the reading order, the paragraph starts and the commitments come from those bytes, and a file of the tree is read again from disk only to name a file `prepare` did not copy; whether an included file exists is still looked up on disk. `write commit` on a rewrite SHALL read the outline files and `outline-map.jsonl` once, judge, check and build the trace from those bytes before anything is written, and SHALL write nothing when a file of the tree, the ledger or a sidecar changed after `prepare`, `outline-trace.jsonl` changed (or appeared), or the outline no longer stands as approved as a whole; it then keeps a copy of every original in `backup/`, the old `outline-trace.jsonl` included, with `backup/restore.jsonl` naming the destination of each copy (and that the trace was absent, when it was); writes, among the main file, the other files of the tree, the ledger, the discourse sidecar and the structure sidecar, those whose bytes changed; and writes `outline-trace.jsonl` anew with one record per line of `outline-map.jsonl`, in its order, in the format of the capability `article-outline`: the old records name paragraphs of the text the rewrite replaces. When `article.json` names destinations, the old records of the other documents are kept, byte for byte, before the new ones.

#### Scenario: A manuscript is rewritten from its revised outline

- **WHEN** the outline stands as approved as a whole, and the copies rewrite a paragraph, retire its proposition, add a new one, reorder the ledger and list both outline records
- **THEN** `check` passes and `commit` writes the files and traces both records; a rewrite that loses or changes a proposition, or leaves a record unlisted, is refused

##### Example: a manuscript is rewritten from an outline approved as a whole

- **GIVEN** the structure fixture and an outline of one section `s-a` with paragraph records `p-1` and `p-2`, approved on line 1 with `whole` true
- **WHEN** after `write prepare --rewrite`, the last paragraph of the staged `main.tex` is replaced, its proposition is given a `retired` block, a new proposition for the new text is added, the first two lines of the ledger are swapped, `outline-map.jsonl` lists `p-1` with the first proposition and `p-2` with the new one, and `write check` and `write commit` run
- **THEN** `check` prints `rewrite: 1 file(s) changed, 1 new proposition(s), 2 outline record(s) listed` and exits with 0; `commit` exits with 0, `main.tex` has the new text, and `outline-trace.jsonl` has two records, for `p-1` and `p-2`, each with section `s-a` and approval line 1

##### Example: a rewrite that loses or changes a proposition is refused

- **GIVEN** the same rewrite, with a line removed from the staged ledger, the text of another line changed, and `outline-map.jsonl` listing `p-2` only
- **WHEN** `write check` and `write commit` run
- **THEN** `check` exits with 1 and names the removed line, the changed line and the unlisted record `p-1`; `commit` exits with 2

##### Example: a rewrite needs the outline approved as a whole

- **GIVEN** the same outline approved without `whole`
- **WHEN** `write prepare --rewrite` runs, and, on the approved outline, with `--outline-paragraph p-1` or with `--heading`
- **THEN** the first exits with 2 and says the order of sections does not stand as approved; the other two exit with 2

---

### Requirement: A rewrite may retire a passage moved to another document

When a passage moves from one document to another, the rewrites SHALL be run in two steps, each still writing one document: the document that receives the passage first, so that its ledger holds the new propositions, and then the document that gives it up, whose retirements name them as `{"ledger", "id"}` replacements (the capability `revise`). `write check` on a rewrite SHALL report, as a problem, each such replacement of a proposition the rewrite retires whose ledger, read from the directory of the original ledger (not of its staged copy), cannot be read, does not hold its id as exactly one live line, or is this ledger or its staged copy; an item of such a proposition that is neither an id nor a `{"ledger", "id"}` object is a problem too, and so is a `replaced_by` of such a proposition that is not a list. A retirement already in the original ledger is not judged again, unless the rewrite changed its `replaced_by`, as `propositions revise repoint` does when the rewrite retires the proposition it named: then `write check` SHALL report as a problem a `replaced_by` that was removed or is not a list, and each item of it that does not name exactly one live proposition, of the staged ledger or of the other ledger it names.

#### Scenario: A rewrite retires what replaced an earlier proposition

- **WHEN** the rewrite retires a proposition that an earlier retirement names in its `replaced_by`
- **THEN** `revise repoint` and then `revise retire`, on the staged ledger, lead to a ledger that `write check` accepts

##### Example: a rewrite retires what replaced an earlier proposition

- **GIVEN** the rewrite fixture, whose ledger also holds `earlier`, retired and replaced by the proposition the rewrite retires
- **WHEN** `revise retire` runs on the staged ledger, then `revise repoint` with the new proposition as what replaces `earlier`, then the first command again, and then `revise check`, `write check` and `write commit`
- **THEN** the first exits with 2 and names `revise repoint`; every other command exits with 0, and the ledger holds the new proposition in the `replaced_by` of `earlier`

##### Example: an earlier retirement changed in another way

| What changed in the retirement of `earlier` | `write check` exits with 1 and reports |
|---|---|
| its date | `earlier was retired, and its retirement changed in more than replaced_by` |
| `replaced_by` is `["zz"]`, an id the ledger does not hold | `earlier is replaced by zz, which is no proposition of the ledger` |
| `replaced_by` is `["earlier"]` | `earlier is replaced by earlier, which is retired` |
| `replaced_by` is `7` | `the replaced_by of earlier is not a list` |
| `replaced_by` was removed | `the replaced_by of earlier was removed` |
| `replaced_by` is `[7]` | `the replaced_by of earlier holds a value that is neither an id nor {"ledger", "id"}` |
| `replaced_by` names `s1` of `none.jsonl`, which is not there | `earlier is replaced by none.jsonl#s1, which is in a ledger that cannot be read` |

#### Scenario: The second rewrite names the propositions the first one wrote

- **WHEN** a rewrite retires a proposition with a replacement in another ledger
- **THEN** `check` looks the replacement up in that ledger

##### Example: a rewrite retires a passage moved to another document

- **GIVEN** the rewrite fixture, and `paper/supp/supp.jsonl` holding the live proposition `s1`
- **WHEN** the retired proposition of the staged ledger names `{"ledger": "../supp/supp.jsonl", "id": "s1"}` instead of the new proposition, and `write check` runs; and then it names `s9` instead
- **THEN** the first `check` exits with 0; the second reports that it `is replaced by ../supp/supp.jsonl#s9, which is no proposition of that ledger` and exits with 1

##### Example: a retirement whose replaced_by is not a list

- **GIVEN** the rewrite fixture
- **WHEN** the `replaced_by` of the retired proposition of the staged ledger is `"x"`, `{}`, `null` or `7`, and `write check` runs
- **THEN** it reports that the `replaced_by` of that proposition `is not a list`, and exits with 1
