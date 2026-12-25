## MODIFIED Requirements

### Requirement: The comparison with banned phrasings is not passed over

The comparison of a text with a banned phrasing SHALL treat two spellings that differ only in letter case as the same, also where a language writes the cases with different letters (`ß` and `SS`, the two lower-case sigmas). White space at the beginning or the end of a phrase is one space there: the phrase ` cat ` occurs where `cat` stands between two spaces, a line break counting as one, and not inside `concatenate`. Every occurrence is reported, also one that overlaps another. A `%` begins a comment whatever follows it, a combining mark included. A report names the main file by its own file name.

`propositions write check` and `write commit` SHALL refuse (exit 2) a staging directory in which prepare copied an `article.json` or an outline and whose `write.json` no longer names it.

On a rewrite, `write check` SHALL report as a problem a staged manuscript whose input tree holds a file that prepare did not copy, or whose input tree cannot be read: a rewrite cannot add a file to the input tree. Every check of a rewrite SHALL judge a staged file by the bytes that were read at the start of the command, which are the bytes `write commit` writes. A staged file is the file at the path `prepare` gave it, whatever stands at that path since: also when the file, or a directory above it, was changed, removed or replaced by a symbolic link. A file that prepare copied and the staged text includes in another letter case is not another file, where both names lead to one file on the disk. Whether the volume of the staging directory ignores letter case is asked when the files are read; on a volume that does, a staged file is named by its path in any letter case, in an `\input` of the staged text and in a `location` of the staged ledger, also when the file is gone since.

#### Scenario: A list cannot be switched off by editing write.json

- **WHEN** the entry for `article.json` is removed from `write.json` after prepare
- **THEN** check and commit exit with 2

##### Example: how the comparison folds case, ends and overlaps

- **GIVEN** the banned phrasings `Straße`, ` cat ` and `ana`
- **WHEN** the lines `Die STRASSE ist lang.`, `We concatenate lists.`, `A cat` / `sat.`, `banana` and `Unrelated %` followed by a combining acute accent and ` strasse` are compared
- **THEN** the first holds `Straße`; the second holds nothing; the third holds ` cat `, reported on its first line; the fourth holds `ana` twice; the fifth holds nothing

##### Example: write.json that no longer names what prepare copied

- **GIVEN** a run prepared with an `article.json` beside the ledger, and another prepared from an outline record
- **WHEN** the key `article` is removed from the first `write.json`, the key `outline` from the second, and `write check` and `write commit` run
- **THEN** all four exit with 2 and say to prepare again

##### Example: a rewrite that adds an included file

- **GIVEN** the rewrite of the example "a manuscript is rewritten from an outline approved as a whole"
- **WHEN** the staged `main.tex` gets a line `\input{extra}`, a file `extra.tex` is put beside it in the staging directory, and `write check` runs
- **THEN** it exits with 1 and reports that the staged manuscript includes `extra.tex`, which prepare did not copy

##### Example: a staged file swapped for a link after it was read

- **GIVEN** a rewrite with nothing to report, whose staged files were read, and then the staged main file replaced by a symbolic link to a file that includes a file `prepare` did not copy; the same with an included file, and with the staged directory of the manuscript
- **WHEN** the checks run on what was read
- **THEN** they report nothing in all three cases

##### Example: a rewrite that changes only the letter case of an include

- **GIVEN** a volume that ignores letter case, and a rewrite of a main file that holds `\input{Part}`, with the file `part.tex`
- **WHEN** the staged main file says `\input{part}` instead, and `write check` and `write commit` run
- **THEN** both exit with 0, and the file on the disk is still called `part.tex`

##### Example: the main file is reported under its own name

- **GIVEN** a manuscript whose main file is `supp.tex`, with an empty ledger, and `article.json` beside the ledger banning `extra analysis`
- **WHEN** a paragraph that holds the phrasing is drafted and `write check` runs
- **THEN** the report begins with `supp.tex:L`

##### Example: a staged file included in another letter case and gone after it was read

- **GIVEN** a volume that ignores letter case, and a rewrite with nothing to report whose staged main file says `\input{Part}` for the staged `part.tex`, whose staged ledger locates the proposition of that file at `PART.tex:L1`, and whose staged files were read
- **WHEN** the staged `part.tex` is then removed, or replaced by a symbolic link to a file that includes a file `prepare` did not copy, or the staged directory of the manuscript is replaced by such a link, and the checks run on what was read
- **THEN** they report nothing in all three cases

### Requirement: A rewrite may retire a passage moved to another document

When a passage moves from one document to another, the rewrites SHALL be run in two steps, each still writing one document: the document that receives the passage first, so that its ledger holds the new propositions, and then the document that gives it up, whose retirements name them as `{"ledger", "id"}` replacements (the capability `revise`). `write check` on a rewrite SHALL report, as a problem, each such replacement of a proposition the rewrite retires whose ledger, read from the directory of the original ledger (not of its staged copy), cannot be read, does not hold its id as exactly one live line, or is this ledger or its staged copy, each of them the file that was read and the path it was read at, whatever stands at that path since; an item of such a proposition that is neither an id nor a `{"ledger", "id"}` object is a problem too, and so is a `replaced_by` of such a proposition that is not a list. A retirement already in the original ledger is not judged again, unless the rewrite changed its `replaced_by`, as `propositions revise repoint` does when the rewrite retires the proposition it named: then `write check` SHALL report as a problem a `replaced_by` that was removed or is not a list, and each item of it that does not name exactly one live proposition, of the staged ledger or of the other ledger it names. `write check` and `write commit` each read the other ledger from disk when they run, and `prepare` records nothing about it; neither writes to it.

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
| `replaced_by` names `s1` of `none.jsonl`, which is not there | `earlier is replaced by none.jsonl#s1, which is in a ledger that is not there, is no regular file or cannot be opened` |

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

##### Example: the staged ledger swapped for a link after it was read

- **GIVEN** a rewrite whose staged ledger names `s1` of `../supp/supp.jsonl` as a replacement, which that ledger holds, and whose files were read
- **WHEN** the staged ledger, or the original one, is then replaced by a symbolic link to `supp.jsonl`, and the checks run on what was read
- **THEN** they report nothing; a replacement whose ledger is `../../stage/ledger/main.jsonl`, the staged ledger itself, is reported as one that names this ledger, before and after the replacement
