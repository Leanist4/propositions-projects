## MODIFIED Requirements

### Requirement: The comparison with banned phrasings is not passed over

The comparison of a text with a banned phrasing SHALL treat two spellings that differ only in letter case as the same, also where a language writes the cases with different letters (`ß` and `SS`, the two lower-case sigmas). White space at the beginning or the end of a phrase is one space there: the phrase ` cat ` occurs where `cat` stands between two spaces, a line break counting as one, and not inside `concatenate`. Every occurrence is reported, also one that overlaps another. A `%` begins a comment whatever follows it, a combining mark included. A report names the main file by its own file name.

`propositions write check` and `write commit` SHALL refuse (exit 2) a staging directory in which prepare copied an `article.json` or an outline and whose `write.json` no longer names it.

On a rewrite, `write check` SHALL report as a problem a staged manuscript whose input tree holds a file that prepare did not copy, or whose input tree cannot be read: a rewrite cannot add a file to the input tree. Every check of a rewrite SHALL judge a staged file by the bytes that were read at the start of the command, which are the bytes `write commit` writes. A staged file is the file at the path `prepare` gave it, whatever stands at that path since: also when the file, or a directory above it, was changed, removed or replaced by a symbolic link.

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

##### Example: the main file is reported under its own name

- **GIVEN** a manuscript whose main file is `supp.tex`, with an empty ledger, and `article.json` beside the ledger banning `extra analysis`
- **WHEN** a paragraph that holds the phrasing is drafted and `write check` runs
- **THEN** the report begins with `supp.tex:L`

---

### Requirement: A rewrite may retire a passage moved to another document

When a passage moves from one document to another, the rewrites SHALL be run in two steps, each still writing one document: the document that receives the passage first, so that its ledger holds the new propositions, and then the document that gives it up, whose retirements name them as `{"ledger", "id"}` replacements (the capability `revise`). `write check` on a rewrite SHALL report, as a problem, each such replacement of a proposition the rewrite retires whose ledger, read from the directory of the original ledger (not of its staged copy), cannot be read, does not hold its id as exactly one live line, or is this ledger or its staged copy; an item of such a proposition that is neither an id nor a `{"ledger", "id"}` object is a problem too. Retirements already in the original ledger are not judged again. `write check` and `write commit` each read the other ledger from disk when they run, and `prepare` records nothing about it; neither writes to it.

#### Scenario: The second rewrite names the propositions the first one wrote

- **WHEN** a rewrite retires a proposition with a replacement in another ledger
- **THEN** `check` looks the replacement up in that ledger

##### Example: a rewrite retires a passage moved to another document

- **GIVEN** the rewrite fixture, and `paper/supp/supp.jsonl` holding the live proposition `s1`
- **WHEN** the retired proposition of the staged ledger names `{"ledger": "../supp/supp.jsonl", "id": "s1"}` instead of the new proposition, and `write check` runs; and then it names `s9` instead
- **THEN** the first `check` exits with 0; the second reports that it `is replaced by ../supp/supp.jsonl#s9, which is no proposition of that ledger` and exits with 1
