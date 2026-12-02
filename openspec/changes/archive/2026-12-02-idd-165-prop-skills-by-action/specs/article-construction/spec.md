## ADDED Requirements

### Requirement: Each construction request is its own skill

What this specification calls annotation mode, next mode, write mode, reorganize mode and explain mode SHALL each be a skill of its own: `propositions:prop-annotate`, `propositions:prop-next`, `propositions:prop-write`, `propositions:prop-reorganize` and `propositions:prop-structure`, in that order. No skill SHALL offer two of them. In a requirement of this specification about one mode, "the skill" is the skill of that mode.

`propositions:prop-annotate` SHALL annotate in batches when the ledger holds 100 or more propositions and in one pass otherwise, and SHALL have a moves-only path that changes only `move` and `type`. The batch steps SHALL NOT be a skill of their own.

#### Scenario: A request names one skill

- **WHEN** a request is one of the five in the example
- **THEN** exactly the skill in its row carries it out

##### Example: the five requests

| Request | Mode in this specification | Skill |
| ------- | -------------------------- | ----- |
| annotate the structure of this manuscript | annotation mode | `propositions:prop-annotate` |
| say what the next sentence is to do | next mode | `propositions:prop-next` |
| write the next paragraph | write mode | `propositions:prop-write` |
| rewrite the manuscript from its approved outline | reorganize mode | `propositions:prop-reorganize` |
| how do the sentences of this paragraph relate | explain mode | `propositions:prop-structure` |

#### Scenario: A long ledger is annotated in batches by the same skill

- **WHEN** `propositions:prop-annotate` runs on a ledger that holds 100 or more propositions
- **THEN** it splits the work with `structure-batch.py split`, merges with `structure-batch.py merge`, and invokes no other skill of the plugin for the batches

### Requirement: Construction requests route to the skill of the request

The descriptions SHALL claim requests as follows. `propositions:prop-annotate`: requests about an article's overall structure, its commitments to the reader and the relation between consecutive propositions. `propositions:prop-structure`: requests about how the sentences of a paragraph relate to each other. `propositions:prop-next`: requests about what to write next. `propositions:prop-write`: requests to write the next paragraph. `propositions:prop-reorganize`: requests to rewrite a finished manuscript from its approved outline. Each of the five SHALL direct requests to split text into propositions to `propositions:prop-extract`. The descriptions of `propositions:prop-extract`, `propositions:prop-sync`, `propositions:prop-validate` and `propositions:prop-onboard` SHALL NOT claim construction requests.

#### Scenario: A next-sentence request

- **WHEN** a user asks what the next sentence of a draft section is to do
- **THEN** the request matches `propositions:prop-next` and not `propositions:prop-extract`

#### Scenario: A request about how sentences relate

- **WHEN** a user asks how the sentences of a paragraph relate to each other
- **THEN** the request matches `propositions:prop-structure`

## MODIFIED Requirements

### Requirement: Write mode writes one paragraph through the write commands, behind one confirmation

The `propositions:prop-write` skill SHALL add one paragraph at the end of a draft, after the paragraph that holds the last live proposition in reading order. `propositions:prop-next` still writes nothing; a request that does not say a paragraph is to be written belongs to `propositions:prop-next`.

Write mode runs, in this order: the preconditions of next mode and a check that the pinned tool runs; an agreement with the author, in one question, on what the paragraph does; `propositions write prepare`; the paragraph written in the staged manuscript file, after the line `prepare` names; its propositions, by steps 1 and 5 to 7 of the extraction skill on the staged copy, added at the end of the staged ledger; one record per new proposition added at the end of the staged discourse sidecar, and the paragraph added to the staged structure sidecar; the gates on the copies (`propositions write check`, the ledger validator, the structure validator with `--partial`, `propositions cite-order`); the new paragraph, propositions, records, placeholders and the diff of each of the four files shown to the author, who is asked once; and `propositions write commit` only on that confirmation. A change to the copies after the question runs the gates and asks again.

The paragraph never invents a result, a number or a citation: each is written `{PENDING: <what is to be supplied>}`, and a citation key may be used only when it is in the manuscript's bibliography file. A claim that changes what the paper argues is the author's. When the launcher runs nothing, write mode stops and offers next mode. When `commit` reports files already written, the skill reports them and where the originals are kept and stops; putting the originals back is the author's decision. The report lists every placeholder with its line, and says that the paragraph was checked mechanically and not proofread.

No executable check: the mode is instructions that a model follows; the commands it runs are tested under the capability `write`. The mode was run once by hand on the structure fixture with binary 0.4.0, from `prepare` to `commit`, and the ledger validator and the structure validator passed on the written files.

#### Scenario: The next paragraph is written into a draft

- **WHEN** the author asks to write the next paragraph into the draft and confirms what is shown
- **THEN** the skill writes it through `propositions write commit` and reports what was written, where the originals are, and every placeholder left

### Requirement: Write mode writes from an approved outline record, read back by a reader

`propositions:prop-write` SHALL, when the author asks to write from the outline, take its plan from one paragraph record of the outline: by default the first record in the paragraph file that does not carry `dropped`, whose section stands as approved (`propositions outline status`), and that `outline-trace.jsonl` does not name (`propositions outline trace`); another record only when the author names it. When there is none, the skill stops and says that the section has to be approved with `propositions:prop-approve`. The paragraph says the record's points in order and nothing the points do not say; a point with `pending` gets `{PENDING: <its pending text>}`; a record that carries `carry` is the block its `from` names, copied with only the changes its `edits` lists; the first record of a section whose heading is not in the draft comes with that heading line (`write prepare --heading`). `write prepare` runs with `--outline` and `--outline-paragraph`.

After the gates of write mode pass and before the author is asked, the skill SHALL write the paragraph record and the new paragraph to two files in the staging directory and dispatch the agent `propositions:outline-point-reader` (Read only) with those two paths and nothing else. The agent reports, as a closed list of two kinds, a point the paragraph does not say (or says in part, or contradicts) and a result, number or citation the points do not state. Its findings are shown to the author with the rest, as a reader's judgment; they are not entered in the obligations table. The skill does not write `outline-trace.jsonl`; `write commit` appends to it, and the skill runs `outline trace` after the commit.

No executable check: the mode is instructions that a model follows; the commands it runs are tested under the capabilities `write` and `article-outline`.

#### Scenario: A paragraph is written from the outline

- **WHEN** the author asks to write from an outline whose first untraced record is in an approved section, and confirms what is shown
- **THEN** the skill writes it through `write commit` with `--outline`, shows the reader's findings before asking, and `outline trace` lists the record afterwards

### Requirement: Reorganize mode rewrites a finished manuscript from its revised outline

The `propositions:prop-reorganize` skill SHALL rewrite a finished manuscript from an outline revised with `propositions:prop-outline-revise` and approved as a whole with `propositions:prop-approve`, through `propositions write prepare --rewrite`, behind one confirmation. It stops unless `propositions outline status` shows every section and the order of sections standing as approved. In the staged copies it writes the sections in the outline's order, each paragraph from one record: a record that carries `carry` is its `from` block copied with only its `edits`; any other says its points, keeping as written each sentence of its `from` passages that still says a point; `pending` points get placeholders; what is not a paragraph (preamble, title, bibliography) stays. It brings the staged ledger up with the revision procedure of `propositions:prop-sync`, retiring a proposition that is not found again with the new propositions of the record whose `from` names its passage as replacements (none when no record names it); rebuilds the two structure sidecars by the annotation procedure of `propositions:prop-annotate`; writes `outline-map.jsonl`; runs `write check`, the ledger validator, the structure validator, `revise check` and `cite-order` on the copies; dispatches `propositions:outline-point-reader` for each paragraph written from a record that does not carry `carry`; shows the author the diff of every changed file, the counts of propositions found again, retired and added, the placeholders and the readers' findings; asks once; and runs `write commit` on confirmation, reporting where the originals are (`backup/restore.jsonl`) and running `outline trace` after it. A change to the copies after the question runs the gates and the readers again and asks again.

No executable check: the mode is instructions that a model follows; the commands it runs are tested under the capabilities `write`, `revise` and `article-outline`. The core of the mode (prepare with `--rewrite`, `revise relocate --write` and `ledger-order --tex` on the staged copies, rebuilt sidecars, the map, the gates and the commit) was run by hand on the structure fixture with binary 0.6.0.

#### Scenario: A finished draft is reorganized

- **WHEN** the author asks to reorganize a finished draft whose revised outline stands as approved as a whole, and confirms what is shown
- **THEN** the skill writes the rewritten manuscript, the ledger and the sidecars through `write commit`, and `outline trace` lists one record per paragraph record

### Requirement: Write mode and reorganize mode follow the article file, the plan of commitments and the destinations

`propositions:prop-write` SHALL read the `banned` list of the staged `article.json`, when `write prepare` copied one, before it writes the paragraph, and not write those phrasings; when `write check` reports one, it rewords the paragraph and does not change `article.json`.

When it writes from an outline record, the skill SHALL: make the paragraph open and discharge exactly what the record's `opens` and `discharges` plan, with those ids and kinds in the records it adds, and nothing when another record of the outline plans commitments and this one does not; tell the author, before writing, each `[unread]` line that `write prepare` printed; when `write prepare` says the section goes to a part and names the files of another document, run it again with those files and the sidecars beside that ledger, and stop when `article.json` names no destination for the part; and, after the commit, when the outline or `article.json` carries a `length`, run `propositions outline length` (with `--written` when there are destinations) and report the section's line, the parts and the limit.

In reorganize mode the skill SHALL, with destinations, rewrite one document in a run: only the sections that go to it, with `outline-map.jsonl` listing only their records; and, when the revised outline moves content from one document to another, rewrite in two runs: first the document that receives it, then the document that gives it up, whose retirements name the new propositions as `{"ledger", "id"}` replacements and whose `revise` commands on the staged ledger get `--ledger-dir` with the directory of the original ledger (the capabilities `write` and `revise`).

No executable check: the modes are instructions that a model follows; the commands they run are tested under the capabilities `write` and `article-outline`.

#### Scenario: A paragraph of the supplement is written into the supplement

- **WHEN** the next record's section has `part` `supplement`, `article.json` names a destination for it, and the author asks to write from the outline
- **THEN** the skill prepares with the supplement's main file, ledger and sidecars, and the trace record carries `"part": "supplement"`

## REMOVED Requirements

### Requirement: Construction requests route to the construct skill

**Reason**: The construct skill is divided into five skills, one for each request, so no single description claims all construction requests.

**Migration**: The requirement "Construction requests route to the skill of the request" states which of the five descriptions claims each request.
