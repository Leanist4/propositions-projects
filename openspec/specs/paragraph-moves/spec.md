# paragraph-moves Specification

## Purpose

Paragraph moves record what each sentence does for its paragraph, on top of the dependency tree that records how sentences connect, so that the relation between sentences can be read out. They consist of a closed vocabulary, optional fields on the structure sidecars, a read-out tool, a generated catalog of observed paths and metrics.

## Requirements

### Requirement: A closed vocabulary defines moves and paragraph types

`plugins/propositions/catalog/vocabulary.yaml` SHALL define two lists, `moves` and `paragraph_types`. Each entry SHALL have `id` (lowercase letters, digits and hyphens, unique within its list), `does` (one English sentence saying what a sentence or paragraph of this kind does) and `zh` (a Traditional Chinese label), and MAY have `not` (how to tell it from a neighbouring value). Any other key SHALL be an error, so that manuscript text has no field to go into. A move states what a sentence does for its paragraph; it SHALL NOT merely restate a `claim_type` value or a relation.

#### Scenario: An unknown key is refused

- **WHEN** a move in the vocabulary has a key named `example`
- **THEN** loading the vocabulary fails and the message names the entry and the key

#### Scenario: A repeated id is refused

- **WHEN** two moves have the id `state-goal`
- **THEN** loading the vocabulary fails and the message names `state-goal`

---
### Requirement: Records name a move and paragraphs name a type

A record in `discourse.jsonl` MAY have a string field `move`, and a paragraph in `structure.json` MAY have a string field `type`. Both are optional and `structure_version` SHALL remain `"2.0"`. Rule S9 of `validate-structure.py` SHALL report an error for a `move` not in the vocabulary's `moves` and for a `type` not in its `paragraph_types`. `--vocabulary` SHALL override the default path. The tool SHALL load the vocabulary only when at least one such field is present. No order of moves within a paragraph SHALL be reported as a problem by any rule.

#### Scenario: An unknown move fails S9

- **WHEN** a record has `move` set to `state-gaol`
- **THEN** S9 is marked FAIL, the problem names the position, and the exit status is 1

#### Scenario: Sidecars without moves need no vocabulary

- **WHEN** no record has `move`, no paragraph has `type`, and PyYAML is not installed
- **THEN** S9 is marked PASS and the exit status follows the other rules

#### Scenario: A missing parser is an input error

- **WHEN** a record has `move` and PyYAML is not installed
- **THEN** the exit status is 2 and the message names PyYAML

#### Scenario: An unusual order of moves is not reported

- **WHEN** a paragraph's moves appear in an order no other paragraph has
- **THEN** no rule reports a problem about that order

---
### Requirement: The explain tool reads out how sentences relate

`structure-explain.py` SHALL accept `--jsonl`, optional `--structure`, `--discourse` and `--vocabulary`, exactly one of `--paragraph <id>`, `--section <id>` or `--all`, `--no-text`, and `--format text|json`. For each paragraph it SHALL print the paragraph's id, its type's `zh` label when it has a type, and, when the paragraph has a head paragraph, that paragraph's id and the relation. For each proposition, in reading order, it SHALL print the position, the move's `zh` label or the words `未標` when it has none, the head's position with a plain-language gloss of the relation and the relation's name, the words `段根` for a paragraph root, each `also` entry with its target's position, and the proposition's text unless `--no-text` is given. Text output SHALL indent each proposition by its depth in the paragraph's tree. The tool SHALL write no file. It SHALL exit 0 when it reports and 2 when an input is missing or invalid, the structure version is not `"2.0"`, or the paragraph or section does not exist.

#### Scenario: A sentence says what it does and what it hangs on

- **WHEN** position 139 has move `state-baseline`, relation `specification` and head position 138
- **THEN** its line shows position 139, the label of `state-baseline`, position 138, a gloss of `specification` and the word `specification`

#### Scenario: Depth is visible

- **WHEN** position 141 hangs on 140, which hangs on the root 138
- **THEN** the line for 141 is indented further than the line for 140

#### Scenario: An unlabelled sentence is shown as unlabelled

- **WHEN** a record has a head and relation but no move
- **THEN** its line shows `未標` and still shows the head and relation

#### Scenario: Text can be left out

- **WHEN** `--no-text` is given
- **THEN** the output contains no text from the ledger

#### Scenario: An unknown paragraph is an input error

- **WHEN** `--paragraph p-999` names no paragraph
- **THEN** the exit status is 2 and the message names `p-999`

---
### Requirement: The link catalog is generated from annotated sidecars

`build-link-catalog.py` SHALL accept `--sidecars <label>=<ledger directory>` one or more times, `--vocabulary`, `--out`, and `--check`, and SHALL write a CSV file whose header is exactly `kind,paragraph_type,from,to,relation,scope,label,count`. Each row SHALL count the links of one kind between two values observed in the sources under one label. The kinds SHALL be exactly these six:

| `kind` | `from` | `to` | `relation` |
|---|---|---|---|
| `next` | a sentence's move, or `START` | the move of the next sentence of its paragraph, or `END` | the next sentence's relation; `ROOT` when it is the paragraph root; empty for `END` |
| `head` | a sentence's move | its head's move | its relation |
| `also` | a sentence's move | the move of an `also` target | that entry's relation |
| `cites` | a sentence's move | the move of a proposition its ledger entry cites | empty |
| `discharge` | the move of a sentence that discharges a commitment | the move of the sentence that opened it | the commitment's kind |
| `paragraph` | a paragraph's type | its head paragraph's type | the paragraph relation |

`next` points forward in reading order; every other kind points from the dependent end to what it depends on. `paragraph_type` SHALL be the type of the paragraph holding the `from` sentence, empty when that paragraph has no type, and empty for `paragraph`. `scope` SHALL be `paragraph` when both ends are in one paragraph, `section` when they are in one section, and `article` otherwise; it is `section` for `paragraph`. A link whose end has no move, or no type for `paragraph`, SHALL be left out and the number left out per label printed. The tool SHALL refuse a source with a `pending` head. The file SHALL contain no ledger text, proposition ids, paragraph ids or paths. Rows SHALL be sorted so that the same input gives the same bytes. With `--check` the tool SHALL write nothing and exit 1 when the file on disk differs from what it would write.

#### Scenario: Reading order and dependency are separate kinds

- **WHEN** a paragraph of type `goal-summary` under label `empirical` has root `state-goal` followed by `state-baseline`, whose head is the root by `specification`
- **THEN** the catalog has the rows `next,goal-summary,START,state-goal,ROOT,paragraph,empirical,1`, `next,goal-summary,state-goal,state-baseline,specification,paragraph,empirical,1` and `head,goal-summary,state-baseline,state-goal,specification,paragraph,empirical,1`

#### Scenario: A citation across sections

- **WHEN** a `state-result` sentence cites a `define` sentence of another section
- **THEN** the catalog has a `cites` row from `state-result` to `define` with scope `article`

#### Scenario: A discharge carries the commitment kind

- **WHEN** a `preview` sentence opens an announcement that a `state-result` sentence discharges
- **THEN** the catalog has a `discharge` row from `state-result` to `preview` with relation `announcement`

#### Scenario: The catalog carries no manuscript content

- **WHEN** the catalog is built from a fixture ledger
- **THEN** no proposition text, proposition id, paragraph id or directory path of the fixture occurs in the file

#### Scenario: The check mode finds a stale catalog

- **WHEN** a move in the sidecars changes after the catalog was written and `--check` is given
- **THEN** the exit status is 1 and the file is unchanged

---
### Requirement: Link queries report every link of a sentence and the paths of a value

`structure-links.py sentence` SHALL accept `--jsonl`, `--at <position or proposition id>`, optional `--structure`, `--discourse`, `--vocabulary`, `--no-text` and `--format text|json`, and SHALL list every link of that sentence with the catalog's kinds and a direction: `out` when the sentence is the link's `from` end and `in` when it is the `to` end. For each link it SHALL give the other sentence's position and move, the relation or commitment kind, and the scope. `structure-links.py catalog` SHALL accept exactly one of `--from <value>` or `--to <value>`, optional `--kind`, `--type`, `--label`, `--unseen`, `--catalog` (default: the plugin's `catalog/links.csv`), `--vocabulary` and `--format`, and SHALL list the observed links matching the filters with their counts per label and in total, most frequent first. With `--unseen`, which requires `--kind`, it SHALL also list every value the vocabulary allows at the other end that no matching row has: moves (with `END` for `next` from a value, `START` for `next` to a value), or paragraph types for `paragraph`. A value, kind or paragraph type outside the vocabulary SHALL be an input error. Neither subcommand SHALL write any file. Exit status SHALL be 0 when it reports and 2 on an input error.

#### Scenario: A sentence's links in both directions

- **WHEN** sentence 3 hangs on 1 by `specification`, sentence 4 hangs on 3 by `continue`, and `--at 3` is given
- **THEN** the output has `head` out to 1 with `specification`, `head` in from 4 with `continue`, `next` in from 2 and `next` out to 4

#### Scenario: Unseen paths are computed, not stored

- **WHEN** the catalog has `next` rows from `state-goal` only to `state-baseline` and `END`, and `--from state-goal --kind next --unseen` is given
- **THEN** the unseen list holds every other move of the vocabulary and not `state-baseline` or `END`

#### Scenario: A misspelt value is refused

- **WHEN** `--from state-gaol` is given
- **THEN** the exit status is 2 and the message names `state-gaol`

---
### Requirement: Metrics report whether moves add anything

`structure-metrics.py` SHALL also report, when records have moves: the share of propositions and of paragraphs labelled; the count of each move; Cramér's V between move and `claim_type` and between move and relation; and the leave-one-paragraph-out top-3 hit rate for the next proposition's relation and for its move, each given the current move and given no condition. `--compare-moves <ledger directory>` SHALL report Cohen's κ and raw agreement for moves and for types over the propositions and paragraphs labelled in both, with the numbers compared. These are reports; no threshold SHALL change the tool's exit status.

#### Scenario: Agreement is reported

- **WHEN** a second labelling agrees on 8 of 10 moves
- **THEN** the report shows raw agreement 0.80, Cohen's κ and the number 10

#### Scenario: Sidecars without moves report nothing new

- **WHEN** no record has a move
- **THEN** the report has no move section and otherwise does not change

---
### Requirement: Moves are batch-annotated without touching the tree

`structure-batch.py split --moves-only` SHALL add each proposition's head position and relation to the input, and `structure-batch.py merge --moves-only` SHALL accept answers of the form `{"propositions": {"<position>": {"move": <string>}}, "paragraphs": {"<id>": {"type": <string>}}}` and change only `move` and `type`. Every other field of the staged sidecars SHALL be unchanged. An answer that omits a proposition or paragraph of its batch SHALL make merge write nothing and exit 2.

#### Scenario: The tree survives a moves-only merge

- **WHEN** a moves-only merge finishes
- **THEN** removing `move` and `type` from the merged files gives the staged content

#### Scenario: A missing answer stops the merge

- **WHEN** an output file omits one proposition of its batch
- **THEN** the exit status is 2 and no sidecar is written

---
### Requirement: The batch tool of the command line refuses moves without a tree

`propositions structure split` and `propositions structure merge` SHALL be the port of `structure-batch.py split` and `structure-batch.py merge`: with the same options they SHALL write the same files with the same bytes. `split` SHALL cut the staged sidecars at the ends of paragraphs into `input-NN.json`, and `merge` SHALL put the answers `output-NN.json` into copies of the staged sidecars in `--out-dir`.

With `--moves-only` both commands SHALL refuse, with exit code 1 and without writing a file, while the tree is not in place, and SHALL name each place that shows it. The tree is in place when no head is `pending` and the sidecars, read as a draft (`propositions validate structure --partial`), have no error of a rule other than S9; what they already hold of moves and types SHALL NOT count. Sidecars whose `structure_version` is not `"2.0"`, which that validator does not read, SHALL be an input that cannot be used, with exit code 2. Without `--moves-only` the state of the tree SHALL NOT be asked, since making it is what the batches are then for.

The two tools SHALL differ in these places and in no other. This is a closed list:

1. The two refusals above; the Python tool carries a `pending` head into the batch as the string `pending`, and reads no version.
2. In `split` and in `merge`, each of the lists `sections` and `paragraphs` has to have an entry, begin at the first proposition, follow the reading order and name propositions of the ledger, and the ids of its entries have to be strings, each once. The Python tool asks the order of `paragraphs` alone and does so in `split`; its `merge` asks none of this.
3. A merge has to cover the ledger once: a proposition in no batch or in more than one, and a paragraph in no batch, stop it. This is looked at before the answers are.
4. What ends in a traceback of the Python tool is named, with exit code 2: a value of a type that it cannot use, a `cites` that holds a list or an object among it, a file that is not UTF-8, and one that cannot be read or written. So are some values that the Python tool takes: an `id` of a proposition that is not a string; a `cites` that is neither a list nor null; an `also` that is neither a list nor null; a `note` that is neither a string nor null.
5. Without `--moves-only`, an answer about a proposition or a paragraph that has no `head` is refused. The Python tool takes it for a root, so that answers about moves would take every head away.
6. No file is replaced when one of the files cannot be written; the Python tool writes one after the other.
7. A number that is carried over stays as it is written (`1.10`, `1e3`); the Python tool writes `1.1` and `1000.0`.
8. `NaN`, `Infinity`, an escaped surrogate that has no partner, a value nested more than 512 deep and a number whose exponent has more than 15 digits are not JSON for the Swift command. A whole number may have any count of digits; the Python stops at more than 4,300.
9. The words differ for a file that is not JSON, for a wrong argument and in the help, an option of the Swift command cannot be shortened, and the line that `merge` prints names `propositions validate structure`. When the inputs have more than one fault, the two can name different ones.

#### Scenario: A head is still pending

- **WHEN** `propositions structure split --moves-only` runs on sidecars in which the head of proposition 4 is `pending`
- **THEN** it exits with 1, names `#4` with its id, and makes no directory of batches

##### Example: when the moves are annotated alone

| The sidecars | Exit code |
| ------------ | --------- |
| every head is there; no move, no type | 0 |
| some moves are there already, one of them in no vocabulary | 0 |
| a commitment is opened and not kept | 0 |
| the last head is `pending` | 1 |
| a head in the first paragraph is `pending` | 1 |
| a head names no proposition | 1 |
| the paragraphs have no heads | 1 |
| `structure.json` has no `structure_version` | 2 |

#### Scenario: Both tools make the same batches

- **WHEN** both tools split a ledger without a fault, and merge the same answers
- **THEN** the files have the same bytes

##### Example: the two batch tools

- **GIVEN** 120 generated articles, 80 of them without a fault, with and without `--moves-only`, in batches of at most 60, 4 and 1 propositions
- **WHEN** both tools split each, and merge the answers of the 80
- **THEN** wherever the Swift command exits with 0 the Python tool does too and the files are the same, and wherever only the Swift command refuses, the reason is one of the list above

##### Example: one batch of a ledger

- **GIVEN** five propositions in the paragraphs `p-1` (1 and 2), `p-2` (3 and 4) and `p-3` (5), where proposition 4 cites 1 and an id that is not in the ledger and hangs on 3 by `continue`
- **WHEN** `propositions structure split --moves-only --max-props 3` runs
- **THEN** the second batch holds `p-2` and `p-3`, and proposition 4 stands in it with `"cites": [1], "head": 3, "relation": "continue"`

#### Scenario: The batches of an earlier split are left in the directory

- **WHEN** a directory holds `input-03.json` of an earlier split, whose propositions are also in `input-01.json`
- **THEN** `propositions structure merge` exits with 2 and writes no sidecar

##### Example: answers that stop a merge

| In a directory with the batches 1-2 and 3-4 | Printed |
| ------------------------------------------- | ------- |
| `output-02.json` is not there | `error: not found: out/output-02.json` |
| no answer for #2 | `error: output-01.json: answers differ from the batch: missing ['2'], extra []` |
| the head of #2 is 99 | `error: output-01.json #2 head: 99 is not a position in the ledger` |
| the move of #2 is empty | `error: output-01.json #2 move: ' ' is not a non-empty string` |
| `p-2` hangs on `p-9` | `error: output-02.json p-2: unknown head paragraph 'p-9'` |
| the answer about #2 has no `head` | `error: output-01.json #2: the answer has no head; it is null for a root` |
| the answer about `p-2` has no `head` | `error: output-02.json p-2: the answer has no head; it is null for a root` |
| `input-02.json` and its answer are not there | `error: the propositions #3, #4 are in no batch` |
| `structure.json` has a paragraph `p-3` since the split | `error: the paragraphs 'p-3' are in no batch` |
| `input-03.json`, left by an earlier split, gives #1 and #2 again | `error: the propositions #1, #2 are in more than one batch, so the directory holds batches of two splits` |
| the same `input-03.json` without an answer | `error: the propositions #1, #2 are in more than one batch, so the directory holds batches of two splits` |

##### Example: a merge that cannot write one of its files

- **GIVEN** answers without a fault, a `discourse.jsonl` of an earlier merge in the directory, and a directory called `structure.json` beside it
- **WHEN** `propositions structure merge` runs
- **THEN** it exits with 2, names `structure.json`, and the `discourse.jsonl` is as it was

##### Example: a key that is written twice

- **GIVEN** a section of the staged `structure.json` with `"heading": "One"` and after it `"heading": "Two"`
- **WHEN** both tools split and merge
- **THEN** the files have the same bytes, and the merged section has the one heading `Two`

<!-- @trace
source: idd-179-moves-only
updated: 2026-12-25
code:
  - Sources/PropositionsKit/StructureBatch.swift
tests:
  - tests/PropositionsKitTests/StructureBatchTests.swift
-->

---
### Requirement: The vocabulary covers objections and worked examples

The vocabulary SHALL have the move `raise-objection`, for a sentence that states an objection to the article's own claim for the text to answer, and the paragraph type `illustration`, for a paragraph that works through a concrete example or a constructed case to show what an earlier claim or distinction amounts to. The definition of the move `rule-out` SHALL cover setting aside an objection as well as a competing explanation, and there SHALL be no separate move for a reply. The definition of the paragraph type `discussion` SHALL cover a paragraph that raises an objection and answers it, and there SHALL be no paragraph type for objections and replies. The `not` hint of `raise-objection` SHALL name `rule-out` and `qualify`; that of `illustration` SHALL name `setup` and `give-example`.

#### Scenario: An objection and its reply pass S9

- **WHEN** a paragraph of type `discussion` has a record with the move `raise-objection` and one with the move `rule-out`, the next paragraph has the type `illustration`, and `validate-structure.py` runs with the shipped vocabulary
- **THEN** S9 is marked PASS

#### Scenario: The link catalog takes the new values

- **WHEN** `build-link-catalog.py` reads those sidecars with the shipped vocabulary
- **THEN** the catalog has a `next` row from `raise-objection` to `rule-out` and a `paragraph` row from `illustration` to `discussion`
