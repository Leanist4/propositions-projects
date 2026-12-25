## ADDED Requirements

### Requirement: The batch tool of the command line refuses moves without a tree

`propositions structure split` and `propositions structure merge` SHALL be the port of `structure-batch.py split` and `structure-batch.py merge`: with the same options they SHALL write the same files with the same bytes. `split` SHALL cut the staged sidecars at the ends of paragraphs into `input-NN.json`, and `merge` SHALL put the answers `output-NN.json` into copies of the staged sidecars in `--out-dir`.

With `--moves-only` both commands SHALL refuse, with exit code 1 and without writing a file, while the tree is not in place, and SHALL name each place that shows it. The tree is in place when no head is `pending` and the sidecars, read as a draft (`propositions validate structure --partial`), have no error of a rule other than S9; what they already hold of moves and types SHALL NOT count. Without `--moves-only` the state of the tree SHALL NOT be asked, since making it is what the batches are then for.

The two tools SHALL differ in these places and in no other. This is a closed list:

1. The refusal above; the Python tool carries a `pending` head into the batch as the string `pending`.
2. The list `sections` has to begin at the first proposition and follow the reading order, as `paragraphs` has to in both; the ids of the entries of a list have to be strings, each once.
3. A merge has to cover the ledger once: a proposition in no batch, or in more than one, stops it.
4. A value of a type that the Python tool cannot use, which ends in a traceback there, is named, with exit code 2; so is an `id` of a proposition that is not a string, which the Python tool takes.
5. The last words of the line that `merge` prints name `propositions validate structure`.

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
| `input-02.json` and its answer are not there | `error: the propositions #3, #4 are in no batch` |
| `input-03.json`, left by an earlier split, gives #1 and #2 again | `error: the propositions #1, #2 are in more than one batch, so the directory holds batches of two splits` |
